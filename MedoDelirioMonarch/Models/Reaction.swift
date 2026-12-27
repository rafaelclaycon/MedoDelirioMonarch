//
//  Reaction.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import Foundation

struct Reaction {

    let id: String
    let title: String
    let position: Int
    let imageURL: NSURL?

    /// Who took the photo. Nil when there's nobody to credit.
    let photoCredit: String?

    /// Gives nil when the server's answer is missing something.
    init?(JSON: [String: AnyObject]) {
        guard let
            id = JSON["id"] as? String,
            title = JSON["title"] as? String,
            position = JSON["position"] as? Int
        else {
            return nil
        }

        self.id = id
        self.title = title
        self.position = position
        self.imageURL = (JSON["image"] as? String).flatMap { NSURL(string: $0) }

        let credit = JSON["attributionText"] as? String ?? ""
        self.photoCredit = credit.isEmpty ? nil : credit
    }
}
