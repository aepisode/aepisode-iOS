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

    /// 오늘·어제는 휴대폰의 시간대로 나눈다.
    static var dayCalendar: Calendar {
        return .gregorian(in: .current)
    }
}
