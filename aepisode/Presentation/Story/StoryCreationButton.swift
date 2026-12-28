//
//  StoryCreationButton.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct StoryCreationButton: View {
    var body: some View {
        NavigationLink(value: AppRoute.storyCreation) {
            Text("＋  동화 만들기")
                .scaledTextStyle(size: 15, lineHeight: 21, weight: .bold, relativeTo: .subheadline)
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .frame(minWidth: 143, minHeight: 54)
                .background(.ink, in: Capsule(style: .circular))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("동화 만들기")
        .padding(.trailing, 27)
        .padding(.vertical, 19)
        .frame(maxWidth: .infinity, alignment: .trailing)
        .background(.white)
    }
}
