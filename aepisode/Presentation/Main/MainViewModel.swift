//
//  MainViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Observation

@Observable
final class MainViewModel {
    enum State: Equatable {
        case loading
        case loaded(StoryListTab, [Story])
        case failed
    }

    // TODO(#48): 실제 조회가 연결되면 남은 별과 아이 이름을 샘플 값 대신 조회 결과에서 읽는다.
    let starCount = 1
    let childName = "아름이"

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
            try Task.checkCancellation()
            if stories.isEmpty {
                let recommendations = try await storyRepository.fetchRecommendedStories()
                try Task.checkCancellation()
                state = .loaded(.recommended, Array(recommendations.prefix(3)))
            } else {
                state = .loaded(.myStories, Array(stories.prefix(3)))
            }
        } catch {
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
