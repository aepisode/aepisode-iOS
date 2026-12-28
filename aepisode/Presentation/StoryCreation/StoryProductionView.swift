//
//  StoryProductionView.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

struct StoryProductionView: View {
    let stage: StoryCreationFlow.ProductionStage
    let storyTitle: String
    let onCheck: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        StoryCreationLayout(title: title, message: message, contentTopPadding: stage == .started ? 88 : 108) {
            if stage == .started {
                StoryCreationBadge(title: "제작 중")
                    .padding(.bottom, 22)
            }
            StoryCreationCard(title: storyTitle, message: progress, minHeight: 144)
            // 글자가 아주 크면 아래에 고정한 안내가 내용을 가리므로 스크롤되는 쪽에 둔다.
            if dynamicTypeSize.isAccessibilitySize {
                reentryGuide
                    .padding(.top, 24)
            }
        } actions: {
            VStack(spacing: 56) {
                if !dynamicTypeSize.isAccessibilitySize {
                    reentryGuide
                }
                Button(stage == .finishing ? "완성한 동화 보기" : "제작 상태 확인", action: onCheck)
                    .buttonStyle(.storyCreationPrimary)
            }
        }
    }

    @ViewBuilder
    private var reentryGuide: some View {
        if stage != .delayed {
            Text("앱을 닫아도 다시 열면 진행 상황을 볼 수 있어요.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var title: String {
        switch stage {
        case .started:
            return "동화를 만들고 있어요"
        case .delayed:
            return "조금 더 걸리고 있어요"
        case .finishing:
            return "거의 다 만들었어요"
        }
    }

    private var message: String {
        switch stage {
        case .started:
            return "제작을 시작해 별 1개를 사용했어요."
        case .delayed:
            return "앱을 닫아도 동화는 계속 만들어져요."
        case .finishing:
            return "진행 중인 동화는 하나예요. 추가 차감은 없어요."
        }
    }

    private var progress: String {
        switch stage {
        case .started:
            return "그림을 그리고 있어요. 다음으로 목소리와 두 결말을 준비할게요."
        case .delayed:
            return "진행 중인 동화의 상태만 확인해요.\n별은 추가로 사용하지 않아요."
        case .finishing:
            return "그림과 목소리가 준비됐어요. 두 결말을 연결하고 있어요."
        }
    }
}

#Preview("제작 시작") {
    StoryProductionView(stage: .started, storyTitle: "아름이와 속삭이는 칫솔", onCheck: {})
}

#Preview("제작 지연") {
    StoryProductionView(stage: .delayed, storyTitle: "아름이와 속삭이는 칫솔", onCheck: {})
}

#Preview("마무리 중") {
    StoryProductionView(stage: .finishing, storyTitle: "아름이와 속삭이는 칫솔", onCheck: {})
}
