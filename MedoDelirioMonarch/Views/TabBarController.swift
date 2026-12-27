//
//  TabBarController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The app's tabs, with the mini player above them.
final class TabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()

        // They need to leave the tabs before they can enter the containers.
        let contents = viewControllers ?? []
        viewControllers = []
        viewControllers = contents.map { MiniPlayerContainerController(content: $0) }

        NSNotificationCenter.defaultCenter().addObserver(self, selector: #selector(playerDidFail), name: EpisodePlayerDidFailNotification, object: nil)
    }

    /// It can happen on any screen, long after the tap.
    @objc private func playerDidFail() {
        var screen: UIViewController = self
        while let presented = screen.presentedViewController where !presented.isBeingDismissed() {
            screen = presented
        }
        guard view.window != nil && !(screen is UIAlertController) else { return }

        let alert = UIAlertController(
            title: "Não Foi Possível Tocar o Episódio",
            message: "Verifique a sua conexão com a internet e tente novamente.",
            preferredStyle: .Alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .Default, handler: nil))
        screen.presentViewController(alert, animated: true, completion: nil)
    }
}
