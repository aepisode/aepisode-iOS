//
//  ScriptEditView.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

struct ScriptEditView: View {
    @State private var title: String
    @State private var storyBody: String
    let onCancel: () -> Void
    let onSave: (_ title: String, _ body: String) -> Void

    init(
        script: StoryScript,
        onCancel: @escaping () -> Void,
        onSave: @escaping (_ title: String, _ body: String) -> Void,
    ) {
        _title = State(initialValue: script.title)
        _storyBody = State(initialValue: script.body)
        self.onCancel = onCancel
        self.onSave = onSave
    }

    var body: some View {
        StoryCreationLayout(title: "이야기 수정", message: "제목과 본문을 수정할 수 있어요.", contentTopPadding: 80) {
            StoryCreationTextField(title: "제목", text: $title)
                .padding(.bottom, 46)
            StoryCreationTextField(title: "본문", lineCount: 9, text: $storyBody)
                .padding(.bottom, 28)
            Text("두 선택지와 결말은 그대로 유지돼요.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        } actions: {
            HStack(spacing: 12) {
                Button("취소", action: onCancel)
                    .buttonStyle(.storyCreationSecondary)
                Button("수정 저장") {
                    onSave(title, storyBody)
                }
                .buttonStyle(.storyCreationPrimary)
                .disabled(isBlank(title) || isBlank(storyBody))
            }
        }
    }

    private func isBlank(_ text: String) -> Bool {
        return text.allSatisfy(\.isWhitespace)
    }
}

#Preview {
    ScriptEditView(script: WorrySuggestion.toothbrushing.sampleScript, onCancel: {}, onSave: { _, _ in })
}
