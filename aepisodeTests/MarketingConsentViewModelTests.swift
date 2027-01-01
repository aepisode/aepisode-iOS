//
//  MarketingConsentViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 1/1/27.
//

@testable import aepisode
import Testing

@MainActor
struct MarketingConsentViewModelTests {
    private let repository = FakeMarketingConsentRepository()
    private let cache = FakeMarketingConsentCache()
    private let clock = ManualClock()

    @Test func 저장된_값을_조회하기_전부터_보여_준다() {
        cache.value = true
        #expect(makeViewModel().isOn)

        cache.value = nil
        #expect(!makeViewModel().isOn)
    }

    @Test func 조회한_값을_보여_주고_저장하며_다시_들어와도_한_번만_조회한다() async throws {
        repository.serverValue = true
        let viewModel = makeViewModel()

        viewModel.loadIfNeeded()
        viewModel.loadIfNeeded()
        try await waitForSync(viewModel)
        viewModel.loadIfNeeded()
        try await waitForSync(viewModel)

        #expect(viewModel.isOn)
        #expect(cache.value == true)
        #expect(repository.fetchCount == 1)
        #expect(repository.updates.isEmpty)
    }

    @Test func 조회에_실패하면_1초와_2초_뒤에_다시_요청한다() async throws {
        repository.serverValue = true
        repository.remainingFetchFailures = 2
        let viewModel = makeViewModel()

        viewModel.loadIfNeeded()
        try await advanceToRetry(afterFetch: 1, delay: .seconds(1))
        try await advanceToRetry(afterFetch: 2, delay: .seconds(2))
        try await waitForSync(viewModel)

        #expect(viewModel.isOn)
        #expect(repository.fetchCount == 3)
        #expect(viewModel.saveFailureCount == 0)
    }

    @Test func 조회가_모두_실패하면_저장된_값을_유지하고_다음에_다시_조회한다() async throws {
        cache.value = true
        repository.remainingFetchFailures = 3
        let viewModel = makeViewModel()

        viewModel.loadIfNeeded()
        try await failAllFetches()
        try await waitForSync(viewModel)
        #expect(viewModel.isOn)
        #expect(viewModel.saveFailureCount == 0)
        #expect(repository.fetchCount == 3)

        viewModel.loadIfNeeded()
        try await waitForSync(viewModel)
        #expect(!viewModel.isOn)
        #expect(cache.value == false)
        #expect(repository.fetchCount == 4)
    }

