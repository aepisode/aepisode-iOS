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
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 0)

                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)

                        Text("로그인하지 못했어요")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)

                        Text("연결을 확인한 뒤 다시 시도해 주세요.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("계정 연결이 중단됐어요")
                            .font(.headline)

                        Text("인증을 취소했거나 네트워크가 불안정할 수 있어요. 기존 정보는 그대로 남아 있어요.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))

                    Spacer(minLength: 0)

                    Button(action: onReturnToLogin) {
                        Text("로그인 화면으로")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(24)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        LoginFailureView(onReturnToLogin: {})
    }
}
