//
//  Sound.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import Foundation

struct Sound {

    let id: String
    let title: String
    let authorName: String

    /// Like 2023-09-13T00:00:00Z, so the alphabetical order is also the order in time.
    let dateAdded: String

    /// In seconds.
    let duration: Double

    // Worked out only once, so that typing in the search and sorting stay fast.
    private let searchableText: String
    private let sortableTitle: NSString
    private let sortableAuthorName: NSString

    /// Gives nil when the server's answer is missing something.
    init?(JSON: [String: AnyObject], authorNames: [String: String]) {
        guard let
            id = JSON["id"] as? String,
            title = JSON["title"] as? String,
            authorId = JSON["authorId"] as? String,
            authorName = authorNames[authorId]
        else {
            return nil
        }

        self.id = id
        self.title = title
        self.authorName = authorName
        self.dateAdded = JSON["dateAdded"] as? String ?? ""
        self.duration = JSON["duration"] as? Double ?? 0

        searchableText = Sound.foldedForSearch(title + "\n" + authorName)
        sortableTitle = title.stringByFoldingWithOptions(.DiacriticInsensitiveSearch, locale: nil)
        sortableAuthorName = authorName.stringByFoldingWithOptions(.DiacriticInsensitiveSearch, locale: nil)
    }
}

// MARK: - Search

extension Sound {

    /// True when every word is in the title or in the author's name. The words come from `searchWords(_:)`.
    func matches(words: [String]) -> Bool {
        return !words.contains { (searchableText as NSString).rangeOfString($0, options: .LiteralSearch).location == NSNotFound }
    }

    static func searchWords(text: String) -> [String] {
        return foldedForSearch(text)
            .componentsSeparatedByCharactersInSet(.whitespaceAndNewlineCharacterSet())
            .filter { !$0.isEmpty }
    }

    private static func foldedForSearch(text: String) -> String {
        return text.stringByFoldingWithOptions([.CaseInsensitiveSearch, .DiacriticInsensitiveSearch], locale: nil)
    }
}

// MARK: - Sorting

/// The same numbers as the modern app's SoundSortOption.
enum SoundSortOption: Int {

    case Title = 0, AuthorName, MostRecentFirst, ShortestFirst, LongestFirst

    /// In the same order as the modern app's menu.
    static let menuOptions: [SoundSortOption] = [.MostRecentFirst, .ShortestFirst, .Title, .AuthorName, .LongestFirst]

    var name: String {
        switch self {
        case .Title: return "Título"
        case .AuthorName: return "Nome do Autor"
        case .MostRecentFirst: return "Mais Recentes no Topo"
        case .ShortestFirst: return "Mais Curtas no Topo"
        case .LongestFirst: return "Mais Longas no Topo"
        }
    }

    // MARK: Saved Choice

    private static let defaultsKey = "soundSortOption"

    static var saved: SoundSortOption {
        get {
            let number = NSUserDefaults.standardUserDefaults().objectForKey(defaultsKey) as? Int
            return number.flatMap { SoundSortOption(rawValue: $0) } ?? .MostRecentFirst
        }
        set {
            NSUserDefaults.standardUserDefaults().setInteger(newValue.rawValue, forKey: defaultsKey)
        }
    }
}

extension Sound {

    /// Sounds that tie, like the ones added on the same day, end up in the order by title.
    static func sort(sounds: [Sound], by option: SoundSortOption) -> [Sound] {
        return sounds.sort { a, b in
            let order = Sound.compare(a, b, by: option)
            if order != .OrderedSame {
                return order == .OrderedAscending
            }
            let titleOrder = Sound.compare(a, b, by: .Title)
            return titleOrder == .OrderedSame ? a.id < b.id : titleOrder == .OrderedAscending
        }
    }

    // Literal, because Swift 2 compares strings by the rules of a dictionary, and the modern app doesn't.
    private static func compare(a: Sound, _ b: Sound, by option: SoundSortOption) -> NSComparisonResult {
        switch option {
        case .Title:
            return a.sortableTitle.compare(b.sortableTitle as String, options: .LiteralSearch)
        case .AuthorName:
            return a.sortableAuthorName.compare(b.sortableAuthorName as String, options: .LiteralSearch)
        case .MostRecentFirst:
            return (b.dateAdded as NSString).compare(a.dateAdded, options: .LiteralSearch)
        case .ShortestFirst:
            return NSNumber(double: a.duration).compare(b.duration)
        case .LongestFirst:
            return NSNumber(double: b.duration).compare(a.duration)
        }
    }
}
