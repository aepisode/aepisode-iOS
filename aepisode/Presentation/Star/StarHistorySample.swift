//
//  StarHistorySample.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation

// TODO(#48): 남은 별과 사용 내역을 실제로 조회하면 이 파일의 샘플 값을 지운다. 남은 별은 홈의 샘플 값과 같게 둔다.
extension StarHistoryViewModel {
    static func sample(
        now: Date = .now,
        calendar: Calendar = StarTransaction.resetCalendar,
    ) -> StarHistoryViewModel {
        func occurredAt(daysAgo: Int, hour: Int, minute: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }
        return StarHistoryViewModel(
            remainingStars: 1,
            transactions: [
                StarTransaction(
                    id: "star-1",
                    kind: .refund,
                    amount: 1,
                    occurredAt: occurredAt(daysAgo: 0, hour: 18, minute: 43),
                ),
                StarTransaction(
                    id: "star-2",
                    kind: .use,
                    amount: -1,
                    occurredAt: occurredAt(daysAgo: 0, hour: 18, minute: 40),
                ),
                StarTransaction(
                    id: "star-3",
                    kind: .dailyGrant,
                    amount: 1,
                    occurredAt: occurredAt(daysAgo: 0, hour: 0, minute: 0),
                ),
                StarTransaction(
                    id: "star-4",
                    kind: .use,
                    amount: -1,
                    occurredAt: occurredAt(daysAgo: 1, hour: 20, minute: 10),
                    storyTitle: "아름이와 속삭이는 칫솔",
                ),
            ],
            now: now,
            calendar: calendar,
        )
    }
}
