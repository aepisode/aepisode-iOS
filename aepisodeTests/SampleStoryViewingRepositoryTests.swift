//
//  SampleStoryViewingRepositoryTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/31/26.
//

@testable import aepisode
import Foundation
import Testing

struct SampleStoryViewingRepositoryTests {
    @Test func 같은_동화도_감상마다_새_기록을_만들고_지목한_기록만_완독으로_바꾼다() async throws {
        let repository = SampleStoryViewingRepository()
        let first = try await repository.saveFirstChoice(storyID: "story", choiceID: .a)
        let second = try await repository.saveFirstChoice(storyID: "story", choiceID: .b)
        #expect(first != second)

        try await repository.saveCompletion(viewingID: first)
        try await repository.saveCompletion(viewingID: first)

        let records = await repository.records
        #expect(records == [
            first: .init(storyID: "story", firstChoiceID: .a, isCompleted: true),
            second: .init(storyID: "story", firstChoiceID: .b, isCompleted: false),
        ])
    }

    @Test func 설정한_횟수만큼_각_저장에_실패하며_기록을_바꾸지_않는다() async throws {
        let suiteName = "SampleStoryViewingRepositoryTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(2, forKey: "storyFirstChoiceSaveFailures")
        defaults.set(1, forKey: "storyCompletionSaveFailures")
        let repository = SampleStoryViewingRepository(defaults: defaults)

        for choiceID in [StoryChoiceID.a, .b] {
            await #expect(throws: AppError.connectionFailed) {
                try await repository.saveFirstChoice(storyID: "story", choiceID: choiceID)
            }
        }
        #expect(await repository.records.isEmpty)

        let viewingID = try await repository.saveFirstChoice(storyID: "story", choiceID: .b)
        await #expect(throws: AppError.connectionFailed) {
            try await repository.saveCompletion(viewingID: viewingID)
        }
        #expect(await repository.records[viewingID]?.isCompleted == false)

        try await repository.saveCompletion(viewingID: viewingID)
        #expect(await repository.records[viewingID]?.isCompleted == true)
    }
}
