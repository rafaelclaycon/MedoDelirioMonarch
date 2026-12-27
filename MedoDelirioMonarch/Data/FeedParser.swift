//
//  FeedParser.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import Foundation

/// Reads the podcast's RSS feed.
final class FeedParser: NSObject, NSXMLParserDelegate {

    /// Gives the episodes from the newest to the oldest, or nil when the data isn't a whole feed.
    static func episodes(data: NSData) -> [Episode]? {
        let feedParser = FeedParser()
        let parser = NSXMLParser(data: data)
        parser.delegate = feedParser
        guard parser.parse() && !feedParser.episodes.isEmpty else { return nil }

        return feedParser.episodes.sort { $0.date.compare($1.date) == .OrderedDescending }
    }

    private static let textElements: Set<String> = ["title", "guid", "pubDate", "description", "itunes:duration"]

    private var episodes = [Episode]()

    // About the episode being read.
    private var isInsideItem = false
    private var values = [String: String]()
    private var text: String?

    private let dateFormatter: NSDateFormatter = {
        let formatter = NSDateFormatter()
        formatter.locale = NSLocale(localeIdentifier: "en_US_POSIX")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        return formatter
    }()

    private func episode() -> Episode? {
        guard let
            id = values["guid"].flatMap({ FeedParser.id($0) }),
            title = values["title"],
            date = values["pubDate"].flatMap({ dateFormatter.dateFromString($0) }),
            audioURL = values["enclosure"].flatMap({ NSURL(string: $0) })
        else {
            return nil
        }

        return Episode(
            id: id,
            title: title,
            date: date,
            duration: values["itunes:duration"].flatMap { Double($0) } ?? 0,
            audioURL: audioURL,
            imageURL: values["itunes:image"].flatMap { NSURL(string: $0) },
            descriptionHTML: values["description"] ?? ""
        )
    }

    /// The same ids as the modern app's. "https://api.spreaker.com/episode/69980761" gives "69980761",
    /// and the older "http://www.central3.com.br/?p=40097" gives "40097".
    private static func id(guid: String) -> String? {
        let id = guid.componentsSeparatedByCharactersInSet(NSCharacterSet(charactersInString: "/=")).last ?? ""
        return id.isEmpty ? nil : id
    }

    // MARK: - NSXMLParserDelegate

    func parser(parser: NSXMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        if elementName == "item" {
            isInsideItem = true
            values = [:]
        }
        guard isInsideItem else { return }

        switch elementName {
        case "enclosure":
            values[elementName] = attributeDict["url"]
        case "itunes:image":
            values[elementName] = attributeDict["href"]
        default:
            text = FeedParser.textElements.contains(elementName) ? "" : nil
        }
    }

    func parser(parser: NSXMLParser, foundCharacters string: String) {
        text?.appendContentsOf(string)
    }

    func parser(parser: NSXMLParser, foundCDATA CDATABlock: NSData) {
        text?.appendContentsOf(String(data: CDATABlock, encoding: NSUTF8StringEncoding) ?? "")
    }

    func parser(parser: NSXMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "item" {
            isInsideItem = false
            if let episode = episode() {
                episodes.append(episode)
            }
        } else if let text = text {
            values[elementName] = text.stringByTrimmingCharactersInSet(.whitespaceAndNewlineCharacterSet())
        }
        text = nil
    }
}
