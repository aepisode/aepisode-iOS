//
//  StoryListTab.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

enum StoryListTab: CaseIterable, Hashable {
    case myStories
    case recommended

    var title: String {
        switch self {
        case .myStories:
            return "내 동화"
        case .recommended:
            return "추천 동화"
        }
    }
}
