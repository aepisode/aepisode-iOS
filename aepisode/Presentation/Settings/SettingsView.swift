//
//  SettingsView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct SettingsView: View {
    // TODO(#48): 마케팅 수신 동의를 조회하고 변경을 요청하면 화면에만 있는 이 값을 대체한다.
    @State private var receivesMarketing: Bool

    init(receivesMarketing: Bool = false) {
        _receivesMarketing = State(initialValue: receivesMarketing)
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    SettingsScreenTitle(title: "설정")
                    generalRows
                        .padding(.top, 35)
                    Spacer(minLength: 40)
                    accountRows
                }
                .padding(.horizontal, 32)
                .padding(.top, 11)
                .padding(.bottom, 43)
                // 로그아웃과 회원 탈퇴를 아래에 붙이되, 화면이 모자라면 겹치지 않고 스크롤되게 한다.
                .frame(minHeight: proxy.size.height, alignment: .top)
            }
        }
        .buttonStyle(.plain)
        .settingsScreenStyle(title: "설정")
    }

    private var generalRows: some View {
        return VStack(spacing: 0) {
            NavigationLink(value: AppRoute.termsAndConsent) {
                SettingsRowLabel(title: "약관 및 동의")
            }
            marketingToggle
            Button {
                // TODO(#48): 문의 메일을 연다.
            } label: {
                SettingsRowLabel(title: "문의하기")
            }
            Button {
                // TODO: 동화 신고하기의 동작을 기획에서 정하면 연결한다.
            } label: {
                SettingsRowLabel(title: "동화 신고하기")
            }
        }
    }

    private var accountRows: some View {
        return VStack(spacing: 0) {
            NavigationLink(value: AppRoute.logoutConfirmation) {
                SettingsRowLabel(title: "로그아웃")
            }
            NavigationLink(value: AppRoute.withdrawalConfirmation) {
                SettingsRowLabel(title: "회원 탈퇴", topPadding: 20)
            }
        }
    }

    private var marketingToggle: some View {
        return Toggle(isOn: $receivesMarketing) {
            Text("마케팅 정보 수신")
                .scaledTextStyle(size: 15, lineHeight: 22, weight: .bold, relativeTo: .subheadline)
                .foregroundStyle(.ink)
        }
        .toggleStyle(MarketingToggleStyle())
        .padding(.top, 17)
        .padding(.bottom, 12)
        .settingsRowDivider()
    }
}

/// 시스템 스위치는 꺼진 색과 크기를 바꿀 수 없어 직접 그리고, 손쉬운 사용에는 시스템 `Toggle`로 알린다.
private struct MarketingToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .top, spacing: 8) {
            configuration.label
                .padding(.top, 2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    configuration.isOn.toggle()
                }
            } label: {
                Capsule(style: .circular)
                    .fill(configuration.isOn ? .switchOn : .switchOff)
                    .frame(width: 52, height: 30)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle()
                            .fill(.white)
                            .frame(width: 24, height: 24)
                            .padding(3)
                    }
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.vertical, -7)
            .padding(.trailing, 5)
        }
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) {
                configuration.label
            }
        }
    }
}

#Preview("마케팅 수신 꺼짐") {
    NavigationStack {
        SettingsView()
    }
}

#Preview("마케팅 수신 켜짐") {
    NavigationStack {
        SettingsView(receivesMarketing: true)
    }
}
