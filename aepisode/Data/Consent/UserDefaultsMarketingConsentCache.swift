//
//  UserDefaultsMarketingConsentCache.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

import Foundation

// TODO(#48): 로그아웃과 탈퇴를 연결할 때 이 값을 지워, 다른 계정에 이전 계정의 값이 보이지 않게 한다.
final class UserDefaultsMarketingConsentCache: MarketingConsentCache {
    private let key = "marketingConsent"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> Bool? {
        return defaults.object(forKey: key) as? Bool
    }

    func save(_ isAgreed: Bool) {
        defaults.set(isAgreed, forKey: key)
    }
}
