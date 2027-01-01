//
//  AVNarrationPlayerTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/31/26.
//

@testable import aepisode
import AVFoundation
import Testing

/// 오디오 세션 알림은 앱 전체로 퍼지므로 서로 끼어들지 않게 차례로 실행한다.
@MainActor
@Suite(.serialized, .timeLimit(.minutes(1)))
struct AVNarrationPlayerTests {
    private let system: FakeAudioSessionSwitch
    private let clock = ManualClock()
    private let factory: PlayerFactory
    private let narrationPlayer: AVNarrationPlayer
    private let missingFile = URL(filePath: "/missing.m4a")

    init() {
        let system = FakeAudioSessionSwitch()
        let factory = PlayerFactory()
        self.system = system
        self.factory = factory
        narrationPlayer = AVNarrationPlayer(
            audioSession: NarrationAudioSession { try await system.set($0) },
            clock: clock,
            makePlayer: factory.make,
        )
    }

    // MARK: 정체

    @Test func 제한_시간_동안_계속_기다리면_실패로_알린다() async {
        defer { narrationPlayer.stop() }
        let events = narrationPlayer.events()
        let id = await playUntilWaiting()

        clock.advance(by: .seconds(9))
        #expect(clock.sleeperCount == 1)
        clock.advance(by: .seconds(1))

        #expect(await events.nextExceptProgress() == .narration(id: id, .failed))
    }

    @Test func 만료되는_순간_일시정지하면_실패로_알리지_않는다() async {
        defer { narrationPlayer.stop() }
        let events = narrationPlayer.events()
        _ = await playUntilWaiting()

        clock.advance(by: .seconds(10))
        narrationPlayer.pause()
        narrationPlayer.resume()
        await wait { clock.sleeperCount == 1 }
        postInterruption()

        #expect(await events.nextExceptProgress() == .interrupted)
    }

    @Test func 만료되는_순간_다시_재생되면_실패로_알리지_않는다() async {
        defer { narrationPlayer.stop() }
        let events = narrationPlayer.events()
        _ = await playUntilWaiting()
        let player = factory.players[0]

        // 상태가 바뀌었다는 알림보다 만료가 먼저 처리되는 순서를 만든다.
        player.setTimeControlStatusSilently(.playing)
        let readCount = player.statusReadCount
        clock.advance(by: .seconds(10))
        await wait { player.statusReadCount > readCount }
        postInterruption()

        #expect(await events.nextExceptProgress() == .interrupted)
    }

    @Test func 다시_재생되면_정체_시간을_처음부터_센다() async {
        defer { narrationPlayer.stop() }
        let events = narrationPlayer.events()
        let id = await playUntilWaiting()
        clock.advance(by: .seconds(9))

        factory.players[0].fakeTimeControlStatus = .playing
        await wait { clock.sleeperCount == 0 }
        factory.players[0].fakeTimeControlStatus = .waitingToPlayAtSpecifiedRate
        await wait { clock.sleeperCount == 1 }
        clock.advance(by: .seconds(9))
        #expect(clock.sleeperCount == 1)
        postInterruption()
        clock.advance(by: .seconds(1))

        #expect(await events.nextExceptProgress() == .interrupted)
        #expect(await events.nextExceptProgress() == .narration(id: id, .failed))
    }

    @Test func 만료되는_순간_다른_음성으로_바뀌면_실패로_알리지_않는다() async {
        defer { narrationPlayer.stop() }
        let events = narrationPlayer.events()
        _ = await playUntilWaiting()

        clock.advance(by: .seconds(10))
        _ = narrationPlayer.play(missingFile)
        await wait { clock.sleeperCount == 1 }
        postInterruption()

        #expect(await events.nextExceptProgress() == .interrupted)
    }

    // MARK: 실패

    @Test func 재생기가_처음부터_실패한_상태여도_실패로_알린다() async {
        defer { narrationPlayer.stop() }
        factory.initialStatus = .failed
        let events = narrationPlayer.events()

        let id = narrationPlayer.play(missingFile)

        #expect(await events.nextExceptProgress() == .narration(id: id, .failed))
    }

    @Test func 재생하다가_재생기가_실패하면_실패로_알린다() async {
        defer { narrationPlayer.stop() }
        let events = narrationPlayer.events()
        let id = narrationPlayer.play(missingFile)

        factory.players[0].fakeStatus = .failed

        #expect(await events.nextExceptProgress() == .narration(id: id, .failed))
    }

