//
//  ChildStoreTests.swift
//  aepisodeTests
//
//  Created by 성환 on 1/1/27.
//

@testable import aepisode
import Testing

@MainActor
struct ChildStoreTests {
    private let repository = FakeChildRepository()

    @Test func 여러_화면이_함께_열거나_다시_열어도_한_번만_조회한다() async {
        let store = ChildStore(repository: repository)

        async let first: Void = store.loadIfNeeded()
        async let second: Void = store.loadIfNeeded()
        _ = await (first, second)
        await store.loadIfNeeded()

        #expect(store.state == .loaded(.sample))
        #expect(repository.fetchCount == 1)
    }

    @Test func 조회에_실패하면_다음에_열_때_다시_조회한다() async {
        repository.remainingFetchFailures = 1
        let store = ChildStore(repository: repository)

        await store.loadIfNeeded()
        #expect(store.state == .failed)
        #expect(store.child == nil)

        await store.loadIfNeeded()
        #expect(store.state == .loaded(.sample))
        #expect(repository.fetchCount == 2)
    }

    @Test func 조회를_시작한_화면을_나가도_조회를_마친다() async {
        repository.onFetch = { try Task.checkCancellation() }
        let store = ChildStore(repository: repository)
        let screenTask = Task { await store.loadIfNeeded() }

        screenTask.cancel()
        await screenTask.value

        #expect(store.state == .loaded(.sample))
    }
}
