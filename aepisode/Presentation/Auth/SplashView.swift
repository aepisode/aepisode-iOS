//
//  SplashView.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void
    @State private var hasFinished = false

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    Text("애피소드")
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)

                    Text("우리 아이의 하루가 동화가 되는 곳")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 24)
                .padding(.top, max(24, proxy.size.height * 0.28))
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            finish()
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // TODO(#49): 로그인 상태 확인이 연결되면 고정 대기 대신 세션 확인 완료 시 이동한다.
            do {
                try await Task.sleep(for: .seconds(1.5))
            } catch {
                return
            }
            finish()
        }
    }

    private func finish() {
        guard !hasFinished else {
            return
        }
        hasFinished = true
        onFinish()
    }
}

#Preview {
    NavigationStack {
        SplashView(onFinish: {})
    }
}
