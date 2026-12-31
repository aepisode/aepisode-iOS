//
//  ManualClock.swift
//  aepisodeTests
//
//  Created by 성환 on 12/31/26.
//

import Foundation
import os

/// `advance(by:)`를 부를 때만 시간이 흐르는 시계.
final class ManualClock: Clock {
    struct Instant: InstantProtocol {
        var offset: Duration = .zero

        func advanced(by duration: Duration) -> Instant {
            return Instant(offset: offset + duration)
        }

        func duration(to other: Instant) -> Duration {
            return other.offset - offset
        }

        static func < (lhs: Instant, rhs: Instant) -> Bool {
            return lhs.offset < rhs.offset
        }
    }

    private struct Sleeper {
        let deadline: Instant
        let continuation: CheckedContinuation<Void, any Error>
    }

    private struct State {
        var now = Instant()
        var sleepers: [UUID: Sleeper] = [:]
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    var now: Instant {
        return state.withLock { $0.now }
    }

    var minimumResolution: Duration {
        return .zero
    }

    var sleeperCount: Int {
        return state.withLock { $0.sleepers.count }
    }

    func sleep(until deadline: Instant, tolerance _: Duration?) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let isCancelled = Task.isCancelled
                let resumesNow = state.withLock { state in
                    if isCancelled || deadline <= state.now {
                        return true
                    }
                    state.sleepers[id] = Sleeper(deadline: deadline, continuation: continuation)
                    return false
                }
                if resumesNow {
                    continuation.resume()
                } else if Task.isCancelled {
                    cancelSleeper(id)
                }
            }
        } onCancel: {
            cancelSleeper(id)
        }
        try Task.checkCancellation()
    }

    func advance(by duration: Duration) {
        let due = state.withLock { state in
            state.now = state.now.advanced(by: duration)
            let now = state.now
            let due = state.sleepers.filter { $0.value.deadline <= now }
            due.keys.forEach { state.sleepers[$0] = nil }
            return due.values.map(\.continuation)
        }
        due.forEach { $0.resume() }
    }

    private func cancelSleeper(_ id: UUID) {
        let sleeper = state.withLock { $0.sleepers.removeValue(forKey: id) }
        sleeper?.continuation.resume(throwing: CancellationError())
    }
}
