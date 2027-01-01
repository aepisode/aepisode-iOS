//
//  StoryScriptRepository.swift
//  aepisode
//
//  Created by sieon on 12/30/26.
//

nonisolated protocol StoryScriptRepository: Sendable {
    func generateScript(worry: String, isRewrite: Bool) async throws -> StoryScript
}
