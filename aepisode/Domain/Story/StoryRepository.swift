//
//  StoryRepository.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

nonisolated protocol StoryRepository: Sendable {
    /// 만든 동화를 최신순으로 돌려준다.
    func fetchStories() async throws -> [Story]
    func fetchRecommendedStories() async throws -> [Story]
}
