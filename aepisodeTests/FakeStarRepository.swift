//
//  FakeStarRepository.swift
//  aepisodeTests
//
//  Created by 성환 on 1/2/27.
//

@testable import aepisode

@MainActor
final class FakeStarRepository: StarRepository {
    var balance = 1
    var history = StarHistory(balance: 1, transactions: [])
    var remainingBalanceFailures = 0
    var remainingHistoryFailures = 0
    /// 한 번 부르면 지운다. 남겨 두면 콜백 안에서 다시 요청할 때 끝없이 반복된다.
    var onFetchBalance: (() async throws -> Void)?
    private(set) var balanceFetchCount = 0
    private(set) var historyFetchCount = 0

    @MainActor func fetchBalance() async throws -> Int {
        balanceFetchCount += 1
        let balance = balance
        let callback = onFetchBalance
        onFetchBalance = nil
        try await callback?()
        guard remainingBalanceFailures == 0 else {
            remainingBalanceFailures -= 1
            throw FakeError()
        }
        return balance
    }

    @MainActor func fetchHistory() async throws -> StarHistory {
        historyFetchCount += 1
        guard remainingHistoryFailures == 0 else {
            remainingHistoryFailures -= 1
            throw FakeError()
        }
        return history
    }
}
