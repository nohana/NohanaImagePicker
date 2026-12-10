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

/// The navigation view inside the picker must follow the picker's view, whatever size it gets.
@MainActor
struct PickerLayoutTests {

    @Test("The navigation view fills the picker's view after the picker is resized", arguments: [
        CGRect(x: 0, y: 0, width: 653, height: 661),
        CGRect(x: 0, y: 0, width: 168, height: 670),
    ])
    func navigationViewFillsPicker(frame: CGRect) throws {
        let picker = NohanaImagePickerController()
        picker.loadViewIfNeeded()
        let navigationView = try #require(picker.children.first as? UINavigationController).view!

        #expect(!navigationView.translatesAutoresizingMaskIntoConstraints)

        picker.view.frame = frame
        picker.view.layoutIfNeeded()

        #expect(navigationView.frame == picker.view.bounds)
        #expect(!navigationView.hasAmbiguousLayout)
    }
}
