//
//  StoryCreationViewModel.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import Observation

@Observable
final class StoryCreationViewModel {
    enum ResumeState {
        case loading
        case loaded
        case failed
    }

    let suggestions = WorrySuggestion.samples
    private(set) var cancelPromptHasScript = false

    private(set) var flow = StoryCreationFlow()
    private(set) var resumeState = ResumeState.loading
    private(set) var isRequestingProduction = false
    private(set) var isCheckingProduction = false
    /// 마지막으로 시작한 대본 보관. 화면이 바뀌어도 끊기지 않게 화면의 작업과 따로 돈다.
    @ObservationIgnored private(set) var draftSaving: Task<Void, Never>?

    private let scriptRepository: any StoryScriptRepository
    private let productionRepository: any StoryProductionRepository
    private var appliedSuggestion: WorrySuggestion?
    private var hasSwitchedSuggestion = false
    private var needsProductionCheck = false
    private var hasUnsavedScript = false

    init(scriptRepository: any StoryScriptRepository, productionRepository: any StoryProductionRepository) {
        self.scriptRepository = scriptRepository
        self.productionRepository = productionRepository
    }

    var worry: String {
        get {
            return flow.worry
        }
        set {
            flow.worry = newValue
            if newValue.isEmpty {
                appliedSuggestion = nil
                hasSwitchedSuggestion = false
            }
        }
    }

    var worryIssue: WorryIssue? {
        return WorryIssue(in: flow.worry)
    }

    /// 와이어프레임 04.03처럼 다른 문장으로 바꾸면 추천 목록을 접는다. 입력칸을 비우면 다시 나온다.
    var showsSuggestions: Bool {
        return !hasSwitchedSuggestion
    }

    /// 추천 목록을 접어도 고칠 것이 있으면 글자 수 기준은 계속 알려 준다.
    var showsLengthGuide: Bool {
        return showsSuggestions || worryIssue != nil
    }

    /// 적은 고민도 만든 대본도 없으면 사라질 것이 없으므로 확인하지 않고 나간다.
    var needsCancelConfirmation: Bool {
        return worryIssue != .empty || flow.script != nil
    }

    /// 진행 중인 제작이나 보관한 대본이 있으면 그 단계에서 시작한다.
    func resume() async {
        guard resumeState == .loading else {
            return
        }
        do {
            let production = try await productionRepository.fetchLatestProduction()
            let draft = try await productionRepository.fetchDraft()
            guard !Task.isCancelled, resumeState == .loading else {
                return
            }
            flow = StoryCreationFlow(resuming: production, draft: draft)
            resumeState = .loaded
        } catch {
            guard !Task.isCancelled, resumeState == .loading else {
                return
            }
            // 고민 입력으로 보내면 진행 중인 제작이 없는 것처럼 보이므로 다시 확인하게 한다.
            resumeState = .failed
        }
    }

    func retryResume() {
        guard resumeState == .failed else {
            return
        }
        resumeState = .loading
    }

    func applySuggestion(_ suggestion: WorrySuggestion) {
        if let appliedSuggestion, appliedSuggestion != suggestion {
            hasSwitchedSuggestion = true
        }
        appliedSuggestion = suggestion
        flow.worry = suggestion.worry
    }

    func fillWithSuggestion() {
        guard let suggestion = suggestions.first else {
            return
        }
        appliedSuggestion = nil
        hasSwitchedSuggestion = false
        applySuggestion(suggestion)
        flow.returnToWorry()
    }

    func submitWorry() {
        flow.submitWorry()
    }

    func returnToWorry() {
        flow.returnToWorry()
    }

    func draftScript() async {
        guard flow.step == .draftingScript else {
            return
        }
        let worry = flow.worry
        let isRewrite = flow.isDraftingRewrite
        do {
            let script = try await scriptRepository.generateScript(worry: worry, isRewrite: isRewrite)
            try Task.checkCancellation()
            flow.finishDrafting(script)
            // 작성 취소를 확인하는 중에 끝난 대본은 계속 작성을 눌렀을 때만 보관한다.
            if flow.isConfirmingCancel {
                hasUnsavedScript = true
            } else {
                saveNewDraft()
            }
        } catch {
            guard !Task.isCancelled, flow.step == .draftingScript else {
                return
            }
            flow.failDrafting()
        }
    }

