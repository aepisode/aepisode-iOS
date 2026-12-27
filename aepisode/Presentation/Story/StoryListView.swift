//
//  StoryListView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct StoryListView: View {
    @State private var viewModel: StoryListViewModel

    init(viewModel: StoryListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        content
            .navigationTitle("동화 모음")
            .task {
                await viewModel.load()
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
        case let .loaded(stories) where stories.isEmpty:
            ContentUnavailableView("아직 동화가 없어요", systemImage: "book")
        case let .loaded(stories):
            List(stories) { story in
                NavigationLink(story.title, value: AppRoute.storyPlayer(story))
            }
        case .failed:
            ContentUnavailableView {
                Label("동화를 불러오지 못했어요", systemImage: "exclamationmark.triangle")
            } actions: {
                Button("다시 시도") {
                    Task {
                        await viewModel.load()
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        StoryListView(viewModel: PreviewViewModelFactory().makeStoryListViewModel())
    }
}
