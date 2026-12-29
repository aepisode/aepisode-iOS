//
//  TermsAndConsentView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct TermsAndConsentView: View {
    private let consentItems = [
        "[필수] 서비스 이용약관",
        "[필수] 보호자 개인정보 수집 및 이용",
        "[필수] 아동 개인정보 수집 및 이용",
        "[필수] 외부 AI 서비스 정보 전송",
        "[선택] 마케팅 정보 수신",
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SettingsScreenTitle(title: "약관 및 동의")
                caption("항목을 누르면 자세한 내용을 볼 수 있어요.")
                    .padding(.top, 11)
                caption("동의 항목")
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 27)
                ForEach(consentItems, id: \.self) { item in
                    documentRow(item, topPadding: item == consentItems.first ? 11 : 17)
                }
                caption("그 밖의 안내")
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 72)
                documentRow("개인정보 처리방침", topPadding: 11)
                documentRow("동의 철회")
            }
            .padding(.horizontal, 32)
            .padding(.top, 11)
            .padding(.bottom, 32)
        }
        .settingsScreenStyle(title: "약관 및 동의")
    }

    private func caption(_ text: String) -> some View {
        return Text(text)
            .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
            .foregroundStyle(.inkSecondary)
    }

    private func documentRow(_ title: String, topPadding: CGFloat = 17) -> some View {
        return Button {
            // TODO(#48): 항목에 맞는 약관 문서나 동의 철회 화면을 연다.
        } label: {
            SettingsRowLabel(title: title, topPadding: topPadding)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        TermsAndConsentView()
    }
}
