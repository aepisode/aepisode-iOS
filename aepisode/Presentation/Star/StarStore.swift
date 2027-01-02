//
//  StarStore.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

import Foundation
import Observation

/// 홈, 마이페이지, 별 사용 내역이 같은 개수를 보도록 앱이 켜져 있는 동안 한 인스턴스를 함께 쓴다.
// TODO(#48): 로그아웃과 탈퇴를 연결할 때 값을 비워, 다른 계정에 이전 계정의 별 개수가 보이지 않게 한다.
// TODO(#51): 동화 제작을 접수하거나 제작 실패로 별이 반환되면 refresh를 불러 개수를 맞춘다.
@Observable
final class StarStore {
    enum State: Equatable {
        case loading
        case loaded(Int)
        case failed
    }

    private(set) var state: State = .loading

    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var lastRequestID = 0
    @ObservationIgnored private var appliedRequestID = 0
    @ObservationIgnored private var finishedRequestID = 0
    @ObservationIgnored private var balanceDate: Date?
    @ObservationIgnored private var needsRefresh = true
    private let repository: any StarRepository
    private let now: () -> Date

    init(repository: any StarRepository, now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.now = now
    }

    var balance: Int? {
        guard case let .loaded(balance) = state else {
            return nil
        }
        return balance
    }

    /// 받아 둔 개수가 없거나, 지난 조회에 실패했거나, 별이 초기화되는 자정이 지났을 때만 조회한다.
    func loadIfNeeded() async {
        guard needsRefresh || isBalanceFromPastDay else {
            return
        }
        await refresh()
    }

    func refresh() async {
        if refreshTask == nil {
            // 화면의 `.task`에서 바로 조회하면 화면을 나갈 때 다른 화면이 기다리는 조회까지 취소된다.
            refreshTask = Task {
                await fetchBalance()
            }
        }
        await refreshTask?.value
    }

    func fetchHistory() async throws -> [StarTransaction] {
        let history = try await request({ try await repository.fetchHistory() }, balance: \.balance)
        return history.transactions
    }

    private var isBalanceFromPastDay: Bool {
        guard let balanceDate else {
            return true
        }
        return !StarTransaction.resetCalendar.isDate(balanceDate, inSameDayAs: now())
    }

    private func fetchBalance() async {
        defer { refreshTask = nil }
        if state == .failed {
            state = .loading
        }
        do {
            _ = try await request({ try await repository.fetchBalance() }, balance: \.self)
        } catch {
            if balance == nil {
                state = .failed
            }
        }
    }

    private func request<Response>(
        _ fetch: () async throws -> Response,
        balance: (Response) -> Int,
    ) async throws -> Response {
        lastRequestID += 1
        let requestID = lastRequestID
        let requestedAt = now()
        do {
            let response = try await fetch()
            // 개수 조회와 내역 조회가 겹칠 때, 먼저 시작한 요청의 늦은 응답이 최신 개수를 덮지 않게 한다.
            if requestID > appliedRequestID {
                appliedRequestID = requestID
                balanceDate = requestedAt
                state = .loaded(balance(response))
            }
            finish(requestID, failed: false)
            return response
        } catch {
            finish(requestID, failed: true)
            throw error
        }
    }

    private func finish(_ requestID: Int, failed: Bool) {
        guard requestID > finishedRequestID else {
            return
        }
        finishedRequestID = requestID
        needsRefresh = failed
    }
}
