//
//  ConversationGuideListViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation
import Observation

@Observable
final class ConversationGuideListViewModel {
    struct Section: Identifiable, Equatable {
        let id: RelativeDay
        var rows: [Row]
    }

    struct Row: Identifiable, Equatable {
        let guide: ConversationGuide
        let choice: String
        let caption: String
        let question: String

        var id: String {
            return guide.id
        }
    }

    let sections: [Section]
    let unviewedStory: Story?

    init(guides: [ConversationGuide], unviewedStory: Story?, now: Date, calendar: Calendar) {
        var sections: [Section] = []
        for guide in guides.sorted(by: { $0.viewedAt > $1.viewedAt }) {
            let day = RelativeDay(of: guide.viewedAt, now: now, calendar: calendar)
            let row = Row(
                guide: guide,
                choice: "“\(guide.firstChoice)”",
                caption: "\(guide.storyTitle)   \(calendar.clockText(for: guide.viewedAt))",
                question: "“\(guide.questions.first ?? "")”",
            )
            if sections.last?.id == day {
                sections[sections.count - 1].rows.append(row)
            } else {
                sections.append(Section(id: day, rows: [row]))
            }
        }
        self.sections = sections
        self.unviewedStory = unviewedStory
    }
}
