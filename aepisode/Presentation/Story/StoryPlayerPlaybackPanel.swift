//
//  StoryPlayerPlaybackPanel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct StoryPlayerPlaybackPanel: View {
    let elapsed: Duration
    let duration: Duration
    let safeAreaInsets: EdgeInsets
    let onPause: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            pauseButton
            progressBar
            Text("\(elapsed.formatted(Self.timeStyle)) / \(duration.formatted(Self.timeStyle))")
                .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
                .foregroundStyle(.playerPanelInkSecondary)
                .padding(.leading, 10)
                .accessibilityHidden(true)
        }
        .padding(.top, 14)
        .padding(.bottom, max(0, 26 - safeAreaInsets.bottom))
        .padding(.leading, max(0, 35 - safeAreaInsets.leading))
        .padding(.trailing, max(0, 43 - safeAreaInsets.trailing))
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .circular)
                .fill(.white.opacity(0.92))
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .ignoresSafeArea()
        }
    }

    private static let timeStyle = Duration.TimeFormatStyle(pattern: .minuteSecond)

    private var pauseButton: some View {
        let tapTopInset: CGFloat = 18
        let tapBottomInset: CGFloat = 5
        return Button(action: onPause) {
            Text("일시정지")
                .scaledTextStyle(size: 14, lineHeight: 21, weight: .bold, relativeTo: .subheadline)
                .foregroundStyle(.playerPanelInk)
                .padding(.trailing, 10)
                .frame(minWidth: 80, alignment: .leading)
                .padding(.top, tapTopInset)
                .padding(.bottom, tapBottomInset)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, -tapTopInset)
        .padding(.bottom, -tapBottomInset)
    }

    private var progressBar: some View {
        let progress = min(1, max(0, elapsed / duration))
        return Capsule()
            .fill(.playerTrack)
            .overlay {
                GeometryReader { proxy in
                    Capsule()
                        .fill(.playerPanelInkSecondary)
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 5)
            .accessibilityElement()
            .accessibilityLabel("재생 위치")
            .accessibilityValue(
                "\(duration.formatted(.units(width: .wide))) 중 \(elapsed.formatted(.units(width: .wide)))",
            )
    }
}
