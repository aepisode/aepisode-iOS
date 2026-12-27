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

    private(set) var state: State = .loading
    private let storyRepository: any StoryRepository

    init(storyRepository: any StoryRepository) {
        self.storyRepository = storyRepository
    }

    func load() async {
        if state == .failed {
            state = .loading
        }
        do {
            let stories = try await storyRepository.fetchStories()
            state = .loaded(stories)
        } catch {
            // 화면이 사라져 취소된 요청은 실패로 보여 주지 않는다.
            guard !Task.isCancelled else {
                return
            }
            if case .loaded = state {
                return
            }
            state = .failed
        }
    }
}
