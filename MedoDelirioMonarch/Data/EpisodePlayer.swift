//
//  EpisodePlayer.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import AVFoundation

/// Posted on the main thread when the episode, its state, its speed or its position changes.
let EpisodePlayerDidChangeNotification = "EpisodePlayerDidChangeNotification"

/// Posted on the main thread every second while an episode plays.
let EpisodePlayerDidAdvanceNotification = "EpisodePlayerDidAdvanceNotification"

/// Posted on the main thread when an episode can't go on. It stays paused, and playing it tries again.
let EpisodePlayerDidFailNotification = "EpisodePlayerDidFailNotification"

/// Plays one episode at a time for the whole app, straight from the internet. Only used on the main thread.
final class EpisodePlayer: NSObject {

    // The numbers are only there because Swift 2.2 doesn't always find == for an enum from another file without them.
    enum State: Int {
        case Stopped, Loading, Playing, Paused
    }

    static let sharedPlayer = EpisodePlayer()

    /// The same as the modern app's.
    static let speeds: [Float] = [0.5, 0.75, 1, 1.25, 1.5, 1.75, 2]

    private static let speedKey = "episodePlaybackSpeed"
    private static let observedKeyPaths = ["status", "playbackLikelyToKeepUp", "playbackBufferEmpty", "playbackBufferFull"]
    private static var observationContext = 0

    private(set) var currentEpisode: Episode?

    private let player = AVPlayer()

    /// Nil when nothing was opened yet, or after an error.
    private var item: AVPlayerItem?

    /// What the person wants. The internet may take a while to follow.
    private var wantsToPlay = false

    /// There isn't enough audio to play yet.
    private var isWaiting = false

    /// Where to go, while it's not there yet.
    private var seekTarget: Double?

    /// Goes up with every seek, to tell when one was replaced by another.
    private var seekCount = 0
    private var isSeeking = false

    override init() {
        super.init()
        player.addPeriodicTimeObserverForInterval(CMTimeMake(1, 1), queue: dispatch_get_main_queue()) { [weak self] _ in
            self?.playerDidAdvance()
        }
    }

    // MARK: - State

    var state: State {
        guard currentEpisode != nil else { return .Stopped }
        guard wantsToPlay else { return .Paused }
        return isWaiting ? .Loading : .Playing
    }

    func state(episode: Episode) -> State {
        return episode.id == currentEpisode?.id ? state : .Stopped
    }

    /// In seconds.
    var currentTime: Double {
        if let seekTarget = seekTarget {
            return seekTarget
        }
        let time = CMTimeGetSeconds(player.currentTime())
        return item != nil && time.isFinite ? max(0, time) : 0
    }

    /// In seconds. The feed's until the audio itself tells.
    var duration: Double {
        let duration = item.map { CMTimeGetSeconds($0.duration) } ?? 0
        return duration.isFinite && duration > 0 ? duration : currentEpisode?.duration ?? 0
    }

    var speed: Float {
        get {
            let speed = NSUserDefaults.standardUserDefaults().floatForKey(EpisodePlayer.speedKey)
            return EpisodePlayer.speeds.contains(speed) ? speed : 1
        }
        set {
            NSUserDefaults.standardUserDefaults().setFloat(newValue, forKey: EpisodePlayer.speedKey)
            update()
            notify()
        }
    }

    // MARK: - Controls

    /// Plays the episode from where it stopped. If it's the current one, switches between playing and paused.
    func toggle(episode: Episode) {
        if episode.id == currentEpisode?.id {
            togglePlayPause()
            return
        }

        stop()
        currentEpisode = episode
        play()
    }

    func togglePlayPause() {
        wantsToPlay ? pause() : play()
    }

    func play() {
        guard let episode = currentEpisode where !wantsToPlay else { return }

        SoundPlayer.sharedPlayer.stop()
        wantsToPlay = true
        if item == nil {
            open(episode)
        }
        update()
        notify()
    }

    func pause() {
        guard wantsToPlay else { return }

        wantsToPlay = false
        player.pause()
        saveProgress()
        notify()
    }

    func skip(seconds: Double) {
        seek(currentTime + seconds)
    }

    func seek(time: Double) {
        guard currentEpisode != nil else { return }

        // The very end is left for the audio to reach by itself.
        seekTarget = min(max(0, time), max(0, duration - 1))
        seekCount += 1
        isSeeking = false
        update()
        saveProgress()
        notify()
    }

    func stop() {
        guard currentEpisode != nil else { return }

        saveProgress()
        wantsToPlay = false
        close()
        seekTarget = nil
        currentEpisode = nil
        notify()
    }

    /// Also called when the app leaves the screen.
    func saveProgress() {
        // With nothing open, the player doesn't know the time.
        guard let episode = currentEpisode where item != nil || seekTarget != nil else { return }
        EpisodeStore.sharedStore.saveProgress(currentTime, of: episode)
    }

