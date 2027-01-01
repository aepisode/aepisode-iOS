//
//  SampleStoryViewingRepository.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import Foundation
import os

// TODO(#51): 감상 기록 API를 연결할 때 샘플 저장소와 실패 재현 실행 인자를 지운다.
actor SampleStoryViewingRepository: StoryViewingRepository {
    struct Record: Equatable, Sendable {
        let storyID: String
        let firstChoiceID: StoryChoiceID
        var isCompleted = false
    }

    private(set) var records: [String: Record] = [:]
    private var remainingFirstChoiceFailures: Int
    private var remainingCompletionFailures: Int
    private let logger = Logger(subsystem: "com.aepisode.app", category: "sample-viewing")

    init(defaults: UserDefaults = .standard) {
        remainingFirstChoiceFailures = defaults.integer(forKey: "storyFirstChoiceSaveFailures")
        remainingCompletionFailures = defaults.integer(forKey: "storyCompletionSaveFailures")
    }

    func saveFirstChoice(storyID: String, choiceID: StoryChoiceID) async throws -> String {
        guard remainingFirstChoiceFailures <= 0 else {
            remainingFirstChoiceFailures -= 1
            logger.notice("Simulated first choice save failure")
            throw AppError.connectionFailed
        }
        let viewingID = UUID().uuidString
        records[viewingID] = Record(storyID: storyID, firstChoiceID: choiceID)
        logger.notice("Saved sample first choice \(choiceID.rawValue, privacy: .public)")
        return viewingID
    }

    func saveCompletion(viewingID: String) async throws {
        guard var record = records[viewingID] else {
            throw AppError.invalidRequest
        }
        guard !record.isCompleted else {
            return
        }
        guard remainingCompletionFailures <= 0 else {
            remainingCompletionFailures -= 1
            logger.notice("Simulated completion save failure")
            throw AppError.connectionFailed
        }
        record.isCompleted = true
        records[viewingID] = record
        logger.notice("Saved sample viewing completion")
    }
}
