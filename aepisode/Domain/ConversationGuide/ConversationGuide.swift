//
//  ConversationGuide.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation

nonisolated struct ConversationGuide: Identifiable, Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case praise
        case listening
    }

    let id: String
    let storyTitle: String
    let viewedAt: Date
    let firstChoice: String
    let kind: Kind
    /// 첫 번째가 먼저 물어볼 질문이고, 나머지는 이어서 묻는 질문이다. 비어 있지 않다.
    let questions: [String]
    let activity: String

    /// 감상 기록은 한국 시간으로 날짜를 나누고 시각을 표시한다.
    static var dayCalendar: Calendar {
        return .korea
    }
}
