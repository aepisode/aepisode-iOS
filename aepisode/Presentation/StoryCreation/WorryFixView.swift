//
//  WorryFixView.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

struct WorryFixView: View {
    @Bindable var viewModel: StoryCreationViewModel

    var body: some View {
        StoryCreationLayout(title: title, message: message, contentTopPadding: 36) {
            StoryCreationTextField(title: "고민", lineCount: 4, text: $viewModel.worry)
                .padding(.bottom, 20)

            Text(statusText)
                .font(.subheadline.bold())
                .foregroundStyle(viewModel.worryIssue == nil ? Color.secondary : Color.red)
                .padding(.bottom, 38)

            StoryCreationCard(
                title: "입력 기준",
                message: "빈칸이면 내용을 요청하고 \(WorryIssue.maximumCount)자를 넘기면 초과 글자 수를 안내해요. 전화번호는 지워 주세요.",
                minHeight: 150,
            )
        } actions: {
            if viewModel.worryIssue == nil {
                Button("대본 만들기", action: viewModel.submitWorry)
                    .buttonStyle(.storyCreationPrimary)
            } else {
                Button("추천 문장으로 채우기", action: viewModel.fillWithSuggestion)
                    .buttonStyle(.storyCreationPrimary)
            }
        }
    }

    private var isTooLong: Bool {
        if case .tooLong = viewModel.worryIssue {
            return true
        }
        return false
    }

    private var title: String {
        return isTooLong ? "조금만 줄여 주세요" : "조금 더 알려 주세요"
    }

    private var message: String {
        return isTooLong ? "꼭 필요한 상황만 남겨 주세요." : "아이의 행동이나 상황을 함께 적어 주세요."
    }

    private var statusText: String {
        switch viewModel.worryIssue {
        case .empty:
            return "내용을 입력해 주세요."
        case .tooShort:
            return "\(WorryIssue.minimumCount)자 이상 입력해 주세요."
        case let .tooLong(excess):
            return "\(WorryIssue.maximumCount)자를 \(excess)자 넘었어요."
        case nil:
            return "입력 완료"
        }
    }
}

#Preview {
    let viewModel = StoryCreationViewModel()
    viewModel.worry = "양치"
    return WorryFixView(viewModel: viewModel)
}
