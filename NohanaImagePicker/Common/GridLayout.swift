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

/// The layout of the photo grids.
enum GridLayout {

    /// The space between the cells, both horizontally and vertically (set on the flow layouts in the storyboards).
    static let cellMargin: CGFloat = 2

    /// The width the cells can use: the width of the collection view minus its left and right content insets.
    /// The grids are pinned to the safe area of `RootViewController`, which on iOS 27 also excludes the column that
    /// the bar buttons of a modal move to on wider or foldable iPhone layouts. The width changes when the device is
    /// folded or unfolded or the bar buttons move, so the grids lay the cells out again when it changes.
    @MainActor
    static func availableWidth(of collectionView: UICollectionView) -> CGFloat {
        collectionView.bounds.inset(by: collectionView.adjustedContentInset).width
    }

    /// The size of the square cells, so that `numberOfColumns` cells and the margins between them fill `availableWidth`.
    static func cellSize(availableWidth: CGFloat, numberOfColumns: Int) -> CGSize {
        let columns = CGFloat(max(numberOfColumns, 1))
        let width = max((availableWidth - cellMargin * (columns - 1)) / columns, 0)
        return CGSize(width: width, height: width)
    }
}
