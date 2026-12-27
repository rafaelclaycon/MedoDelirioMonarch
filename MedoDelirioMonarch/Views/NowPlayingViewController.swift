//
//  NowPlayingViewController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The full player.
final class NowPlayingViewController: UIViewController {

    private let coverView = UIImageView()
    private let titleLabel = UILabel()
    private let dateLabel = UILabel()
    private let slider = UISlider()
    private let elapsedLabel = UILabel()
    private let remainingLabel = UILabel()
    private let speedButton = UIButton(type: .System)
    private let descriptionButton = UIButton(type: .System)

    /// The cover and the controls. Side by side when the iPhone is lying down.
    private let mainStackView = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Reproduzindo"
        view.backgroundColor = .whiteColor()
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Fechar", style: .Plain, target: self, action: #selector(close))
        navigationItem.backBarButtonItem = UIBarButtonItem(title: "Voltar", style: .Plain, target: nil, action: nil)

        setUpViews()
        showEpisode()
        update()

        let center = NSNotificationCenter.defaultCenter()
        center.addObserver(self, selector: #selector(playerDidChange), name: EpisodePlayerDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(update), name: EpisodePlayerDidAdvanceNotification, object: nil)
    }

    // MARK: - Views

    private func setUpViews() {
        coverView.contentMode = .ScaleAspectFill
        coverView.clipsToBounds = true
        coverView.backgroundColor = UIColor(white: 0.9, alpha: 1)
        coverView.translatesAutoresizingMaskIntoConstraints = false
        // Otherwise, on a small screen, a large picture would leave no room for the texts.
        coverView.setContentCompressionResistancePriority(1, forAxis: .Horizontal)
        coverView.setContentCompressionResistancePriority(1, forAxis: .Vertical)

        titleLabel.font = .preferredFontForTextStyle(UIFontTextStyleHeadline)
        titleLabel.textAlignment = .Center
        titleLabel.numberOfLines = 3
        dateLabel.font = .preferredFontForTextStyle(UIFontTextStyleSubheadline)
        dateLabel.textColor = .grayColor()
        dateLabel.textAlignment = .Center

        slider.accessibilityLabel = "Posição"
        slider.addTarget(self, action: #selector(sliderDidMove), forControlEvents: .ValueChanged)
        slider.addTarget(self, action: #selector(sliderWasReleased), forControlEvents: [.TouchUpInside, .TouchUpOutside, .TouchCancel])

        for label in [elapsedLabel, remainingLabel] {
            label.font = .monospacedDigitSystemFontOfSize(13, weight: UIFontWeightRegular)
            label.textColor = .grayColor()
        }
        remainingLabel.textAlignment = .Right

        let backButton = skipButton("SkipBack15", label: "Voltar 15 segundos", action: #selector(skipBack))
        let forwardButton = skipButton("SkipForward30", label: "Avançar 30 segundos", action: #selector(skipForward))
        let playButton = PlayPauseButton(frame: .zero)
        playButton.widthAnchor.constraintEqualToConstant(64).active = true
        playButton.heightAnchor.constraintEqualToConstant(54).active = true

        speedButton.addTarget(self, action: #selector(showSpeeds), forControlEvents: .TouchUpInside)
        descriptionButton.setTitle("Descrição", forState: .Normal)
        descriptionButton.addTarget(self, action: #selector(showDescription), forControlEvents: .TouchUpInside)

        let timesStackView = UIStackView(arrangedSubviews: [elapsedLabel, remainingLabel])
        timesStackView.distribution = .FillEqually
        let buttonsStackView = UIStackView(arrangedSubviews: [backButton, playButton, forwardButton])
        buttonsStackView.distribution = .EqualCentering
        let optionsStackView = UIStackView(arrangedSubviews: [speedButton, descriptionButton])
        optionsStackView.distribution = .EqualSpacing

        let controlsStackView = UIStackView(arrangedSubviews: [titleLabel, dateLabel, slider, timesStackView, buttonsStackView, optionsStackView])
        controlsStackView.axis = .Vertical
        controlsStackView.spacing = 8

        // The cover is a square as large as it can be in the room that the controls leave.
        let coverSpace = UIView()
        coverSpace.addSubview(coverView)
        coverSpace.setContentHuggingPriority(1, forAxis: .Vertical)
        coverSpace.setContentCompressionResistancePriority(1, forAxis: .Vertical)
        let coverWidth = coverView.widthAnchor.constraintEqualToAnchor(coverSpace.widthAnchor)
        let coverHeight = coverView.heightAnchor.constraintEqualToAnchor(coverSpace.heightAnchor)
        coverWidth.priority = UILayoutPriorityDefaultLow
        coverHeight.priority = UILayoutPriorityDefaultLow

        mainStackView.addArrangedSubview(coverSpace)
        mainStackView.addArrangedSubview(controlsStackView)
        mainStackView.spacing = 20
        mainStackView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mainStackView)

        NSLayoutConstraint.activateConstraints([
            coverView.centerXAnchor.constraintEqualToAnchor(coverSpace.centerXAnchor),
            coverView.centerYAnchor.constraintEqualToAnchor(coverSpace.centerYAnchor),
            coverView.widthAnchor.constraintEqualToAnchor(coverView.heightAnchor),
            coverView.widthAnchor.constraintLessThanOrEqualToAnchor(coverSpace.widthAnchor),
            coverView.heightAnchor.constraintLessThanOrEqualToAnchor(coverSpace.heightAnchor),
            coverWidth,
            coverHeight,

            mainStackView.leadingAnchor.constraintEqualToAnchor(view.leadingAnchor, constant: 24),
            mainStackView.trailingAnchor.constraintEqualToAnchor(view.trailingAnchor, constant: -24),
            mainStackView.topAnchor.constraintEqualToAnchor(topLayoutGuide.bottomAnchor, constant: 20),
            mainStackView.bottomAnchor.constraintEqualToAnchor(bottomLayoutGuide.topAnchor, constant: -16)
        ])
        updateAxis()
    }

    private func skipButton(imageName: String, label: String, action: Selector) -> UIButton {
        let button = UIButton(type: .System)
        button.setImage(UIImage(named: imageName), forState: .Normal)
        button.accessibilityLabel = label
        button.addTarget(self, action: action, forControlEvents: .TouchUpInside)
        button.widthAnchor.constraintEqualToConstant(64).active = true
        return button
    }

    override func traitCollectionDidChange(previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateAxis()
    }

    private func updateAxis() {
        let isLyingDown = traitCollection.verticalSizeClass == .Compact
        mainStackView.axis = isLyingDown ? .Horizontal : .Vertical
        mainStackView.distribution = isLyingDown ? .FillEqually : .Fill
        mainStackView.alignment = isLyingDown ? .Center : .Fill
    }

    // MARK: - Player

    private func showEpisode() {
        guard let episode = EpisodePlayer.sharedPlayer.currentEpisode else { return }

        titleLabel.text = episode.title
        dateLabel.text = episode.longDateText
        descriptionButton.hidden = episode.descriptionHTML.isEmpty
        PhotoLoader.sharedLoader.getCover(episode) { [weak self] cover in
            self?.coverView.image = cover
        }
    }

    @objc private func playerDidChange() {
        // The episode ended.
        if EpisodePlayer.sharedPlayer.currentEpisode == nil {
            close()
            return
        }
        update()
    }

    @objc private func update() {
        let player = EpisodePlayer.sharedPlayer
        speedButton.setTitle("Velocidade: " + NowPlayingViewController.speedText(player.speed), forState: .Normal)

        // The finger is in charge.
        guard !slider.tracking else { return }

        slider.maximumValue = Float(max(1, player.duration))
        slider.value = Float(player.currentTime)
        showTimes(player.currentTime)
    }

    private func showTimes(time: Double) {
        elapsedLabel.text = Episode.clockText(time)
        remainingLabel.text = "-" + Episode.clockText(EpisodePlayer.sharedPlayer.duration - time)
        slider.accessibilityValue = Episode.clockText(time)
    }

    // MARK: - Actions

    @objc private func close() {
        presentingViewController?.dismissViewControllerAnimated(true, completion: nil)
    }

    @objc private func sliderDidMove() {
        showTimes(Double(slider.value))
        // VoiceOver moves it without a finger to be released.
        if !slider.tracking {
            sliderWasReleased()
        }
    }

    @objc private func sliderWasReleased() {
        EpisodePlayer.sharedPlayer.seek(Double(slider.value))
    }

    @objc private func skipBack() {
        EpisodePlayer.sharedPlayer.skip(-15)
    }

    @objc private func skipForward() {
        EpisodePlayer.sharedPlayer.skip(30)
    }

    @objc private func showSpeeds() {
        let sheet = UIAlertController(title: "Velocidade", message: nil, preferredStyle: .ActionSheet)
        let current = EpisodePlayer.sharedPlayer.speed
        for speed in EpisodePlayer.speeds {
            let text = NowPlayingViewController.speedText(speed)
            sheet.addAction(UIAlertAction(title: speed == current ? "✓ " + text : text, style: .Default) { _ in
                EpisodePlayer.sharedPlayer.speed = speed
            })
        }
        sheet.addAction(UIAlertAction(title: "Cancelar", style: .Cancel, handler: nil))

        // On the iPad, the sheet is a popover and needs to know where to point.
        sheet.popoverPresentationController?.sourceView = speedButton
        sheet.popoverPresentationController?.sourceRect = speedButton.bounds
        presentViewController(sheet, animated: true, completion: nil)
    }

    @objc private func showDescription() {
        guard let episode = EpisodePlayer.sharedPlayer.currentEpisode else { return }
        navigationController?.pushViewController(EpisodeDescriptionViewController(episode: episode), animated: true)
    }

    /// Like "1x" or "1.5x", as in the modern app.
    private static func speedText(speed: Float) -> String {
        return String(format: "%gx", speed)
    }
}
