//
//  SettingsView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct SettingsView: View {
    let marketingConsent: MarketingConsentViewModel
    @State private var supportContact: SupportContactViewModel
    @State private var showsSaveFailure = false
    @Environment(\.openURL) private var openURL

    init(marketingConsent: MarketingConsentViewModel, supportContact: SupportContactViewModel) {
        self.marketingConsent = marketingConsent
        _supportContact = State(initialValue: supportContact)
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
        .onAppear {
            marketingConsent.loadIfNeeded()
        }
        .onChange(of: marketingConsent.saveFailureCount) {
            showsSaveFailure = true
        }
        .alert("수신 설정을 변경하지 못했어요", isPresented: $showsSaveFailure) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("잠시 후 다시 시도해 주세요.")
        }
    }

    private var generalRows: some View {
        return VStack(spacing: 0) {
            NavigationLink(value: AppRoute.termsAndConsent) {
                SettingsRowLabel(title: "약관 및 동의")
            }
            marketingToggle
            contactButton
            Button {
                // TODO: 동화 신고하기의 동작을 기획에서 정하면 연결한다.
            } label: {
                SettingsRowLabel(title: "동화 신고하기")
            }
        }
    }

    private var contactButton: some View {
        return Button {
            supportContact.contact { url, completion in
                openURL(url, completion: completion)
            }
        } label: {
            SettingsRowLabel(title: "문의하기")
        }
        .alert("메일 앱을 열 수 없어요", isPresented: $supportContact.showsMailUnavailable) {
            Button("주소 복사") {
                UIPasteboard.general.string = supportContact.email
            }
            Button("확인", role: .cancel) {}
        } message: {
            Text("아래 주소로 문의해 주세요.\n\(supportContact.email)")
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
        let isOn = Binding {
            marketingConsent.isOn
        } set: { newValue in
            marketingConsent.setOn(newValue)
        }
        return Toggle(isOn: isOn) {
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
        SettingsView(marketingConsent: .preview(isOn: false), supportContact: .preview)
    }
}

#Preview("마케팅 수신 켜짐") {
    NavigationStack {
        SettingsView(marketingConsent: .preview(isOn: true), supportContact: .preview)
    }
}
