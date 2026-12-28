//
//  StarTransaction.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation

nonisolated struct StarTransaction: Identifiable, Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case dailyGrant
        case use
        case refund
    }

    let id: String
    let kind: Kind
    let amount: Int
    let occurredAt: Date
    var storyTitle: String?

    /// 별은 기기 시간대와 관계없이 한국 시간 자정에 초기화된다.
    static var resetCalendar: Calendar {
        return .gregorian(in: TimeZone(identifier: "Asia/Seoul") ?? .current)
    }
}
