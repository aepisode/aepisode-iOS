//
//  FakeChildRepository.swift
//  aepisodeTests
//
//  Created by 성환 on 1/1/27.
//

@testable import aepisode

@MainActor
final class FakeChildRepository: ChildRepository {
    var child = Child.sample
    var remainingFetchFailures = 0
    var remainingUpdateFailures = 0
    /// 한 번 부르면 지운다. 남겨 두면 콜백 안에서 다시 요청할 때 끝없이 반복되고, 잡고 있는 객체도 해제되지 않는다.
    var onFetch: (() async throws -> Void)?
    var onUpdate: (() async -> Void)?
    private(set) var fetchCount = 0
    private(set) var updates: [Child] = []

    @MainActor func fetchChild() async throws -> Child {
        fetchCount += 1
        let callback = onFetch
        onFetch = nil
        try await callback?()
        guard remainingFetchFailures == 0 else {
            remainingFetchFailures -= 1
            throw FakeError()
        }
        return child
    }

    @MainActor func updateChild(_ child: Child) async throws -> Child {
        updates.append(child)
        let callback = onUpdate
        onUpdate = nil
        await callback?()
        guard remainingUpdateFailures == 0 else {
            remainingUpdateFailures -= 1
            throw FakeError()
        }
        self.child = child
        return child
    }
}

extension Child {
    nonisolated static let sample = Child(name: "하준", birthYear: 2020, birthMonth: 3, gender: .boy)
}
