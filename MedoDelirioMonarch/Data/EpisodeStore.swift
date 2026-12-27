//
//  EpisodeStore.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import Foundation

/// Remembers where each episode stopped and which ones were played to the end.
final class EpisodeStore {

    static let sharedStore = EpisodeStore()

    private static let progressKey = "episodeProgress"
    private static let playedKey = "playedEpisodeIDs"

    private let defaults = NSUserDefaults.standardUserDefaults()

    /// In seconds, by the id of the episode.
    private var progress: [String: Double]
    private var playedIds: Set<String>

    init() {
        progress = defaults.dictionaryForKey(EpisodeStore.progressKey) as? [String: Double] ?? [:]
        playedIds = Set(defaults.stringArrayForKey(EpisodeStore.playedKey) ?? [])
    }

    /// Nil when the episode wasn't started, or was already finished.
    func progress(episode: Episode) -> Double? {
        return progress[episode.id]
    }

    func saveProgress(time: Double, of episode: Episode) {
        guard time >= 1 && progress[episode.id] != time else { return }
        progress[episode.id] = time
        defaults.setObject(progress, forKey: EpisodeStore.progressKey)
    }

    func isPlayed(episode: Episode) -> Bool {
        return playedIds.contains(episode.id)
    }

    /// The next time, it starts from the beginning.
    func markAsPlayed(episode: Episode) {
        progress[episode.id] = nil
        playedIds.insert(episode.id)
        defaults.setObject(progress, forKey: EpisodeStore.progressKey)
        defaults.setObject(Array(playedIds), forKey: EpisodeStore.playedKey)
    }
}
