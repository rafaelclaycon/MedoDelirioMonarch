//
//  MiniPlayerView.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The bar above the tabs with the current episode. Tapping it opens the full player.
final class MiniPlayerView: UIControl {

    static let height: CGFloat = 50

    private let titleLabel = UILabel()
    private let progressView = UIProgressView(progressViewStyle: .Bar)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 0.97, alpha: 1)

        let chevronView = UIImageView(image: UIImage(named: "ChevronUp"))
        chevronView.tintColor = .grayColor()
        titleLabel.font = .systemFontOfSize(15)
        titleLabel.isAccessibilityElement = true
        titleLabel.accessibilityTraits = UIAccessibilityTraitButton
        titleLabel.accessibilityHint = "Abre o player"

        // Their taps are the bar's.
        chevronView.userInteractionEnabled = false
        titleLabel.userInteractionEnabled = false

        let playButton = PlayPauseButton(frame: .zero)
        playButton.contentEdgeInsets = UIEdgeInsets(top: 15, left: 18, bottom: 15, right: 18)
        for view in [chevronView, titleLabel, progressView, playButton] as [UIView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        NSLayoutConstraint.activateConstraints([
            progressView.topAnchor.constraintEqualToAnchor(topAnchor),
            progressView.leadingAnchor.constraintEqualToAnchor(leadingAnchor),
            progressView.trailingAnchor.constraintEqualToAnchor(trailingAnchor),

            chevronView.leadingAnchor.constraintEqualToAnchor(leadingAnchor, constant: 16),
            chevronView.centerYAnchor.constraintEqualToAnchor(centerYAnchor),
            chevronView.widthAnchor.constraintEqualToConstant(16),
            chevronView.heightAnchor.constraintEqualToConstant(16),

            titleLabel.leadingAnchor.constraintEqualToAnchor(chevronView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraintEqualToAnchor(playButton.leadingAnchor),
            titleLabel.topAnchor.constraintEqualToAnchor(topAnchor),
            titleLabel.bottomAnchor.constraintEqualToAnchor(bottomAnchor),

            playButton.trailingAnchor.constraintEqualToAnchor(trailingAnchor, constant: -4),
            playButton.topAnchor.constraintEqualToAnchor(topAnchor),
            playButton.bottomAnchor.constraintEqualToAnchor(bottomAnchor),
            playButton.widthAnchor.constraintEqualToConstant(56),
            heightAnchor.constraintEqualToConstant(MiniPlayerView.height)
        ])

        let center = NSNotificationCenter.defaultCenter()
        center.addObserver(self, selector: #selector(update), name: EpisodePlayerDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(update), name: EpisodePlayerDidAdvanceNotification, object: nil)
        update()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("MiniPlayerView is only created in code")
    }

    @objc private func update() {
        let player = EpisodePlayer.sharedPlayer
        // Keeps the last title while the bar goes away.
        guard let episode = player.currentEpisode else { return }

        titleLabel.text = episode.title
        progressView.progress = player.duration > 0 ? Float(player.currentTime / player.duration) : 0
    }
}
