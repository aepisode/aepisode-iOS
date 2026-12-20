//
//  PreviewViewModelFactory.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

/// #Preview는 Release에서도 컴파일되므로 #if DEBUG로 감싸면 Release 빌드가 실패한다.
struct PreviewViewModelFactory: ViewModelFactory {
    func makeStoryListViewModel() -> StoryListViewModel {
        return StoryListViewModel(storyRepository: PreviewStoryRepository())
    }
}

private nonisolated struct PreviewStoryRepository: StoryRepository {
    func fetchStories() async throws -> [Story] {
        return [.preview]
    }
}

extension Story {
    nonisolated static let preview = Story(id: "preview", title: "양치하기 싫은 날")
}
