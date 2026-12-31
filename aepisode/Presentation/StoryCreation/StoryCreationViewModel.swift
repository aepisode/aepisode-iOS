//
//  StoryCreationViewModel.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import Observation

@Observable
final class StoryCreationViewModel {
    let suggestions = WorrySuggestion.samples
    var showsDraftFailure = false
    private(set) var cancelPromptHasScript = false

    private(set) var flow = StoryCreationFlow()
    private let scriptRepository: any StoryScriptRepository
    private var appliedSuggestion: WorrySuggestion?
    private var hasSwitchedSuggestion = false
    private var hasShownSampleFailure = false
    private var hasPendingDraftFailure = false

    init(scriptRepository: any StoryScriptRepository) {
        self.scriptRepository = scriptRepository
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
        showsDraftFailure = false
        hasPendingDraftFailure = false
        let worry = flow.worry
        let isRewrite = flow.isDraftingRewrite
        do {
            let script = try await scriptRepository.generateScript(worry: worry, isRewrite: isRewrite)
            try Task.checkCancellation()
            flow.finishDrafting(script)
        } catch {
            guard !Task.isCancelled, flow.step == .draftingScript else {
                return
            }
            flow.failDrafting()
            if flow.isConfirmingCancel {
                hasPendingDraftFailure = true
            } else {
                showsDraftFailure = true
            }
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
    }

    func startProduction() {
        flow.startProduction()
    }

    // TODO(#48): 제작 상태 조회를 붙이면 서버가 알려 준 상태로 바꾼다.
    // 지금은 누를 때마다 다음 상태로 넘어가고, 실패 화면을 볼 수 있게 잠자리 고민의 첫 제작만 실패시킨다.
    func checkProduction() {
        guard case let .producing(stage) = flow.step else {
            return
        }
        switch stage {
        case .started where appliedSuggestion == .bedtime && !hasShownSampleFailure:
            hasShownSampleFailure = true
            flow.failProduction()
        case .started:
            flow.updateProduction(.delayed)
        case .delayed:
            flow.updateProduction(.finishing)
        case .finishing:
            flow.completeProduction()
        }
    }

    func retryAfterFailure() {
        flow.retryAfterFailure()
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
        if hasPendingDraftFailure {
            hasPendingDraftFailure = false
            showsDraftFailure = true
        }
    }
}
