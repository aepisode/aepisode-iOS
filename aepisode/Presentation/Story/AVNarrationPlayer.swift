//
//  AVNarrationPlayer.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import AVFoundation

final class AVNarrationPlayer: NarrationPlayer {
    /// 연결이 끊기면 AVPlayer는 실패를 알리지 않고 계속 기다릴 수 있어, 이 시간이 지나면 실패로 본다.
    private static let stallLimit: Duration = .seconds(10)

    private let audioSession: NarrationAudioSession
    private let clock: any Clock<Duration>
    private let makePlayer: (AVPlayerItem) -> AVPlayer
    private var player: AVPlayer?
    private var eventContinuation: AsyncStream<NarrationPlayerEvent>.Continuation?
    private var interruptionObservations: [NotificationObservation] = []
    private var timeObserver: Any?
    private var itemObservations: [NotificationObservation] = []
    private var statusObservations: [NSKeyValueObservation] = []
    private var activation: Task<Void, any Error>?
    private var startTask: Task<Void, Never>?
    private var stallTask: Task<Void, Never>?

    init(
        audioSession: NarrationAudioSession,
        clock: any Clock<Duration> = ContinuousClock(),
        makePlayer: @escaping (AVPlayerItem) -> AVPlayer = { AVPlayer(playerItem: $0) },
    ) {
        self.audioSession = audioSession
        self.clock = clock
        self.makePlayer = makePlayer
    }

    func events() -> AsyncStream<NarrationPlayerEvent> {
        eventContinuation?.finish()
        let (stream, continuation) = AsyncStream.makeStream(of: NarrationPlayerEvent.self)
        eventContinuation = continuation
        interruptionObservations = Self.observeInterruptions { continuation.yield(.interrupted) }
        return stream
    }

    func play(_ url: URL) -> UUID {
        tearDown()
        let id = UUID()
        let item = AVPlayerItem(url: url)
        let player = makePlayer(item)
        self.player = player
        observe(player, item: item) { [eventContinuation] event in
            eventContinuation?.yield(.narration(id: id, event))
        }
        start()
        return id
    }

    func pause() {
        cancelStart()
        stallTask?.cancel()
        player?.pause()
    }

    func suspend() {
        pause()
        audioSession.deactivate(for: self)
    }

    func resume() {
        start()
    }

    func stop() {
        tearDown()
        audioSession.deactivate(for: self)
    }

    private func start() {
        guard let player else {
            return
        }
        cancelStart()
        let activation = audioSession.activate(for: self)
        self.activation = activation
        startTask = Task { [eventContinuation] in
            do {
                try await activation.value
                guard !Task.isCancelled else {
                    return
                }
                player.play()
            } catch {
                // 다른 앱이 소리를 쓰는 동안에는 세션을 켜지 못할 수 있다. 실패로 알리면 장면 처음으로 돌아가므로 중단으로 알린다.
                guard !Task.isCancelled else {
                    return
                }
                eventContinuation?.yield(.interrupted)
            }
        }
    }

    private func cancelStart() {
        activation?.cancel()
        startTask?.cancel()
    }

    private func tearDown() {
        cancelStart()
        stallTask?.cancel()
        statusObservations.forEach { $0.invalidate() }
        statusObservations = []
        itemObservations = []
        if let timeObserver {
            player?.removeTimeObserver(timeObserver)
        }
        timeObserver = nil
        player?.pause()
        player = nil
    }

    private func observe(
        _ player: AVPlayer,
        item: AVPlayerItem,
        send: @escaping @Sendable (NarrationEvent) -> Void,
    ) {
        let interval = CMTime(value: 1, timescale: 10)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { time in
            guard time.isNumeric else {
                return
            }
            send(.progressed(.seconds(time.seconds)))
        }
        statusObservations = [
            item.observe(\.status, options: .initial) { item, _ in
                if item.status == .failed {
                    send(.failed)
                }
            },
            player.observe(\.status, options: .initial) { player, _ in
                if player.status == .failed {
                    send(.failed)
                }
            },
            player.observe(\.timeControlStatus, options: .initial) { [weak self] player, _ in
                Task { @MainActor [weak self] in
                    self?.watchStall(of: player, send: send)
                }
            },
        ]
        itemObservations = [
            NotificationObservation(AVPlayerItem.didPlayToEndTimeNotification, object: item) { _ in
                send(.finished)
            },
            NotificationObservation(AVPlayerItem.failedToPlayToEndTimeNotification, object: item) { _ in
                send(.failed)
            },
            NotificationObservation(AVAudioSession.mediaServicesWereResetNotification) { _ in
                send(.failed)
            },
        ]
    }

    private static func observeInterruptions(
        onInterrupt: @escaping @Sendable () -> Void,
    ) -> [NotificationObservation] {
        return [
            NotificationObservation(AVAudioSession.interruptionNotification) { notification in
                let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
                if type == AVAudioSession.InterruptionType.began.rawValue {
                    onInterrupt()
                }
            },
            NotificationObservation(AVAudioSession.routeChangeNotification) { notification in
                let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
                if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                    onInterrupt()
                }
            },
        ]
    }

    private func watchStall(of player: AVPlayer, send: @escaping @Sendable (NarrationEvent) -> Void) {
        guard player === self.player else {
            return
        }
        stallTask?.cancel()
        guard player.timeControlStatus == .waitingToPlayAtSpecifiedRate else {
            return
        }
        stallTask = Task { [clock] in
            try? await clock.sleep(for: Self.stallLimit)
            // 상태가 바뀌었다는 알림은 늦게 올 수 있어, 만료된 순간에도 기다리는 중인지 다시 확인한다.
            guard !Task.isCancelled, player.timeControlStatus == .waitingToPlayAtSpecifiedRate else {
                return
            }
            send(.failed)
        }
    }
}

/// 이 객체가 사라지면 알림도 더 받지 않는다.
private final nonisolated class NotificationObservation {
    private let token: any NSObjectProtocol

    init(
        _ name: Notification.Name,
        object: AVPlayerItem? = nil,
        using block: @escaping @Sendable (Notification) -> Void,
    ) {
        token = NotificationCenter.default.addObserver(forName: name, object: object, queue: nil, using: block)
    }

    deinit {
        NotificationCenter.default.removeObserver(token)
    }
}
