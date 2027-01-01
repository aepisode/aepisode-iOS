//
//  MarketingConsentCache.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

/// 조회나 변경에 성공해 서버와 같다고 확인한 값만 저장한다. 확인한 적이 없으면 `load()`는 nil이다.
protocol MarketingConsentCache {
    func load() -> Bool?
    func save(_ isAgreed: Bool)
}
