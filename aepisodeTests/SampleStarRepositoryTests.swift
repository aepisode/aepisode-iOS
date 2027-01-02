//
//  SampleStarRepositoryTests.swift
//  aepisodeTests
//
//  Created by 성환 on 1/2/27.
//

@testable import aepisode
import Foundation
import Testing

struct SampleStarRepositoryTests {
    @Test func 실행_인자로_빈_내역과_실패를_재현한다() async throws {
        let suiteName = "SampleStarRepositoryTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(true, forKey: "emptyStarHistory")
        defaults.set(1, forKey: "starFetchFailures")
        defaults.set(1, forKey: "starHistoryFetchFailures")
        let repository = SampleStarRepository(defaults: defaults)

        await #expect(throws: AppError.connectionFailed) {
            try await repository.fetchBalance()
        }
        await #expect(throws: AppError.connectionFailed) {
            try await repository.fetchHistory()
        }
        let history = try await repository.fetchHistory()
        #expect(history.transactions.isEmpty)
        #expect(try await repository.fetchBalance() == history.balance)
    }
}
