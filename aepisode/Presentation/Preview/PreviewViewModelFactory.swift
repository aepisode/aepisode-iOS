//
//  PreviewViewModelFactory.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import Foundation

/// #Preview는 Release에서도 컴파일되므로 #if DEBUG로 감싸면 Release 빌드가 실패한다.
struct PreviewViewModelFactory: ViewModelFactory {
    var emptyStories = false
    var failsTerms = false
    let marketingConsentViewModel = MarketingConsentViewModel.preview(isOn: false)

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
        return .preview(story: story)
    }

    func makeStoryCreationViewModel() -> StoryCreationViewModel {
        return StoryCreationViewModel(scriptRepository: PreviewStoryScriptRepository())
    }

    func makeTermsAndConsentViewModel() -> TermsAndConsentViewModel {
        return TermsAndConsentViewModel(termsRepository: PreviewTermsRepository(fails: failsTerms))
    }

    func makeSupportContactViewModel() -> SupportContactViewModel {
        return .preview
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

private nonisolated struct PreviewStoryScriptRepository: StoryScriptRepository {
    func generateScript(worry: String, isRewrite: Bool) async throws -> StoryScript {
        return isRewrite ? .previewRewritten : .preview
    }
}

private nonisolated struct PreviewMarketingConsentRepository: MarketingConsentRepository {
    let isAgreed: Bool

    func fetchConsent() async throws -> Bool {
        return isAgreed
    }

    func updateConsent(_: Bool) async throws {}
}

private nonisolated struct PreviewTermsRepository: TermsRepository {
    let fails: Bool

    func fetchTerms() async throws -> [TermsDocument] {
        guard !fails else {
            throw AppError.connectionFailed
        }
        let url = URL(string: "https://example.com")!
        return [
            TermsDocument(kind: .service, title: "서비스 이용약관", isRequired: true, detailURL: url),
            TermsDocument(kind: .marketing, title: "마케팅 정보 수신", isRequired: false, detailURL: url),
            TermsDocument(kind: .privacyPolicy, title: "개인정보 처리방침", isRequired: false, detailURL: url),
        ]
    }
}

private struct PreviewMarketingConsentCache: MarketingConsentCache {
    let isAgreed: Bool

    func load() -> Bool? {
        return isAgreed
    }

    func save(_: Bool) {}
}

extension MarketingConsentViewModel {
    static func preview(isOn: Bool) -> MarketingConsentViewModel {
        return MarketingConsentViewModel(
            repository: PreviewMarketingConsentRepository(isAgreed: isOn),
            cache: PreviewMarketingConsentCache(isAgreed: isOn),
        )
    }
}

extension SupportContactViewModel {
    static var preview: SupportContactViewModel {
        return SupportContactViewModel(email: "support@example.com")
    }
}

extension Story {
    nonisolated static let preview = Story(id: "preview", title: "아름이와 속삭이는 칫솔", topic: "양치 습관")
}

extension StoryScript {
    nonisolated static let preview = StoryScript(
        title: "아름이와 속삭이는 칫솔",
        body: "자기 전, 아름이는 달콤한 과자를 먹었어요.\n칫솔이 속삭였어요. “우리 같이 이를 닦을까?”",
        desirableEnding: .init(choice: "이를 닦고 자면", result: "개운한 기분으로 편안히 잠들어요."),
        undesirableEnding: .init(choice: "그냥 잠들면", result: "이 사이에 낀 과자가 자꾸 신경 쓰여요."),
    )

    nonisolated static let previewRewritten = StoryScript(
        title: "칫솔 요정의 초대",
        body: "아름이가 이불에 쏙 들어가자 작은 칫솔 요정이 나타났어요. “함께 거품 구름을 만들어 볼까?”",
        desirableEnding: .init(choice: "이를 닦으면", result: "입안이 개운해져요."),
        undesirableEnding: .init(choice: "그냥 자면", result: "과자 조각이 자꾸 신경 쓰여요."),
    )
}
