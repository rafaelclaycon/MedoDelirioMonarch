//
//  Search.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import Foundation

/// How both searches compare texts: by words, in any order, ignoring accents and capital letters.
enum Search {

    static func fold(text: String) -> String {
        return text.stringByFoldingWithOptions([.CaseInsensitiveSearch, .DiacriticInsensitiveSearch], locale: nil)
    }

    static func words(text: String) -> [String] {
        return fold(text)
            .componentsSeparatedByCharactersInSet(.whitespaceAndNewlineCharacterSet())
            .filter { !$0.isEmpty }
    }

    /// True when the text has every word. The text comes from `fold(_:)` and the words, from `words(_:)`.
    static func text(foldedText: String, matches words: [String]) -> Bool {
        return !words.contains { (foldedText as NSString).rangeOfString($0, options: .LiteralSearch).location == NSNotFound }
    }
}
