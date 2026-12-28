//
//  StoryPlayerPauseDialog.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct StoryPlayerPauseDialog: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let onResume: () -> Void
    let onRestart: () -> Void
    let onStop: () -> Void

    var body: some View {
        ZStack {
            Color.ink.opacity(0.52)
                .ignoresSafeArea()
            ViewThatFits(in: .vertical) {
                card
                ScrollView {
                    card
                }
            }
            .padding(.vertical, 21)
            .frame(maxHeight: .infinity)
            .ignoresSafeArea(edges: .bottom)
        }
        .accessibilityAddTraits(.isModal)
    }

    private var card: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        return VStack(spacing: 0) {
            Text("이야기를 잠시 멈췄어요")
                .scaledTextStyle(size: 24, lineHeight: 35, weight: .bold, relativeTo: .title2)
                .foregroundStyle(.ink)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Button(action: onResume) {
                buttonLabel("이어서 보기")
                    .foregroundStyle(.white)
                    .background(.ink, in: RoundedRectangle(cornerRadius: 12, style: .circular))
            }
            .padding(.top, 31)
            layout {
                secondaryButton("처음부터", action: onRestart)
                secondaryButton("그만 보기", action: onStop)
            }
            .padding(.top, 27)
        }
        .buttonStyle(.plain)
        .padding(.top, 31)
        .padding(.bottom, 50)
        .padding(.horizontal, 40)
        .frame(maxWidth: 460)
        .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .circular))
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        return Button(action: action) {
            buttonLabel(title)
                .foregroundStyle(.ink)
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .circular)
                        .strokeBorder(.dividerLine)
                }
        }
    }

    private func buttonLabel(_ title: String) -> some View {
        return Text(title)
            .scaledTextStyle(size: 15, lineHeight: 21, weight: .bold, relativeTo: .subheadline)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 50)
            .contentShape(Rectangle())
    }
}