    @Test func 누르면_바로_바뀌고_저장에_성공한_뒤에만_기기에_남긴다() async throws {
        let viewModel = try await makeLoadedViewModel()
        repository.onUpdate = { [cache] in #expect(cache.value == false) }

        viewModel.setOn(true)
        #expect(viewModel.isOn)
        try await waitForSync(viewModel)

        #expect(viewModel.isOn)
        #expect(repository.updates == [true])
        #expect(cache.value == true)
    }

    @Test func 저장에_실패하면_되돌리고_알리며_다시_누르면_저장한다() async throws {
        let viewModel = try await makeLoadedViewModel()
        repository.remainingUpdateFailures = 1

        viewModel.setOn(true)
        try await waitForSync(viewModel)
        #expect(!viewModel.isOn)
        #expect(viewModel.saveFailureCount == 1)
        #expect(cache.value == false)

        viewModel.setOn(true)
        try await waitForSync(viewModel)
        #expect(viewModel.isOn)
        #expect(repository.serverValue)
        #expect(viewModel.saveFailureCount == 1)
    }

    @Test(arguments: [1, 2, 3])
    func 저장하는_동안_연달아_눌러도_마지막_상태를_저장한다(tapCount: Int) async throws {
        let viewModel = try await makeLoadedViewModel()
        repository.onUpdate = {
            for _ in 0 ..< tapCount {
                viewModel.setOn(!viewModel.isOn)
            }
        }

        viewModel.setOn(true)
        try await waitForSync(viewModel)

        let expected = tapCount.isMultiple(of: 2)
        #expect(viewModel.isOn == expected)
        #expect(repository.serverValue == expected)
        #expect(cache.value == expected)
        #expect(repository.updates == (expected ? [true] : [true, false]))
    }

    @Test func 저장에_실패하기_전에_직접_되돌렸으면_알리지_않는다() async throws {
        let viewModel = try await makeLoadedViewModel()
        repository.remainingUpdateFailures = 1
        repository.onUpdate = { viewModel.setOn(false) }

        viewModel.setOn(true)
        try await waitForSync(viewModel)

        #expect(!viewModel.isOn)
        #expect(viewModel.saveFailureCount == 0)
        #expect(repository.updates == [true])
    }

    @Test(arguments: [false, true])
    func 조회가_끝나기_전에_바꾸면_마지막_값이_서버와_다를_때만_보낸다(serverValue: Bool) async throws {
        repository.serverValue = serverValue
        let viewModel = makeViewModel()
        repository.onFetch = {
            viewModel.setOn(true)
            viewModel.setOn(false)
            viewModel.setOn(true)
        }

        viewModel.loadIfNeeded()
        try await waitForSync(viewModel)

        #expect(viewModel.isOn)
        #expect(repository.serverValue)
        #expect(cache.value == true)
        #expect(repository.updates == (serverValue ? [] : [true]))
    }

    @Test func 조회_전에_바꾼_값을_저장하지_못하면_조회한_값으로_되돌린다() async throws {
        repository.serverValue = true
        repository.remainingUpdateFailures = 1
        let viewModel = makeViewModel()
        repository.onFetch = { viewModel.setOn(false) }

        viewModel.loadIfNeeded()
        try await waitForSync(viewModel)

        #expect(viewModel.isOn)
        #expect(cache.value == true)
        #expect(viewModel.saveFailureCount == 1)
    }

    @Test(arguments: [nil, false, true])
    func 바꿨는데_조회가_모두_실패하면_보내지_않고_되돌린다(cachedValue: Bool?) async throws {
        cache.value = cachedValue
        repository.remainingFetchFailures = 3
        let viewModel = makeViewModel()
        let initialValue = viewModel.isOn

        viewModel.setOn(!initialValue)
        try await failAllFetches()
        try await waitForSync(viewModel)

        #expect(viewModel.isOn == initialValue)
        #expect(viewModel.saveFailureCount == 1)
        #expect(repository.updates.isEmpty)
        #expect(cache.value == cachedValue)
    }

    private func makeViewModel() -> MarketingConsentViewModel {
        return MarketingConsentViewModel(repository: repository, cache: cache, clock: clock)
    }

    private func makeLoadedViewModel() async throws -> MarketingConsentViewModel {
        let viewModel = makeViewModel()
        viewModel.loadIfNeeded()
        try await waitForSync(viewModel)
        return viewModel
    }

    private func failAllFetches() async throws {
        try await advanceToRetry(afterFetch: 1, delay: .seconds(1))
        try await advanceToRetry(afterFetch: 2, delay: .seconds(2))
    }

    private func advanceToRetry(afterFetch fetchCount: Int, delay: Duration) async throws {
        try await waitUntil { clock.sleeperCount == 1 }
        #expect(repository.fetchCount == fetchCount)
        clock.advance(by: delay - .milliseconds(1))
        #expect(clock.sleeperCount == 1)
        clock.advance(by: .milliseconds(1))
        try #require(clock.sleeperCount == 0)
    }

    private func waitForSync(_ viewModel: MarketingConsentViewModel) async throws {
        try await waitUntil { viewModel.syncTask == nil }
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(5)
        while !condition() {
            try #require(ContinuousClock.now < deadline, "5초 안에 끝나지 않았다")
            try await Task.sleep(for: .milliseconds(1))
        }
    }
}

@MainActor
private final class FakeMarketingConsentRepository: MarketingConsentRepository {
    var serverValue = false
    var remainingFetchFailures = 0
    var remainingUpdateFailures = 0
    var onFetch: (() -> Void)?
    var onUpdate: (() -> Void)?
    private(set) var fetchCount = 0
    private(set) var updates: [Bool] = []

    @MainActor func fetchConsent() async throws -> Bool {
        fetchCount += 1
        let callback = onFetch
        onFetch = nil
        callback?()
        guard remainingFetchFailures == 0 else {
            remainingFetchFailures -= 1
            throw FakeError()
        }
        return serverValue
    }

    @MainActor func updateConsent(_ isAgreed: Bool) async throws {
        updates.append(isAgreed)
        let callback = onUpdate
        onUpdate = nil
        callback?()
        guard remainingUpdateFailures == 0 else {
            remainingUpdateFailures -= 1
            throw FakeError()
        }
        serverValue = isAgreed
    }
}

@MainActor
private final class FakeMarketingConsentCache: MarketingConsentCache {
    var value: Bool?

    func load() -> Bool? {
        return value
    }

    func save(_ isAgreed: Bool) {
        value = isAgreed
    }
}
