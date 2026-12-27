//
//  EpisodesViewController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The Episódios tab.
final class EpisodesViewController: UITableViewController, UISearchResultsUpdating {

    /// New episodes don't come out more often than that.
    private static let refreshInterval: NSTimeInterval = 60 * 60

    /// From the newest to the oldest. Nil until they arrive.
    private var episodes: [Episode]?

    /// The ones in the table.
    private var visibleYears = [EpisodeYear]()

    private var isLoading = false
    private var lastDownload: NSDate?

    private let searchController = UISearchController(searchResultsController: nil)

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.registerClass(EpisodeCell.self, forCellReuseIdentifier: EpisodeCell.identifier)
        tableView.estimatedRowHeight = 70
        tableView.rowHeight = UITableViewAutomaticDimension

        searchController.searchResultsUpdater = self
        searchController.dimsBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Buscar"
        searchController.searchBar.autocorrectionType = .No
        searchController.searchBar.sizeToFit()
        tableView.tableHeaderView = searchController.searchBar
        tableView.keyboardDismissMode = .OnDrag
        definesPresentationContext = true

        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(personPulledToRefresh), forControlEvents: .ValueChanged)

        let center = NSNotificationCenter.defaultCenter()
        center.addObserver(self, selector: #selector(playerDidChange), name: EpisodePlayerDidChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(playerDidAdvance), name: EpisodePlayerDidAdvanceNotification, object: nil)
        center.addObserver(self, selector: #selector(textSizeDidChange), name: UIContentSizeCategoryDidChangeNotification, object: nil)
    }

    // Coming back to this tab also tries again after an error.
    override func viewWillAppear(animated: Bool) {
        super.viewWillAppear(animated)
        let age = lastDownload.map { -$0.timeIntervalSinceNow } ?? Double.infinity
        if age > EpisodesViewController.refreshInterval {
            load()
        }
    }

    // MARK: - Loading

    /// Shows the list from the last time while the new one downloads.
    private func load() {
        guard !isLoading else { return }
        isLoading = true

        guard episodes == nil else {
            download()
            return
        }
        showSpinner()
        PodcastClient.sharedClient.getSavedEpisodes { episodes in
            if let episodes = episodes {
                self.show(episodes)
            }
            self.download()
        }
    }

    private func download() {
        PodcastClient.sharedClient.downloadEpisodes { result in
            self.isLoading = false
            let personIsWaiting = self.episodes == nil || self.refreshControl?.refreshing == true
            self.refreshControl?.endRefreshing()

            switch result {
            case .Success(let episodes):
                self.lastDownload = NSDate()
                self.show(episodes)

            case .Failure(let error):
                NSLog("Error fetching episodes: %@", error)
                if self.episodes == nil {
                    self.hideSpinner()
                }
                // Otherwise, the list from the last time is good enough.
                if personIsWaiting {
                    self.showLoadingError("Não Foi Possível Carregar os Episódios", tryAgain: { self.load() })
                }
            }
        }
    }

    private func show(episodes: [Episode]) {
        self.episodes = episodes
        updateVisibleYears()
    }

    @objc private func personPulledToRefresh() {
        // If it's already downloading, that one also ends the refreshing.
        load()
    }

    // MARK: - Search

    func updateSearchResultsForSearchController(searchController: UISearchController) {
        updateVisibleYears()
    }

    private func updateVisibleYears() {
        // Still downloading, and that isn't the same as finding nothing.
        guard let episodes = episodes else { return }

        let words = Search.words(searchController.searchBar.text ?? "")
        visibleYears = EpisodeYear.group(words.isEmpty ? episodes : episodes.filter { $0.matches(words) })
        tableView.reloadData()
        showNoResults(visibleYears.isEmpty)
    }

    // MARK: - Player

    @objc private func playerDidChange() {
        tableView.visibleCells.forEach { ($0 as? EpisodeCell)?.updateState() }
    }

    @objc private func playerDidAdvance() {
        tableView.visibleCells.forEach { ($0 as? EpisodeCell)?.updateProgress() }
    }

    @objc private func textSizeDidChange() {
        tableView.reloadData()
    }

    // MARK: - Table View

    override func numberOfSectionsInTableView(tableView: UITableView) -> Int {
        return visibleYears.count
    }

    override func tableView(tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return String(visibleYears[section].year)
    }

    override func tableView(tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return visibleYears[section].episodes.count
    }

    override func tableView(tableView: UITableView, cellForRowAtIndexPath indexPath: NSIndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCellWithIdentifier(EpisodeCell.identifier, forIndexPath: indexPath) as! EpisodeCell
        cell.show(visibleYears[indexPath.section].episodes[indexPath.row])
        return cell
    }

    override func tableView(tableView: UITableView, didSelectRowAtIndexPath indexPath: NSIndexPath) {
        tableView.deselectRowAtIndexPath(indexPath, animated: true)
        EpisodePlayer.sharedPlayer.toggle(visibleYears[indexPath.section].episodes[indexPath.row])
    }
}
