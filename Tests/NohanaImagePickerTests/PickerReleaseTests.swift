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

import Photos
import Testing
import UIKit
@testable import NohanaImagePicker

/// Work that reaches a screen after the picker is released must not read the released picker.
@MainActor
struct PickerReleaseTests {

    // Waits until the work queued on the main queue so far has run. A main actor test runs inside a main queue
    // block, so running the run loop does not run the queued blocks; suspending the test does.
    private func drainMainQueue() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                continuation.resume()
            }
        }
    }

    @Test("A photo library change that arrives after the picker is released does not crash")
    func photoLibraryChangeAfterPickerIsReleased() async throws {
        let emptyAlbum = CustomAssetCollection(assets: PHAsset.fetchAssets(withLocalIdentifiers: [], options: nil), title: "")
        let assetList = PhotoKitAssetList(album: emptyAlbum, mediaType: .photo, ascending: false)
        weak var weakPicker: NohanaImagePickerController?
        var sectionController: AssetListSelectableDateSectionController?
        autoreleasepool {
            let picker = NohanaImagePickerController()
            weakPicker = picker
            let storyboard = UIStoryboard(name: "AssetListSelectableDateSection", bundle: picker.assetBundle)
            sectionController = storyboard.instantiateInitialViewController { coder in
                AssetListSelectableDateSectionController(coder: coder, nohanaImagePickerController: picker, photoKitAssetList: assetList)
            }
        }
        try #require(weakPicker == nil)
        let controller = try #require(sectionController)

        controller.photoLibraryDidChange(PHChange())
        await drainMainQueue()

        withExtendedLifetime(controller) {}
    }
}
