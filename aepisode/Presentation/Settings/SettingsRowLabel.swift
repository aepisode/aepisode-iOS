//
//  SettingsRowLabel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct SettingsRowLabel: View {
    let title: String
    var detail: String?
    /// false면 자리는 그대로 두고 글자만 숨긴다. 값을 불러오는 동안 줄 높이가 바뀌지 않게 할 때 쓴다.
    var isDetailVisible = true
    var topPadding: CGFloat = 17
    var bottomPadding: CGFloat = 17

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .scaledTextStyle(size: 15, lineHeight: 22, weight: .bold, relativeTo: .subheadline)
                    .foregroundStyle(.ink)
                if let detail {
                    Text(detail)
                        .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
                        .foregroundStyle(.inkSecondary)
                        .opacity(isDetailVisible ? 1 : 0)
                        .animation(.easeOut(duration: 0.2), value: isDetailVisible)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(.iconNext)
                .padding(.trailing, 9)
                .accessibilityHidden(true)
        }
        .padding(.top, topPadding)
        .padding(.bottom, bottomPadding)
        .settingsRowDivider()
        .contentShape(Rectangle())
    }
}

extension View {
    func settingsRowDivider() -> some View {
        return VStack(spacing: 0) {
            self
            Rectangle()
                .fill(.dividerLine)
                .frame(height: 1)
        }
    }
}
