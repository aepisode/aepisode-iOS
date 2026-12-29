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
                VStack(spacing: 0) {
                    VStack(spacing: 20) {
                        Text("애피소드")
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)

                        Text("오늘 있었던 일을\n우리 아이만의 동화로 만들어요.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }

                    Spacer(minLength: 32)

                    VStack(spacing: 20) {
                        // TODO(#48): 실제 Apple 로그인 연결 시 HIG에 맞춰 시스템 SignInWithAppleButton(.continue)과
                        // 라이트(.whiteOutline)/다크(.white) 스타일 적용을 검토한다.
                        Button(action: continueWithApple) {
                            HStack(spacing: 10) {
                                Image(systemName: "applelogo")
                                    .font(.title3)
                                Text("Apple로 계속하기")
                                    .font(.headline)
                            }
                            .foregroundStyle(Color.black)
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                            .overlay {
                                if colorScheme == .light {
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(Color(.systemGray4), lineWidth: 1)
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        Text("처음 이용하시면 보호자 동의 후\n아이 정보를 입력해 주세요.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, max(24, proxy.size.height * 0.17))
                .padding(.bottom, max(24, proxy.size.height * 0.18))
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationBarTitleDisplayMode(.inline)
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
