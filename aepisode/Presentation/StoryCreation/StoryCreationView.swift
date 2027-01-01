//
//  StoryCreationView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct StoryCreationView: View {
    @State private var viewModel: StoryCreationViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: StoryCreationViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        content
            .background(Color(.systemBackground))
            .navigationBarTitleDisplayMode(.inline)
            // 단계가 한 화면 안에서 바뀌므로, 밀어서 뒤로 가면 작성하던 내용이 확인 없이 사라진다. 기본 뒤로 가기를 막는다.
            .navigationBarBackButtonHidden()
            .toolbar(showsBackButton || showsLeaveButton ? .visible : .hidden, for: .navigationBar)
            .toolbar {
                if showsBackButton {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("고민 입력으로 돌아가기", systemImage: "chevron.left", action: viewModel.returnToWorry)
                            .tint(.primary)
                            .disabled(viewModel.isRequestingProduction)
                    }
                }
                if showsLeaveButton {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("나가기", systemImage: "chevron.left") {
                            dismiss()
                        }
                        .tint(.primary)
                    }
                }
            }
            .task(id: viewModel.resumeState == .loading) {
                await viewModel.resume()
            }
            // `ScriptDraftingView`에 걸면 취소 확인 화면을 여는 순간 진행 중인 요청이 끊기므로 바깥에 둔다.
            .task(id: viewModel.flow.step == .draftingScript) {
                guard viewModel.flow.step == .draftingScript else {
                    return
                }
                await viewModel.draftScript()
            }
    }

    private var showsBackButton: Bool {
        guard viewModel.resumeState == .loaded, !viewModel.flow.isConfirmingCancel else {
            return false
        }
        return viewModel.flow.step == .fixingWorry || viewModel.flow.step == .reviewingScript
    }

    /// 나가도 사라지는 것이 없어 확인 없이 닫아도 되는 단계에서 보여 준다.
    private var showsLeaveButton: Bool {
        switch viewModel.resumeState {
        case .loading:
            return true
        case .failed:
            return false
        case .loaded:
            guard case .producing = viewModel.flow.step else {
                return false
            }
            return true
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.resumeState {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed:
            StoryProductionFailedView(onRetry: viewModel.retryResume, onShowMyStories: { dismiss() })
        case .loaded:
            creationContent
        }
    }

    @ViewBuilder
    private var creationContent: some View {
        if viewModel.flow.isConfirmingCancel {
            CreationCancelView(
                hasScript: viewModel.cancelPromptHasScript,
                onContinue: viewModel.continueWriting,
                onLeave: { dismiss() },
            )
        } else {
            stepContent
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.flow.step {
        case .writingWorry:
            WorryInputView(viewModel: viewModel, onCancel: cancelWorry)
        case .fixingWorry:
            WorryFixView(viewModel: viewModel)
        case .draftingScript:
            ScriptDraftingView(onCancel: viewModel.requestCancel)
        case .reviewingScript:
            if let script = viewModel.flow.script {
                ScriptReviewView(
                    script: script,
                    hasUsedFreeRewrite: viewModel.flow.hasUsedFreeRewrite,
                    onEdit: viewModel.startEditing,
                    onRewrite: viewModel.rewriteScript,
                    onStartProduction: { Task { await viewModel.startProduction() } },
                )
                .disabled(viewModel.isRequestingProduction)
            }
        case .editingScript:
            if let script = viewModel.flow.script {
                ScriptEditView(script: script, onCancel: viewModel.cancelEditing, onSave: viewModel.saveEditing)
            }
        case let .producing(stage):
            StoryProductionView(
                stage: stage,
                storyTitle: storyTitle,
                onCheck: { Task { await viewModel.checkProduction() } },
            )
            .disabled(viewModel.isCheckingProduction)
        case .completed:
            // TODO(#49): 바로 보기는 동화 재생, 내 동화에서 보기는 내 동화 목록으로 연결한다. 지금은 화면을 닫는다.
            StoryCompletedView(storyTitle: storyTitle, onPlay: { dismiss() }, onShowMyStories: { dismiss() })
        case .failed:
            // TODO(#49): 내 동화 보기를 내 동화 목록으로 연결한다. 지금은 화면을 닫는다.
            StoryProductionFailedView(
                onRetry: { Task { await viewModel.retryAfterFailure() } },
                onShowMyStories: { dismiss() },
            )
            .disabled(viewModel.isCheckingProduction)
        }
    }

    private var storyTitle: String {
        return viewModel.flow.script?.title ?? ""
    }

    private func cancelWorry() {
        if viewModel.needsCancelConfirmation {
            viewModel.requestCancel()
        } else {
            dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        StoryCreationView(viewModel: PreviewViewModelFactory().makeStoryCreationViewModel())
    }
}
