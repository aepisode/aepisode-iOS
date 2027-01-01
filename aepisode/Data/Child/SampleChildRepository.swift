//
//  SampleChildRepository.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

import Foundation
import os

// TODO(#51): 아이 정보 API를 연결할 때 샘플 저장소와 실패 재현 실행 인자를 지운다.
actor SampleChildRepository: ChildRepository {
    private var child = Child(name: "아름이", birthYear: 2021, birthMonth: 5, gender: .girl)
    private var remainingFetchFailures: Int
    private var remainingUpdateFailures: Int
    private let logger = Logger(subsystem: "com.aepisode.app", category: "sample-child")

    init(defaults: UserDefaults = .standard) {
        remainingFetchFailures = defaults.integer(forKey: "childFetchFailures")
        remainingUpdateFailures = defaults.integer(forKey: "childUpdateFailures")
    }

    func fetchChild() async throws -> Child {
        guard remainingFetchFailures <= 0 else {
            remainingFetchFailures -= 1
            logger.notice("Simulated child fetch failure")
            throw AppError.connectionFailed
        }
        logger.notice("Fetched sample child")
        return child
    }

    func updateChild(_ child: Child) async throws -> Child {
        guard remainingUpdateFailures <= 0 else {
            remainingUpdateFailures -= 1
            logger.notice("Simulated child update failure")
            throw AppError.connectionFailed
        }
        self.child = child
        logger.notice("Saved sample child")
        return child
    }
}
