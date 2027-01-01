//
//  MyPageView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct MyPageView: View {
    let marketingConsent: MarketingConsentViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SettingsScreenTitle(title: "마이페이지")
                accountCard
                    .padding(.top, 32)
                menuRows
                    .padding(.top, 15)
            }
            .padding(.horizontal, 32)
            .padding(.top, 11)
            .padding(.bottom, 32)
        }
        .buttonStyle(.plain)
        .settingsScreenStyle(title: "마이페이지")
        .onAppear {
            marketingConsent.loadIfNeeded()
        }
    }

    private var accountCard: some View {
        let guardianName = "\(MyPageSample.childName) 보호자"
        return NavigationLink(value: AppRoute.accountInfo) {
            VStack(alignment: .leading, spacing: 9) {
                Text(guardianName)
                    .scaledTextStyle(size: 16, lineHeight: 23, weight: .bold, relativeTo: .callout)
                    .foregroundStyle(.ink)
                Text("로그인 계정 보기   ›")
                    .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                    .foregroundStyle(.inkSecondary)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 17)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity, minHeight: 99, alignment: .topLeading)
            .background(.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .circular))
        }
        .accessibilityLabel("\(guardianName), 로그인 계정 보기")
    }

    private var menuRows: some View {
        let childSummary =
            "\(MyPageSample.childName)   \(MyPageSample.birthYear)년 \(MyPageSample.birthMonth)월생"
        return VStack(spacing: 0) {
            menuRow(.childManagement, title: "아이 정보 관리", detail: childSummary)
            menuRow(
                .starHistory,
                title: "보유한 별과 사용 내역",
                detail: "오늘 남은 별 \(MyPageSample.remainingStarCount)개",
            )
            menuRow(.conversationGuideList, title: "함께 나눌 이야기", detail: "감상별 첫 선택과 질문을 확인해요.")
            NavigationLink(value: AppRoute.settings) {
                SettingsRowLabel(title: "설정", topPadding: 33)
            }
        }
    }

    private func menuRow(_ route: AppRoute, title: String, detail: String) -> some View {
        return NavigationLink(value: route) {
            SettingsRowLabel(title: title, detail: detail, topPadding: 20, bottomPadding: 11)
        }
    }
}

#Preview {
    NavigationStack {
        MyPageView(marketingConsent: .preview(isOn: false))
    }
}
