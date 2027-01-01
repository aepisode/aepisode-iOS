//
//  FakeStoryProductionRepository.swift
//  aepisodeTests
//
//  Created by sieon on 1/1/27.
//

@testable import aepisode

/// 정해 둔 제작과 대본을 돌려주고 받은 요청을 기록한다.
actor FakeStoryProductionRepository: StoryProductionRepository {
    /// 보관은 끝난 시점, 접수는 요청받은 시점에 기록한다.
    enum Event: Equatable {
        case savedNewDraft
        case updatedDraft
        case requestedProduction
    }

    var requestError: FakeError?
    var fetchError: FakeError?
    var saveError: FakeError?
    var production: StoryProduction?
    private(set) var draft: StoryDraft?
    private(set) var requestedDrafts: [StoryDraft] = []
    private(set) var savedDrafts: [StoryDraft] = []
    private(set) var updatedDrafts: [StoryDraft] = []
    private(set) var events: [Event] = []
    private let requestGate: DraftGate?
    private let saveGate: DraftGate?

    init(
        production: StoryProduction? = nil,
        draft: StoryDraft? = nil,
        requestGate: DraftGate? = nil,
        saveGate: DraftGate? = nil,
    ) {
        self.production = production
        self.draft = draft
        self.requestGate = requestGate
        self.saveGate = saveGate
    }

    func setErrors(request: FakeError? = nil, fetch: FakeError? = nil, save: FakeError? = nil) {
        requestError = request
        fetchError = fetch
        saveError = save
    }

    func setProduction(_ production: StoryProduction?) {
        self.production = production
    }

    func requestProduction(of draft: StoryDraft) async throws -> StoryProduction {
        requestedDrafts.append(draft)
        events.append(.requestedProduction)
        await requestGate?.signalStartAndWait()
        if let requestError {
            throw requestError
        }
        let production = StoryProduction(draft: draft, status: .inProgress(.started))
        self.production = production
        return production
    }

    func fetchLatestProduction() async throws -> StoryProduction? {
        if let fetchError {
            throw fetchError
        }
        return production
    }

    func saveNewDraft(_ draft: StoryDraft) async throws {
        await saveGate?.signalStartAndWait()
        if let saveError {
            throw saveError
        }
        savedDrafts.append(draft)
        events.append(.savedNewDraft)
    }

    func updateDraft(_ draft: StoryDraft) async throws {
        if let saveError {
            throw saveError
        }
        updatedDrafts.append(draft)
        events.append(.updatedDraft)
    }

    func fetchDraft() async throws -> StoryDraft? {
        if let fetchError {
            throw fetchError
        }
        return draft
    }
}
