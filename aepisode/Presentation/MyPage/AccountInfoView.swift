//
//  AccountInfoView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct AccountInfoView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SettingsScreenTitle(title: "계정 정보")
                Text("로그인한 계정은 변경할 수 없어요.")
                    .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                    .foregroundStyle(.inkSecondary)
                    .padding(.top, 9)
                loginAccount
                    .padding(.top, 46)
            }
            .padding(.horizontal, 32)
            .padding(.top, 11)
            .padding(.bottom, 32)
        }
        .settingsScreenStyle(title: "계정 정보")
    }

    private var loginAccount: some View {
        return VStack(alignment: .leading, spacing: 9) {
            Text("로그인 계정")
                .scaledTextStyle(size: 16, lineHeight: 23, weight: .bold, relativeTo: .callout)
                .foregroundStyle(.ink)
            Text(MyPageSample.loginDescription)
                .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                .foregroundStyle(.inkSecondary)
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 15)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .background(.chipBackground, in: RoundedRectangle(cornerRadius: 16, style: .circular))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        AccountInfoView()
    }
}
