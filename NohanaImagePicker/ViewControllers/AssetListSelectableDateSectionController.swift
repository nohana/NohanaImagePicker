/*
 * Copyright (C) 2021 nohana, Inc.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an &quot;AS IS&quot; BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import Foundation
import Photos
import UIKit

class AssetListSelectableDateSectionController: UICollectionViewController, UICollectionViewDelegateFlowLayout, ActivityIndicatable {

    private enum Section: Int {
        case photoAuthorizationLimited = 0
    }

    // Weak, because work queued on the main queue (e.g. a photo library change) can reach this controller after
    // the picker is released.
    private weak var nohanaImagePickerController: NohanaImagePickerController?
    private var photoKitAssetList: PhotoKitAssetList
    var dateSectionList: [AssetDateSection] = []
    
    var cellSize: CGSize {
        guard let nohanaImagePickerController else {
            return .zero
        }
        var numberOfColumns = nohanaImagePickerController.numberOfColumnsInLandscape
        if UIApplication.shared.currentStatusBarOrientation.isPortrait {
            numberOfColumns = nohanaImagePickerController.numberOfColumnsInPortrait
        }
        return GridLayout.cellSize(availableWidth: GridLayout.availableWidth(of: collectionView), numberOfColumns: numberOfColumns)
    }

    /// The width the cells were last laid out for.
    private var laidOutWidth: CGFloat = 0

    // The same size is used for prefetching and for requests, so that the cached thumbnails are used.
    var thumbnailSize: CGSize {
        return CGSize(width: cellSize.width * UIScreen.main.scale, height: cellSize.height * UIScreen.main.scale)
    }

    private lazy var isHiddenPhotoAuthorizationLimitedCell: Bool = {
        guard let nohanaImagePickerController, !nohanaImagePickerController.isHiddenPhotoAuthorizationLimitedView else {
            return true
        }

        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .limited:
            return false
        default:
            return true
        }
    }()
    
    init?(coder: NSCoder, nohanaImagePickerController: NohanaImagePickerController, photoKitAssetList: PhotoKitAssetList) {
        self.nohanaImagePickerController = nohanaImagePickerController
        self.photoKitAssetList = photoKitAssetList
        super.init(coder: coder)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        PHPhotoLibrary.shared().unregisterChangeObserver(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        guard let nohanaImagePickerController else {
            return
        }
        view.backgroundColor = nohanaImagePickerController.config.color.background ?? .systemBackground
        setUpToolbarItems()
        addPickPhotoKitAssetNotificationObservers()
        setUpActivityIndicator()
        collectionView.prefetchDataSource = self
        collectionView.register(UINib(nibName: "PhotoAuthorizationLimitedCell", bundle: nohanaImagePickerController.assetBundle), forCellWithReuseIdentifier: PhotoAuthorizationLimitedCell.defaultReusableId)
        PHPhotoLibrary.shared().register(self)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.dateSectionList = AssetDateSectionCreater().createSections(assetList: self.photoKitAssetList.assetList, options: PhotoKitAssetList.fetchOptions(self.photoKitAssetList.mediaType, ascending: false))
            self.isLoading = false
            self.collectionView?.reloadData()
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // Lay the cells out again when the width they can use changes, e.g. when the device is folded or unfolded,
        // or when the bar buttons move beside the content. Otherwise the cells keep the size for the previous width.
        let width = GridLayout.availableWidth(of: collectionView)
        guard width != laidOutWidth else {
            return
        }
        laidOutWidth = width
        collectionView.collectionViewLayout.invalidateLayout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let nohanaImagePickerController {
            setToolbarTitle(nohanaImagePickerController)
        }
        updateDoneBarButtonColor()
        collectionView?.reloadData()
    }

    func scrollCollectionView(to indexPath: IndexPath) {
        let count: Int? = dateSectionList.count
        guard count != nil && count! > 0 else {
            return
        }
        DispatchQueue.main.async { [weak self] in
            self?.collectionView?.scrollToItem(at: indexPath, at: .bottom, animated: false)
        }
    }

    private func updateDoneBarButtonColor() {
        guard let nohanaImagePickerController else {
            return
        }
        setDoneButtonColor(parent?.navigationItem.rightBarButtonItem, nohanaImagePickerController)
    }

    // MARK: - UICollectionViewDataSource

    override func numberOfSections(in collectionView: UICollectionView) -> Int {
        if let activityIndicator = activityIndicator {
            updateVisibilityOfActivityIndicator(activityIndicator)
        }
        return dateSectionList.count + 1
    }

    override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if Section(rawValue: section) == .photoAuthorizationLimited {
            return 1
        } else {
            return dateSectionList[section - 1].assetResult.count
        }
    }

    // MARK: - UICollectionViewDelegate

    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if Section(rawValue: indexPath.section) == .photoAuthorizationLimited {
            guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: PhotoAuthorizationLimitedCell.defaultReusableId, for: indexPath) as? PhotoAuthorizationLimitedCell else {
                fatalError("failed to dequeueReusableCellWithIdentifier(\"PhotoAuthorizationLimitedCell\")")
            }
            cell.delegate = self
            if let nohanaImagePickerController {
                cell.update(isHiddenPhotoAuthorizationLimitedCell, nohanaImagePickerController: nohanaImagePickerController)
            }
            return cell
        }

        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "AssetCell", for: indexPath) as? AssetCell else {
                fatalError("failed to dequeueReusableCellWithIdentifier(\"AssetCell\")")
        }
        guard let nohanaImagePickerController else {
            return cell
        }
        let indexPath: IndexPath = .init(row: indexPath.row, section: indexPath.section - 1)
        let asset = PhotoKitAsset(asset: dateSectionList[indexPath.section].assetResult[indexPath.row])
        cell.delegate = self
        cell.update(asset: asset, nohanaImagePickerController: nohanaImagePickerController)

        let imageSize = thumbnailSize
        cell.loadThumbnail(of: asset, targetSize: imageSize, loader: nohanaImagePickerController.thumbnailLoader)
        return (nohanaImagePickerController.delegate?.nohanaImagePicker?(nohanaImagePickerController, assetListViewController: self, cell: cell, indexPath: indexPath, photoKitAsset: asset.originalAsset)) ?? cell
    }

    override func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        switch kind {
        case UICollectionView.elementKindSectionHeader:
            guard let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "AssetDateSectionHeader", for: indexPath) as? AssetDateSectionHeaderView else {
                fatalError("failed to create AssetDateSectionHeader")
            }
            if Section(rawValue: indexPath.section) == .photoAuthorizationLimited {
                return header
            }
            let sectionListIndex = indexPath.section - 1
            let album = dateSectionList[sectionListIndex]
            header.date = album.creationDate
            header.delegate = self
            if let nohanaImagePickerController {
                let assets = dateSectionList[sectionListIndex].assetResult.map { PhotoKitAsset(asset: $0) }
                header.update(assets: assets, indexPath: indexPath, nohanaImagePickerController: nohanaImagePickerController)
            }
            return header

        default:
            fatalError("failed to create AssetDateSectionHeader")
        }
    }
    
    // MARK: - UICollectionViewDelegateFlowLayout

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        if Section(rawValue: indexPath.section) == .photoAuthorizationLimited {
            let width = GridLayout.availableWidth(of: collectionView)
            guard let nohanaImagePickerController, !isHiddenPhotoAuthorizationLimitedCell else {
                return CGSize(width: width, height: 1)
            }
            return PhotoAuthorizationLimitedCell.cellSize(nohanaImagePickerController, width: width)
        } else {
            return cellSize
        }
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, referenceSizeForHeaderInSection section: Int) -> CGSize {
        if Section(rawValue: section) == .photoAuthorizationLimited {
            return .zero
        }
        return .init(width: .infinity, height: 44.0)
    }


    // MARK: - ActivityIndicatable

    var activityIndicator: UIActivityIndicatorView?
    var isLoading = true

    func setUpActivityIndicator() {
        activityIndicator = UIActivityIndicatorView(style: .medium)
        activityIndicator?.color = .gray
        let screenRect = Size.screenRectWithoutAppBar(self)
        activityIndicator?.center = CGPoint(x: screenRect.size.width / 2, y: screenRect.size.height / 2)
        activityIndicator?.startAnimating()
    }

    func isProgressing() -> Bool {
        return isLoading
    }

    // MARK: - UICollectionViewDelegate

    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {

        guard Section(rawValue: indexPath.section) != .photoAuthorizationLimited else {
            return
        }

        guard let nohanaImagePickerController else {
            return
        }
        let sectionListIndex = indexPath.section - 1
        nohanaImagePickerController.delegate?.nohanaImagePicker?(nohanaImagePickerController, didSelectPhotoKitAsset: dateSectionList[sectionListIndex].assetResult[indexPath.row])
    }
    
    override func collectionView(_ collectionView: UICollectionView, contextMenuConfigurationForItemAt indexPath: IndexPath, point: CGPoint) -> UIContextMenuConfiguration? {
        let asset = PhotoKitAsset(asset: dateSectionList[indexPath.section - 1].assetResult[indexPath.row])
        if let cell = collectionView.cellForItem(at: indexPath) as? AssetCell {
            return UIContextMenuConfiguration(identifier: indexPath as NSCopying, previewProvider: { [weak self] in
                // Create a preview view controller and return it
                guard let self = self else { return nil }
                let previewViewController = ImagePreviewViewController(asset: asset)
                let imageSize = cell.imageView.image?.size ?? .zero
                let width = self.view.bounds.width
                let height = imageSize.height * (width / imageSize.width)
                let contentSize = CGSize(width: width, height: height)
                previewViewController.preferredContentSize = contentSize
                return previewViewController
            }, actionProvider: { [weak self] _ in
                guard let self, let nohanaImagePickerController = self.nohanaImagePickerController else { return nil }
                if nohanaImagePickerController.pickedAssetList.isPicked(asset) {
                    let title = nohanaImagePickerController.config.strings.albumListTitle ?? NSLocalizedString("action.title.deselect", tableName: "NohanaImagePicker", bundle: nohanaImagePickerController.assetBundle, comment: "")
                    let deselect = UIAction(title: title, image: UIImage(systemName: "minus.circle"), attributes: [.destructive]) { _ in
                        nohanaImagePickerController.dropAsset(asset)
                        collectionView.reloadSections(IndexSet(integer: indexPath.section))
                    }
                    return UIMenu(title: "", children: [deselect])
                } else {
                    let title = nohanaImagePickerController.config.strings.albumListTitle ?? NSLocalizedString("action.title.select", tableName: "NohanaImagePicker", bundle: nohanaImagePickerController.assetBundle, comment: "")
                    let select = UIAction(title: title, image: UIImage(systemName: "checkmark.circle")) { _ in
                        nohanaImagePickerController.pickAsset(asset)
                        collectionView.reloadSections(IndexSet(integer: indexPath.section))
                    }
                    return UIMenu(title: "", children: [select])
                }
            })
        } else {
            return nil
        }
    }

    override func collectionView(_ collectionView: UICollectionView, willPerformPreviewActionForMenuWith configuration: UIContextMenuConfiguration, animator: UIContextMenuInteractionCommitAnimating) {
        guard let indexPath = configuration.identifier as? IndexPath,
              let detailList = storyboard?.instantiateViewController(identifier: "AssetDetailListViewController", creator: { [weak self] coder in
                  self?.makeDetailList(coder)
              }) else {
            return
        }
        collectionView.selectItem(at: indexPath, animated: false, scrollPosition: [])
        prepareDetailList(detailList, image: (animator.previewViewController as? ImagePreviewViewController)?.image)
        pushDetailList(detailList, expandingFrom: animator)
    }

    // MARK: - Storyboard

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let detailList = segue.destination as? AssetDetailListViewController else {
            return
        }
        prepareDetailList(detailList, image: nil)
    }

    /// Opens the detail list at the selected item. `image` is shown until the photo is loaded; the thumbnail is used
    /// when it is nil.
    private func prepareDetailList(_ assetListDetailViewController: AssetDetailListViewController, image: UIImage?) {
        guard let nohanaImagePickerController,
              let selectedIndexPath = collectionView?.indexPathsForSelectedItems?.first,
              selectedIndexPath.section != 0,
              selectedIndexPath.section - 1 < dateSectionList.count else {
            return
        }
        var assetListDetailCurrentRow = 0
        for section in 0..<(selectedIndexPath.section) {
            if selectedIndexPath.section == (section + 1) {
                assetListDetailCurrentRow += selectedIndexPath.row
            } else {
                assetListDetailCurrentRow += dateSectionList[section].assetResult.count
            }
        }

        if assetListDetailCurrentRow >= photoKitAssetList.count {
            assetListDetailCurrentRow = photoKitAssetList.count - 1
        }

        assetListDetailViewController.currentIndexPath = IndexPath(item: assetListDetailCurrentRow, section: 0)
        assetListDetailViewController.showWhileLoading(image ?? (collectionView?.cellForItem(at: selectedIndexPath) as? AssetCell)?.imageView.image)
        zoomDetailList(assetListDetailViewController, nohanaImagePickerController) { [weak self] page in
            self?.indexPath(forDetailItem: page.item)
        }
    }

    // The item in this grid for a page of the detail list, which shows the date sections one after another.
    private func indexPath(forDetailItem item: Int) -> IndexPath? {
        var rest = item
        for (index, dateSection) in dateSectionList.enumerated() {
            if rest < dateSection.assetResult.count {
                // Section 0 is the limited access cell.
                return IndexPath(item: rest, section: index + 1)
            }
            rest -= dateSection.assetResult.count
        }
        return nil
    }

    // MARK: - IBSegueAction
    @IBSegueAction func makeDetailList(_ coder: NSCoder) -> AssetDetailListViewController? {
        guard let nohanaImagePickerController else {
            return nil
        }
        return AssetDetailListViewController(coder: coder, nohanaImagePickerController: nohanaImagePickerController, photoKitAssetList: photoKitAssetList)
    }
}

// MARK: - AssetDateSectionHeaderViewDelegate
extension AssetListSelectableDateSectionController: AssetDateSectionHeaderViewDelegate {
    func didPushPickButton() {
        collectionView.reloadData()
        updateDoneBarButtonColor()
    }
}

// MARK: - AssetCellDelegate
extension AssetListSelectableDateSectionController: AssetCellDelegate {
    func didPushPickButton(cell: AssetCell) {
        if let nohanaImagePickerController, let indexPath = collectionView.indexPath(for: cell) {
            let rowResetIndexPath = IndexPath(row: 0, section: indexPath.section)
            let header = collectionView.supplementaryView(forElementKind: UICollectionView.elementKindSectionHeader, at: rowResetIndexPath) as? AssetDateSectionHeaderView
            let assets = dateSectionList[indexPath.section - 1].assetResult.map { PhotoKitAsset(asset: $0) }
            header?.update(assets: assets, indexPath: indexPath, nohanaImagePickerController: nohanaImagePickerController)
        }
        updateDoneBarButtonColor()
    }
}

// MARK: - PhotoAuthorizationLimitedCellDeletate

extension AssetListSelectableDateSectionController: PhotoAuthorizationLimitedCellDeletate {
    func didSelectAddPhotoButton(_ cell: PhotoAuthorizationLimitedCell) {
        guard let nohanaImagePickerController else {
            return
        }
        nohanaImagePickerController.delegate?.nohanaImagePickerDidTapAddPhotoButton?(nohanaImagePickerController)
    }
    
    func didSelectAuthorizeAllPhotoButton(_ cell: PhotoAuthorizationLimitedCell) {
        guard let nohanaImagePickerController else {
            return
        }
        nohanaImagePickerController.delegate?.nohanaImagePickerDidTapAuthorizeAllPhotoButton?(nohanaImagePickerController)
    }
}

extension String {
    func height(withConstrainedWidth width: CGFloat, font: UIFont = .systemFont(ofSize: 13.5)) -> CGFloat {
        let constraintRect = CGSize(width: width, height: .greatestFiniteMagnitude)
        let boundingBox = self.boundingRect(with: constraintRect, options: .usesLineFragmentOrigin, attributes: [NSAttributedString.Key.font: font], context: nil)

        return ceil(boundingBox.height)
    }

    func width(withConstrainedHeight height: CGFloat, font: UIFont) -> CGFloat {
        let constraintRect = CGSize(width: .greatestFiniteMagnitude, height: height)
        let boundingBox = self.boundingRect(with: constraintRect, options: .usesLineFragmentOrigin, attributes: [NSAttributedString.Key.font: font], context: nil)

        return ceil(boundingBox.width)
    }
}

// MARK: - PHPhotoLibraryChangeObserver

extension AssetListSelectableDateSectionController: PHPhotoLibraryChangeObserver {
    nonisolated func photoLibraryDidChange(_ changeInstance: PHChange) {
        DispatchQueue.main.async { [weak self] in
            // The picker may have been released while this was queued, e.g. while it is being dismissed.
            guard let self, let nohanaImagePickerController = self.nohanaImagePickerController else { return }

            var removedAssets: [PhotoKitAsset] = []
            nohanaImagePickerController.pickedAssetList.forEach { item in
                if let asset = item as? PhotoKitAsset, let changeDetail = changeInstance.changeDetails(for: asset.asset) {
                    if changeDetail.objectWasDeleted {
                        removedAssets.append(asset)
                    }
                }
            }
            for removedAsset in removedAssets {
                nohanaImagePickerController.dropAsset(removedAsset)
            }
            if !removedAssets.isEmpty {
                self.setToolbarTitle(nohanaImagePickerController)
            }

            self.photoKitAssetList = PhotoKitAssetList(album: self.photoKitAssetList.assetList, mediaType: self.photoKitAssetList.mediaType, ascending: false)
            self.dateSectionList = AssetDateSectionCreater().createSections(assetList: self.photoKitAssetList.assetList, options: PhotoKitAssetList.fetchOptions(self.photoKitAssetList.mediaType, ascending: false))
            self.isLoading = false
            self.collectionView?.reloadData()
        }
    }
}

// MARK: - UICollectionViewDataSourcePrefetching

extension AssetListSelectableDateSectionController: UICollectionViewDataSourcePrefetching {
    func collectionView(_ collectionView: UICollectionView, prefetchItemsAt indexPaths: [IndexPath]) {
        nohanaImagePickerController?.thumbnailLoader.startCaching(prefetchAssets(at: indexPaths), targetSize: thumbnailSize)
    }

    func collectionView(_ collectionView: UICollectionView, cancelPrefetchingForItemsAt indexPaths: [IndexPath]) {
        nohanaImagePickerController?.thumbnailLoader.stopCaching(prefetchAssets(at: indexPaths), targetSize: thumbnailSize)
    }

    // Section 0 is the limited photo access section; the date sections start at 1.
    private func prefetchAssets(at indexPaths: [IndexPath]) -> [PHAsset] {
        return indexPaths.compactMap { indexPath in
            let sectionIndex = indexPath.section - 1
            guard sectionIndex >= 0, sectionIndex < dateSectionList.count else { return nil }
            let assets = dateSectionList[sectionIndex].assetResult
            return indexPath.item < assets.count ? assets[indexPath.item] : nil
        }
    }
}
