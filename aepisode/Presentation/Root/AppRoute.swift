//
//  AppRoute.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

enum AppRoute: Hashable {
    case storyList
    case storyPlayer(Story)
    case storyCreation
    case myPage
    case profileManagement
    case childManagement
    case termsOfService
    case privacyPolicy
    case privacyConsent
    case starHistory
    case settings
    case splash
    case logoutConfirmation
    case withdrawalConfirmation
    case withdrawalComplete
    case login
    case loginFailure
    case onboarding
    case guardianConsent
    case childRegistration
}
