//
//  FakeStoryRepository.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode

struct FakeError: Error {}

struct FakeStoryRepository: StoryRepository {
    var onFetchRecommended: @Sendable () async throws -> [Story] = { [] }
    let onFetch: @Sendable () async throws -> [Story]

    func fetchStories() async throws -> [Story] {
        return try await onFetch()
    }

    func fetchRecommendedStories() async throws -> [Story] {
        return try await onFetchRecommended()
    }
}

actor ResponseQueue {
    private var responses: [Result<[Story], FakeError>]

    init(_ responses: [Result<[Story], FakeError>]) {
        self.responses = responses
    }

    func next() throws -> [Story] {
        return try responses.removeFirst().get()
    }
}
