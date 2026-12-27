//
//  SoundListViewController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// A list of sounds that play when tapped. The Vírgulas tab and each reaction are built on it.
class SoundListViewController: UITableViewController {

    /// The ones in the table. Setting it doesn't reload the table.
    var visibleSounds = [Sound]()

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.registerClass(SoundCell.self, forCellReuseIdentifier: SoundCell.identifier)
        tableView.estimatedRowHeight = 60
        tableView.rowHeight = UITableViewAutomaticDimension

        let center = NSNotificationCenter.defaultCenter()
        center.addObserver(self, selector: #selector(playerDidChange), name: SoundPlayerDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(textSizeDidChange), name: UIContentSizeCategoryDidChangeNotification, object: nil)
    }

    @objc private func playerDidChange() {
        for case let cell as SoundCell in tableView.visibleCells {
            guard let row = tableView.indexPathForCell(cell)?.row where row < visibleSounds.count else { continue }
            cell.show(SoundPlayer.sharedPlayer.state(visibleSounds[row]))
        }
    }

    @objc private func textSizeDidChange() {
        tableView.reloadData()
    }

    // MARK: - Errors

    /// An active search counts as a presented screen, so alerts have to go on top of it.
    private func presentAlert(alert: UIAlertController) {
        // Nobody is looking at this list right now.
        guard view.window != nil else { return }

        let presenter = presentedViewController as? UISearchController ?? self
        if presenter.presentedViewController == nil {
            presenter.presentViewController(alert, animated: true, completion: nil)
        }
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

    private func showPlaybackError(error: NSError) {
        var title = "Não Foi Possível Tocar a Vírgula"
        var message = "Verifique a sua conexão com a internet e tente novamente."
        if error.domain == NSURLErrorDomain && error.code == NSURLErrorFileDoesNotExist {
            title = "Vírgula Indisponível"
            message = "Esta vírgula ainda não está no servidor."
        }

        let alert = UIAlertController(title: title, message: message, preferredStyle: .Alert)
        alert.addAction(UIAlertAction(title: "OK", style: .Default, handler: nil))
        presentAlert(alert)
    }

    // MARK: - Table View

    override func tableView(tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return visibleSounds.count
    }

    override func tableView(tableView: UITableView, cellForRowAtIndexPath indexPath: NSIndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCellWithIdentifier(SoundCell.identifier, forIndexPath: indexPath) as! SoundCell
        cell.show(visibleSounds[indexPath.row])
        return cell
    }

    override func tableView(tableView: UITableView, didSelectRowAtIndexPath indexPath: NSIndexPath) {
        tableView.deselectRowAtIndexPath(indexPath, animated: true)
        SoundPlayer.sharedPlayer.toggle(visibleSounds[indexPath.row]) { [weak self] error in
            self?.showPlaybackError(error)
        }
    }
}