    func rewriteScript() {
        flow.rewriteScript()
    }

    func startEditing() {
        flow.startEditing()
    }

    func cancelEditing() {
        flow.cancelEditing()
    }

    func saveEditing(title: String, body: String) {
        flow.saveEditing(title: title, body: body)
        guard flow.step == .reviewingScript, let draft = flow.draft else {
            return
        }
        enqueueSave { [productionRepository] in
            try await productionRepository.updateDraft(draft)
        }
    }

    /// 여러 번 눌러도 접수가 끝날 때까지는 한 번만 요청한다.
    func startProduction() async {
        guard flow.step == .reviewingScript, !isRequestingProduction, let draft = flow.draft else {
            return
        }
        isRequestingProduction = true
        defer { isRequestingProduction = false }
        await draftSaving?.value
        do {
            try await flow.applyProduction(productionRepository.requestProduction(of: draft))
        } catch {
            await confirmProductionAfterRequestFailure()
        }
    }

    func checkProduction() async {
        guard case .producing = flow.step, !isCheckingProduction else {
            return
        }
        isCheckingProduction = true
        defer { isCheckingProduction = false }
        do {
            if let production = try await fetchCurrentProduction() {
                flow.applyProduction(production)
            } else {
                flow.failProduction()
            }
        } catch {
            flow.failProduction()
            needsProductionCheck = true
        }
    }

    /// 제작 상태를 몰라서 실패 화면을 보여 줬다면, 대본 확인으로 돌아가기 전에 제작이 계속되고 있는지 먼저 확인한다.
    func retryAfterFailure() async {
        guard needsProductionCheck else {
            flow.retryAfterFailure()
            return
        }
        guard !isCheckingProduction else {
            return
        }
        isCheckingProduction = true
        defer { isCheckingProduction = false }
        do {
            let production = try await fetchCurrentProduction()
            needsProductionCheck = false
            if let production, production.status != .failed {
                flow.applyProduction(production)
            } else {
                flow.retryAfterFailure()
            }
        } catch {
            // 아직 상태를 알 수 없으므로 실패 화면에 남아 다시 누를 수 있게 한다.
        }
    }

    /// 접수 응답만 받지 못했을 수 있으므로, 실패로 보여 주기 전에 제작이 시작됐는지 확인한다.
    private func confirmProductionAfterRequestFailure() async {
        do {
            if let production = try await fetchCurrentProduction(), production.status != .failed {
                flow.applyProduction(production)
            } else {
                flow.failProduction()
            }
        } catch {
            flow.failProduction()
            needsProductionCheck = true
        }
    }

    /// 이미 끝난 다른 동화의 제작을 지금 대본의 결과로 보여 주지 않는다.
    private func fetchCurrentProduction() async throws -> StoryProduction? {
        guard let production = try await productionRepository.fetchLatestProduction() else {
            return nil
        }
        if case .inProgress = production.status {
            return production
        }
        return production.draft == flow.draft ? production : nil
    }

    func requestCancel() {
        guard flow.canCancel else {
            return
        }
        // 취소 확인 화면을 연 뒤 생성이 끝나도 안내 문구가 도중에 바뀌지 않도록 열었을 때의 상태를 기억한다.
        if !flow.isConfirmingCancel {
            cancelPromptHasScript = flow.script != nil
        }
        flow.requestCancel()
    }

    func continueWriting() {
        flow.continueWriting()
        cancelPromptHasScript = false
        if hasUnsavedScript {
            saveNewDraft()
        }
    }

    private func saveNewDraft() {
        hasUnsavedScript = false
        guard let draft = flow.draft else {
            return
        }
        enqueueSave { [productionRepository] in
            try await productionRepository.saveNewDraft(draft)
        }
    }

    /// 나중에 고친 내용이 먼저 저장된 뒤 예전 내용으로 덮이지 않게 차례로 보관한다.
    /// 보관에 실패해도 화면의 대본으로 계속 제작할 수 있으므로 작성을 막지 않는다.
    private func enqueueSave(_ save: @escaping @Sendable () async throws -> Void) {
        draftSaving = Task { [previous = draftSaving] in
            await previous?.value
            try? await save()
        }
    }
}