    @Test func 재생을_시작하기_전에_음성_파일을_열지_못해도_실패로_알린다() async {
        system.hold()
        let player = AVNarrationPlayer(audioSession: NarrationAudioSession { [system] in try await system.set($0) })
        defer {
            player.stop()
            system.release()
        }
        let events = player.events()

        let id = player.play(missingFile)

        #expect(await events.nextExceptProgress() == .narration(id: id, .failed))
    }

    // MARK: 중단과 세션

    @Test func 음성이_바뀌어도_중단을_계속_알린다() async {
        let events = narrationPlayer.events()
        _ = narrationPlayer.play(missingFile)
        _ = narrationPlayer.play(missingFile)
        narrationPlayer.stop()

        NotificationCenter.default.post(
            name: AVAudioSession.routeChangeNotification,
            object: nil,
            userInfo: [
                AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue,
            ],
        )
        postInterruption()

        #expect(await events.nextExceptProgress() == .interrupted)
        #expect(await events.nextExceptProgress() == .interrupted)
    }

    @Test func 세션을_켜지_못하면_재생하지_않고_중단으로_알린다() async {
        defer { narrationPlayer.stop() }
        system.failsActivation = true
        let events = narrationPlayer.events()

        _ = narrationPlayer.play(missingFile)

        #expect(await events.nextExceptProgress() == .interrupted)
        #expect(factory.players[0].playCount == 0)
    }

    @Test func 세션만_돌려준_뒤_이어서_재생하면_같은_재생기를_쓴다() async {
        defer { narrationPlayer.stop() }
        _ = await playUntilWaiting()

        narrationPlayer.suspend()
        await wait { system.calls == [true, false] }
        #expect(factory.players[0].timeControlStatus == .paused)

        narrationPlayer.resume()
        await wait { factory.players[0].playCount == 2 }

        #expect(system.calls == [true, false, true])
        #expect(factory.players.count == 1)
    }

    @Test func 세션을_켜는_동안_일시정지하면_켜진_뒤에도_재생하지_않는다() async {
        defer { narrationPlayer.stop() }
        system.hold()
        _ = narrationPlayer.play(missingFile)
        await wait { system.calls == [true] }

        narrationPlayer.pause()
        system.release()
        narrationPlayer.suspend()
        await wait { system.calls == [true, false] }

        #expect(factory.players[0].playCount == 0)
    }

    private func playUntilWaiting() async -> UUID {
        let id = narrationPlayer.play(missingFile)
        await wait { clock.sleeperCount == 1 }
        return id
    }

    /// 앞에서 보낸 이벤트가 더 있었는지 가르는 표지로도 쓴다.
    private func postInterruption() {
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: nil,
            userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue],
        )
    }

    private func wait(until condition: () -> Bool) async {
        while !condition(), !Task.isCancelled {
            await Task.yield()
        }
    }
}

@MainActor
private final class PlayerFactory {
    private(set) var players: [FakeAVPlayer] = []
    var initialStatus = AVPlayer.Status.readyToPlay

    /// 실제 음성을 열지 않도록 항목은 연결하지 않는다.
    func make(_: AVPlayerItem) -> AVPlayer {
        let player = FakeAVPlayer()
        player.fakeStatus = initialStatus
        players.append(player)
        return player
    }
}

private final class FakeAVPlayer: AVPlayer {
    private(set) var playCount = 0
    private(set) var statusReadCount = 0
    private var currentTimeControlStatus = AVPlayer.TimeControlStatus.paused
    private var currentStatus = AVPlayer.Status.readyToPlay

    var fakeTimeControlStatus: AVPlayer.TimeControlStatus {
        get { return currentTimeControlStatus }
        set {
            willChangeValue(for: \.timeControlStatus)
            currentTimeControlStatus = newValue
            didChangeValue(for: \.timeControlStatus)
        }
    }

    var fakeStatus: AVPlayer.Status {
        get { return currentStatus }
        set {
            willChangeValue(for: \.status)
            currentStatus = newValue
            didChangeValue(for: \.status)
        }
    }

    override var timeControlStatus: AVPlayer.TimeControlStatus {
        statusReadCount += 1
        return currentTimeControlStatus
    }

    override var status: AVPlayer.Status {
        return currentStatus
    }

    override func play() {
        playCount += 1
        fakeTimeControlStatus = .waitingToPlayAtSpecifiedRate
    }

    override func pause() {
        fakeTimeControlStatus = .paused
    }

    func setTimeControlStatusSilently(_ status: AVPlayer.TimeControlStatus) {
        currentTimeControlStatus = status
    }
}

private extension AsyncStream<NarrationPlayerEvent> {
    func nextExceptProgress() async -> NarrationPlayerEvent? {
        return await first { event in
            if case .narration(_, .progressed) = event {
                return false
            }
            return true
        }
    }
}
