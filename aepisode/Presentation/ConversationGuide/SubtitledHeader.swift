//
//  SubtitledHeader.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct SubtitledHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .scaledTextStyle(size: 23, lineHeight: 33, weight: .bold, relativeTo: .title2)
                .foregroundStyle(.ink)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                .foregroundStyle(.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 11)
    }
}

extension View {
    /// 본문에 큰 제목이 있는 화면에서 막대의 제목 자리를 비운다. `title`은 다음 화면의 뒤로 가기 버튼에 쓰인다.
    func navigationTitleShownInBody(_ title: String) -> some View {
        return navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarRole(.editor)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Color.clear
                        .frame(width: 0, height: 0)
                        .accessibilityHidden(true)
                }
            }
    }
}
