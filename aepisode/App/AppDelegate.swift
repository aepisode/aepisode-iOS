//
//  AppDelegate.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    let landscapeLock = LandscapeLock()

    /// iOS 27에서 deprecated됐지만 대체 API(UIWindowSceneDelegate)가 iOS 27부터라, 최소 버전이 27이 되기 전에는 이 방법을 쓴다.
    func application(
        _: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?,
    ) -> UIInterfaceOrientationMask {
        return landscapeLock.supportedOrientations(in: window?.windowScene)
    }
}
