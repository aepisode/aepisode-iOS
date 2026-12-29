//
//  StoryPlayerChoiceButton.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct StoryPlayerChoiceButton: View {
    let title: String
    let icon: ImageResource
    let background: ColorResource
    var titleSize: CGFloat = 24
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .circular)
        Button(action: action) {
            HStack(spacing: 0) {
                Image(icon)
                    .accessibilityHidden(true)
                Text(title)
                    .scaledTextStyle(
                        size: titleSize,
                        lineHeight: titleSize * 1.45,
                        weight: .bold,
                        relativeTo: .title2,
                    )
                    .foregroundStyle(.playerInk)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 7)
            }
            .padding(.leading, 17)
            .padding(.vertical, 10)
            .frame(minHeight: 76)
            .background {
                shape
                    .fill(Color(background))
                    .shadow(color: .playerShadow, radius: 5, y: 4)
            }
            .overlay {
                shape.strokeBorder(.white, lineWidth: 3)
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
    }
}
