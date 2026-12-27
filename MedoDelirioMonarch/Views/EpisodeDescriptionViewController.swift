//
//  EpisodeDescriptionViewController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The text that comes with an episode, with links that open.
final class EpisodeDescriptionViewController: UIViewController {

    private let episode: Episode

    init(episode: Episode) {
        self.episode = episode
        super.init(nibName: nil, bundle: nil)
        title = "Descrição"
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("EpisodeDescriptionViewController is only created in code")
    }

    override func loadView() {
        let textView = UITextView()
        textView.editable = false
        textView.alwaysBounceVertical = true
        textView.textContainerInset = UIEdgeInsets(top: 16, left: 12, bottom: 16, right: 12)
        textView.attributedText = text()
        view = textView
    }

    private func text() -> NSAttributedString {
        let fontSize = UIFont.preferredFontForTextStyle(UIFontTextStyleBody).pointSize
        let style = "<style>body { font-family: '-apple-system', 'Helvetica Neue'; font-size: \(fontSize)px }</style>"
        let options: [String: AnyObject] = [
            NSDocumentTypeDocumentAttribute: NSHTMLTextDocumentType,
            NSCharacterEncodingDocumentAttribute: NSUTF8StringEncoding
        ]
        guard let
            data = (style + episode.descriptionHTML).dataUsingEncoding(NSUTF8StringEncoding),
            text = try? NSAttributedString(data: data, options: options, documentAttributes: nil)
        else {
            return NSAttributedString(string: episode.descriptionHTML)
        }
        return text
    }
}
