//
//  StoryPlayerChoiceButton.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import struct Kingfisher.KFImage
import enum Kingfisher.Source
import SwiftUI

struct StoryPlayerChoiceButton: View {
    enum Artwork {
        case icon(ImageResource)
        case choice(Source)
    }

    let title: String
    let artwork: Artwork
    let background: ColorResource
    var titleSize: CGFloat = 24
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .circular)
        Button(action: action) {
            HStack(spacing: 0) {
                buttonImage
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

    @ViewBuilder
    private var buttonImage: some View {
        switch artwork {
        case let .icon(image):
            Image(image)
        case let .choice(source):
            KFImage(source: source)
                .resizable()
                .scaledToFit()
                .frame(width: 56, height: 56)
        }
    }
}
