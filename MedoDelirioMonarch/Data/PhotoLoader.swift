//
//  PhotoLoader.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import ImageIO
import UIKit

/// Gets the reactions' photos and the episodes' covers, made no larger than they need to be.
final class PhotoLoader {

    static let sharedLoader = PhotoLoader()

    private let memoryCache = NSCache()

    func getPhoto(reaction: Reaction, completion: UIImage? -> Void) {
        // Has the name of the original file, so that a reaction with a new photo downloads it.
        let imageName = reaction.imageURL?.lastPathComponent ?? ""
        getPhoto(reaction.imageURL, folder: "Reactions", cacheName: "\(reaction.id)-\(imageName).jpg", completion: completion)
    }

    /// Many episodes share the same cover, and it's only downloaded once.
    func getCover(episode: Episode, completion: UIImage? -> Void) {
        getPhoto(episode.imageURL, folder: "Podcast", cacheName: episode.imageURL?.lastPathComponent ?? "", completion: completion)
    }

    /// Gives nil when the photo can't be downloaded or iOS can't read it. iOS 9 doesn't know WebP, for example.
    /// When the photo is already in memory, the completion runs right away. Otherwise, it runs on the main thread later.
    private func getPhoto(imageURL: NSURL?, folder: String, cacheName: String, completion: UIImage? -> Void) {
        guard let imageURL = imageURL else {
            completion(nil)
            return
        }

        if let photo = memoryCache.objectForKey(cacheName) as? UIImage {
            completion(photo)
            return
        }

        // Wide enough for the photo on top of a reaction on an iPhone 6s Plus.
        let pixelWidth = Int(414 * UIScreen.mainScreen().scale)

        let finish = { (photo: UIImage?) in
            APIClient.onMainThread {
                if let photo = photo {
                    self.memoryCache.setObject(photo, forKey: cacheName)
                }
                completion(photo)
            }
        }

        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0)) {
            let cacheURL = APIClient.cacheURL(folder, fileName: cacheName)
            if let data = NSData(contentsOfURL: cacheURL), photo = PhotoLoader.photo(data, pixelWidth: pixelWidth) {
                finish(photo)
                return
            }

            APIClient.sharedClient.getData(PhotoLoader.downloadURL(imageURL, pixelWidth: pixelWidth)) { result in
                guard case .Success(let data) = result, let photo = PhotoLoader.photo(data, pixelWidth: pixelWidth) else {
                    finish(nil)
                    return
                }
                UIImageJPEGRepresentation(photo, 0.8)?.writeToURL(cacheURL, atomically: true)
                finish(photo)
            }
        }
    }

    // MARK: - Helpers

    private static func downloadURL(imageURL: NSURL, pixelWidth: Int) -> NSURL {
        let path = imageURL.path ?? ""
        switch imageURL.host ?? "" {
        case "api.medodelirioios.com":
            // Our own server, which iOS 9 only reaches by HTTP.
            return NSURL(string: path, relativeToURL: APIClient.baseURL)?.absoluteURL ?? imageURL
        case "images.unsplash.com":
            // Unsplash makes smaller versions, and the originals can have 3 MB.
            return NSURL(string: "https://images.unsplash.com\(path)?w=\(pixelWidth)&q=70&fm=jpg") ?? imageURL
        default:
            return imageURL
        }
    }

    /// Reads a picture no wider than the given number of pixels, without opening the full one.
    private static func photo(data: NSData, pixelWidth: Int) -> UIImage? {
        guard let
            source = CGImageSourceCreateWithData(data, nil),
            properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: AnyObject],
            width = properties[kCGImagePropertyPixelWidth as String] as? CGFloat,
            height = properties[kCGImagePropertyPixelHeight as String] as? CGFloat
            where width > 0 && height > 0
        else {
            return nil
        }

        // The limit is for the longest side, and in a tall photo that isn't the width.
        let longestSide = ceil(max(width, height) * min(1, CGFloat(pixelWidth) / width))
        let options: [String: AnyObject] = [
            kCGImageSourceCreateThumbnailFromImageAlways as String: true,
            kCGImageSourceCreateThumbnailWithTransform as String: true,
            kCGImageSourceShouldCacheImmediately as String: true,
            kCGImageSourceThumbnailMaxPixelSize as String: longestSide
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options).map { UIImage(CGImage: $0) }
    }
}
