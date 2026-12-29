//
//  ConversationGuideDetailViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation
import Observation

@Observable
final class ConversationGuideDetailViewModel {
    let kind: ConversationGuide.Kind
    let badge: String
    let storyTitle: String
    let choiceLine: String
    let question: String
    let activity: String

    init(guide: ConversationGuide, now: Date = .now, calendar: Calendar = ConversationGuide.dayCalendar) {
        let day = RelativeDay(of: guide.viewedAt, now: now, calendar: calendar)
        kind = guide.kind
        badge = switch guide.kind {
        case .praise: "선택을 칭찬하기"
        case .listening: "마음부터 듣기"
        }
        storyTitle = guide.storyTitle
        choiceLine = "\(day.title) \(calendar.clockText(for: guide.viewedAt))   첫 선택  “\(guide.firstChoice)”"
        question = "“\(guide.questions.joined(separator: " "))”"
        activity = guide.activity
    }
}
