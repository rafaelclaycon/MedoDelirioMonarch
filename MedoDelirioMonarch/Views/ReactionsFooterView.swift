//
//  ReactionsFooterView.swift
//  MedoDelirioMonarch
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright © 2026 Rafael Schmitt. All rights reserved.
//

import UIKit

/// The editorial note below the reactions.
final class ReactionsFooterView: UICollectionReusableView {

    static let identifier = "ReactionsFooterView"

    private static let text = "As reações e os conteúdos que as compõem são escolhas editoriais do criador do app, não dos apresentadores nem de qualquer outra pessoa envolvida com o podcast."

    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        label.text = ReactionsFooterView.text
        label.textColor = .grayColor()
        label.textAlignment = .Center
        label.numberOfLines = 0
        addSubview(label)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("ReactionsFooterView is only created in code")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.font = ReactionsFooterView.font
        label.frame = bounds.insetBy(dx: ReactionsViewController.spacing, dy: 0)
    }

    private static var font: UIFont {
        return .preferredFontForTextStyle(UIFontTextStyleFootnote)
    }

    static func height(width: CGFloat) -> CGFloat {
        let size = CGSize(width: width - 2 * ReactionsViewController.spacing, height: .max)
        let bounds = (text as NSString).boundingRectWithSize(
            size,
            options: .UsesLineFragmentOrigin,
            attributes: [NSFontAttributeName: font],
            context: nil
        )
        return ceil(bounds.height) + ReactionsViewController.spacing
    }
}
