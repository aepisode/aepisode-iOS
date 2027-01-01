//
//  StoryCreationFlow.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

nonisolated struct StoryCreationFlow: Equatable, Sendable {
    nonisolated enum Step: Hashable, Sendable {
        case writingWorry
        case fixingWorry
        case draftingScript
        case reviewingScript
        case editingScript
        case producing(ProductionStage)
        case completed
        case failed
    }

    nonisolated enum ProductionStage: Hashable, Sendable {
        case started
        case delayed
        case finishing
    }

    var worry = ""
    private(set) var step: Step = .writingWorry
    private(set) var script: StoryScript?
    private(set) var hasUsedFreeRewrite = false
    private(set) var isDraftingRewrite = false
    private(set) var isConfirmingCancel = false
    /// 지금 대본을 만들 때 쓴 고민. 앞뒤 공백은 빼고 비교한다.
    private var draftedWorry: String?
    /// 새로 대본을 생성하는 동안에만 담아 두고, 성공할 때 기존 대본과 교체한다.
    private var pendingDraftWorry: String?
    /// 공통 실패 화면에서 `다시 만들기`를 눌렀을 때 돌아갈 단계.
    private var failureReturnStep: Step?

    init() {}

    /// 제작 중인 동화, 보관한 대본, 고민 입력 순서로 시작할 단계를 정한다. 끝난 제작으로는 돌아가지 않는다.
    init(resuming production: StoryProduction?, draft: StoryDraft?) {
        if let production, case let .inProgress(stage) = production.status {
            restore(production.draft)
            step = .producing(stage)
        } else if let draft {
            restore(draft)
            step = .reviewingScript
        }
    }

    /// 보관하거나 제작을 요청할 대본. 고민 입력칸을 고쳤어도 대본을 만들 때 쓴 고민을 담는다.
    var draft: StoryDraft? {
        guard let script, let draftedWorry else {
            return nil
        }
        return StoryDraft(worry: draftedWorry, script: script, hasUsedFreeRewrite: hasUsedFreeRewrite)
    }

    /// 별은 제작을 시작할 때 쓰므로, 그 전까지만 작성을 그만둘 수 있다.
    var canCancel: Bool {
        switch step {
        case .writingWorry, .fixingWorry, .draftingScript, .reviewingScript, .editingScript:
            return true
        case .producing, .completed, .failed:
            return false
        }
    }

    mutating func submitWorry() {
        guard step == .writingWorry || step == .fixingWorry else {
            return
        }
        guard WorryIssue(in: worry) == nil else {
            step = .fixingWorry
            return
        }
        // 고민이 그대로면 직접 수정한 대본과 다시 쓰기 사용 여부를 지키려고 새로 만들지 않는다.
        let trimmedWorry = String(worry.trimmingWhitespace())
        guard script == nil || trimmedWorry != draftedWorry else {
            step = .reviewingScript
            return
        }
        pendingDraftWorry = trimmedWorry
        isDraftingRewrite = false
        step = .draftingScript
    }

    mutating func returnToWorry() {
        guard step == .fixingWorry || step == .reviewingScript else {
            return
        }
        step = .writingWorry
    }

    mutating func finishDrafting(_ script: StoryScript) {
        guard step == .draftingScript else {
            return
        }
        self.script = script
        if isDraftingRewrite {
            hasUsedFreeRewrite = true
        } else {
            draftedWorry = pendingDraftWorry
            hasUsedFreeRewrite = false
        }
        pendingDraftWorry = nil
        isDraftingRewrite = false
        step = .reviewingScript
    }

    /// 생성에 실패하면 기존 대본과 다시 쓰기 사용 여부를 유지한 채 공통 실패 화면으로 넘어간다.
    mutating func failDrafting() {
        guard step == .draftingScript else {
            return
        }
        failureReturnStep = isDraftingRewrite ? .reviewingScript : .writingWorry
        pendingDraftWorry = nil
        isDraftingRewrite = false
        step = .failed
    }

    mutating func rewriteScript() {
        guard step == .reviewingScript, !hasUsedFreeRewrite else {
            return
        }
        pendingDraftWorry = nil
        isDraftingRewrite = true
        step = .draftingScript
    }

    mutating func startEditing() {
        guard step == .reviewingScript else {
            return
        }
        step = .editingScript
    }

    mutating func cancelEditing() {
        guard step == .editingScript else {
            return
        }
        step = .reviewingScript
    }

    mutating func saveEditing(title: String, body: String) {
        guard step == .editingScript, StoryScript.canSave(title: title, body: body) else {
            return
        }
        script?.title = title
        script?.body = body
        step = .reviewingScript
    }

    /// 저장소가 알려 준 제작 상태로 단계를 바꾼다. 상태를 몰라 실패 화면을 보여 준 뒤에도 제작이 계속되고 있을 수 있다.
    mutating func applyProduction(_ production: StoryProduction) {
        switch step {
        case .reviewingScript, .producing, .failed:
            break
        case .writingWorry, .fixingWorry, .draftingScript, .editingScript, .completed:
            return
        }
        restore(production.draft)
        failureReturnStep = nil
        switch production.status {
        case let .inProgress(stage):
            step = .producing(stage)
        case .completed:
            step = .completed
        case .failed:
            failureReturnStep = .reviewingScript
            step = .failed
        }
    }

    /// 접수하지 못했거나 제작 상태를 알 수 없을 때도 대본을 남긴 채 공통 실패 화면을 보여 준다.
    mutating func failProduction() {
        switch step {
        case .reviewingScript, .producing:
            failureReturnStep = .reviewingScript
            step = .failed
        case .writingWorry, .fixingWorry, .draftingScript, .editingScript, .completed, .failed:
            return
        }
    }

    /// 첫 생성 실패는 고민 입력으로, 다시 쓰기·제작 실패는 대본 확인으로 돌아간다.
    mutating func retryAfterFailure() {
        guard step == .failed else {
            return
        }
        step = failureReturnStep ?? (script == nil ? .writingWorry : .reviewingScript)
        failureReturnStep = nil
    }

    mutating func requestCancel() {
        guard canCancel else {
            return
        }
        isConfirmingCancel = true
    }

    mutating func continueWriting() {
        isConfirmingCancel = false
    }

    private mutating func restore(_ draft: StoryDraft) {
        worry = draft.worry
        draftedWorry = draft.worry
        script = draft.script
        hasUsedFreeRewrite = draft.hasUsedFreeRewrite
    }
}
