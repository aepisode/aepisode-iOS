//
//  ConversationGuideSample.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation

// TODO(#48): 감상 기록을 실제로 조회하면 이 파일의 샘플 값을 지운다.
extension ConversationGuideListViewModel {
    static func sample(
        now: Date = .now,
        calendar: Calendar = ConversationGuide.dayCalendar,
    ) -> ConversationGuideListViewModel {
        return ConversationGuideListViewModel(
            guides: [ConversationGuide].samples(now: now, calendar: calendar),
            unviewedStory: Story(id: "my-2", title: "사뿐사뿐 구름 신발", topic: "집에서 걷기"),
            now: now,
            calendar: calendar,
        )
    }
}

extension [ConversationGuide] {
    static func samples(now: Date, calendar: Calendar) -> [ConversationGuide] {
        func viewedAt(daysAgo: Int, hour: Int, minute: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }
        func listening(id: String, viewedAt: Date) -> ConversationGuide {
            return ConversationGuide(
                id: id,
                storyTitle: "아름이와 속삭이는 칫솔",
                viewedAt: viewedAt,
                firstChoice: "그냥 잘래요",
                kind: .listening,
                questions: ["바로 눕고 싶을 만큼 졸렸어?", "이를 닦기가 싫었던 이유가 있을까?"],
                activity: "칫솔을 두 개 보여 주고 아이가 오늘 쓸 칫솔을 직접 골라 보게 해 주세요.",
            )
        }
        return [
            ConversationGuide(
                id: "guide-1",
                storyTitle: "아름이와 속삭이는 칫솔",
                viewedAt: viewedAt(daysAgo: 0, hour: 20, minute: 10),
                firstChoice: "이를 닦고 잘래요",
                kind: .praise,
                questions: ["이를 닦고 나니까 어디가 가장 개운했어?"],
                activity: "아이가 스스로 칫솔을 꺼낸 순간을 짚어 칭찬하고 함께 이를 닦아요.",
            ),
            listening(id: "guide-2", viewedAt: viewedAt(daysAgo: 1, hour: 19, minute: 40)),
            listening(id: "guide-3", viewedAt: viewedAt(daysAgo: 2, hour: 18, minute: 20)),
        ]
    }
}
