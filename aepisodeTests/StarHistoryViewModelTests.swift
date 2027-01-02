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
    private let repository = FakeStarRepository()

    @Test func 내역의_날짜와_시각은_한국_시간으로_보여_준다() async throws {
        let now = try Date("2026-12-27T15:00:00Z", strategy: .iso8601)
        repository.history = try StarHistory(balance: 1, transactions: [
            StarTransaction(
                id: "use",
                kind: .use,
                amount: -1,
                occurredAt: Date("2026-12-27T14:59:00Z", strategy: .iso8601),
            ),
        ])
        let viewModel = makeViewModel(now: { now })

        await viewModel.load()

        #expect(viewModel.rows?.map(\.time) == ["어제  23:59"])
    }

    @Test func 내역을_최신순으로_정렬해_종류별_제목과_부호_있는_개수를_보여_준다() async throws {
        let now = try Date("2026-12-28T21:00:00+09:00", strategy: .iso8601)
        let yesterday = try Date("2026-12-27T20:10:00+09:00", strategy: .iso8601)
        repository.history = StarHistory(balance: 1, transactions: [
            StarTransaction(id: "story", kind: .use, amount: -1, occurredAt: yesterday, storyTitle: "칫솔"),
            StarTransaction(id: "grant", kind: .dailyGrant, amount: 1, occurredAt: now.addingTimeInterval(-300)),
            StarTransaction(id: "use", kind: .use, amount: -1, occurredAt: now.addingTimeInterval(-200)),
            StarTransaction(id: "refund", kind: .refund, amount: 1, occurredAt: now.addingTimeInterval(-100)),
        ])
        let viewModel = makeViewModel(now: { now })

        await viewModel.load()

        #expect(viewModel.rows?.map(\.title) == ["제작 실패로 반환", "동화 제작 시작", "오늘의 별 지급", "칫솔"])
        #expect(viewModel.rows?.map(\.amount) == ["+1개", "-1개", "+1개", "-1개"])
        #expect(viewModel.rows?.last?.time == "어제  20:10")
    }

    @Test func 첫_조회에_실패하면_실패를_알리고_다시_시도하면_빈_내역과_남은_별을_보여_준다() async {
        repository.remainingHistoryFailures = 1
        repository.history = StarHistory(balance: 0, transactions: [])
        let viewModel = makeViewModel()
        #expect(viewModel.state == .loading)

        await viewModel.load()
        #expect(viewModel.state == .failed)

        await viewModel.load()
        #expect(viewModel.state == .loaded([]))
        #expect(viewModel.remainingStarsTitle == "★   오늘 남은 별 0개")
    }

    @Test func 날이_바뀐_뒤_다시_조회하다_실패해도_내역을_유지하고_날짜_표시를_고친다() async throws {
        var now = try Date("2026-12-28T23:59:00+09:00", strategy: .iso8601)
        repository.history = StarHistory(balance: 0, transactions: [
            StarTransaction(id: "use", kind: .use, amount: -1, occurredAt: now),
        ])
        let viewModel = makeViewModel(now: { now })
        await viewModel.load()
        #expect(viewModel.rows?.map(\.time) == ["오늘  23:59"])

        now = try Date("2026-12-29T00:01:00+09:00", strategy: .iso8601)
        repository.remainingHistoryFailures = 1
        await viewModel.load()

        #expect(viewModel.rows?.map(\.time) == ["어제  23:59"])
        #expect(repository.historyFetchCount == 2)
    }

    @Test func 다시_조회하면_새_내역과_남은_별로_바꾼다() async {
        let grant = StarTransaction(id: "grant", kind: .dailyGrant, amount: 1, occurredAt: .now)
        repository.history = StarHistory(balance: 1, transactions: [grant])
        let viewModel = makeViewModel()
        await viewModel.load()

        let use = StarTransaction(id: "use", kind: .use, amount: -1, occurredAt: grant.occurredAt.addingTimeInterval(1))
        repository.history = StarHistory(balance: 0, transactions: [use, grant])
        await viewModel.load()

        #expect(viewModel.rows?.map(\.id) == ["use", "grant"])
        #expect(viewModel.remainingStarsTitle == "★   오늘 남은 별 0개")
    }

    @Test func 화면을_나가_취소된_조회는_실패로_보여_주지_않는다() async {
        repository.remainingHistoryFailures = 1
        let viewModel = makeViewModel()
        let task = Task { await viewModel.load() }

        task.cancel()
        await task.value

        #expect(viewModel.state == .loading)
    }

    private func makeViewModel(now: @escaping () -> Date = { .now }) -> StarHistoryViewModel {
        return StarHistoryViewModel(starStore: StarStore(repository: repository), now: now)
    }
}

private extension StarHistoryViewModel {
    var rows: [Row]? {
        guard case let .loaded(rows) = state else {
            return nil
        }
        return rows
    }
}
