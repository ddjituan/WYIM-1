// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
    override func sceneWillEnterForeground(_ scene: UIScene) {
        super.sceneWillEnterForeground(scene)
        UIApplication.shared.applicationIconBadgeNumber = 0
        (UIApplication.shared.delegate as? AppDelegate)?.isForeground = true
    }

    override func sceneDidEnterBackground(_ scene: UIScene) {
        super.sceneDidEnterBackground(scene)
        (UIApplication.shared.delegate as? AppDelegate)?.isForeground = false
    }
}
