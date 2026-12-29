//
//  StoryProductionResultView.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

struct StoryCompletedView: View {
    let storyTitle: String
    let onPlay: () -> Void
    let onShowMyStories: () -> Void

    var body: some View {
        StoryCreationLayout(title: "동화가 완성됐어요", message: "내 동화에 자동으로 저장했어요.", contentTopPadding: 102) {
            VStack(alignment: .leading, spacing: 10) {
                Text(storyTitle)
                    .font(.title3.bold())
                Text("아이와 함께 어떤 결말이 나오는지 확인해요.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: 148, alignment: .leading)
            .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
        } actions: {
            VStack(spacing: 16) {
                Button("내 동화에서 보기", action: onShowMyStories)
                    .buttonStyle(.storyCreationSecondary)
                Button("바로 보기", action: onPlay)
                    .buttonStyle(.storyCreationPrimary)
            }
        }
    }
}

struct StoryProductionFailedView: View {
    let onRetry: () -> Void
    let onShowMyStories: () -> Void

    var body: some View {
        StoryCreationLayout(
            title: "제작 실패",
            message: "동화를 만들지 못했어요. 잠시 후 다시 시도해 주세요.",
            contentTopPadding: 160,
        ) {
            StoryCreationCard(
                title: "보관된 동화는 계속 볼 수 있어요",
                message: "내 동화와 추천 동화는 별 없이 다시 볼 수 있어요.",
                minHeight: 125,
            )
        } actions: {
            VStack(spacing: 16) {
                Button("내 동화 보기", action: onShowMyStories)
                    .buttonStyle(.storyCreationSecondary)
                Button("다시 만들기", action: onRetry)
                    .buttonStyle(.storyCreationPrimary)
            }
        }
    }
}

#Preview("완성") {
    StoryCompletedView(storyTitle: "아름이와 속삭이는 칫솔", onPlay: {}, onShowMyStories: {})
}

#Preview("제작 실패") {
    StoryProductionFailedView(onRetry: {}, onShowMyStories: {})
}
