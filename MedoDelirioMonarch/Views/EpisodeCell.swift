//
//  EpisodeCell.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The title of an episode, with the date and how much is left below.
final class EpisodeCell: UITableViewCell {

    static let identifier = "EpisodeCell"

    private let titleLabel = UILabel()
    private let detailLabel = UILabel()
    private let progressView = UIProgressView(progressViewStyle: .Default)

    private var episode: Episode?

    override init(style: UITableViewCellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        titleLabel.numberOfLines = 0
        detailLabel.numberOfLines = 0
        detailLabel.textColor = .grayColor()

        let stackView = UIStackView(arrangedSubviews: [titleLabel, detailLabel, progressView])
        stackView.axis = .Vertical
        stackView.spacing = 4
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
        fatalError("EpisodeCell is only created in code")
    }

    func show(episode: Episode) {
        self.episode = episode
        titleLabel.font = .preferredFontForTextStyle(UIFontTextStyleHeadline)
        titleLabel.text = episode.title
        detailLabel.font = .preferredFontForTextStyle(UIFontTextStyleSubheadline)
        updateState()
    }

    func updateState() {
        guard let episode = episode else { return }

        let state = EpisodePlayer.sharedPlayer.state(episode)
        titleLabel.textColor = state == .Stopped ? .blackColor() : tintColor
        showAccessory(state)
        updateProgress()
    }

    func updateProgress() {
        guard let episode = episode else { return }

        let player = EpisodePlayer.sharedPlayer
        let isCurrent = player.state(episode) != .Stopped
        let duration = isCurrent ? player.duration : episode.duration
        let progress = isCurrent ? player.currentTime : EpisodeStore.sharedStore.progress(episode) ?? 0

        // Only hidden from sight, so that every row keeps its height.
        progressView.alpha = progress > 0 && duration > 0 ? 1 : 0
        progressView.progress = duration > 0 ? Float(progress / duration) : 0

        if progress > 0 {
            let remaining = Episode.minutesText(duration - progress)
            detailLabel.text = "\(episode.shortDateText) · \(remaining == "1 min" ? "resta" : "restam") \(remaining)"
        } else {
            let text = "\(episode.shortDateText) · \(Episode.minutesText(duration))"
            detailLabel.text = EpisodeStore.sharedStore.isPlayed(episode) ? "✓ " + text : text
        }
    }

    private func showAccessory(state: EpisodePlayer.State) {
        accessibilityTraits = UIAccessibilityTraitButton
        switch state {
        case .Loading:
            let spinner = UIActivityIndicatorView(activityIndicatorStyle: .Gray)
            spinner.startAnimating()
            accessoryView = spinner
            accessibilityValue = "Carregando"

        case .Playing, .Paused, .Stopped:
            let imageView = UIImageView(image: UIImage(named: state == .Playing ? "Pause" : "Play"))
            imageView.frame = CGRect(x: 0, y: 0, width: 20, height: 20)
            imageView.contentMode = .ScaleAspectFit
            accessoryView = imageView
            accessibilityValue = state == .Playing ? "Tocando" : nil
        }
    }
}
