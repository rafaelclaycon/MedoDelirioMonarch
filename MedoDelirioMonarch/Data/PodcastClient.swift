//
//  PodcastClient.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import Foundation

/// Gets the list of episodes. Every completion runs on the main thread.
final class PodcastClient {

    static let sharedClient = PodcastClient()

    /// The same feed as the modern app's. iOS 9 trusts Spreaker's certificate, so this one is HTTPS.
    static let feedURL = NSURL(string: "https://www.spreaker.com/show/4711842/episodes/feed")!

    private static var savedFeedURL: NSURL {
        return APIClient.cacheURL("Podcast", fileName: "feed.xml")
    }

    /// Gives the list from the last download, or nil if there is none.
    func getSavedEpisodes(completion: [Episode]? -> Void) {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0)) {
            let episodes = NSData(contentsOfURL: PodcastClient.savedFeedURL).flatMap { FeedParser.episodes($0) }
            APIClient.onMainThread { completion(episodes) }
        }
    }

    func downloadEpisodes(completion: Result<[Episode]> -> Void) {
        APIClient.sharedClient.getData(PodcastClient.feedURL) { result in
            let episodesResult: Result<[Episode]>
            switch result {
            case .Failure(let error):
                episodesResult = .Failure(error)
            case .Success(let data):
                if let episodes = FeedParser.episodes(data) {
                    data.writeToURL(PodcastClient.savedFeedURL, atomically: true)
                    episodesResult = .Success(episodes)
                } else {
                    episodesResult = .Failure(NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotParseResponse, userInfo: nil))
                }
            }
            APIClient.onMainThread { completion(episodesResult) }
        }
    }
}
