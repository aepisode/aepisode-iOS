//
//  ScriptDraftingView.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

struct ScriptDraftingView: View {
    let onCancel: () -> Void
    let onShowScript: () -> Void

    var body: some View {
        StoryCreationLayout(
            title: "이야기를 쓰고 있어요",
            message: "뭉뭉이가 두 가지 결말을 준비하고 있어요.",
            contentTopPadding: 140,
        ) {
            StoryCreationBadge(title: "대본 작성 중")
                .padding(.bottom, 22)
            StoryCreationCard(
                title: "아직 별을 쓰지 않았어요",
                message: "대본을 읽고 제작을 시작할 때 별 1개를 사용해요.",
                minHeight: 112,
            )
        } actions: {
            VStack(spacing: 14) {
                Button("작성 취소", action: onCancel)
                    .buttonStyle(.storyCreationSecondary)
                Button("대본 확인하기", action: onShowScript)
                    .buttonStyle(.storyCreationPrimary)
            }
        }
    }
}

#Preview {
    ScriptDraftingView(onCancel: {}, onShowScript: {})
}
