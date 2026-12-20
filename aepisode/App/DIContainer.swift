//
//  DIContainer.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

final class DIContainer: ViewModelFactory {
    // TODO: 저장할 테이블이 아직 없어 쓰는 곳이 없다. 동화 저장 기능을 만들 때 Repository에 넘긴다.
    private let database: AppDatabase
    private let storyRepository: any StoryRepository

    init(
        database: AppDatabase = .live(),
        storyRepository: any StoryRepository = SampleStoryRepository(),
    ) {
        self.database = database
        self.storyRepository = storyRepository
    }

    func makeStoryListViewModel() -> StoryListViewModel {
        return StoryListViewModel(storyRepository: storyRepository)
    }
}
