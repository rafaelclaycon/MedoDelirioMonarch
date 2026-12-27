//
//  Episode.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import Foundation

struct Episode {

    let id: String
    let title: String
    let date: NSDate

    /// In seconds.
    let duration: Double

    let audioURL: NSURL
    let imageURL: NSURL?

    /// In HTML. Some episodes don't have one.
    let descriptionHTML: String

    private let searchableText: String

    init(id: String, title: String, date: NSDate, duration: Double, audioURL: NSURL, imageURL: NSURL?, descriptionHTML: String) {
        self.id = id
        self.title = title
        self.date = date
        self.duration = duration
        self.audioURL = audioURL
        self.imageURL = imageURL
        self.descriptionHTML = descriptionHTML
        searchableText = Search.fold(title)
    }

    /// True when every word is in the title. The words come from `Search.words(_:)`.
    func matches(words: [String]) -> Bool {
        return Search.text(searchableText, matches: words)
    }
}

// MARK: - Years

struct EpisodeYear {

    let year: Int
    let episodes: [Episode]

    /// Expects the episodes from the newest to the oldest, and keeps them in that order.
    static func group(episodes: [Episode]) -> [EpisodeYear] {
        let calendar = NSCalendar(calendarIdentifier: NSCalendarIdentifierGregorian)!
        var years = [EpisodeYear]()
        var current = [Episode]()
        var currentYear = 0

        for episode in episodes {
            let year = calendar.component(.Year, fromDate: episode.date)
            if year != currentYear && !current.isEmpty {
                years.append(EpisodeYear(year: currentYear, episodes: current))
                current = []
            }
            currentYear = year
            current.append(episode)
        }
        if !current.isEmpty {
            years.append(EpisodeYear(year: currentYear, episodes: current))
        }
        return years
    }
}

// MARK: - Texts

extension Episode {

    private static func formatter(format: String) -> NSDateFormatter {
        let formatter = NSDateFormatter()
        formatter.locale = NSLocale(localeIdentifier: "pt_BR")
        formatter.dateFormat = format
        return formatter
    }

    private static let shortFormatter = Episode.formatter("d 'de' MMM")
    private static let longFormatter = Episode.formatter("d 'de' MMMM 'de' yyyy")

    /// Like "9 de dez". The year is in the title of the section.
    var shortDateText: String {
        // Some versions of iOS end the month with a period.
        return Episode.shortFormatter.stringFromDate(date).stringByReplacingOccurrencesOfString(".", withString: "")
    }

    /// Like "9 de dezembro de 2026".
    var longDateText: String {
        return Episode.longFormatter.stringFromDate(date)
    }

    /// Like "51 min" or "1 h 12 min".
    static func minutesText(seconds: Double) -> String {
        let minutes = max(1, Int(seconds / 60))
        if minutes < 60 {
            return "\(minutes) min"
        }
        return minutes % 60 == 0 ? "\(minutes / 60) h" : "\(minutes / 60) h \(minutes % 60) min"
    }

    /// Like "21:18" or "1:02:33".
    static func clockText(seconds: Double) -> String {
        let total = max(0, Int(seconds))
        let (hours, minutes, seconds) = (total / 3600, total / 60 % 60, total % 60)
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%d:%02d", minutes, seconds)
    }
}
