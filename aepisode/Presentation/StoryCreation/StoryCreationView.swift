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
            .toolbar(showsBackButton ? .visible : .hidden, for: .navigationBar)
            .toolbar {
                if showsBackButton {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("고민 입력으로 돌아가기", systemImage: "chevron.left", action: viewModel.returnToWorry)
                            .tint(.primary)
                    }
                }
            }
            // `ScriptDraftingView`에 걸면 취소 확인 화면을 여는 순간 진행 중인 요청이 끊기므로 바깥에 둔다.
            .task(id: viewModel.flow.step == .draftingScript) {
                guard viewModel.flow.step == .draftingScript else {
                    return
                }
                await viewModel.draftScript()
            }
            .alert("대본을 만들지 못했어요", isPresented: $viewModel.showsDraftFailure) {
                Button("확인", role: .cancel) {}
            } message: {
                Text("잠시 후 다시 시도해 주세요.")
            }
    }

    private var showsBackButton: Bool {
        guard !viewModel.flow.isConfirmingCancel else {
            return false
        }
        return viewModel.flow.step == .fixingWorry || viewModel.flow.step == .reviewingScript
    }

    @ViewBuilder
    private var content: some View {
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
                    onStartProduction: viewModel.startProduction,
                )
            }
        case .editingScript:
            if let script = viewModel.flow.script {
                ScriptEditView(script: script, onCancel: viewModel.cancelEditing, onSave: viewModel.saveEditing)
            }
        case let .producing(stage):
            StoryProductionView(stage: stage, storyTitle: storyTitle, onCheck: viewModel.checkProduction)
        case .completed:
            // TODO(#49): 바로 보기는 동화 재생, 내 동화에서 보기는 내 동화 목록으로 연결한다. 지금은 화면을 닫는다.
            StoryCompletedView(storyTitle: storyTitle, onPlay: { dismiss() }, onShowMyStories: { dismiss() })
        case .failed:
            // TODO(#49): 내 동화 보기를 내 동화 목록으로 연결한다. 지금은 화면을 닫는다.
            StoryProductionFailedView(onRetry: viewModel.retryAfterFailure, onShowMyStories: { dismiss() })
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
