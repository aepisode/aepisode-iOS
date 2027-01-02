//
//  StarStoreTests.swift
//  aepisodeTests
//
//  Created by 성환 on 1/2/27.
//

@testable import aepisode
import Foundation
import Testing

@MainActor
struct StarStoreTests {
    private let repository = FakeStarRepository()

    @Test func 조회하는_동안_다른_화면이_열리거나_다시_들어와도_한_번만_조회한다() async {
        let store = StarStore(repository: repository)
        var secondLoad: Task<Void, Never>?
        repository.onFetchBalance = {
            var hasStarted = false
            secondLoad = Task {
                hasStarted = true
                await store.loadIfNeeded()
            }
            while !hasStarted {
                await Task.yield()
            }
        }

        await store.loadIfNeeded()
        await secondLoad?.value
        await store.loadIfNeeded()

        #expect(store.state == .loaded(1))
        #expect(repository.balanceFetchCount == 1)
    }

    @Test func 한국_시간_자정이_지난_뒤_들어오면_다시_조회한다() async throws {
        var now = try Date("2026-12-28T23:59:59+09:00", strategy: .iso8601)
        repository.balance = 0
        let store = StarStore(repository: repository, now: { now })
        await store.loadIfNeeded()

        now = try Date("2026-12-29T00:00:00+09:00", strategy: .iso8601)
        repository.balance = 1
        await store.loadIfNeeded()

        #expect(store.balance == 1)
        #expect(repository.balanceFetchCount == 2)
    }

    @Test func 첫_조회에_실패하면_다음에_들어올_때_다시_조회한다() async {
        repository.remainingBalanceFailures = 1
        let store = StarStore(repository: repository)

        await store.loadIfNeeded()
        #expect(store.state == .failed)

        await store.loadIfNeeded()
        #expect(store.state == .loaded(1))
    }

    @Test func 다시_조회하다_실패하면_받아_둔_개수를_유지하고_다음에_들어올_때_다시_조회한다() async {
        let store = StarStore(repository: repository)
        await store.loadIfNeeded()

        repository.balance = 0
        repository.remainingBalanceFailures = 1
        await store.refresh()
        #expect(store.state == .loaded(1))

        await store.loadIfNeeded()
        #expect(store.state == .loaded(0))
    }

    @Test func 내역_응답의_개수를_함께_반영해_따로_조회하지_않는다() async throws {
        repository.history = StarHistory(balance: 2, transactions: [])
        let store = StarStore(repository: repository)

        _ = try await store.fetchHistory()
        await store.loadIfNeeded()

        #expect(store.balance == 2)
        #expect(repository.balanceFetchCount == 0)
    }

    @Test func 먼저_시작한_개수_조회가_늦게_끝나도_나중에_받은_내역의_개수를_유지한다() async {
        repository.balance = 1
        repository.history = StarHistory(balance: 0, transactions: [])
        let store = StarStore(repository: repository)
        repository.onFetchBalance = { _ = try await store.fetchHistory() }

        await store.refresh()

        #expect(store.balance == 0)
    }

    @Test func 먼저_시작한_조회가_늦게_실패해도_최신_개수가_있으면_다시_조회하지_않는다() async {
        repository.history = StarHistory(balance: 0, transactions: [])
        let store = StarStore(repository: repository)
        repository.onFetchBalance = {
            _ = try await store.fetchHistory()
            throw FakeError()
        }

        await store.refresh()
        await store.loadIfNeeded()

        #expect(store.state == .loaded(0))
        #expect(repository.balanceFetchCount == 1)
    }

    @Test func 나중에_시작한_조회가_실패하면_먼저_시작한_조회가_성공해도_다음에_다시_조회한다() async {
        repository.remainingHistoryFailures = 1
        let store = StarStore(repository: repository)
        repository.onFetchBalance = { _ = try? await store.fetchHistory() }

        await store.refresh()
        #expect(store.state == .loaded(1))

        repository.balance = 0
        await store.loadIfNeeded()
        #expect(store.state == .loaded(0))
        #expect(repository.balanceFetchCount == 2)
    }

    @Test func 조회를_시작한_화면을_나가도_조회를_마친다() async {
        repository.onFetchBalance = { try Task.checkCancellation() }
        let store = StarStore(repository: repository)
        let screenTask = Task { await store.loadIfNeeded() }

        screenTask.cancel()
        await screenTask.value

        #expect(store.state == .loaded(1))
    }
}
