//
//  WithdrawalCompleteView.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

struct WithdrawalCompleteView: View {
    let onReturnToStart: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("회원 탈퇴가 완료됐어요")
                            .font(.title2.bold())

                        Text("애피소드를 이용해 주셔서 감사합니다.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)

                    Button(action: returnToStart) {
                        Text("처음으로")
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
        // 기본 뒤로 가기 버튼을 숨기면 탈퇴 확인 화면으로 밀어서 되돌아가는 동작도 함께 막힌다.
        .navigationBarBackButtonHidden()
    }

    private var primaryActionColor: Color {
        return colorScheme == .dark
            ? Color(red: 51 / 255, green: 65 / 255, blue: 85 / 255)
            : Color(red: 15 / 255, green: 23 / 255, blue: 42 / 255)
    }

    private func returnToStart() {
        // TODO(#49): 탈퇴 완료 뒤 시작 화면으로 돌아가는 전체 흐름을 연결한다.
        onReturnToStart()
    }
}

#Preview {
    NavigationStack {
        WithdrawalCompleteView(onReturnToStart: {})
    }
}
