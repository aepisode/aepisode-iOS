//
//  MarketingConsentRepository.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

nonisolated protocol MarketingConsentRepository: Sendable {
    func fetchConsent() async throws -> Bool
    func updateConsent(_ isAgreed: Bool) async throws
}
