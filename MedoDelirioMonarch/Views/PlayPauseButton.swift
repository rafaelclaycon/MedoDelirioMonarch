//
//  PlayPauseButton.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// Plays and pauses the current episode, and spins while the audio doesn't arrive.
final class PlayPauseButton: UIButton {

    private let spinner = UIActivityIndicatorView(activityIndicatorStyle: .Gray)

    override init(frame: CGRect) {
        super.init(frame: frame)
        imageView?.contentMode = .ScaleAspectFit
        spinner.translatesAutoresizingMaskIntoConstraints = false
        addSubview(spinner)
        NSLayoutConstraint.activateConstraints([
            spinner.centerXAnchor.constraintEqualToAnchor(centerXAnchor),
            spinner.centerYAnchor.constraintEqualToAnchor(centerYAnchor)
        ])
        addTarget(self, action: #selector(wasTapped), forControlEvents: .TouchUpInside)
        NSNotificationCenter.defaultCenter().addObserver(self, selector: #selector(updateState), name: EpisodePlayerDidChangeNotification, object: nil)
        updateState()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("PlayPauseButton is only created in code")
    }

    @objc private func wasTapped() {
        EpisodePlayer.sharedPlayer.togglePlayPause()
    }

    @objc private func updateState() {
        let state = EpisodePlayer.sharedPlayer.state
        let isPaused = state == .Paused || state == .Stopped
        accessibilityLabel = isPaused ? "Tocar" : "Pausar"

        if state == .Loading {
            setImage(nil, forState: .Normal)
            spinner.startAnimating()
        } else {
            setImage(UIImage(named: isPaused ? "Play" : "Pause"), forState: .Normal)
            spinner.stopAnimating()
        }
    }
}
