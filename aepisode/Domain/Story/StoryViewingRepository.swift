//
//  StoryViewingRepository.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

nonisolated protocol StoryViewingRepository: Sendable {
    func saveFirstChoice(storyID: String, choiceID: StoryChoiceID) async throws -> String
    func saveCompletion(viewingID: String) async throws
}
