//
//  ChildNavigationView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct ChildNavigationView: View {
    @Bindable var navigation: AppNavigation
    let story: Story

    var body: some View {
        NavigationStack(path: $navigation.childPath) {
            ChildHomeView(story: story) {
                navigation.returnToParentMode()
            }
            .navigationDestination(for: ChildRoute.self) { route in
                switch route {
                case let .reading(story):
                    StoryReadingView(story: story)
                }
            }
        }
    }
}
