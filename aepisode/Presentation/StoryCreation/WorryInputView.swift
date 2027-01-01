//
//  WorryInputView.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

struct WorryInputView: View {
    @Bindable var viewModel: StoryCreationViewModel
    let onCancel: () -> Void

    var body: some View {
        StoryCreationLayout(
            title: "오늘 어떤 일이 있었나요?",
            message: viewModel.showsSuggestions ? "이름이나 연락처는 빼고 상황만 적어 주세요." : "내용을 직접 바꿀 수 있어요.",
            contentTopPadding: 64,
        ) {
            StoryCreationTextField(
                title: "오늘의 고민",
                prompt: "예를 눌러 시작하거나 직접 입력하세요.",
                lineCount: 5,
                text: $viewModel.worry,
            )
            .padding(.bottom, 14)

            if viewModel.showsLengthGuide {
                Text(inputGuide)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 32)
            }

            if viewModel.showsSuggestions {
                suggestionList
            }
        } actions: {
            HStack(spacing: 12) {
                Button("취소", action: onCancel)
                    .buttonStyle(.storyCreationSecondary)
                Button("대본 만들기", action: viewModel.submitWorry)
                    .buttonStyle(.storyCreationPrimary)
            }
        }
    }

    private var inputGuide: String {
        switch viewModel.worryIssue {
        case .containsPhoneNumber:
            return "전화번호를 지워 주세요."
        case .empty, .tooShort, .tooLong:
            return "공백 제외 \(WorryIssue.minimumCount)자 이상, 최대 \(WorryIssue.maximumCount)자"
        case nil:
            return "입력 완료"
        }
    }

    private var suggestionList: some View {
        return VStack(alignment: .leading, spacing: 0) {
            Text("이런 고민은 어때요?")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 8)
            ForEach(viewModel.suggestions) { suggestion in
                StoryCreationRowButton(title: suggestion.title) {
                    viewModel.applySuggestion(suggestion)
                }
            }
            Text("문장을 누르면 내용이 채워져요. 수정도 가능해요.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 26)
        }
    }
}

#Preview {
    WorryInputView(viewModel: PreviewViewModelFactory().makeStoryCreationViewModel(), onCancel: {})
}
