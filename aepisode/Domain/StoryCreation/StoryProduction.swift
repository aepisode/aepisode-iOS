//
//  StoryProduction.swift
//  aepisode
//
//  Created by sieon on 1/1/27.
//

nonisolated struct StoryProduction: Equatable, Sendable {
    nonisolated enum Status: Equatable, Sendable {
        case inProgress(StoryCreationFlow.ProductionStage)
        case completed
        case failed
    }

    let draft: StoryDraft
    let status: Status
}
