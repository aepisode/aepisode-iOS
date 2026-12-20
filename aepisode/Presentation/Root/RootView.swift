//
//  RootView.swift
//  aepisode
//
//  Created by 성환 on 12/20/26.
//

import SwiftUI

struct RootView: View {
    let navigation: AppNavigation
    let viewModelFactory: any ViewModelFactory

    var body: some View {
        switch navigation.mode {
        case .parent:
            ParentNavigationView(navigation: navigation, viewModelFactory: viewModelFactory)
        case let .child(story):
            ChildNavigationView(navigation: navigation, story: story)
        }
    }
}

#Preview {
    RootView(navigation: AppNavigation(), viewModelFactory: PreviewViewModelFactory())
}
