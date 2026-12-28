//
//  PreviewViewModelFactory.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

/// #Preview는 Release에서도 컴파일되므로 #if DEBUG로 감싸면 Release 빌드가 실패한다.
struct PreviewViewModelFactory: ViewModelFactory {
    var emptyStories = false

    func makeMainViewModel() -> MainViewModel {
        return MainViewModel(storyRepository: PreviewStoryRepository(emptyStories: emptyStories))
    }

    func makeStoryListViewModel(initialTab: StoryListTab) -> StoryListViewModel {
        return StoryListViewModel(
            storyRepository: PreviewStoryRepository(emptyStories: emptyStories),
            initialTab: initialTab,
        )
    }

    func makeConversationGuideListViewModel() -> ConversationGuideListViewModel {
        return .sample()
    }

    func makeConversationGuideDetailViewModel(guide: ConversationGuide) -> ConversationGuideDetailViewModel {
        return ConversationGuideDetailViewModel(guide: guide)
    }

    func makeStarHistoryViewModel() -> StarHistoryViewModel {
        return .sample()
    }

    func makeStoryPlayerViewModel(story: Story) -> StoryPlayerViewModel {
        return StoryPlayerViewModel(story: story, playback: StoryPlayerSample.playback)
    }
}

private nonisolated struct PreviewStoryRepository: StoryRepository {
    let emptyStories: Bool

    func fetchStories() async throws -> [Story] {
        return emptyStories ? [] : [.preview]
    }

    func fetchRecommendedStories() async throws -> [Story] {
        return [
            Story(id: "preview-1", title: "사뿐사뿐 구름 신발", topic: "집에서 걷기", isRecommended: true),
            Story(id: "preview-2", title: "장난감들이 집을 잃었어요", topic: "장난감 정리", isRecommended: true),
            Story(id: "preview-3", title: "무지개 밭의 일곱 가지 맛", topic: "골고루 먹기", isRecommended: true),
        ]
    }
}

extension Story {
    nonisolated static let preview = Story(id: "preview", title: "아름이와 속삭이는 칫솔", topic: "양치 습관")
}
