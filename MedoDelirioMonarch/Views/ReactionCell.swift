//
//  ReactionCell.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// A photo with the reaction's title on top.
final class ReactionCell: UICollectionViewCell {

    static let identifier = "ReactionCell"

    private let photoView = UIImageView()
    private let shadeView = UIView()
    private let titleLabel = UILabel()

    /// The one on screen, because the cell may already show another when a photo arrives.
    private var reactionId: String?

    override init(frame: CGRect) {
        super.init(frame: frame)

        layer.cornerRadius = 10
        clipsToBounds = true
        isAccessibilityElement = true
        accessibilityTraits = UIAccessibilityTraitButton

        photoView.contentMode = .ScaleAspectFill
        shadeView.backgroundColor = .blackColor()
        titleLabel.textColor = .whiteColor()
        titleLabel.textAlignment = .Center
        titleLabel.numberOfLines = 3
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.5
        titleLabel.font = .systemFontOfSize(24, weight: UIFontWeightBold)

        for (view, margin) in [(photoView, 0), (shadeView, 0), (titleLabel, 8)] as [(UIView, CGFloat)] {
            view.translatesAutoresizingMaskIntoConstraints = false
            contentView.addSubview(view)
            NSLayoutConstraint.activateConstraints([
                view.leadingAnchor.constraintEqualToAnchor(contentView.leadingAnchor, constant: margin),
                view.trailingAnchor.constraintEqualToAnchor(contentView.trailingAnchor, constant: -margin),
                view.topAnchor.constraintEqualToAnchor(contentView.topAnchor, constant: margin),
                view.bottomAnchor.constraintEqualToAnchor(contentView.bottomAnchor, constant: -margin)
            ])
        }
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("ReactionCell is only created in code")
    }

    override var highlighted: Bool {
        didSet { updateShade() }
    }

    func show(reaction: Reaction) {
        reactionId = reaction.id
        titleLabel.text = reaction.title
        accessibilityLabel = reaction.title
        backgroundColor = .placeholderColor(reaction)
        photoView.image = nil
        updateShade()

        // Without the photo, the color stays.
        var isImmediate = true
        PhotoLoader.sharedLoader.getPhoto(reaction) { [weak self] photo in
            guard let cell = self, photo = photo where cell.reactionId == reaction.id else { return }

            let showPhoto = {
                cell.photoView.image = photo
                cell.updateShade()
            }
            if isImmediate {
                showPhoto()
            } else {
                UIView.transitionWithView(cell.contentView, duration: 0.25, options: .TransitionCrossDissolve, animations: showPhoto, completion: nil)
            }
        }
        isImmediate = false
    }

    private func updateShade() {
        let shade: CGFloat = photoView.image == nil ? 0 : 0.4
        shadeView.alpha = highlighted ? shade + 0.2 : shade
    }
}

extension UIColor {

    /// Goes around the color wheel in big steps, so that neighbors look different.
    static func placeholderColor(reaction: Reaction) -> UIColor {
        return UIColor(hue: CGFloat(reaction.position * 5 % 12) / 12, saturation: 0.6, brightness: 0.6, alpha: 1)
    }
}
