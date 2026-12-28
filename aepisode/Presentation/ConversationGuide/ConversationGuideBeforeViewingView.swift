//
//  ConversationGuideBeforeViewingView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct ConversationGuideBeforeViewingView: View {
    let story: Story

    var body: some View {
        BottomActionScrollView {
            VStack(spacing: 0) {
                SubtitledHeader(title: "아직 선택한 결말이 없어요", subtitle: "아이의 첫 선택에 맞춰 질문을 준비해요.")

                TitledCard(
                    title: story.title,
                    message: "아이와 함께 동화를 감상하고 결말을 선택해 주세요.",
                    background: .chipBackground,
                    minHeight: 112,
                )
                .padding(.top, 94)
            }
        } actions: {
            // TODO(#49): 동화 모음으로 이동한다.
            Button {} label: {
                BottomActionLabel(title: "동화 모음으로")
            }
            .buttonStyle(.plain)
        }
        .navigationTitleShownInBody("감상 전 안내")
    }
}

#Preview {
    NavigationStack {
        ConversationGuideBeforeViewingView(story: .preview)
    }
}
