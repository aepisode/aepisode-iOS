//
//  FakeNarrationPlayer.swift
//  aepisodeTests
//
//  Created by 성환 on 12/31/26.
//

@testable import aepisode
import Foundation

@MainActor
final class FakeNarrationPlayer: NarrationPlayer {
    private(set) var playedURLs: [URL] = []
    private(set) var narrationIDs: [UUID] = []
    private(set) var isPlaying = false
    private(set) var isHoldingSession = false
    private var continuation: AsyncStream<NarrationPlayerEvent>.Continuation?
    private var enqueuedCount = 0
    private var requestedCount = 0

    /// 끝내지 않으면 `leave()`를 부르지 않은 ViewModel의 구독이 테스트가 끝난 뒤에도 남는다.
    deinit {
        continuation?.finish()
    }

    func events() -> AsyncStream<NarrationPlayerEvent> {
        let (source, continuation) = AsyncStream.makeStream(of: NarrationPlayerEvent.self)
        self.continuation = continuation
        enqueuedCount = 0
        requestedCount = 0
        return AsyncStream { [weak self] in
            await self?.countRequest()
            for await event in source {
                return event
            }
            return nil
        }
    }

    func play(_ url: URL) -> UUID {
        let id = UUID()
        playedURLs.append(url)
        narrationIDs.append(id)
        isPlaying = true
        isHoldingSession = true
        return id
    }

    func pause() {
        isPlaying = false
    }

    func suspend() {
        isPlaying = false
        isHoldingSession = false
    }

    func resume() {
        isPlaying = true
        isHoldingSession = true
    }

    func stop() {
        isPlaying = false
        isHoldingSession = false
    }

    /// 마지막으로 재생한 음성의 이벤트를 보내고, 받는 쪽이 처리를 마칠 때까지 기다린다.
    func send(_ event: NarrationEvent) async {
        enqueue(event)
        await waitUntilHandled()
    }

    func enqueue(_ event: NarrationEvent) {
        if let id = narrationIDs.last {
            enqueue(.narration(id: id, event))
        }
    }

    func enqueue(_ event: NarrationPlayerEvent) {
        enqueuedCount += 1
        continuation?.yield(event)
    }

    /// 받는 쪽은 앞 이벤트를 처리한 뒤에만 다음 이벤트를 요청하므로, 요청이 보낸 수보다 많아지면 모두 처리한 것이다.
    func waitUntilHandled() async {
        while requestedCount <= enqueuedCount, !Task.isCancelled {
            await Task.yield()
        }
    }

    private func countRequest() {
        requestedCount += 1
    }
}
