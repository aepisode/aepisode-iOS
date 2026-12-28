//
//  SettingsView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        List {
            // TODO(#57): 설정 화면이 구현되면 로그아웃·회원 탈퇴 메뉴로 교체한다.
            NavigationLink("로그아웃", value: AppRoute.logoutConfirmation)
            NavigationLink("회원 탈퇴", value: AppRoute.withdrawalConfirmation)
        }
        .navigationTitle("설정")
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
