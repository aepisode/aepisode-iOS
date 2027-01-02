//
//  RootView.swift
//  aepisode
//
//  Created by 성환 on 12/20/26.
//

import SwiftUI

struct RootView: View {
    let viewModelFactory: any ViewModelFactory
    @State private var path: [AppRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            MainView(viewModel: viewModelFactory.makeMainViewModel(), starStore: viewModelFactory.starStore)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    temporaryMenu
                }
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
        // 뒤로 가기 화살표 색은 화면 안에서 바꿀 수 없어 NavigationStack에서 정한다.
        .tint(isLightOnlyScreen ? .ink : nil)
        .preferredColorScheme(isLightOnlyScreen ? .light : nil)
        // TODO(#49): 시작 화면에서 로그인을 확인하게 되면 첫 조회를 로그인 확인 직후로 옮긴다.
        .task {
            await viewModelFactory.starStore.loadIfNeeded()
        }
        .onReturnToForeground(perform: refreshStars)
    }

    private func refreshStars() {
        // 별 사용 내역은 돌아올 때 스스로 내역을 조회하고, 그 응답으로 개수도 맞춘다.
        guard path.last != .starHistory else {
            return
        }
        Task {
            await viewModelFactory.starStore.refresh()
        }
    }

    private var isLightOnlyScreen: Bool {
        switch path.last {
        case nil, .storyList, .storyPlayer,
             .myPage, .accountInfo, .childManagement, .termsAndConsent, .settings,
             .conversationGuideList, .conversationGuideDetail, .conversationGuideBeforeViewing, .starHistory:
            return true
        default:
            return false
        }
    }

    // TODO(#49): 하단 탭이 생기면 임시 이동 메뉴를 지운다.
    private var temporaryMenu: some View {
        return Menu("임시 이동 메뉴", systemImage: "ellipsis.circle") {
            Button("마이페이지") { path.append(.myPage) }
            Button("시작 화면") { path.append(.splash) }
            Button("로그인") { path.append(.login) }
            Button("로그인 실패") { path.append(.loginFailure) }
            Button("온보딩") { path.append(.onboarding) }
        }
        .font(.footnote)
        .tint(.inkSecondary)
        .frame(maxWidth: .infinity, minHeight: 78)
        .background(.white)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(.dividerLine)
                .frame(height: 1)
        }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case let .storyList(initialTab):
            StoryListView(viewModel: viewModelFactory.makeStoryListViewModel(initialTab: initialTab))
        case let .storyPlayer(story):
            StoryPlayerView(viewModel: viewModelFactory.makeStoryPlayerViewModel(story: story))
        case .storyCreation:
            StoryCreationView(viewModel: viewModelFactory.makeStoryCreationViewModel())
        case .myPage:
            MyPageView(childStore: viewModelFactory.childStore, starStore: viewModelFactory.starStore)
        case .accountInfo:
            AccountInfoView()
        case .childManagement:
            ChildManagementView(viewModel: viewModelFactory.makeChildManagementViewModel())
        case .termsAndConsent:
            TermsAndConsentView()
        case .conversationGuideList:
            ConversationGuideListView(viewModel: viewModelFactory.makeConversationGuideListViewModel())
        case let .conversationGuideDetail(guide):
            ConversationGuideDetailView(viewModel: viewModelFactory.makeConversationGuideDetailViewModel(guide: guide))
        case let .conversationGuideBeforeViewing(story):
            ConversationGuideBeforeViewingView(story: story)
        case .starHistory:
            StarHistoryView(viewModel: viewModelFactory.makeStarHistoryViewModel())
        case .settings:
            SettingsView()
        case .splash:
            SplashView(onFinish: replaceSplashWithLogin)
        case .logoutConfirmation:
            LogoutConfirmationView(onLogout: resetToLogin)
        case .withdrawalConfirmation:
            WithdrawalConfirmationView(onWithdraw: showWithdrawalComplete)
        case .withdrawalComplete:
            WithdrawalCompleteView(onReturnToStart: resetToLogin)
        case .login:
            LoginView(
                onNewUser: { path.append(.onboarding) },
                onExistingUser: { path.removeAll() },
                onLoginFailure: { path.append(.loginFailure) },
            )
        case .loginFailure:
            LoginFailureView(onReturnToLogin: returnToLogin)
        case .onboarding:
            TermsAgreementView(onContinue: { path.append(.guardianConsent) })
        case .guardianConsent:
            GuardianConsentView(onSent: { path.append(.childRegistration) })
        case .childRegistration:
            ChildRegistrationView(onStart: { path.removeAll() })
        }
    }

    private func replaceSplashWithLogin() {
        guard path.last == .splash else {
            return
        }
        path[path.count - 1] = .login
    }

    private func returnToLogin() {
        if let loginIndex = path.lastIndex(of: .login) {
            path = Array(path.prefix(through: loginIndex))
        } else if path.last == .loginFailure {
            path[path.count - 1] = .login
        } else {
            path.append(.login)
        }
    }

    private func showWithdrawalComplete() {
        guard path.last != .withdrawalComplete else {
            return
        }
        path.append(.withdrawalComplete)
    }

    private func resetToLogin() {
        // TODO(#49): 로그인 상태에 따라 앱 첫 화면을 바꾸는 전체 흐름으로 교체한다.
        path = [.login]
    }
}

#Preview {
    RootView(viewModelFactory: PreviewViewModelFactory())
}
