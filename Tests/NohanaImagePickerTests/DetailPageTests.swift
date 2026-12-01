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
struct DetailPageTests {

    @Test("The pages are laid out side by side, so the page of an item starts at item × page width")
    func offsetOfPageIsItemTimesPageWidth() {
        let offset = DetailPage.contentOffset(ofPage: 6, pageWidth: 653, contentInset: .zero)
        let expectedX: CGFloat = 6 * 653
        #expect(offset.x == expectedX)
    }

    @Test("The top content inset that keeps the pages between the bars is kept")
    func offsetKeepsTopInset() {
        let inset = UIEdgeInsets(top: 74, left: 0, bottom: 58, right: 0)
        let offset = DetailPage.contentOffset(ofPage: 6, pageWidth: 662, contentInset: inset)
        #expect(offset.y == -74)
    }

    @Test("Showing a page after a size change keeps the pages between the bars (#219)")
    func showPageKeepsPagesBetweenBars() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        let pageSize = CGSize(width: 662, height: 326)
        layout.itemSize = pageSize
        let collectionView = UICollectionView(frame: CGRect(x: 0, y: 0, width: 662, height: 458), collectionViewLayout: layout)
        collectionView.contentInsetAdjustmentBehavior = .never
        collectionView.contentInset = UIEdgeInsets(top: 74, left: 0, bottom: 58, right: 0)
        let dataSource = PagesDataSource(numberOfPages: 10)
        collectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: PagesDataSource.reuseIdentifier)
        collectionView.dataSource = dataSource

        DetailPage.show(page: 6, in: collectionView)

        #expect(collectionView.contentOffset == CGPoint(x: 6 * pageSize.width, y: -74))
    }
}

private final class PagesDataSource: NSObject, UICollectionViewDataSource {
    static let reuseIdentifier = "Page"
    let numberOfPages: Int

    init(numberOfPages: Int) {
        self.numberOfPages = numberOfPages
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        numberOfPages
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        collectionView.dequeueReusableCell(withReuseIdentifier: Self.reuseIdentifier, for: indexPath)
    }
}
