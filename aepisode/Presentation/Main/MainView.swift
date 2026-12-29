//
//  MainView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct MainView: View {
    var body: some View {
        List {
            NavigationLink("동화 모음", value: AppRoute.storyList)
            NavigationLink("동화 만들기", value: AppRoute.storyCreation)
            NavigationLink("마이페이지", value: AppRoute.myPage)
            // TODO: 온보딩을 띄우는 시점이 정해지면 이 임시 링크를 지운다.
            NavigationLink("온보딩", value: AppRoute.onboarding)
            // TODO(#49): 로그인 상태에 따라 앱 첫 화면을 바꾸면 이 임시 링크를 지운다.
            NavigationLink("시작 화면", value: AppRoute.splash)
            // TODO(#48): 실제 로그인 실패 연결이 끝나면 이 임시 링크를 지운다.
            NavigationLink("로그인 실패", value: AppRoute.loginFailure)
        }
        .navigationTitle("애피소드")
    }
}

#Preview {
    NavigationStack {
        MainView()
    }
}
