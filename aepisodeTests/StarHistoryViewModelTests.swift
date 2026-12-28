//
//  StarHistoryViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode
import Foundation
import Testing

@MainActor
struct StarHistoryViewModelTests {
    @Test func 내역의_날짜와_시각은_한국_시간으로_보여_준다() throws {
        let viewModel = try StarHistoryViewModel(
            remainingStars: 1,
            transactions: [
                StarTransaction(
                    id: "use",
                    kind: .use,
                    amount: -1,
                    occurredAt: Date("2026-12-27T14:59:00Z", strategy: .iso8601),
                ),
            ],
            now: Date("2026-12-27T15:00:00Z", strategy: .iso8601),
            calendar: StarTransaction.resetCalendar,
        )

        #expect(viewModel.rows.map(\.time) == ["어제  23:59"])
    }

    @Test func 내역을_최신순으로_정렬해_종류별_제목과_부호_있는_개수를_보여_준다() throws {
        let now = try Date("2026-12-28T21:00:00+09:00", strategy: .iso8601)
        let yesterday = try Date("2026-12-27T20:10:00+09:00", strategy: .iso8601)
        let viewModel = StarHistoryViewModel(
            remainingStars: 1,
            transactions: [
                StarTransaction(id: "story", kind: .use, amount: -1, occurredAt: yesterday, storyTitle: "칫솔"),
                StarTransaction(id: "grant", kind: .dailyGrant, amount: 1, occurredAt: now.addingTimeInterval(-300)),
                StarTransaction(id: "use", kind: .use, amount: -1, occurredAt: now.addingTimeInterval(-200)),
                StarTransaction(id: "refund", kind: .refund, amount: 1, occurredAt: now.addingTimeInterval(-100)),
            ],
            now: now,
            calendar: StarTransaction.resetCalendar,
        )

        #expect(viewModel.rows.map(\.title) == ["제작 실패로 반환", "동화 제작 시작", "오늘의 별 지급", "칫솔"])
        #expect(viewModel.rows.map(\.amount) == ["+1개", "-1개", "+1개", "-1개"])
        #expect(viewModel.rows.last?.time == "어제  20:10")
    }
}
