//
//  LoginFailureView.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

struct LoginFailureView: View {
    let onReturnToLogin: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("로그인하지 못했어요")
                        .font(.title.bold())

                    Text("연결을 확인한 뒤 다시 시도해 주세요.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 56)

                VStack(alignment: .leading, spacing: 12) {
                    Text("계정 연결이 중단됐어요")
                        .font(.headline)

                    Text("인증을 취소했거나 네트워크가 불안정할 수 있어요. 기존 정보는 그대로 남아 있어요.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 28)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            Button("로그인 화면으로", action: onReturnToLogin)
                .buttonStyle(LoginPrimaryButtonStyle())
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .background(Color(.systemBackground))
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

// TODO(#50): 확정 디자인과 공통 컴포넌트가 나오면 온보딩·로그인 공통 Primary 버튼으로 통합한다.
private struct LoginPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(.systemBackground))
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Color(.label), in: RoundedRectangle(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

#Preview {
    NavigationStack {
        LoginFailureView(onReturnToLogin: {})
    }
}
