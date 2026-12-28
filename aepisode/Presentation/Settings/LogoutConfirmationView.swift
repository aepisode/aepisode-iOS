//
//  LogoutConfirmationView.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

struct LogoutConfirmationView: View {
    let onLogout: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("로그아웃할까요?")
                            .font(.title2.bold())

                        Text("같은 계정으로 로그인하면 다시 볼 수 있어요.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)

                    Button(action: logout) {
                        Text("로그아웃")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 12))
                    .tint(primaryActionColor)
                }
                .padding(24)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .topLeading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var primaryActionColor: Color {
        return colorScheme == .dark
            ? Color(red: 51 / 255, green: 65 / 255, blue: 85 / 255)
            : Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
    }

    private func logout() {
        // TODO(#48): 실제 로그아웃 요청과 기기에 저장된 정보 삭제를 연결한다.
        // TODO(#49): 로그아웃 뒤 시작 화면으로 돌아가는 전체 흐름을 연결한다.
        onLogout()
    }
}

#Preview {
    NavigationStack {
        LogoutConfirmationView(onLogout: {})
    }
}
