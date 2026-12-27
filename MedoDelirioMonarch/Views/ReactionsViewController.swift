//
//  ReactionsViewController.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The Reações tab.
final class ReactionsViewController: UICollectionViewController, UICollectionViewDelegateFlowLayout {

    static let spacing: CGFloat = 12

    private static let minimumCardWidth: CGFloat = 140
    private static let segueIdentifier = "showReaction"

    private var reactions = [Reaction]()
    private var isLoading = false

    override func viewDidLoad() {
        super.viewDidLoad()
        collectionView?.registerClass(ReactionCell.self, forCellWithReuseIdentifier: ReactionCell.identifier)
        collectionView?.registerClass(
            ReactionsFooterView.self,
            forSupplementaryViewOfKind: UICollectionElementKindSectionFooter,
            withReuseIdentifier: ReactionsFooterView.identifier
        )
    }

    // Coming back to this tab also tries again after an error.
    override func viewWillAppear(animated: Bool) {
        super.viewWillAppear(animated)
        if reactions.isEmpty && !isLoading {
            loadReactions()
        }
    }

    // The iPhone turned, or the iPad shares its screen with another app.
    override func viewWillTransitionToSize(size: CGSize, withTransitionCoordinator coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransitionToSize(size, withTransitionCoordinator: coordinator)
        collectionView?.collectionViewLayout.invalidateLayout()
    }

    override func prepareForSegue(segue: UIStoryboardSegue, sender: AnyObject?) {
        guard segue.identifier == ReactionsViewController.segueIdentifier else { return }
        if let screen = segue.destinationViewController as? ReactionViewController, indexPath = sender as? NSIndexPath {
            screen.reaction = reactions[indexPath.item]
        }
    }

    // MARK: - Loading

    private func loadReactions() {
        isLoading = true
        let spinner = UIActivityIndicatorView(activityIndicatorStyle: .Gray)
        spinner.startAnimating()
        collectionView?.backgroundView = spinner

        APIClient.sharedClient.getReactions { result in
            self.isLoading = false
            self.collectionView?.backgroundView = nil

            switch result {
            case .Success(let reactions):
                self.reactions = reactions
                self.collectionView?.reloadData()
            case .Failure(let error):
                NSLog("Error fetching reactions: %@", error)
                self.showError()
            }
        }
    }

    private func showError() {
        // On another tab. Coming back to this one tries again.
        guard view.window != nil else { return }

        let alert = UIAlertController(
            title: "Não Foi Possível Carregar as Reações",
            message: "Verifique a sua conexão com a internet e tente novamente.",
            preferredStyle: .Alert
        )
        alert.addAction(UIAlertAction(title: "Cancelar", style: .Cancel, handler: nil))
        alert.addAction(UIAlertAction(title: "Tentar Novamente", style: .Default) { _ in
            if !self.isLoading {
                self.loadReactions()
            }
        })
        presentViewController(alert, animated: true, completion: nil)
    }

    // MARK: - Collection View

    override func collectionView(collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return reactions.count
    }

    override func collectionView(collectionView: UICollectionView, cellForItemAtIndexPath indexPath: NSIndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCellWithReuseIdentifier(ReactionCell.identifier, forIndexPath: indexPath) as! ReactionCell
        cell.show(reactions[indexPath.item])
        return cell
    }

    override func collectionView(collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, atIndexPath indexPath: NSIndexPath) -> UICollectionReusableView {
        return collectionView.dequeueReusableSupplementaryViewOfKind(kind, withReuseIdentifier: ReactionsFooterView.identifier, forIndexPath: indexPath)
    }

    override func collectionView(collectionView: UICollectionView, didSelectItemAtIndexPath indexPath: NSIndexPath) {
        performSegueWithIdentifier(ReactionsViewController.segueIdentifier, sender: indexPath)
    }

    // MARK: - Layout

    // As many columns as fit: two on an iPhone, and more when there's room.
    func collectionView(collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAtIndexPath indexPath: NSIndexPath) -> CGSize {
        let spacing = ReactionsViewController.spacing
        let available = collectionView.bounds.width - spacing
        let columns = max(1, floor(available / (ReactionsViewController.minimumCardWidth + spacing)))
        let width = floor(available / columns - spacing)
        return CGSize(width: width, height: max(100, floor(width * 0.62)))
    }

    func collectionView(collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, insetForSectionAtIndex section: Int) -> UIEdgeInsets {
        let spacing = ReactionsViewController.spacing
        return UIEdgeInsets(top: spacing, left: spacing, bottom: spacing, right: spacing)
    }

    func collectionView(collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumLineSpacingForSectionAtIndex section: Int) -> CGFloat {
        return ReactionsViewController.spacing
    }

    func collectionView(collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumInteritemSpacingForSectionAtIndex section: Int) -> CGFloat {
        return ReactionsViewController.spacing
    }

    func collectionView(collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForFooterInSection section: Int) -> CGSize {
        guard !reactions.isEmpty else { return .zero }
        let width = collectionView.bounds.width
        return CGSize(width: width, height: ReactionsFooterView.height(width))
    }
}
