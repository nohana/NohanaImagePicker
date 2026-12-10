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

/// A subclass defined outside the library, as an app would define one.
private final class PortraitPicker: NohanaImagePickerController {
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }
}

/// `NohanaImagePickerController` is an `open class`, so a subclass must find the library's resources.
@MainActor
struct SubclassTests {

    @Test("A subclass uses the same resource bundle as the picker itself")
    func subclassUsesLibraryBundle() {
        #expect(PortraitPicker().assetBundle == NohanaImagePickerController().assetBundle)
    }

    @Test("A subclass loads its view")
    func subclassLoadsView() {
        let picker = PortraitPicker()
        picker.loadViewIfNeeded()
        #expect(picker.children.first is UINavigationController)
    }
}
