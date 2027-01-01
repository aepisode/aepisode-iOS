//
//  MarketingConsentStorageTests.swift
//  aepisodeTests
//
//  Created by 성환 on 1/1/27.
//

@testable import aepisode
import Foundation
import Testing

@MainActor
struct MarketingConsentStorageTests {
    @Test func 확인한_적이_없으면_nil이고_저장하면_앱을_다시_켜도_같은_값을_준다() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        #expect(UserDefaultsMarketingConsentCache(defaults: defaults).load() == nil)

        for value in [true, false] {
            UserDefaultsMarketingConsentCache(defaults: defaults).save(value)
            #expect(UserDefaultsMarketingConsentCache(defaults: defaults).load() == value)
        }
    }

    @Test func 샘플_저장소는_바꾼_값을_앱을_다시_켜도_유지한다() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let repository = SampleMarketingConsentRepository(defaults: defaults)
        #expect(try await repository.fetchConsent() == false)

        try await repository.updateConsent(true)

        #expect(try await SampleMarketingConsentRepository(defaults: defaults).fetchConsent())
    }

    @Test func 샘플_저장소는_설정한_횟수만큼_실패하며_값을_바꾸지_않는다() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(2, forKey: "marketingConsentFetchFailures")
        defaults.set(1, forKey: "marketingConsentUpdateFailures")
        let repository = SampleMarketingConsentRepository(defaults: defaults)

        for _ in 0 ..< 2 {
            await #expect(throws: AppError.connectionFailed) {
                try await repository.fetchConsent()
            }
        }
        await #expect(throws: AppError.connectionFailed) {
            try await repository.updateConsent(true)
        }
        #expect(try await repository.fetchConsent() == false)

        try await repository.updateConsent(true)
        #expect(try await repository.fetchConsent())
    }

    private func makeDefaults() throws -> (UserDefaults, String) {
        let suiteName = "MarketingConsentStorageTests.\(UUID())"
        return try (#require(UserDefaults(suiteName: suiteName)), suiteName)
    }
}
