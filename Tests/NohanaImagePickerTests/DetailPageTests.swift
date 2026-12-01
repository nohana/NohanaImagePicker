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

    @Test("The page is the one that covers the middle of the view", arguments: [
        (offsetX: CGFloat(3918), expected: 6),
        (offsetX: CGFloat(3918 + 326), expected: 6),
        (offsetX: CGFloat(3918 + 327), expected: 7),
        (offsetX: CGFloat(3918 - 327), expected: 5),
    ])
    func itemAtOffset(offsetX: CGFloat, expected: Int) {
        #expect(DetailPage.item(atOffsetX: offsetX, pageWidth: 653, numberOfItems: 21) == expected)
    }

    @Test("The page stays within the items when the content is scrolled beyond its edges", arguments: [
        (offsetX: CGFloat(-500), expected: 0),
        (offsetX: CGFloat(653 * 30), expected: 20),
    ])
    func itemAtOffsetIsClamped(offsetX: CGFloat, expected: Int) {
        #expect(DetailPage.item(atOffsetX: offsetX, pageWidth: 653, numberOfItems: 21) == expected)
    }

    @Test("A page width of zero, e.g. before the first layout, gives the first page")
    func itemAtOffsetWithZeroPageWidth() {
        #expect(DetailPage.item(atOffsetX: 100, pageWidth: 0, numberOfItems: 21) == 0)
    }

    @Test("Only scrolls by the user change the page, not the scrolls when the view is resized (#221)")
    func onlyUserScrollsChangeThePage() {
        #expect(DetailPage.isPagedByUser(FakeScrollView(tracking: true, dragging: false, decelerating: false)))
        #expect(DetailPage.isPagedByUser(FakeScrollView(tracking: false, dragging: true, decelerating: false)))
        #expect(DetailPage.isPagedByUser(FakeScrollView(tracking: false, dragging: false, decelerating: true)))
        #expect(!DetailPage.isPagedByUser(FakeScrollView(tracking: false, dragging: false, decelerating: false)))
    }
}

private final class FakeScrollView: UIScrollView {
    private let fakeTracking: Bool
    private let fakeDragging: Bool
    private let fakeDecelerating: Bool

    init(tracking: Bool, dragging: Bool, decelerating: Bool) {
        self.fakeTracking = tracking
        self.fakeDragging = dragging
        self.fakeDecelerating = decelerating
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isTracking: Bool { fakeTracking }
    override var isDragging: Bool { fakeDragging }
    override var isDecelerating: Bool { fakeDecelerating }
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
