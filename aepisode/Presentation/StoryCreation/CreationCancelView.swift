//
//  CreationCancelView.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

struct CreationCancelView: View {
    let hasScript: Bool
    let onContinue: () -> Void
    let onLeave: () -> Void

    var body: some View {
        StoryCreationLayout(
            title: "작성을 그만할까요?",
            message: hasScript ? "나가도 만든 대본은 7일 동안 남아 있어요." : "나가면 입력한 고민이 사라져요.",
            contentTopPadding: 112,
        ) {
            StoryCreationCard(
                title: "별은 그대로예요",
                message: "제작을 시작하기 전까지는 별을 쓰지 않아요.",
                minHeight: 112,
            )
        } actions: {
            HStack(spacing: 12) {
                Button("계속 작성", action: onContinue)
                    .buttonStyle(.storyCreationSecondary)
                Button("나가기", action: onLeave)
                    .buttonStyle(.storyCreationPrimary)
            }
        }
    }
}

#Preview("대본 없음") {
    CreationCancelView(hasScript: false, onContinue: {}, onLeave: {})
}

#Preview("대본 있음") {
    CreationCancelView(hasScript: true, onContinue: {}, onLeave: {})
}
