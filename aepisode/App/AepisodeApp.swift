//
//  AepisodeApp.swift
//  aepisode
//
//  Created by 성환 on 12/20/26.
//

import SwiftUI

@main
struct AepisodeApp: App {
    @State private var navigation = AppNavigation()
    private let container = DIContainer()

    var body: some Scene {
        WindowGroup {
            RootView(navigation: navigation, viewModelFactory: container)
        }
    }
}
