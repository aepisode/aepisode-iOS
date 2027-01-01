//
//  StoryProductionTests.swift
//  aepisodeTests
//
//  Created by sieon on 1/1/27.
//

@testable import aepisode
import Foundation
import os
import Testing

private extension StoryDraft {
    static let sample = StoryDraft(worry: "이를 닦지 않아요", script: .preview, hasUsedFreeRewrite: false)
    static let other = StoryDraft(worry: "더 놀고 싶어 해요", script: .previewRewritten, hasUsedFreeRewrite: true)
}

struct StoryCreationFlowResumeTests {
    @Test func 제작_중이면_보관한_대본보다_먼저_제작_상태로_시작한다() {
        let production = StoryProduction(draft: .sample, status: .inProgress(.delayed))

        let flow = StoryCreationFlow(resuming: production, draft: .other)

        #expect(flow.step == .producing(.delayed))
        #expect(flow.script == .preview)
    }

    @Test(arguments: [nil, StoryProduction(draft: .sample, status: .failed)])
    func 제작_중이_아니고_보관한_대본이_있으면_대본_확인으로_시작한다(production: StoryProduction?) {
        var flow = StoryCreationFlow(resuming: production, draft: .other)

        #expect(flow.step == .reviewingScript)
        #expect(flow.script == .previewRewritten)
        #expect(flow.worry == StoryDraft.other.worry)
        #expect(flow.hasUsedFreeRewrite)

        flow.returnToWorry()
        flow.submitWorry()
        #expect(flow.step == .reviewingScript)
    }

    @Test(arguments: [nil, StoryProduction(draft: .sample, status: .completed)])
    func 제작_중인_동화도_보관한_대본도_없으면_고민_입력으로_시작한다(production: StoryProduction?) {
        let flow = StoryCreationFlow(resuming: production, draft: nil)

        #expect(flow == StoryCreationFlow())
    }
}

@MainActor
struct StoryProductionViewModelTests {
    private func makeViewModel(
        _ repository: FakeStoryProductionRepository,
        generate: @escaping @Sendable (String, Bool) async throws -> StoryScript = { _, _ in .previewRewritten },
    ) -> StoryCreationViewModel {
        return StoryCreationViewModel(
            scriptRepository: FakeStoryScriptRepository(onGenerate: generate),
            productionRepository: repository,
        )
    }

    /// 보관한 대본으로 대본 확인까지 간 상태.
    private func makeReviewingViewModel(_ repository: FakeStoryProductionRepository) async -> StoryCreationViewModel {
        let viewModel = makeViewModel(repository)
        await viewModel.resume()
        #expect(viewModel.flow.step == .reviewingScript)
        return viewModel
    }

    // MARK: - 접수

