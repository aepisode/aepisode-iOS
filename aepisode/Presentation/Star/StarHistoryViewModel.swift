//
//  StarHistoryViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation
import Observation

@Observable
final class StarHistoryViewModel {
    struct Row: Identifiable, Equatable {
        let id: String
        let title: String
        let time: String
        let amount: String
    }

    let remainingStars: Int
    let rows: [Row]

    init(remainingStars: Int, transactions: [StarTransaction], now: Date, calendar: Calendar) {
        self.remainingStars = remainingStars
        rows = transactions.sorted { $0.occurredAt > $1.occurredAt }.map { transaction in
            let title = switch transaction.kind {
            case .dailyGrant: "오늘의 별 지급"
            case .use: transaction.storyTitle ?? "동화 제작 시작"
            case .refund: "제작 실패로 반환"
            }
            let day = RelativeDay(of: transaction.occurredAt, now: now, calendar: calendar)
            return Row(
                id: transaction.id,
                title: title,
                time: "\(day.title)  \(calendar.clockText(for: transaction.occurredAt))",
                amount: transaction.amount > 0 ? "+\(transaction.amount)개" : "\(transaction.amount)개",
            )
        }
    }
}
