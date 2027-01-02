//
//  DIContainer.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

final class DIContainer: ViewModelFactory {
    // TODO: 저장할 테이블이 아직 없어 쓰는 곳이 없다. 동화 저장 기능을 만들 때 Repository에 넘긴다.
    private let database: AppDatabase
    // TODO: 연동할 서버 API가 아직 없어 쓰는 곳이 없다. 첫 API를 연동할 때 Repository에 넘긴다.
    private let apiClient: APIClient
    private let storyRepository: any StoryRepository
    private let storyPlaybackRepository: any StoryPlaybackRepository
    private let storyViewingRepository: any StoryViewingRepository
    private let narrationAudioSession = NarrationAudioSession()
    private let storyScriptRepository: any StoryScriptRepository
    let childStore: ChildStore
    let starStore: StarStore

    init(
        database: AppDatabase = .live(),
        apiClient: APIClient = APIClient(baseURL: APIConfiguration.baseURL()),
        storyRepository: any StoryRepository = SampleStoryRepository(),
        storyPlaybackRepository: any StoryPlaybackRepository = SampleStoryPlaybackRepository(),
        storyViewingRepository: any StoryViewingRepository = SampleStoryViewingRepository(),
        storyScriptRepository: any StoryScriptRepository = SampleStoryScriptRepository(),
        childRepository: any ChildRepository = SampleChildRepository(),
        starRepository: any StarRepository = SampleStarRepository(),
    ) {
        self.database = database
        self.apiClient = apiClient
        self.storyRepository = storyRepository
        self.storyPlaybackRepository = storyPlaybackRepository
        self.storyViewingRepository = storyViewingRepository
        self.storyScriptRepository = storyScriptRepository
        childStore = ChildStore(repository: childRepository)
        starStore = StarStore(repository: starRepository)
    }

    func makeMainViewModel() -> MainViewModel {
        return MainViewModel(storyRepository: storyRepository, childStore: childStore)
    }

    func makeChildManagementViewModel() -> ChildManagementViewModel {
        return ChildManagementViewModel(childStore: childStore)
    }

    func makeStoryListViewModel(initialTab: StoryListTab) -> StoryListViewModel {
        return StoryListViewModel(storyRepository: storyRepository, initialTab: initialTab)
    }

    func makeConversationGuideListViewModel() -> ConversationGuideListViewModel {
        return .sample()
    }

    func makeConversationGuideDetailViewModel(guide: ConversationGuide) -> ConversationGuideDetailViewModel {
        return ConversationGuideDetailViewModel(guide: guide)
    }

    func makeStarHistoryViewModel() -> StarHistoryViewModel {
        return StarHistoryViewModel(starStore: starStore)
    }

    func makeStoryPlayerViewModel(story: Story) -> StoryPlayerViewModel {
        return StoryPlayerViewModel(
            story: story,
            playbackRepository: storyPlaybackRepository,
            viewingRepository: storyViewingRepository,
            narrationPlayer: AVNarrationPlayer(audioSession: narrationAudioSession),
        )
    }

    func makeStoryCreationViewModel() -> StoryCreationViewModel {
        return StoryCreationViewModel(scriptRepository: storyScriptRepository)
    }
}
