//
//  DIContainer.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

final class DIContainer: ViewModelFactory {
    private let storyRepository: any StoryRepository

    init(storyRepository: any StoryRepository = SampleStoryRepository()) {
        self.storyRepository = storyRepository
    }

    func makeStoryListViewModel() -> StoryListViewModel {
        return StoryListViewModel(storyRepository: storyRepository)
    }
}
