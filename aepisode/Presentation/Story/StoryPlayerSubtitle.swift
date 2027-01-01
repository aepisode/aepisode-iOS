//
//  StoryPlayerSubtitle.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import SwiftUI

struct StoryPlayerSubtitle: View {
    let text: String
    let maxHeight: CGFloat

    var body: some View {
        // 큰 글자 설정에서 그림과 버튼을 가리지 않도록, 높이를 넘으면 들어갈 때까지 글자를 줄인다.
        ViewThatFits(in: .vertical) {
            label
            label.dynamicTypeSize(...DynamicTypeSize.accessibility1)
            label.dynamicTypeSize(...DynamicTypeSize.large)
            label.lineLimit(2)
                .dynamicTypeSize(...DynamicTypeSize.large)
        }
        .frame(maxHeight: maxHeight, alignment: .bottom)
    }

    private var label: some View {
        return Text(text)
            .scaledTextStyle(size: 18, lineHeight: 26, weight: .bold, relativeTo: .headline)
            .foregroundStyle(.playerInk)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 23)
            .padding(.vertical, 4)
            .frame(minHeight: 40)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .circular)
                    .fill(.white.opacity(0.94))
                    .shadow(color: .playerShadow, radius: 5, y: 4)
            }
    }
}
