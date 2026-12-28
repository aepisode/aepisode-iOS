//
//  ScriptReviewView.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

struct ScriptReviewView: View {
    let script: StoryScript
    let hasUsedFreeRewrite: Bool
    let onEdit: () -> Void
    let onRewrite: () -> Void
    let onStartProduction: () -> Void

    var body: some View {
        StoryCreationLayout(
            title: hasUsedFreeRewrite ? "새 대본이 완성됐어요" : "이야기를 확인해 주세요",
            message: hasUsedFreeRewrite ? "무료로 다시 쓰는 기회를 사용했어요." : "두 결말을 확인하고 제작을 시작해 주세요.",
            contentTopPadding: 36,
        ) {
            StoryCreationCard(title: script.title, message: script.body, minHeight: 150)
                .padding(.bottom, hasUsedFreeRewrite ? 24 : 12)

            if hasUsedFreeRewrite {
                combinedEndings
                    .padding(.bottom, 26)
            } else {
                separateEndings
                    .padding(.bottom, 4)
            }

            StoryCreationRowButton(title: "대본 직접 수정", action: onEdit)
            if !hasUsedFreeRewrite {
                StoryCreationRowButton(title: "무료로 한 번 다시 쓰기", action: onRewrite)
            }
        } actions: {
            Button("별 1개로 동화 만들기", action: onStartProduction)
                .buttonStyle(.storyCreationPrimary)
        }
    }

    private var separateEndings: some View {
        return VStack(spacing: 12) {
            StoryCreationCard(
                title: script.desirableEnding.choice,
                message: script.desirableEnding.result,
                minHeight: 86,
                color: .mint.opacity(0.2),
            )
            StoryCreationCard(
                title: script.undesirableEnding.choice,
                message: script.undesirableEnding.result,
                minHeight: 86,
                color: .orange.opacity(0.12),
            )
        }
    }

    private var combinedEndings: some View {
        return StoryCreationCard(
            title: "두 가지 결말",
            message: [script.desirableEnding, script.undesirableEnding]
                .map { "\($0.choice) \($0.result)" }
                .joined(separator: " "),
            minHeight: 129,
        )
    }
}

#Preview("대본 확인") {
    ScriptReviewView(
        script: WorrySuggestion.toothbrushing.sampleScript,
        hasUsedFreeRewrite: false,
        onEdit: {},
        onRewrite: {},
        onStartProduction: {},
    )
}

#Preview("다시 쓴 대본") {
    ScriptReviewView(
        script: WorrySuggestion.toothbrushing.sampleRewrittenScript,
        hasUsedFreeRewrite: true,
        onEdit: {},
        onRewrite: {},
        onStartProduction: {},
    )
}
