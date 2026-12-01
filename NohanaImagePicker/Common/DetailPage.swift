/*
 * Copyright (C) 2026 nohana, Inc.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import UIKit

/// The paging of the detail lists: the pages are laid out side by side without spacing, each as wide as the
/// collection view, and the top and bottom content insets keep them between the bars (see `fitPagesBetweenBars()`).
enum DetailPage {

    /// The content offset that shows the page of `item`, keeping the top content inset.
    static func contentOffset(ofPage item: Int, pageWidth: CGFloat, contentInset: UIEdgeInsets) -> CGPoint {
        CGPoint(x: CGFloat(item) * pageWidth - contentInset.left, y: -contentInset.top)
    }

    /// Shows the page of `item`. `scrollToItem(at:at:animated:)` is not used: it moves the content to the top of the
    /// view, ignoring the top content inset, so the pages would slide up under the top bar after a size change.
    @MainActor
    static func show(page item: Int, in collectionView: UICollectionView) {
        collectionView.layoutIfNeeded()
        guard item < collectionView.numberOfItems(inSection: 0) else {
            return
        }
        collectionView.contentOffset = contentOffset(
            ofPage: item,
            pageWidth: collectionView.bounds.width,
            contentInset: collectionView.contentInset
        )
    }
}
