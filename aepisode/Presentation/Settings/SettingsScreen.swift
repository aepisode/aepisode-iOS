//
//  SettingsScreen.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct SettingsScreenTitle: View {
    let title: String

    var body: some View {
        Text(title)
            .scaledTextStyle(size: 23, lineHeight: 33, weight: .bold, relativeTo: .title2)
            .foregroundStyle(.ink)
            .accessibilityAddTraits(.isHeader)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// 본문에 `SettingsScreenTitle`이 있는 화면에 쓴다. `title`은 다음 화면의 뒤로 가기에만 쓰이고 막대에는 보이지 않는다.
    func settingsScreenStyle(title: String) -> some View {
        return background(.white)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            // editor 역할은 뒤로 가기 버튼의 글자를 숨기고 화살표만 남긴다.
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
