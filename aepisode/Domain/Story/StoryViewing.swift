//
//  StoryViewing.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

struct StoryViewing {
    private let storyID: String
    private let repository: any StoryViewingRepository
    private var firstChoiceSave: Task<String?, Never>?
    private var completionRequested = false

    init(storyID: String, repository: any StoryViewingRepository) {
        self.storyID = storyID
        self.repository = repository
    }

    mutating func reset() {
        firstChoiceSave = nil
        completionRequested = false
    }

    mutating func saveFirstChoice(_ choiceID: StoryChoiceID) {
        guard firstChoiceSave == nil else {
            return
        }
        // TODO(#51): 감상 기록 저장 실패를 다시 보낼 시점과 방법을 서버와 정한다.
        firstChoiceSave = Task { [repository, storyID] in
            return try? await repository.saveFirstChoice(storyID: storyID, choiceID: choiceID)
        }
    }

    mutating func saveCompletion() {
        guard let firstChoiceSave, !completionRequested else {
            return
        }
        completionRequested = true
        Task { [repository] in
            guard let viewingID = await firstChoiceSave.value else {
                return
            }
            try? await repository.saveCompletion(viewingID: viewingID)
        }
    }
}
