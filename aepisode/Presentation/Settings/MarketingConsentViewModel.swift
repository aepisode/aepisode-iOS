//
//  MarketingConsentViewModel.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

import Observation

/// 마이페이지에서 미리 조회한 값을 설정에서 쓰므로, 앱이 켜져 있는 동안 두 화면이 같은 인스턴스를 쓴다.
@Observable
final class MarketingConsentViewModel {
    private(set) var isOn: Bool
    private(set) var saveFailureCount = 0

    @ObservationIgnored private(set) var syncTask: Task<Void, Never>?
    @ObservationIgnored private var confirmedValue: Bool?
    @ObservationIgnored private var hasFetched = false
    @ObservationIgnored private var hasUserChange = false
    private let repository: any MarketingConsentRepository
    private let cache: any MarketingConsentCache
    private let clock: any Clock<Duration>

    init(
        repository: any MarketingConsentRepository,
        cache: any MarketingConsentCache,
        clock: any Clock<Duration> = ContinuousClock(),
    ) {
        self.repository = repository
        self.cache = cache
        self.clock = clock
        let cachedValue = cache.load()
        confirmedValue = cachedValue
        isOn = cachedValue ?? false
    }

    func loadIfNeeded() {
        guard !hasFetched else {
            return
        }
        startSync()
    }

    func setOn(_ newValue: Bool) {
        isOn = newValue
        hasUserChange = true
        startSync()
    }

    /// 화면의 `.task`에서 실행하면 화면을 나갈 때 저장이 취소된다.
    private func startSync() {
        guard syncTask == nil else {
            return
        }
        syncTask = Task {
            await sync()
        }
    }

    private func sync() async {
        defer { syncTask = nil }
        if !hasFetched {
            guard let fetchedValue = await fetchWithRetry() else {
                if hasUserChange {
                    revertChange()
                }
                return
            }
            hasFetched = true
            confirm(fetchedValue)
            if !hasUserChange {
                isOn = fetchedValue
            }
        }
        await saveLatestChange()
    }

    private func fetchWithRetry() async -> Bool? {
        for delay in [Duration.seconds(1), .seconds(2), nil] {
            if let value = try? await repository.fetchConsent() {
                return value
            }
            if let delay {
                try? await clock.sleep(for: delay)
            }
        }
        return nil
    }

    private func saveLatestChange() async {
        while isOn != confirmedValue {
            let target = isOn
            do {
                try await repository.updateConsent(target)
                confirm(target)
            } catch {
                // 실패를 기다리는 동안 사용자가 이미 되돌렸으면 알릴 것이 없다.
                if isOn == target {
                    revertChange()
                }
            }
        }
        hasUserChange = false
    }

    private func confirm(_ value: Bool) {
        confirmedValue = value
        cache.save(value)
    }

    private func revertChange() {
        hasUserChange = false
        guard isOn != confirmedValue else {
            return
        }
        isOn = confirmedValue ?? false
        saveFailureCount += 1
    }
}
