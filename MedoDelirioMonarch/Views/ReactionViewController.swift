//
//  ReactionViewController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The sounds of one reaction, with its photo on top.
final class ReactionViewController: SoundListViewController {

    private static let headerHeight: CGFloat = 180

    /// Set before the screen shows up.
    var reaction: Reaction! {
        didSet { title = reaction.title }
    }

    private var isLoading = false

    // Coming back to this tab also tries again after an error.
    override func viewWillAppear(animated: Bool) {
        super.viewWillAppear(animated)
        if visibleSounds.isEmpty && !isLoading {
            loadSounds()
        }
    }

    override func viewWillDisappear(animated: Bool) {
        super.viewWillDisappear(animated)

        // Going back to the grid, where there would be no way to stop the sound.
        if isMovingFromParentViewController(), let current = SoundPlayer.sharedPlayer.currentSound
            where visibleSounds.contains({ $0.id == current.id }) {
            SoundPlayer.sharedPlayer.stop()
        }
    }

    // MARK: - Loading

    private func loadSounds() {
        isLoading = true
        let spinner = UIActivityIndicatorView(activityIndicatorStyle: .Gray)
        spinner.startAnimating()
        tableView.backgroundView = spinner
        tableView.separatorStyle = .None

        APIClient.sharedClient.getSounds(reaction: reaction) { [weak self] result in
            // Already went back to the grid.
            guard let screen = self where screen.navigationController != nil else { return }

            screen.isLoading = false
            screen.tableView.backgroundView = nil
            screen.tableView.separatorStyle = .SingleLine

            switch result {
            case .Success(let sounds):
                screen.visibleSounds = sounds
                screen.tableView.tableHeaderView = screen.headerView()
                screen.tableView.tableFooterView = screen.footerView()
                screen.tableView.reloadData()
            case .Failure(let error):
                NSLog("Error fetching the sounds of a reaction: %@", error)
                screen.showLoadingError(
                    "Não Foi Possível Carregar a Reação",
                    tryAgain: { screen.loadSounds() },
                    cancel: { screen.navigationController?.popViewControllerAnimated(true) }
                )
            }
        }
    }

    // MARK: - Header and Footer

    private func headerView() -> UIView {
        let photoView = UIImageView(frame: CGRect(x: 0, y: 0, width: tableView.bounds.width, height: ReactionViewController.headerHeight))
        photoView.contentMode = .ScaleAspectFill
        photoView.clipsToBounds = true
        photoView.backgroundColor = .placeholderColor(reaction)
        PhotoLoader.sharedLoader.getPhoto(reaction) { photo in
            photoView.image = photo
        }

        let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .Dark))
        blurView.translatesAutoresizingMaskIntoConstraints = false
        photoView.addSubview(blurView)

        let countLabel = UILabel()
        countLabel.text = visibleSounds.count == 1 ? "1 item" : "\(visibleSounds.count) itens"
        countLabel.textColor = .whiteColor()
        countLabel.textAlignment = .Center
        countLabel.font = .preferredFontForTextStyle(UIFontTextStyleFootnote)
        countLabel.translatesAutoresizingMaskIntoConstraints = false
        blurView.contentView.addSubview(countLabel)

        NSLayoutConstraint.activateConstraints([
            blurView.leadingAnchor.constraintEqualToAnchor(photoView.leadingAnchor),
            blurView.trailingAnchor.constraintEqualToAnchor(photoView.trailingAnchor),
            blurView.bottomAnchor.constraintEqualToAnchor(photoView.bottomAnchor),
            countLabel.leadingAnchor.constraintEqualToAnchor(blurView.leadingAnchor),
            countLabel.trailingAnchor.constraintEqualToAnchor(blurView.trailingAnchor),
            countLabel.topAnchor.constraintEqualToAnchor(blurView.topAnchor, constant: 6),
            countLabel.bottomAnchor.constraintEqualToAnchor(blurView.bottomAnchor, constant: -6)
        ])
        return photoView
    }

    private func footerView() -> UIView {
        // An empty footer also hides the lines below the last sound.
        guard let credit = reaction.photoCredit else { return UIView() }

        let label = UILabel(frame: CGRect(x: 0, y: 0, width: tableView.bounds.width, height: 60))
        label.text = "Foto: \(credit)"
        label.textColor = .grayColor()
        label.textAlignment = .Center
        label.numberOfLines = 2
        label.font = .preferredFontForTextStyle(UIFontTextStyleFootnote)
        return label
    }
}
