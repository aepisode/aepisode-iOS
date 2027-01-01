//
//  SampleMarketingConsentRepository.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

import Foundation
import os

// TODO(#51): 동의 API를 연결할 때 샘플 저장소와 실패 재현 실행 인자를 지운다.
actor SampleMarketingConsentRepository: MarketingConsentRepository {
    private let key = "sampleMarketingConsent"
    private let defaults: UserDefaults
    private var remainingFetchFailures: Int
    private var remainingUpdateFailures: Int
    private let logger = Logger(subsystem: "com.aepisode.app", category: "sample-consent")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        remainingFetchFailures = defaults.integer(forKey: "marketingConsentFetchFailures")
        remainingUpdateFailures = defaults.integer(forKey: "marketingConsentUpdateFailures")
    }

    func fetchConsent() async throws -> Bool {
        guard remainingFetchFailures <= 0 else {
            remainingFetchFailures -= 1
            logger.notice("Simulated marketing consent fetch failure")
            throw AppError.connectionFailed
        }
        logger.notice("Fetched sample marketing consent")
        return defaults.bool(forKey: key)
    }

    func updateConsent(_ isAgreed: Bool) async throws {
        guard remainingUpdateFailures <= 0 else {
            remainingUpdateFailures -= 1
            logger.notice("Simulated marketing consent update failure")
            throw AppError.connectionFailed
        }
        defaults.set(isAgreed, forKey: key)
        logger.notice("Saved sample marketing consent")
    }
}
