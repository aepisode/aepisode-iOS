//
//  StoryPlayerControls.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct StoryPlayerControls<Buttons: View>: View {
    enum CaptionStyle {
        case question
        case ending
        case announcement
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let caption: String
    let captionStyle: CaptionStyle
    let safeAreaInsets: EdgeInsets
    @ViewBuilder let buttons: Buttons

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView {
                content
                    .padding(.top, 62)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    private var content: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 24))
        return VStack(spacing: captionStyle == .announcement ? 13 : 11) {
            captionLabel
            layout {
                buttons
            }
        }
        .padding(.leading, max(0, 16 - safeAreaInsets.leading))
        .padding(.trailing, max(0, 16 - safeAreaInsets.trailing))
        .padding(.bottom, max(0, 16 - safeAreaInsets.bottom))
        .frame(maxWidth: .infinity)
    }

    private var captionLabel: some View {
        let isAnnouncement = captionStyle == .announcement
        let height: CGFloat = isAnnouncement ? 44 : 40
        return Text(caption)
            .scaledTextStyle(
                size: captionSize,
                lineHeight: captionSize * 1.45,
                weight: .bold,
                relativeTo: captionStyle == .ending ? .headline : .title3,
            )
            .foregroundStyle(.playerInk)
            .multilineTextAlignment(.center)
            .padding(.horizontal, isAnnouncement ? 26 : 23)
            .padding(.vertical, 4)
            .frame(minHeight: height)
            .background {
                RoundedRectangle(cornerRadius: height / 2, style: .circular)
                    .fill(.white.opacity(isAnnouncement ? 0.96 : 0.94))
                    .shadow(color: .playerShadow, radius: 5, y: 4)
            }
    }

    private var captionSize: CGFloat {
        switch captionStyle {
        case .question:
            return 21
        case .ending:
            return 18
        case .announcement:
            return 22
        }
    }
}
