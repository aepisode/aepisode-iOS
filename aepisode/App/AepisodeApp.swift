//
//  AepisodeApp.swift
//  aepisode
//
//  Created by 성환 on 12/20/26.
//

import SwiftUI

@main
struct AepisodeApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    private let container = DIContainer()

    var body: some Scene {
        WindowGroup {
            RootView(viewModelFactory: container)
                .environment(\.landscapeLock, appDelegate.landscapeLock)
        }
    }
}
