//
//  WithdrawalConfirmationView.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

struct WithdrawalConfirmationView: View {
    let onWithdraw: () -> Void

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    Text("정말 탈퇴하시겠어요?")
                        .font(.title2.bold())

                    VStack(alignment: .leading, spacing: 8) {
                        Text("삭제 후에는 복구할 수 없어요")
                            .font(.headline)

                        Text("아이 정보와 동화, 함께 나눌 이야기가 삭제돼요. 법령에 따라 보관할 정보는 별도로 관리해요.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))

                    Spacer(minLength: 0)

                    Button(role: .destructive, action: withdraw) {
                        Text("회원 탈퇴하기")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 12))
                }
                .padding(24)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height, alignment: .topLeading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func withdraw() {
        // TODO(#48): 실제 회원 탈퇴 요청과 기기에 저장된 정보 삭제를 연결한다.
        onWithdraw()
    }
}

#Preview {
    NavigationStack {
        WithdrawalConfirmationView(onWithdraw: {})
    }
}
