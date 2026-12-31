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

    mutating func startProduction() {
        guard step == .reviewingScript else {
            return
        }
        step = .producing(.started)
    }

    mutating func updateProduction(_ stage: ProductionStage) {
        guard case .producing = step else {
            return
        }
        step = .producing(stage)
    }

    mutating func completeProduction() {
        guard case .producing = step else {
            return
        }
        step = .completed
    }

    mutating func failProduction() {
        guard case .producing = step else {
            return
        }
        failureReturnStep = .reviewingScript
        step = .failed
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
}
