//
//  StoryListViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import Observation

@Observable
final class StoryListViewModel {
    enum State: Equatable {
        case loading
        case loaded([Story])
        case failed
    }

    var selectedTab: StoryListTab
    private var states: [StoryListTab: State] = [:]
    private let storyRepository: any StoryRepository

    init(storyRepository: any StoryRepository, initialTab: StoryListTab = .myStories) {
        self.storyRepository = storyRepository
        selectedTab = initialTab
    }

    func state(for tab: StoryListTab) -> State {
        return states[tab] ?? .loading
    }

    func load(_ tab: StoryListTab) async {
        if state(for: tab) == .failed {
            states[tab] = .loading
        }
        do {
            let stories: [Story] = switch tab {
            case .myStories:
                try await storyRepository.fetchStories()
            case .recommended:
                try await storyRepository.fetchRecommendedStories()
            }
            try Task.checkCancellation()
            states[tab] = .loaded(stories)
        } catch {
            guard !Task.isCancelled else {
                return
            }
            if case .loaded = state(for: tab) {
                return
            }
            states[tab] = .failed
        }
    }
}
