//
//  MiniPlayerContainerController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// Holds the screens of one tab, and makes room for the mini player below them when there is an episode.
///
/// In the storyboard, those screens are set to go under opaque bars. Their navigation controller doesn't know that
/// it already ends above the tabs, and would leave an empty space of the same height for them.
final class MiniPlayerContainerController: UIViewController {

    private let content: UIViewController
    private let miniPlayer = MiniPlayerView(frame: .zero)
    private var miniPlayerBottom: NSLayoutConstraint!

    init(content: UIViewController) {
        self.content = content
        super.init(nibName: nil, bundle: nil)
        tabBarItem = content.tabBarItem
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("MiniPlayerContainerController is only created in code")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .whiteColor()

        addChildViewController(content)
        content.view.translatesAutoresizingMaskIntoConstraints = false
        miniPlayer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(miniPlayer)
        view.addSubview(content.view)

        miniPlayerBottom = miniPlayer.bottomAnchor.constraintEqualToAnchor(bottomLayoutGuide.topAnchor)
        NSLayoutConstraint.activateConstraints([
            content.view.topAnchor.constraintEqualToAnchor(view.topAnchor),
            content.view.leadingAnchor.constraintEqualToAnchor(view.leadingAnchor),
            content.view.trailingAnchor.constraintEqualToAnchor(view.trailingAnchor),
            content.view.bottomAnchor.constraintEqualToAnchor(miniPlayer.topAnchor),
            miniPlayer.leadingAnchor.constraintEqualToAnchor(view.leadingAnchor),
            miniPlayer.trailingAnchor.constraintEqualToAnchor(view.trailingAnchor),
            miniPlayerBottom
        ])
        content.didMoveToParentViewController(self)

        miniPlayer.addTarget(self, action: #selector(showNowPlaying), forControlEvents: .TouchUpInside)
        NSNotificationCenter.defaultCenter().addObserver(self, selector: #selector(playerDidChange), name: EpisodePlayerDidChangeNotification, object: nil)
        showMiniPlayer(EpisodePlayer.sharedPlayer.currentEpisode != nil)
    }

    @objc private func playerDidChange() {
        let hasEpisode = EpisodePlayer.sharedPlayer.currentEpisode != nil
        guard hasEpisode == miniPlayer.hidden else { return }

        // Only the tab on screen needs the animation.
        guard view.window != nil else {
            showMiniPlayer(hasEpisode)
            return
        }

        miniPlayer.hidden = false
        UIView.animateWithDuration(0.25, animations: {
            self.miniPlayerBottom.constant = hasEpisode ? 0 : MiniPlayerView.height
            self.view.layoutIfNeeded()
        }, completion: { _ in
            // Things may have changed again in the meantime.
            self.showMiniPlayer(EpisodePlayer.sharedPlayer.currentEpisode != nil)
        })
    }

    /// When hidden, it stays below the edge, behind the tabs.
    private func showMiniPlayer(isVisible: Bool) {
        miniPlayer.hidden = !isVisible
        miniPlayerBottom.constant = isVisible ? 0 : MiniPlayerView.height
    }

    @objc private func showNowPlaying() {
        let navigationController = UINavigationController(rootViewController: NowPlayingViewController())
        navigationController.modalPresentationStyle = .FormSheet
        (tabBarController ?? self).presentViewController(navigationController, animated: true, completion: nil)
    }
}
