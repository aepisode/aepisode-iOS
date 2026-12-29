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
            MainView()
                .navigationDestination(for: AppRoute.self) { route in
                    destination(for: route)
                }
        }
    }

    @ViewBuilder
    private func destination(for route: AppRoute) -> some View {
        switch route {
        case .storyList:
            StoryListView(viewModel: viewModelFactory.makeStoryListViewModel())
        case let .storyPlayer(story):
            StoryPlayerView(story: story)
        case .storyCreation:
            StoryCreationView()
        case .myPage:
            MyPageView()
        case .profileManagement:
            ProfileManagementView()
        case .childManagement:
            ChildManagementView()
        case .termsOfService:
            TermsOfServiceView()
        case .privacyPolicy:
            PrivacyPolicyView()
        case .privacyConsent:
            PrivacyConsentView()
        case .starHistory:
            StarHistoryView()
        case .settings:
            SettingsView()
        case .splash:
            SplashView(onFinish: replaceSplashWithLogin)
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
}

#Preview {
    RootView(viewModelFactory: PreviewViewModelFactory())
}
