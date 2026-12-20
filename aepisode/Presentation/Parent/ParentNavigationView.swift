//
//  ParentNavigationView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct ParentNavigationView: View {
    @Bindable var navigation: AppNavigation
    let viewModelFactory: any ViewModelFactory

    var body: some View {
        NavigationStack(path: $navigation.parentPath) {
            StoryListView(viewModel: viewModelFactory.makeStoryListViewModel())
                .navigationDestination(for: ParentRoute.self) { route in
                    switch route {
                    case let .story(story):
                        StoryDetailView(story: story) {
                            navigation.startChildMode(with: story)
                        }
                    }
                }
        }
    }
}
