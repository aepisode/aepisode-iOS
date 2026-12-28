//
//  LoginView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct LoginView: View {
    let onNewUser: () -> Void
    let onExistingUser: () -> Void
    let onLoginFailure: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 0)

                    VStack(spacing: 12) {
                        Text("애피소드")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)

                        Text("오늘 있었던 일을 우리 아이만의 동화로 만들어요.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    Spacer(minLength: 0)

                    VStack(spacing: 12) {
                        Button(action: continueWithApple) {
                            Label("Apple로 계속하기", systemImage: "applelogo")
                                .font(.headline)
                                .foregroundStyle(appleButtonForeground)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(appleButtonBackground, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)

                        Text("처음 이용하시면 보호자 동의 후 아이 정보를 입력해 주세요")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var appleButtonBackground: Color {
        return colorScheme == .dark ? .white : .black
    }

    private var appleButtonForeground: Color {
        return colorScheme == .dark ? .black : .white
    }

    private func continueWithApple() {
        // TODO(#48): 실제 Apple 로그인과 신규·기존 사용자 판단 결과에 따라 onNewUser, onExistingUser, onLoginFailure로 분기한다.
        onNewUser()
    }
}

#Preview {
    NavigationStack {
        LoginView(onNewUser: {}, onExistingUser: {}, onLoginFailure: {})
    }
}
