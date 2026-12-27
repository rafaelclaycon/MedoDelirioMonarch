//
//  SystemControls.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import AVFoundation
import MediaPlayer
import UIKit

/// Connects the players to the rest of the iPhone: lock screen, Control Center, headphones and phone calls.
final class SystemControls: NSObject {

    static let sharedControls = SystemControls()

    private let player = EpisodePlayer.sharedPlayer

    private var wasInterrupted = false
    private var backgroundTask = UIBackgroundTaskInvalid

    /// The cover on the lock screen, and the address it came from.
    private var artwork: MPMediaItemArtwork?
    private var artworkURL: NSURL?

    func start() {
        setUpCommands()

        let center = NSNotificationCenter.defaultCenter()
        center.addObserver(self, selector: #selector(playerDidChange), name: EpisodePlayerDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(audioWasInterrupted), name: AVAudioSessionInterruptionNotification, object: nil)
        center.addObserver(self, selector: #selector(audioRouteDidChange), name: AVAudioSessionRouteChangeNotification, object: nil)
    }

    // MARK: - Commands

    private func setUpCommands() {
        let commands = MPRemoteCommandCenter.sharedCommandCenter()
        add(commands.playCommand) { $0.play() }
        add(commands.pauseCommand) { $0.pause() }
        add(commands.togglePlayPauseCommand) { $0.togglePlayPause() }

        commands.skipBackwardCommand.preferredIntervals = [15]
        add(commands.skipBackwardCommand) { $0.skip(-15) }
        commands.skipForwardCommand.preferredIntervals = [30]
        add(commands.skipForwardCommand) { $0.skip(30) }

        if #available(iOS 9.1, *) {
            commands.changePlaybackPositionCommand.addTargetWithHandler { event in
                guard let event = event as? MPChangePlaybackPositionCommandEvent else { return .CommandFailed }
                APIClient.onMainThread { self.player.seek(event.positionTime) }
                return .Success
            }
        }
    }

    private func add(command: MPRemoteCommand, action: EpisodePlayer -> Void) {
        command.addTargetWithHandler { _ in
            guard self.player.currentEpisode != nil else { return .NoSuchContent }
            APIClient.onMainThread { action(self.player) }
            return .Success
        }
    }

    // MARK: - Lock Screen

    @objc private func playerDidChange() {
        updateBackgroundTask()

        guard let episode = player.currentEpisode else {
            MPNowPlayingInfoCenter.defaultCenter().nowPlayingInfo = nil
            return
        }

        var info: [String: AnyObject] = [
            MPMediaItemPropertyTitle: episode.title,
            MPMediaItemPropertyArtist: "Medo e Delírio em Brasília",
            MPMediaItemPropertyPlaybackDuration: player.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: player.currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: player.state == .Playing ? Double(player.speed) : 0.0
        ]
        if artworkURL != episode.imageURL {
            loadArtwork(episode)
        }
        info[MPMediaItemPropertyArtwork] = artwork
        MPNowPlayingInfoCenter.defaultCenter().nowPlayingInfo = info
    }

    private func loadArtwork(episode: Episode) {
        artwork = nil
        artworkURL = episode.imageURL
        PhotoLoader.sharedLoader.getCover(episode) { cover in
            // Another episode started in the meantime.
            guard self.artworkURL == episode.imageURL, let cover = cover else { return }

            self.artwork = MPMediaItemArtwork(image: cover)
            APIClient.onMainThread { self.playerDidChange() }
        }
    }

    /// In the background, iOS only keeps the app awake while there is sound, and there is none while it loads.
    private func updateBackgroundTask() {
        let application = UIApplication.sharedApplication()
        if player.state == .Loading && backgroundTask == UIBackgroundTaskInvalid {
            backgroundTask = application.beginBackgroundTaskWithExpirationHandler { self.endBackgroundTask() }
        } else if player.state != .Loading {
            endBackgroundTask()
        }
    }

    private func endBackgroundTask() {
        guard backgroundTask != UIBackgroundTaskInvalid else { return }
        UIApplication.sharedApplication().endBackgroundTask(backgroundTask)
        backgroundTask = UIBackgroundTaskInvalid
    }

    // MARK: - Interruptions

    /// A phone call, for example. The episode comes back after it, and a vírgula doesn't.
    @objc private func audioWasInterrupted(notification: NSNotification) {
        let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
        let options = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0

        APIClient.onMainThread {
            if type == AVAudioSessionInterruptionType.Began.rawValue {
                SoundPlayer.sharedPlayer.stop()
                self.wasInterrupted = self.player.state == .Playing || self.player.state == .Loading
                self.player.pause()
                return
            }

            let shouldResume = AVAudioSessionInterruptionOptions(rawValue: options).contains(.ShouldResume)
            if self.wasInterrupted && shouldResume {
                _ = try? AVAudioSession.sharedInstance().setActive(true)
                self.player.play()
            }
            self.wasInterrupted = false
        }
    }

    /// Unplugging the headphones pauses, instead of going on out loud.
    @objc private func audioRouteDidChange(notification: NSNotification) {
        let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
        guard reason == AVAudioSessionRouteChangeReason.OldDeviceUnavailable.rawValue else { return }
        APIClient.onMainThread { self.player.pause() }
    }
}
