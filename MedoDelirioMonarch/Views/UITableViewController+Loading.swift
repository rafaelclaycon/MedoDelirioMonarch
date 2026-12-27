//
//  UITableViewController+Loading.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// What the lists show while there is nothing to list.
extension UITableViewController {

    func showSpinner() {
        let spinner = UIActivityIndicatorView(activityIndicatorStyle: .Gray)
        spinner.startAnimating()
        tableView.backgroundView = spinner
        tableView.separatorStyle = .None
    }

    func hideSpinner() {
        tableView.backgroundView = nil
        tableView.separatorStyle = .SingleLine
    }

    func showNoResults(foundNothing: Bool) {
        guard foundNothing else {
            hideSpinner()
            return
        }

        let label = UILabel()
        label.text = "Nenhum Resultado"
        label.textAlignment = .Center
        label.textColor = .grayColor()
        label.font = .preferredFontForTextStyle(UIFontTextStyleTitle2)
        tableView.backgroundView = label
        tableView.separatorStyle = .None
    }

    func showLoadingError(title: String, tryAgain: () -> Void, cancel: (() -> Void)? = nil) {
        let alert = UIAlertController(
            title: title,
            message: "Verifique a sua conexão com a internet e tente novamente.",
            preferredStyle: .Alert
        )
        alert.addAction(UIAlertAction(title: "Cancelar", style: .Cancel) { _ in cancel?() })
        alert.addAction(UIAlertAction(title: "Tentar Novamente", style: .Default) { _ in tryAgain() })
        presentAlert(alert)
    }

    /// An active search counts as a presented screen, so alerts have to go on top of it.
    func presentAlert(alert: UIAlertController) {
        // Nobody is looking at this list right now.
        guard view.window != nil else { return }

        let presenter = presentedViewController as? UISearchController ?? self
        if presenter.presentedViewController == nil {
            presenter.presentViewController(alert, animated: true, completion: nil)
        }
    }
}
