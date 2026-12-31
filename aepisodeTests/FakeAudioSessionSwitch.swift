//
//  FakeAudioSessionSwitch.swift
//  aepisodeTests
//
//  Created by 성환 on 12/31/26.
//

/// 실제 오디오 세션 대신 켜고 끈 순서를 기록한다. `hold()`를 부르면 `release()`를 부를 때까지 처리를 끝내지 않는다.
@MainActor
final class FakeAudioSessionSwitch {
    struct ActivationError: Error {}

    private(set) var calls: [Bool] = []
    var failsActivation = false
    private var isHeld = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func set(_ isActive: Bool) async throws {
        calls.append(isActive)
        if isHeld {
            await withCheckedContinuation { waiters.append($0) }
        }
        if isActive, failsActivation {
            throw ActivationError()
        }
    }

    func hold() {
        isHeld = true
    }

    func release() {
        isHeld = false
        waiters.forEach { $0.resume() }
        waiters = []
    }
}
