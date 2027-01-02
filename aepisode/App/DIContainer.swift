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
    private let termsRepository: any TermsRepository
    let marketingConsentViewModel: MarketingConsentViewModel

    init(
        database: AppDatabase = .live(),
        apiClient: APIClient = APIClient(baseURL: APIConfiguration.baseURL()),
        storyRepository: any StoryRepository = SampleStoryRepository(),
        storyPlaybackRepository: any StoryPlaybackRepository = SampleStoryPlaybackRepository(),
        storyViewingRepository: any StoryViewingRepository = SampleStoryViewingRepository(),
        storyScriptRepository: any StoryScriptRepository = SampleStoryScriptRepository(),
        marketingConsentRepository: any MarketingConsentRepository = SampleMarketingConsentRepository(),
        marketingConsentCache: any MarketingConsentCache = UserDefaultsMarketingConsentCache(),
        termsRepository: any TermsRepository = SampleTermsRepository(),
    ) {
        self.database = database
        self.apiClient = apiClient
        self.storyRepository = storyRepository
        self.storyPlaybackRepository = storyPlaybackRepository
        self.storyViewingRepository = storyViewingRepository
        self.storyScriptRepository = storyScriptRepository
        self.termsRepository = termsRepository
        marketingConsentViewModel = MarketingConsentViewModel(
            repository: marketingConsentRepository,
            cache: marketingConsentCache,
        )
    }

    func makeMainViewModel() -> MainViewModel {
        return MainViewModel(storyRepository: storyRepository)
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
        return .sample()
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

    func makeTermsAndConsentViewModel() -> TermsAndConsentViewModel {
        return TermsAndConsentViewModel(termsRepository: termsRepository)
    }

    func makeSupportContactViewModel() -> SupportContactViewModel {
        // TODO(#48): 샘플 주소다. 기획에서 문의 메일 주소를 받으면 바꾼다.
        return SupportContactViewModel(email: "support@example.com")
    }
}