    @Test func 제작을_시작하면_대본을_접수하고_제작_중으로_넘어간다() async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)

        await viewModel.startProduction()

        #expect(await repository.requestedDrafts == [.sample])
        #expect(viewModel.flow.step == .producing(.started))
        #expect(!viewModel.isRequestingProduction)
    }

    @Test func 접수하는_동안_다시_눌러도_한_번만_접수한다() async {
        let gate = DraftGate()
        let repository = FakeStoryProductionRepository(draft: .sample, requestGate: gate)
        let viewModel = await makeReviewingViewModel(repository)

        let first = Task { await viewModel.startProduction() }
        await gate.waitUntilStarted()
        #expect(viewModel.isRequestingProduction)
        await viewModel.startProduction()
        await gate.release()
        await first.value
        await viewModel.startProduction()

        #expect(await repository.requestedDrafts.count == 1)
        #expect(viewModel.flow.step == .producing(.started))
    }

    @Test func 접수에_실패하면_실패_화면을_거쳐_대본_확인으로_돌아간다() async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)
        await repository.setErrors(request: FakeError())

        await viewModel.startProduction()
        #expect(viewModel.flow.step == .failed)

        await viewModel.retryAfterFailure()
        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.draft == .sample)
    }

    @Test(arguments: [
        (StoryProduction.Status.inProgress(.started), StoryCreationFlow.Step.producing(.started)),
        (.completed, .completed),
    ])
    func 접수_응답만_받지_못했으면_시작된_제작을_보여_준다(
        status: StoryProduction.Status,
        step: StoryCreationFlow.Step,
    ) async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)
        await repository.setErrors(request: FakeError())
        await repository.setProduction(StoryProduction(draft: .sample, status: status))

        await viewModel.startProduction()

        #expect(viewModel.flow.step == step)
        #expect(await repository.requestedDrafts.count == 1)
    }

    @Test func 이미_완성한_다른_동화를_지금_접수한_결과로_보여_주지_않는다() async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)
        await repository.setErrors(request: FakeError())
        await repository.setProduction(StoryProduction(draft: .other, status: .completed))

        await viewModel.startProduction()

        #expect(viewModel.flow.step == .failed)
        #expect(viewModel.flow.draft == .sample)
    }

    @Test func 접수됐는지도_모르면_다시_만들기에서_제작_상태부터_확인한다() async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)
        await repository.setErrors(request: FakeError(), fetch: FakeError())
        await viewModel.startProduction()
        #expect(viewModel.flow.step == .failed)

        await viewModel.retryAfterFailure()
        #expect(viewModel.flow.step == .failed)

        await repository.setErrors()
        await repository.setProduction(StoryProduction(draft: .sample, status: .inProgress(.delayed)))
        await viewModel.retryAfterFailure()
        #expect(viewModel.flow.step == .producing(.delayed))
        #expect(await repository.requestedDrafts.count == 1)
    }

    // MARK: - 상태 확인

    @Test(arguments: [
        (StoryProduction.Status.inProgress(.started), StoryCreationFlow.Step.producing(.started)),
        (.inProgress(.delayed), .producing(.delayed)),
        (.inProgress(.finishing), .producing(.finishing)),
        (.completed, .completed),
        (.failed, .failed),
    ])
    func 상태를_확인하면_저장소의_상태대로_바뀐다(status: StoryProduction.Status, step: StoryCreationFlow.Step) async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)
        await viewModel.startProduction()
        await repository.setProduction(StoryProduction(draft: .sample, status: status))

        await viewModel.checkProduction()

        #expect(viewModel.flow.step == step)
        #expect(!viewModel.isCheckingProduction)
    }

    @Test func 제작에_실패한_뒤_다시_만들기를_누르면_대본이_남은_채_대본_확인으로_간다() async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)
        await viewModel.startProduction()
        await repository.setProduction(StoryProduction(draft: .sample, status: .failed))
        await viewModel.checkProduction()

        await viewModel.retryAfterFailure()

        #expect(viewModel.flow.step == .reviewingScript)
        #expect(viewModel.flow.draft == .sample)
    }

    @Test(arguments: [
        (StoryProduction.Status.inProgress(.finishing), StoryCreationFlow.Step.producing(.finishing)),
        (.completed, .completed),
        (.failed, .reviewingScript),
    ])
    func 상태를_확인하지_못하면_다시_만들기에서_제작_상태부터_확인한다(
        status: StoryProduction.Status,
        step: StoryCreationFlow.Step,
    ) async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)
        await viewModel.startProduction()
        await repository.setErrors(fetch: FakeError())
        await viewModel.checkProduction()
        #expect(viewModel.flow.step == .failed)

        await repository.setErrors()
        await repository.setProduction(StoryProduction(draft: .sample, status: status))
        await viewModel.retryAfterFailure()

        #expect(viewModel.flow.step == step)
    }

    // MARK: - 이어 보기

    @Test func 제작_중에_다시_들어오면_새로_접수하지_않고_제작_상태로_간다() async {
        let production = StoryProduction(draft: .sample, status: .inProgress(.finishing))
        let repository = FakeStoryProductionRepository(production: production, draft: .sample)
        let viewModel = makeViewModel(repository)
        #expect(viewModel.resumeState == .loading)

        await viewModel.resume()

        #expect(viewModel.resumeState == .loaded)
        #expect(viewModel.flow.step == .producing(.finishing))
        #expect(await repository.requestedDrafts.isEmpty)
    }

    @Test func 이어_볼_작업을_확인하지_못하면_실패를_보여_주고_다시_확인할_수_있다() async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        await repository.setErrors(fetch: FakeError())
        let viewModel = makeViewModel(repository)

        await viewModel.resume()
        #expect(viewModel.resumeState == .failed)

        await repository.setErrors()
        viewModel.retryResume()
        await viewModel.resume()
        #expect(viewModel.resumeState == .loaded)
        #expect(viewModel.flow.step == .reviewingScript)
    }

    @Test func 이어_보기를_마친_뒤에는_작성하던_단계를_되돌리지_않는다() async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = await makeReviewingViewModel(repository)
        viewModel.startEditing()

        await viewModel.resume()

        #expect(viewModel.flow.step == .editingScript)
    }

    // MARK: - 대본 보관

    @Test func 새_대본과_다시_쓴_대본과_수정한_내용을_보관한다() async {
        let repository = FakeStoryProductionRepository()
        let viewModel = makeViewModel(repository) { _, isRewrite in isRewrite ? .previewRewritten : .preview }
        await viewModel.resume()
        viewModel.worry = "이를 닦지 않아요"
        viewModel.submitWorry()
        await viewModel.draftScript()
        viewModel.rewriteScript()
        await viewModel.draftScript()
        viewModel.startEditing()
        viewModel.saveEditing(title: "새 제목", body: "새 본문")
        await viewModel.draftSaving?.value

        let saved = await repository.savedDrafts
        #expect(saved.map(\.script) == [.preview, .previewRewritten])
        #expect(saved.map(\.hasUsedFreeRewrite) == [false, true])
        #expect(saved.map(\.worry) == ["이를 닦지 않아요", "이를 닦지 않아요"])
        let updated = await repository.updatedDrafts
        #expect(updated.map(\.script.title) == ["새 제목"])
        #expect(updated.map(\.hasUsedFreeRewrite) == [true])
    }

    /// 첫 대본의 보관이 끝나지 않은 채로 대본을 수정한 상태.
    private func makeViewModelEditedWhileSaving(
        _ repository: FakeStoryProductionRepository,
        saveGate: DraftGate,
    ) async -> StoryCreationViewModel {
        let viewModel = makeViewModel(repository)
        await viewModel.resume()
        viewModel.worry = "이를 닦지 않아요"
        viewModel.submitWorry()
        await viewModel.draftScript()
        await saveGate.waitUntilStarted()
        viewModel.startEditing()
        viewModel.saveEditing(title: "새 제목", body: "새 본문")
        return viewModel
    }

    /// 순서를 지키지 않는 작업이 있으면 먼저 끝날 수 있게 실행 기회를 준다.
    private func letOtherTasksRun() async {
        for _ in 0 ..< 100 {
            await Task.yield()
        }
    }

    @Test func 먼저_시작한_보관이_끝나야_다음_수정을_보관한다() async {
        let gate = DraftGate()
        let repository = FakeStoryProductionRepository(saveGate: gate)
        let viewModel = await makeViewModelEditedWhileSaving(repository, saveGate: gate)

        await letOtherTasksRun()
        #expect(await repository.events.isEmpty)

        await gate.release()
        await viewModel.draftSaving?.value
        #expect(await repository.events == [.savedNewDraft, .updatedDraft])
    }

    @Test func 대본_보관이_모두_끝난_뒤에_수정한_대본을_접수한다() async {
        let gate = DraftGate()
        let repository = FakeStoryProductionRepository(saveGate: gate)
        let viewModel = await makeViewModelEditedWhileSaving(repository, saveGate: gate)

        let production = Task { await viewModel.startProduction() }
        await letOtherTasksRun()
        #expect(viewModel.isRequestingProduction)
        #expect(await repository.requestedDrafts.isEmpty)

        await gate.release()
        await production.value
        #expect(await repository.events == [.savedNewDraft, .updatedDraft, .requestedProduction])
        #expect(await repository.requestedDrafts.map(\.script.title) == ["새 제목"])
        #expect(viewModel.flow.step == .producing(.started))
    }

    @Test func 저장하지_못한_수정과_실패한_생성은_보관하지_않는다() async {
        let repository = FakeStoryProductionRepository(draft: .sample)
        let viewModel = makeViewModel(repository) { _, _ in throw FakeError() }
        await viewModel.resume()
        viewModel.startEditing()
        viewModel.saveEditing(title: "", body: "새 본문")
        viewModel.cancelEditing()
        viewModel.rewriteScript()
        await viewModel.draftScript()
        await viewModel.draftSaving?.value

        #expect(await repository.updatedDrafts.isEmpty)
        #expect(await repository.savedDrafts.isEmpty)
    }

    @Test func 취소_확인_중에_끝난_대본은_계속_작성을_눌러야_보관한다() async {
        let gate = DraftGate()
        let repository = FakeStoryProductionRepository()
        let viewModel = makeViewModel(repository) { _, _ in
            await gate.signalStartAndWait()
            return .preview
        }
        await viewModel.resume()
        viewModel.worry = "이를 닦지 않아요"
        viewModel.submitWorry()
        let drafting = Task { await viewModel.draftScript() }
        await gate.waitUntilStarted()
        viewModel.requestCancel()
        await gate.release()
        await drafting.value
        await viewModel.draftSaving?.value
        #expect(await repository.savedDrafts.isEmpty)

        viewModel.continueWriting()
        await viewModel.draftSaving?.value
        #expect(await repository.savedDrafts.map(\.script) == [.preview])
    }

    @Test func 보관에_실패해도_화면의_대본으로_제작할_수_있다() async {
        let repository = FakeStoryProductionRepository()
        await repository.setErrors(save: FakeError())
        let viewModel = makeViewModel(repository)
        await viewModel.resume()
        viewModel.worry = "이를 닦지 않아요"
        viewModel.submitWorry()
        await viewModel.draftScript()

        await viewModel.startProduction()

        #expect(viewModel.flow.step == .producing(.started))
    }
}

