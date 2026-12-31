//
//  NarrationPlayer.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import Foundation

nonisolated enum NarrationEvent: Equatable, Sendable {
    case progressed(Duration)
    case finished
    case failed
}

nonisolated enum NarrationPlayerEvent: Equatable, Sendable {
    /// `id`는 `play(_:)`가 돌려준 값이다. 이미 멈추거나 바뀐 음성의 이벤트도 늦게 올 수 있다.
    case narration(id: UUID, NarrationEvent)
    /// 전화가 오거나 이어폰이 빠져 시스템이 소리를 멈췄다. `resume()`을 부르기 전에는 다시 재생하지 않는다.
    case interrupted
}

protocol NarrationPlayer: AnyObject {
    /// 음성이 바뀌어도 끝나지 않는 흐름이다. 다시 부르면 앞서 받은 흐름은 끝난다.
    func events() -> AsyncStream<NarrationPlayerEvent>
    /// 처음부터 재생한다. 앞서 재생하던 음성은 멈춘다.
    func play(_ url: URL) -> UUID
    func pause()
    /// 멈춘 위치는 남기고 다른 앱이 소리를 쓸 수 있게 한다. `resume()`으로 이어서 재생한다.
    func suspend()
    func resume()
    func stop()
}
