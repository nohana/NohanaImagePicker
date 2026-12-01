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

import Testing
import UIKit
@testable import NohanaImagePicker

@MainActor
struct GridLayoutTests {

    @Test("The cells and the margins between them fill the available width")
    func cellsFillAvailableWidth() {
        let size = GridLayout.cellSize(availableWidth: 402, numberOfColumns: 4)
        let expectedWidth: CGFloat = (402 - 2 * 3) / 4
        #expect(size.width == expectedWidth)
        #expect(size.height == size.width)
    }

    @Test("The cell size does not go negative when the width is too small")
    func cellSizeIsNotNegative() {
        let size = GridLayout.cellSize(availableWidth: 0, numberOfColumns: 4)
        #expect(size == .zero)
    }

    @Test("Zero columns is treated as one column")
    func zeroColumnsIsOneColumn() {
        let size = GridLayout.cellSize(availableWidth: 300, numberOfColumns: 0)
        #expect(size.width == CGFloat(300))
    }

    @Test("The available width excludes the left and right content insets, such as a column of bar buttons")
    func availableWidthExcludesHorizontalInsets() {
        let collectionView = UICollectionView(
            frame: CGRect(x: 0, y: 0, width: 800, height: 600),
            collectionViewLayout: UICollectionViewFlowLayout()
        )
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.contentInset = UIEdgeInsets(top: 50, left: 120, bottom: 40, right: 30)
        let expectedWidth: CGFloat = 800 - 120 - 30
        #expect(GridLayout.availableWidth(of: collectionView) == expectedWidth)
    }

    @Test("Columns of cells fit in the available width without wrapping")
    func columnsFitInAvailableWidth() {
        let availableWidth: CGFloat = 650
        let numberOfColumns = 7
        let size = GridLayout.cellSize(availableWidth: availableWidth, numberOfColumns: numberOfColumns)
        let rowWidth = size.width * CGFloat(numberOfColumns) + GridLayout.cellMargin * CGFloat(numberOfColumns - 1)
        #expect(rowWidth <= availableWidth)
    }
}
