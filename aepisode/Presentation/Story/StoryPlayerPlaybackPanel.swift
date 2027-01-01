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
    let isPaused: Bool
    let onPause: () -> Void
    let onResume: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            playbackButton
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

    private var playbackButton: some View {
        let tapTopInset: CGFloat = 18
        let tapBottomInset: CGFloat = 5
        return Button(action: isPaused ? onResume : onPause) {
            // 글자가 바뀔 때 진행 바가 움직이지 않도록 두 글자를 겹쳐 넓은 쪽의 너비를 늘 차지한다.
            ZStack(alignment: .leading) {
                Text("일시정지")
                    .opacity(isPaused ? 0 : 1)
                Text("이어서 보기")
                    .opacity(isPaused ? 1 : 0)
            }
            // 버튼을 누를 때의 효과가 투명도에도 걸려 두 글자가 겹쳐 보이지 않게 한다.
            .animation(nil, value: isPaused)
            .scaledTextStyle(size: 14, lineHeight: 21, weight: .bold, relativeTo: .subheadline)
            .foregroundStyle(.playerPanelInk)
            .padding(.trailing, 10)
            .frame(minWidth: 80, alignment: .leading)
            .padding(.top, tapTopInset)
            .padding(.bottom, tapBottomInset)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isPaused ? "이어서 보기" : "일시정지")
        .padding(.top, -tapTopInset)
        .padding(.bottom, -tapBottomInset)
    }

    private var progressBar: some View {
        let progress = duration > .zero ? min(1, max(0, elapsed / duration)) : 0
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
