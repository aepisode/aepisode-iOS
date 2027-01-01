//
//  SampleChildRepositoryTests.swift
//  aepisodeTests
//
//  Created by 성환 on 1/1/27.
//

@testable import aepisode
import Foundation
import Testing

struct SampleChildRepositoryTests {
    @Test func 고친_값을_다음_조회에서_돌려준다() async throws {
        let repository = SampleChildRepository()

        #expect(try await repository.updateChild(.sample) == .sample)

        #expect(try await repository.fetchChild() == .sample)
    }

    @Test func 설정한_횟수만큼_실패하며_값을_바꾸지_않는다() async throws {
        let suiteName = "SampleChildRepositoryTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(1, forKey: "childFetchFailures")
        defaults.set(1, forKey: "childUpdateFailures")
        let repository = SampleChildRepository(defaults: defaults)

        await #expect(throws: AppError.connectionFailed) {
            try await repository.fetchChild()
        }
        await #expect(throws: AppError.connectionFailed) {
            try await repository.updateChild(.sample)
        }
        #expect(try await repository.fetchChild() != .sample)

        #expect(try await repository.updateChild(.sample) == .sample)
    }
}
