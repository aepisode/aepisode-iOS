//
//  SampleStarRepository.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

import Foundation
import os

// TODO(#51): 별 API를 연결할 때 샘플 저장소와 빈 내역·실패 재현 실행 인자를 지운다.
actor SampleStarRepository: StarRepository {
    private let balance = 1
    private let transactions: [StarTransaction]
    private var remainingBalanceFailures: Int
    private var remainingHistoryFailures: Int
    private let logger = Logger(subsystem: "com.aepisode.app", category: "sample-star")

    init(defaults: UserDefaults = .standard, now: Date = .now) {
        transactions = defaults.bool(forKey: "emptyStarHistory") ? [] : Self.sampleTransactions(now: now)
        remainingBalanceFailures = defaults.integer(forKey: "starFetchFailures")
        remainingHistoryFailures = defaults.integer(forKey: "starHistoryFetchFailures")
    }

    func fetchBalance() async throws -> Int {
        guard remainingBalanceFailures <= 0 else {
            remainingBalanceFailures -= 1
            logger.notice("Simulated star balance fetch failure")
            throw AppError.connectionFailed
        }
        logger.notice("Fetched sample star balance")
        return balance
    }

    func fetchHistory() async throws -> StarHistory {
        guard remainingHistoryFailures <= 0 else {
            remainingHistoryFailures -= 1
            logger.notice("Simulated star history fetch failure")
            throw AppError.connectionFailed
        }
        logger.notice("Fetched sample star history")
        return StarHistory(balance: balance, transactions: transactions)
    }

    private static func sampleTransactions(now: Date) -> [StarTransaction] {
        let calendar = StarTransaction.resetCalendar
        func occurredAt(daysAgo: Int, hour: Int, minute: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }
        return [
            StarTransaction(
                id: "star-1",
                kind: .refund,
                amount: 1,
                occurredAt: occurredAt(daysAgo: 0, hour: 18, minute: 43),
            ),
            StarTransaction(
                id: "star-2",
                kind: .use,
                amount: -1,
                occurredAt: occurredAt(daysAgo: 0, hour: 18, minute: 40),
            ),
            StarTransaction(
                id: "star-3",
                kind: .dailyGrant,
                amount: 1,
                occurredAt: occurredAt(daysAgo: 0, hour: 0, minute: 0),
            ),
            StarTransaction(
                id: "star-4",
                kind: .use,
                amount: -1,
                occurredAt: occurredAt(daysAgo: 1, hour: 20, minute: 10),
                storyTitle: "아름이와 속삭이는 칫솔",
            ),
        ]
    }
}
