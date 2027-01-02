//
//  StarHistoryViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation
import Observation

@Observable
final class StarHistoryViewModel {
    struct Row: Identifiable, Equatable {
        let id: String
        let title: String
        let time: String
        let amount: String
    }

    enum State: Equatable {
        case loading
        case loaded([Row])
        case failed
    }

    private(set) var state: State = .loading

    @ObservationIgnored private var transactions: [StarTransaction]?
    private let starStore: StarStore
    private let now: () -> Date
    private let calendar = StarTransaction.resetCalendar

    init(starStore: StarStore, now: @escaping () -> Date = { .now }) {
        self.starStore = starStore
        self.now = now
    }

    var remainingStarsTitle: String {
        guard let balance = starStore.balance else {
            return "★   오늘 남은 별"
        }
        return "★   오늘 남은 별 \(balance)개"
    }

    func load() async {
        if state == .failed {
            state = .loading
        }
        // 조회에 실패해도 오늘·어제 표시는 맞도록 받아 둔 내역부터 다시 계산한다.
        updateRows()
        do {
            let transactions = try await starStore.fetchHistory()
            try Task.checkCancellation()
            self.transactions = transactions
            updateRows()
        } catch {
            guard !Task.isCancelled, transactions == nil else {
                return
            }
            state = .failed
        }
    }

    private func updateRows() {
        guard let transactions else {
            return
        }
        let now = now()
        state = .loaded(transactions.sorted { $0.occurredAt > $1.occurredAt }.map { row(for: $0, now: now) })
    }

    private func row(for transaction: StarTransaction, now: Date) -> Row {
        let title = switch transaction.kind {
        case .dailyGrant: "오늘의 별 지급"
        case .use: transaction.storyTitle ?? "동화 제작 시작"
        case .refund: "제작 실패로 반환"
        }
        let day = RelativeDay(of: transaction.occurredAt, now: now, calendar: calendar)
        return Row(
            id: transaction.id,
            title: title,
            time: "\(day.title)  \(calendar.clockText(for: transaction.occurredAt))",
            amount: transaction.amount > 0 ? "+\(transaction.amount)개" : "\(transaction.amount)개",
        )
    }
}
