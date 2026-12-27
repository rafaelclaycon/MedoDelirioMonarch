//
//  SoundsViewController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The Vírgulas tab.
final class SoundsViewController: SoundListViewController, UISearchResultsUpdating {

    @IBOutlet private weak var sortButton: UIBarButtonItem!

    /// All of them, already sorted. Nil until they arrive.
    private var sounds: [Sound]?

    private var isLoading = false

    private let searchController = UISearchController(searchResultsController: nil)

    override func viewDidLoad() {
        super.viewDidLoad()

        searchController.searchResultsUpdater = self
        searchController.dimsBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Buscar"
        searchController.searchBar.autocorrectionType = .No
        searchController.searchBar.sizeToFit()
        tableView.tableHeaderView = searchController.searchBar
        tableView.keyboardDismissMode = .OnDrag
        definesPresentationContext = true
    }

    // Coming back to this tab also tries again after an error.
    override func viewWillAppear(animated: Bool) {
        super.viewWillAppear(animated)
        if sounds == nil && !isLoading {
            loadSounds()
        }
    }

    // MARK: - Loading

    private func loadSounds() {
        isLoading = true
        showSpinner()

        APIClient.sharedClient.getSounds { result in
            self.isLoading = false
            self.hideSpinner()

            switch result {
            case .Success(let sounds):
                self.sounds = Sound.sort(sounds, by: .saved)
                self.updateVisibleSounds()
            case .Failure(let error):
                NSLog("Error fetching sounds: %@", error)
                self.showLoadingError("Não Foi Possível Carregar as Vírgulas", tryAgain: { self.loadSounds() })
            }
        }
    }

    // MARK: - Search

    func updateSearchResultsForSearchController(searchController: UISearchController) {
        updateVisibleSounds()
    }

    private func updateVisibleSounds() {
        // Still downloading, and that isn't the same as finding nothing.
        guard let sounds = sounds else { return }

        let words = Search.words(searchController.searchBar.text ?? "")
        visibleSounds = words.isEmpty ? sounds : sounds.filter { $0.matches(words) }
        tableView.reloadData()
        showNoResults(visibleSounds.isEmpty)
    }

    // MARK: - Sorting

    @IBAction private func showSortOptions(sender: AnyObject) {
        let sheet = UIAlertController(title: "Ordenação", message: nil, preferredStyle: .ActionSheet)
        let current = SoundSortOption.saved
        for option in SoundSortOption.menuOptions {
            let title = option == current ? "✓ " + option.name : option.name
            sheet.addAction(UIAlertAction(title: title, style: .Default) { _ in self.sort(option) })
        }
        sheet.addAction(UIAlertAction(title: "Cancelar", style: .Cancel, handler: nil))

        // On the iPad, the sheet is a popover and needs to know where to point.
        sheet.popoverPresentationController?.barButtonItem = sortButton
        presentViewController(sheet, animated: true, completion: nil)
    }

    private func sort(option: SoundSortOption) {
        SoundSortOption.saved = option
        guard let sounds = sounds else { return }

        self.sounds = Sound.sort(sounds, by: option)
        updateVisibleSounds()
        tableView.setContentOffset(CGPoint(x: 0, y: -tableView.contentInset.top), animated: false)
    }
}
