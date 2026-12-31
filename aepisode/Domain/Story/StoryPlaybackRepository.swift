//
//  StoryPlaybackRepository.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

nonisolated protocol StoryPlaybackRepository: Sendable {
    func fetchPlayback(storyID: String) async throws -> StoryPlayback
}
