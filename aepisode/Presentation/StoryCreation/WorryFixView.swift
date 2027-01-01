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
        // 읽을 때마다 고민을 다시 검사하므로 한 번만 구해 나눠 쓴다.
        let issue = viewModel.worryIssue
        StoryCreationLayout(
            title: title(for: issue),
            message: message(for: issue),
            contentTopPadding: 36,
        ) {
            StoryCreationTextField(title: "고민", lineCount: 4, text: $viewModel.worry)
                .padding(.bottom, 20)

            Text(statusText(for: issue))
                .font(.subheadline.bold())
                .foregroundStyle(issue == nil ? Color.secondary : Color.red)
                .padding(.bottom, 38)

            StoryCreationCard(
                title: "입력 기준",
                message: "빈칸이면 내용을 요청하고 \(WorryIssue.maximumCount)자를 넘기면 초과 글자 수를 안내해요. 전화번호는 지워 주세요.",
                minHeight: 150,
            )
        } actions: {
            switch issue {
            case .empty, .tooShort:
                Button("추천 문장으로 채우기", action: viewModel.fillWithSuggestion)
                    .buttonStyle(.storyCreationPrimary)
            // 이미 충분히 쓴 고민이 추천 문장으로 덮여 사라지지 않게, 직접 고칠 때까지 기다린다.
            case .tooLong, .containsPhoneNumber, nil:
                Button("대본 만들기", action: viewModel.submitWorry)
                    .buttonStyle(.storyCreationPrimary)
                    .disabled(issue != nil)
            }
        }
    }

    private func title(for issue: WorryIssue?) -> String {
        switch issue {
        case .empty, .tooShort:
            return "조금 더 알려 주세요"
        case .tooLong:
            return "조금만 줄여 주세요"
        case .containsPhoneNumber:
            return "전화번호를 지워 주세요"
        case nil:
            return "고민을 다 적었어요"
        }
    }

    private func message(for issue: WorryIssue?) -> String {
        switch issue {
        case .empty, .tooShort:
            return "아이의 행동이나 상황을 함께 적어 주세요."
        case .tooLong:
            return "꼭 필요한 상황만 남겨 주세요."
        case .containsPhoneNumber:
            return "연락처는 빼고 상황만 적어 주세요."
        case nil:
            return "이제 대본을 만들 수 있어요."
        }
    }

    private func statusText(for issue: WorryIssue?) -> String {
        switch issue {
        case .empty:
            return "내용을 입력해 주세요."
        case .tooShort:
            return "\(WorryIssue.minimumCount)자 이상 입력해 주세요."
        case let .tooLong(excess):
            return "\(WorryIssue.maximumCount)자를 \(excess)자 넘었어요."
        case .containsPhoneNumber:
            return "전화번호가 들어 있어요."
        case nil:
            return "입력 완료"
        }
    }
}

#Preview("짧은 고민") {
    let viewModel = PreviewViewModelFactory().makeStoryCreationViewModel()
    viewModel.worry = "양치"
    return WorryFixView(viewModel: viewModel)
}

#Preview("전화번호 포함") {
    let viewModel = PreviewViewModelFactory().makeStoryCreationViewModel()
    viewModel.worry = "이를 닦지 않아요. 010-0000-0000"
    return WorryFixView(viewModel: viewModel)
}
