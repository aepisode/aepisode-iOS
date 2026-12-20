//
//  StoryRepository.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

nonisolated protocol StoryRepository: Sendable {
    func fetchStories() async throws -> [Story]
}
