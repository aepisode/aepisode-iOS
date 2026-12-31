//
//  NarrationAudioSession.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import AVFoundation

/// 오디오 세션은 앱 전체에 하나뿐이므로 이 객체도 하나만 만들어 모든 재생기가 함께 쓴다.
/// 요청은 받은 순서대로 하나씩 처리하고, 차례가 왔을 때 더 새로운 요청이 있으면 건너뛴다.
final class NarrationAudioSession {
    private let setActive: @Sendable (Bool) async throws -> Void
    private weak var owner: AnyObject?
    private var isActive = false
    private var latestRequest = 0
    private var lastOperation: Task<Void, any Error>?

    init(setActive: @escaping @Sendable (Bool) async throws -> Void = NarrationAudioSession.setSystemSessionActive) {
        self.setActive = setActive
    }

    /// 돌려준 Task를 취소하면 아직 시작하지 않은 요청은 실행하지 않는다.
    func activate(for owner: AnyObject) -> Task<Void, any Error> {
        self.owner = owner
        return enqueue { [self] in
            try await setActive(true)
            isActive = true
        }
    }

    /// 그사이 다른 재생기가 세션을 가져갔으면 아무 일도 하지 않고 nil을 돌려준다.
    @discardableResult
    func deactivate(for owner: AnyObject) -> Task<Void, any Error>? {
        guard self.owner === owner else {
            return nil
        }
        self.owner = nil
        return enqueue { [self] in
            guard isActive else {
                return
            }
            isActive = false
            try await setActive(false)
        }
    }

    private func enqueue(_ operation: @escaping () async throws -> Void) -> Task<Void, any Error> {
        latestRequest += 1
        let request = latestRequest
        let previous = lastOperation
        let task = Task {
            _ = await previous?.result
            try Task.checkCancellation()
            guard request == latestRequest else {
                throw CancellationError()
            }
            try await operation()
        }
        lastOperation = task
        return task
    }

    /// 세션을 켜고 끄는 호출은 끝날 때까지 스레드를 막으므로 메인 액터 밖에서 부른다.
    @concurrent
    private nonisolated static func setSystemSessionActive(_ isActive: Bool) async throws {
        let session = AVAudioSession.sharedInstance()
        if isActive {
            try session.setCategory(.playback)
            try session.setActive(true)
        } else {
            try session.setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}
