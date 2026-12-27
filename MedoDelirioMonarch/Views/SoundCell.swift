//
//  SoundCell.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// A title with the author below. Grows with the text and with the size chosen in Settings.
final class SoundCell: UITableViewCell {

    static let identifier = "SoundCell"

    private let titleLabel = UILabel()
    private let authorLabel = UILabel()

    override init(style: UITableViewCellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        titleLabel.numberOfLines = 0
        authorLabel.numberOfLines = 0
        authorLabel.textColor = .grayColor()

        let stackView = UIStackView(arrangedSubviews: [titleLabel, authorLabel])
        stackView.axis = .Vertical
        stackView.spacing = 2
        stackView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stackView)

        let margins = contentView.layoutMarginsGuide
        NSLayoutConstraint.activateConstraints([
            stackView.leadingAnchor.constraintEqualToAnchor(margins.leadingAnchor),
            stackView.trailingAnchor.constraintEqualToAnchor(margins.trailingAnchor),
            stackView.topAnchor.constraintEqualToAnchor(margins.topAnchor),
            stackView.bottomAnchor.constraintEqualToAnchor(margins.bottomAnchor)
        ])
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("SoundCell is only created in code")
    }

    func show(sound: Sound) {
        titleLabel.font = .preferredFontForTextStyle(UIFontTextStyleHeadline)
        titleLabel.text = sound.title
        authorLabel.font = .preferredFontForTextStyle(UIFontTextStyleSubheadline)
        authorLabel.text = sound.authorName
        show(SoundPlayer.sharedPlayer.state(sound))
    }

    func show(state: SoundPlayer.State) {
        switch state {
        case .Stopped:
            accessoryView = nil
        case .Downloading:
            let spinner = UIActivityIndicatorView(activityIndicatorStyle: .Gray)
            spinner.startAnimating()
            accessoryView = spinner
        case .Playing:
            accessoryView = UIImageView(image: UIImage(named: "Speaker"))
        }
    }
}