    // MARK: - Audio

    private func open(episode: Episode) {
        let item = AVPlayerItem(URL: episode.audioURL)
        // Made for voices.
        item.audioTimePitchAlgorithm = AVAudioTimePitchAlgorithmTimeDomain
        self.item = item

        for keyPath in EpisodePlayer.observedKeyPaths {
            item.addObserver(self, forKeyPath: keyPath, options: [], context: &EpisodePlayer.observationContext)
        }
        let center = NSNotificationCenter.defaultCenter()
        center.addObserver(self, selector: #selector(itemDidEnd), name: AVPlayerItemDidPlayToEndTimeNotification, object: item)
        center.addObserver(self, selector: #selector(itemDidStall), name: AVPlayerItemPlaybackStalledNotification, object: item)
        center.addObserver(self, selector: #selector(itemDidFail), name: AVPlayerItemFailedToPlayToEndTimeNotification, object: item)

        isWaiting = true
        if seekTarget == nil {
            seekTarget = EpisodeStore.sharedStore.progress(episode)
        }
        player.replaceCurrentItemWithPlayerItem(item)
    }

    private func close() {
        guard let item = item else { return }

        for keyPath in EpisodePlayer.observedKeyPaths {
            item.removeObserver(self, forKeyPath: keyPath, context: &EpisodePlayer.observationContext)
        }
        let center = NSNotificationCenter.defaultCenter()
        center.removeObserver(self, name: nil, object: item)

        seekCount += 1
        isSeeking = false
        isWaiting = false
        self.item = nil
        player.pause()
        player.replaceCurrentItemWithPlayerItem(nil)
    }

    /// Makes the player do what the person wants, as far as the internet allows.
    private func update() {
        guard let item = item else { return }

        if item.status == .Failed {
            fail(item.error)
            return
        }

        let oldState = state
        if item.status == .ReadyToPlay {
            startSeekingIfNeeded()

            // Seeking to where it stopped comes before the first sound.
            if (item.playbackLikelyToKeepUp || item.playbackBufferFull) && seekTarget == nil {
                isWaiting = false
            } else if item.playbackBufferEmpty {
                isWaiting = true
            }
        }

        let rate = wantsToPlay && !isWaiting ? speed : 0
        if player.rate != rate {
            player.rate = rate
        }
        if state != oldState {
            notify()
        }
    }

    private func startSeekingIfNeeded() {
        guard let target = seekTarget where !isSeeking else { return }

        isSeeking = true
        let seek = seekCount
        player.seekToTime(CMTimeMakeWithSeconds(target, 600)) { _ in
            APIClient.onMainThread {
                // Replaced by another one, or by another episode.
                guard seek == self.seekCount else { return }

                self.isSeeking = false
                self.seekTarget = nil
                self.update()
                self.notify()
            }
        }
    }

    private func fail(error: NSError?) {
        guard currentEpisode != nil else { return }
        NSLog("Error playing an episode: %@", error ?? "unknown")

        saveProgress()
        seekTarget = currentTime > 0 ? currentTime : nil
        wantsToPlay = false
        close()
        notify()
        NSNotificationCenter.defaultCenter().postNotificationName(EpisodePlayerDidFailNotification, object: self)
    }

    // MARK: - Audio Events

    override func observeValueForKeyPath(keyPath: String?, ofObject object: AnyObject?, change: [String: AnyObject]?, context: UnsafeMutablePointer<Void>) {
        guard context == &EpisodePlayer.observationContext else {
            super.observeValueForKeyPath(keyPath, ofObject: object, change: change, context: context)
            return
        }
        onMainThread(object) { self.update() }
    }

    @objc private func itemDidEnd(notification: NSNotification) {
        onMainThread(notification.object) {
            guard let episode = self.currentEpisode else { return }
            self.stop()
            EpisodeStore.sharedStore.markAsPlayed(episode)
            self.notify()
        }
    }

    @objc private func itemDidStall(notification: NSNotification) {
        onMainThread(notification.object) {
            self.isWaiting = true
            self.notify()
            self.update()
        }
    }

    @objc private func itemDidFail(notification: NSNotification) {
        let error = notification.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? NSError
        onMainThread(notification.object) { self.fail(error) }
    }

    /// Skips the events of an audio that was already closed.
    private func onMainThread(item: AnyObject?, block: () -> Void) {
        APIClient.onMainThread {
            if let current = self.item where item === current {
                block()
            }
        }
    }

    private func playerDidAdvance() {
        guard state == .Playing else { return }

        if Int(currentTime) % 10 == 0 {
            saveProgress()
        }
        NSNotificationCenter.defaultCenter().postNotificationName(EpisodePlayerDidAdvanceNotification, object: self)
    }

    private func notify() {
        NSNotificationCenter.defaultCenter().postNotificationName(EpisodePlayerDidChangeNotification, object: self)
    }
}
