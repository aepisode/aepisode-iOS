//
//  SampleStoryProductionRepository.swift
//  aepisode
//
//  Created by sieon on 1/1/27.
//

import Foundation

// TODO(#51): 실제 제작 API를 연결할 때 가짜 응답, 실패 재현 실행 인자, 기기에 저장하는 코드를 함께 지운다.
/// 서버가 맡을 대본 보관과 제작 진행을 기기 파일로 흉내 낸다. 상태는 접수 시각부터 지난 시간으로 계산해 앱을 꺼도 진행된다.
actor SampleStoryProductionRepository: StoryProductionRepository {
    enum SampleError: Error {
        case failed
    }

    private let fileURL: URL
    private let delay: Duration
    private let stageDuration: TimeInterval
    private let failsRequest: Bool
    private let failsProduction: Bool
    private let now: @Sendable () -> Date

    init(
        fileURL: URL = .applicationSupportDirectory.appending(path: "SampleStoryProduction/record.json"),
        delay: Duration = .milliseconds(500),
        stageDuration: TimeInterval = 10,
        failsRequest: Bool = UserDefaults.standard.bool(forKey: "failProductionRequest"),
        failsProduction: Bool = UserDefaults.standard.bool(forKey: "failStoryProduction"),
        now: @escaping @Sendable () -> Date = { Date() },
    ) {
        self.fileURL = fileURL
        self.delay = delay
        self.stageDuration = stageDuration
        self.failsRequest = failsRequest
        self.failsProduction = failsProduction
        self.now = now
    }

    func requestProduction(of draft: StoryDraft) async throws -> StoryProduction {
        try await Task.sleep(for: delay)
        guard !failsRequest else {
            throw SampleError.failed
        }
        // 확인과 저장 사이에 await가 없어야 동시에 들어온 요청이 두 번 접수되지 않는다.
        var record = try load()
        if let production = record.production, case .inProgress = status(of: production) {
            return entity(of: production)
        }
        let production = ProductionRecord(draft: DraftRecord(draft), acceptedAt: now(), fails: failsProduction)
        record.draft = production.draft
        record.production = production
        try save(record)
        return entity(of: production)
    }

    func fetchLatestProduction() async throws -> StoryProduction? {
        try await Task.sleep(for: delay)
        return try load().production.map(entity(of:))
    }

    func saveNewDraft(_ draft: StoryDraft) async throws {
        var record = try load()
        record.draft = DraftRecord(draft)
        if let production = record.production, status(of: production).isFinished {
            record.production = nil
        }
        try save(record)
    }

    func updateDraft(_ draft: StoryDraft) async throws {
        var record = try load()
        record.draft = DraftRecord(draft)
        try save(record)
    }

    func fetchDraft() async throws -> StoryDraft? {
        let record = try load()
        if let production = record.production, status(of: production) == .completed {
            return nil
        }
        return record.draft?.entity
    }

    private func entity(of production: ProductionRecord) -> StoryProduction {
        return StoryProduction(draft: production.draft.entity, status: status(of: production))
    }

    private func status(of production: ProductionRecord) -> StoryProduction.Status {
        let elapsed = now().timeIntervalSince(production.acceptedAt)
        if elapsed < stageDuration {
            return .inProgress(.started)
        }
        if production.fails {
            return .failed
        }
        if elapsed < stageDuration * 2 {
            return .inProgress(.delayed)
        }
        if elapsed < stageDuration * 3 {
            return .inProgress(.finishing)
        }
        return .completed
    }

    private func load() throws -> Record {
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch CocoaError.fileReadNoSuchFile {
            return Record()
        }
        // 저장 형식이 바뀌면 예전 기록을 읽지 못한다. 가짜 기록이므로 버리고 새로 시작한다.
        return (try? JSONDecoder().decode(Record.self, from: data)) ?? Record()
    }

    private func save(_ record: Record) throws {
        // 파일은 저장할 때마다 새 파일로 바뀌므로 백업 제외는 폴더에 건다.
        var directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        try directory.setResourceValues(resourceValues)
        try JSONEncoder().encode(record).write(to: fileURL, options: [.atomic, .completeFileProtection])
    }
}

private nonisolated extension StoryProduction.Status {
    var isFinished: Bool {
        switch self {
        case .inProgress:
            return false
        case .completed, .failed:
            return true
        }
    }
}

private nonisolated struct Record: Codable {
    var draft: DraftRecord?
    var production: ProductionRecord?
}

private nonisolated struct ProductionRecord: Codable {
    let draft: DraftRecord
    let acceptedAt: Date
    let fails: Bool
}

private nonisolated struct DraftRecord: Codable {
    let worry: String
    let title: String
    let body: String
    let desirableEnding: EndingRecord
    let undesirableEnding: EndingRecord
    let hasUsedFreeRewrite: Bool

    init(_ draft: StoryDraft) {
        worry = draft.worry
        title = draft.script.title
        body = draft.script.body
        desirableEnding = EndingRecord(draft.script.desirableEnding)
        undesirableEnding = EndingRecord(draft.script.undesirableEnding)
        hasUsedFreeRewrite = draft.hasUsedFreeRewrite
    }

    var entity: StoryDraft {
        return StoryDraft(
            worry: worry,
            script: StoryScript(
                title: title,
                body: body,
                desirableEnding: desirableEnding.entity,
                undesirableEnding: undesirableEnding.entity,
            ),
            hasUsedFreeRewrite: hasUsedFreeRewrite,
        )
    }
}

private nonisolated struct EndingRecord: Codable {
    let choice: String
    let result: String

    init(_ ending: StoryScript.Ending) {
        choice = ending.choice
        result = ending.result
    }

    var entity: StoryScript.Ending {
        return StoryScript.Ending(choice: choice, result: result)
    }
}
