//
//  SoundPlayer.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import AVFoundation

/// Posted on the main thread when a sound starts downloading, starts playing or stops.
let SoundPlayerDidChangeNotification = "SoundPlayerDidChangeNotification"

/// Plays one sound at a time for the whole app.
final class SoundPlayer: NSObject, AVAudioPlayerDelegate {

    enum State {
        case Stopped, Downloading, Playing
    }

    static let sharedPlayer = SoundPlayer()

    private(set) var currentSound: Sound?

    private var player: AVAudioPlayer?

    /// Goes up with every tap, to tell when a download finishes too late.
    private var tapCount = 0

    func state(sound: Sound) -> State {
        guard sound.id == currentSound?.id else { return .Stopped }
        return player == nil ? .Downloading : .Playing
    }

    /// Plays the sound, or stops it if it's the current one.
    func toggle(sound: Sound, onError: NSError -> Void) {
        let isCurrent = sound.id == currentSound?.id
        stop()
        if !isCurrent {
            play(sound, onError: onError)
        }
    }

    func stop() {
        tapCount += 1
        guard currentSound != nil else { return }

        player?.delegate = nil
        player?.stop()
        player = nil
        currentSound = nil
        notify()
    }

    // MARK: - Private

    private func play(sound: Sound, onError: NSError -> Void) {
        let tap = tapCount
        currentSound = sound
        notify()

        APIClient.sharedClient.getAudio(sound) { result in
            // Stopped, or another one was tapped, while this one was downloading.
            guard tap == self.tapCount else { return }

            switch result {
            case .Failure(let error):
                self.stop()
                onError(error)

            case .Success(let audio):
                do {
                    let player = try AVAudioPlayer(data: audio)
                    player.delegate = self
                    self.player = player

                    // Only now, so that a vírgula that isn't on the server doesn't interrupt the episode for nothing.
                    EpisodePlayer.sharedPlayer.pause()
                    guard player.play() else {
                        throw NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotDecodeContentData, userInfo: nil)
                    }
                    self.notify()
                } catch {
                    self.stop()
                    onError(error as NSError)
                }
            }
        }
    }

    private func notify() {
        NSNotificationCenter.defaultCenter().postNotificationName(SoundPlayerDidChangeNotification, object: self)
    }

    // MARK: - AVAudioPlayerDelegate

    func audioPlayerDidFinishPlaying(player: AVAudioPlayer, successfully flag: Bool) {
        stop()
    }

    func audioPlayerDecodeErrorDidOccur(player: AVAudioPlayer, error: NSError?) {
        stop()
    }
}
