//
//  ViewModelFactory.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

/// Presentation은 App을 참조할 수 없으므로, DIContainer가 이 프로토콜을 구현해 ViewModel을 넘긴다.
protocol ViewModelFactory {
    var marketingConsentViewModel: MarketingConsentViewModel { get }

    func makeMainViewModel() -> MainViewModel
    func makeStoryListViewModel(initialTab: StoryListTab) -> StoryListViewModel
    func makeConversationGuideListViewModel() -> ConversationGuideListViewModel
    func makeConversationGuideDetailViewModel(guide: ConversationGuide) -> ConversationGuideDetailViewModel
    func makeStarHistoryViewModel() -> StarHistoryViewModel
    func makeStoryPlayerViewModel(story: Story) -> StoryPlayerViewModel
    func makeStoryCreationViewModel() -> StoryCreationViewModel
    func makeTermsAndConsentViewModel() -> TermsAndConsentViewModel
    func makeSupportContactViewModel() -> SupportContactViewModel
}
