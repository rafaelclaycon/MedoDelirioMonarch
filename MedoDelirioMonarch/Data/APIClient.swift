//
//  APIClient.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import Foundation

enum Result<Value> {
    case Success(Value)
    case Failure(NSError)
}

/// Every completion runs on the main thread.
final class APIClient {

    static let sharedClient = APIClient()

    /// Plain HTTP on purpose: iOS 9 doesn't trust the root of the server's certificate, which only arrived in iOS 10.
    /// Info.plist has an App Transport Security exception for this domain, and for no other.
    static let baseURL = NSURL(string: "http://medodelirioios.com:8080/")!

    private typealias JSONObject = [String: AnyObject]

    private let session = NSURLSession(configuration: .defaultSessionConfiguration())

    // Both are only used on the main thread.
    private var sounds: [Sound]?
    private var soundsCompletions: [Result<[Sound]> -> Void] = []

    // MARK: - Sounds

    /// Gives all the sounds, in no particular order. Only downloads them once.
    func getSounds(completion: Result<[Sound]> -> Void) {
        if let sounds = sounds {
            completion(.Success(sounds))
            return
        }

        // Whoever asks while they are downloading waits for the same answer.
        soundsCompletions.append(completion)
        guard soundsCompletions.count == 1 else { return }

        getArray("api/v3/all-authors") { authorsResult in
            switch authorsResult {
            case .Failure(let error):
                self.finishGettingSounds(.Failure(error))

            case .Success(let authors):
                self.getArray("api/v3/all-sounds") { soundsResult in
                    switch soundsResult {
                    case .Failure(let error):
                        self.finishGettingSounds(.Failure(error))
                    case .Success(let sounds):
                        self.finishGettingSounds(.Success(APIClient.sounds(sounds, authors: authors)))
                    }
                }
            }
        }
    }

    private func finishGettingSounds(result: Result<[Sound]>) {
        APIClient.onMainThread {
            if case .Success(let sounds) = result {
                self.sounds = sounds
            }
            let completions = self.soundsCompletions
            self.soundsCompletions = []
            completions.forEach { $0(result) }
        }
    }

    private static func sounds(sounds: [JSONObject], authors: [JSONObject]) -> [Sound] {
        var authorNames = [String: String]()
        for author in authors {
            if let id = author["id"] as? String, name = author["name"] as? String {
                authorNames[id] = name
            }
        }
        return sounds.flatMap { Sound(JSON: $0, authorNames: authorNames) }
    }

    /// Gives the MP3 of a sound, downloading it only the first time.
    /// The error code is `NSURLErrorFileDoesNotExist` when the server doesn't have it.
    func getAudio(sound: Sound, completion: Result<NSData> -> Void) {
        let cacheURL = APIClient.cacheURL("Sounds", fileName: sound.id + ".mp3")
        if let audio = NSData(contentsOfURL: cacheURL) {
            APIClient.onMainThread { completion(.Success(audio)) }
            return
        }

        getData(APIClient.URL("sounds/\(sound.id).mp3")) { result in
            if case .Success(let audio) = result {
                audio.writeToURL(cacheURL, atomically: true)
            }
            APIClient.onMainThread { completion(result) }
        }
    }

    // MARK: - Reactions

    /// Gives the reactions in the order chosen on the server.
    func getReactions(completion: Result<[Reaction]> -> Void) {
        getArray("api/v4/reactions") { result in
            APIClient.onMainThread {
                switch result {
                case .Failure(let error):
                    completion(.Failure(error))
                case .Success(let array):
                    completion(.Success(array.flatMap { Reaction(JSON: $0) }.sort { $0.position < $1.position }))
                }
            }
        }
    }

    /// Gives the sounds of a reaction in the order chosen on the server.
    func getSounds(reaction reaction: Reaction, completion: Result<[Sound]> -> Void) {
        // The server only tells which sounds they are. Their titles and authors come from the full list.
        getSounds { soundsResult in
            guard case .Success(let allSounds) = soundsResult else {
                completion(soundsResult)
                return
            }

            self.getArray("api/v4/reaction-sounds/\(reaction.id)") { itemsResult in
                let result: Result<[Sound]>
                switch itemsResult {
                case .Failure(let error):
                    result = .Failure(error)
                case .Success(let items):
                    var soundsById = [String: Sound]()
                    allSounds.forEach { soundsById[$0.id] = $0 }

                    // Reactions can also have songs, and this app doesn't know them.
                    result = .Success(items
                        .sort { ($0["position"] as? Int ?? 0) < ($1["position"] as? Int ?? 0) }
                        .flatMap { ($0["soundId"] as? String).flatMap { soundsById[$0] } })
                }
                APIClient.onMainThread { completion(result) }
            }
        }
    }

    // MARK: - Requests

    /// The completion runs in the background.
    func getData(url: NSURL, completion: Result<NSData> -> Void) {
        session.dataTaskWithURL(url) { data, response, error in
            if let error = error {
                completion(.Failure(error))
                return
            }

            let status = (response as? NSHTTPURLResponse)?.statusCode
            guard let data = data where status == 200 && data.length > 0 else {
                let code = status == 404 ? NSURLErrorFileDoesNotExist : NSURLErrorBadServerResponse
                completion(.Failure(NSError(domain: NSURLErrorDomain, code: code, userInfo: nil)))
                return
            }
            completion(.Success(data))
        }.resume()
    }

    /// The completion runs in the background.
    private func getArray(path: String, completion: Result<[JSONObject]> -> Void) {
        getData(APIClient.URL(path)) { result in
            switch result {
            case .Failure(let error):
                completion(.Failure(error))
            case .Success(let data):
                guard let array = (try? NSJSONSerialization.JSONObjectWithData(data, options: [])) as? [JSONObject] else {
                    completion(.Failure(NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotParseResponse, userInfo: nil)))
                    return
                }
                completion(.Success(array))
            }
        }
    }

    // MARK: - Helpers

    static func URL(path: String) -> NSURL {
        return NSURL(string: path, relativeToURL: baseURL)!.absoluteURL
    }

    /// In Caches, so iOS can clear the files when it needs the space.
    static func cacheURL(folder: String, fileName: String) -> NSURL {
        let caches = NSFileManager.defaultManager().URLsForDirectory(.CachesDirectory, inDomains: .UserDomainMask)[0]
        let folderURL = caches.URLByAppendingPathComponent(folder, isDirectory: true)
        _ = try? NSFileManager.defaultManager().createDirectoryAtURL(folderURL, withIntermediateDirectories: true, attributes: nil)
        return folderURL.URLByAppendingPathComponent(fileName)
    }

    static func onMainThread(block: () -> Void) {
        dispatch_async(dispatch_get_main_queue(), block)
    }
}
