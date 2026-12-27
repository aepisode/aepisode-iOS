//
//  MyPageView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct MyPageView: View {
    var body: some View {
        List {
            Section {
                // TODO: 로그인을 띄우는 시점이 정해지면 이 임시 링크를 지운다.
                NavigationLink("로그인", value: AppRoute.login)
                NavigationLink("내 정보 관리", value: AppRoute.profileManagement)
                NavigationLink("아이 정보 관리", value: AppRoute.childManagement)
                NavigationLink("별 사용 내역", value: AppRoute.starHistory)
                NavigationLink("설정", value: AppRoute.settings)
            }
            Section {
                NavigationLink("이용 약관", value: AppRoute.termsOfService)
                NavigationLink("개인정보 처리방침", value: AppRoute.privacyPolicy)
                NavigationLink("개인정보 동의와 철회", value: AppRoute.privacyConsent)
            }
        }
        .navigationTitle("마이페이지")
    }
}

#Preview {
    NavigationStack {
        MyPageView()
    }
}