struct SampleStoryProductionRepositoryTests {
    private final class TestClock: Sendable {
        private let date = OSAllocatedUnfairLock(initialState: Date(timeIntervalSince1970: 0))

        var now: Date {
            return date.withLock { $0 }
        }

        func advance(by interval: TimeInterval) {
            date.withLock { $0 += interval }
        }
    }

    private let clock = TestClock()
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)

    /// 같은 파일로 다시 만들면 앱을 껐다 켠 것과 같다.
    private func makeRepository(
        failsRequest: Bool = false,
        failsProduction: Bool = false,
    ) -> SampleStoryProductionRepository {
        return SampleStoryProductionRepository(
            fileURL: directory.appending(path: "record.json"),
            delay: .zero,
            stageDuration: 10,
            failsRequest: failsRequest,
            failsProduction: failsProduction,
            now: { [clock] in clock.now },
        )
    }

    private func removeFiles() {
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func 처음에는_제작도_대본도_없다() async throws {
        let repository = makeRepository()

        #expect(try await repository.fetchLatestProduction() == nil)
        #expect(try await repository.fetchDraft() == nil)
    }

    @Test func 앱을_다시_켜도_지난_시간만큼_제작이_진행된다() async throws {
        defer { removeFiles() }
        let accepted = try await makeRepository().requestProduction(of: .sample)
        #expect(accepted == StoryProduction(draft: .sample, status: .inProgress(.started)))

        let expected: [(TimeInterval, StoryProduction.Status)] = [
            (9, .inProgress(.started)), (1, .inProgress(.delayed)), (10, .inProgress(.finishing)), (10, .completed),
        ]
        for (interval, status) in expected {
            clock.advance(by: interval)
            #expect(try await makeRepository().fetchLatestProduction()?.status == status)
        }
    }

    @Test func 제작_중에_다시_접수하면_진행_중인_제작을_돌려준다() async throws {
        defer { removeFiles() }
        let repository = makeRepository()
        _ = try await repository.requestProduction(of: .sample)

        clock.advance(by: 10)
        let other = try await repository.requestProduction(of: .other)

        #expect(other == StoryProduction(draft: .sample, status: .inProgress(.delayed)))
    }

    @Test func 서로_다른_대본을_동시에_접수해도_먼저_접수한_하나만_제작한다() async throws {
        defer { removeFiles() }
        let repository = makeRepository()
        async let sample = repository.requestProduction(of: .sample)
        async let other = repository.requestProduction(of: .other)

        // 어느 쪽이 먼저 접수될지는 정해져 있지 않지만, 두 요청이 같은 제작을 받아야 한다.
        let (first, second) = try await (sample, other)
        #expect(first == second)
        #expect(try await repository.fetchLatestProduction() == first)
    }

    @Test func 완성하면_대본을_돌려주지_않고_새_대본은_다시_보관한다() async throws {
        defer { removeFiles() }
        let repository = makeRepository()
        try await repository.saveNewDraft(.sample)
        _ = try await repository.requestProduction(of: .sample)
        #expect(try await repository.fetchDraft() == .sample)

        clock.advance(by: 30)
        #expect(try await repository.fetchDraft() == nil)

        try await repository.saveNewDraft(.other)
        #expect(try await repository.fetchDraft() == .other)
        #expect(try await repository.fetchLatestProduction() == nil)
    }

    @Test func 실패_기록은_대본을_고쳐도_남고_다시_제작하면_사라진다() async throws {
        defer { removeFiles() }
        _ = try await makeRepository(failsProduction: true).requestProduction(of: .sample)
        clock.advance(by: 10)
        let repository = makeRepository()
        #expect(try await repository.fetchLatestProduction()?.status == .failed)
        #expect(try await repository.fetchDraft() == .sample)

        try await repository.updateDraft(.other)
        #expect(try await repository.fetchLatestProduction()?.status == .failed)
        #expect(try await repository.fetchDraft() == .other)

        let retried = try await repository.requestProduction(of: .other)
        #expect(retried == StoryProduction(draft: .other, status: .inProgress(.started)))
    }

    @Test func 실패_기록은_새_대본을_만들면_사라진다() async throws {
        defer { removeFiles() }
        let repository = makeRepository(failsProduction: true)
        _ = try await repository.requestProduction(of: .sample)
        clock.advance(by: 10)

        try await repository.saveNewDraft(.other)

        #expect(try await repository.fetchLatestProduction() == nil)
    }

    @Test func 접수에_실패하면_제작을_남기지_않는다() async throws {
        defer { removeFiles() }
        let repository = makeRepository(failsRequest: true)
        try await repository.saveNewDraft(.sample)

        await #expect(throws: SampleStoryProductionRepository.SampleError.failed) {
            try await repository.requestProduction(of: .sample)
        }

        #expect(try await repository.fetchLatestProduction() == nil)
        #expect(try await repository.fetchDraft() == .sample)
    }

    @Test func 읽을_수_없는_기록은_버리고_새로_시작한다() async throws {
        defer { removeFiles() }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("{".utf8).write(to: directory.appending(path: "record.json"))
        let repository = makeRepository()

        #expect(try await repository.fetchDraft() == nil)
        try await repository.saveNewDraft(.sample)
        #expect(try await repository.fetchDraft() == .sample)
    }
}
