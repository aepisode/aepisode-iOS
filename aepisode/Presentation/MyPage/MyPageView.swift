//
//  MyPageView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct MyPageView: View {
    let childStore: ChildStore
    let starStore: StarStore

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
        .task {
            await childStore.loadIfNeeded()
        }
        .task {
            await starStore.loadIfNeeded()
        }
    }

    private var accountCard: some View {
        let guardianName = childStore.child.map { "\($0.name) 보호자" } ?? "보호자"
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
        return VStack(spacing: 0) {
            menuRow(.childManagement, title: "아이 정보 관리", detail: childSummary)
            menuRow(
                .starHistory,
                title: "보유한 별과 사용 내역",
                detail: starSummary,
                isDetailVisible: starStore.state != .loading,
            )
            menuRow(.conversationGuideList, title: "함께 나눌 이야기", detail: "감상별 첫 선택과 질문을 확인해요.")
            NavigationLink(value: AppRoute.settings) {
                SettingsRowLabel(title: "설정", topPadding: 33)
            }
        }
    }

    private var childSummary: String {
        switch childStore.state {
        case .loading:
            // 빈 문자열이면 줄 높이가 사라져 조회가 끝날 때 아래 메뉴가 밀린다.
            return " "
        case let .loaded(child):
            return "\(child.name)   \(child.birthYear)년 \(child.birthMonth)월생"
        case .failed:
            return "정보를 불러오지 못했어요"
        }
    }

    private var starSummary: String {
        switch starStore.state {
        case .loading:
            return "오늘 남은 별"
        case let .loaded(balance):
            return "오늘 남은 별 \(balance)개"
        case .failed:
            return "정보를 불러오지 못했어요"
        }
    }

    private func menuRow(
        _ route: AppRoute,
        title: String,
        detail: String,
        isDetailVisible: Bool = true,
    ) -> some View {
        return NavigationLink(value: route) {
            SettingsRowLabel(
                title: title,
                detail: detail,
                isDetailVisible: isDetailVisible,
                topPadding: 20,
                bottomPadding: 11,
            )
        }
    }
}

#Preview {
    let factory = PreviewViewModelFactory()
    NavigationStack {
        MyPageView(childStore: factory.childStore, starStore: factory.starStore)
    }
}
