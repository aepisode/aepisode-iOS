//
//  NarrationAudioSessionTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/31/26.
//

@testable import aepisode
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct NarrationAudioSessionTests {
    private final class Owner {}

    private let system: FakeAudioSessionSwitch
    private let session: NarrationAudioSession
    private let first = Owner()
    private let second = Owner()

    init() {
        let system = FakeAudioSessionSwitch()
        self.system = system
        session = NarrationAudioSession { try await system.set($0) }
    }

    @Test func 끄기가_늦게_끝나도_다시_켠_세션이_켜진_채로_남는다() async throws {
        try await session.activate(for: first).value
        system.hold()
        session.deactivate(for: first)
        await wait { system.calls == [true, false] }

        let activation = session.activate(for: second)
        system.release()
        try await activation.value

        #expect(system.calls == [true, false, true])
    }

    @Test func 끄기를_시작하기_전에_다시_켜면_끄지_않는다() async throws {
        try await session.activate(for: first).value

        session.deactivate(for: first)
        try await session.activate(for: first).value

        #expect(system.calls == [true, true])
    }

    @Test func 이미_다른_재생기가_가져간_세션은_끄지_않는다() async throws {
        try await session.activate(for: first).value
        try await session.activate(for: second).value

        try await session.deactivate(for: first)?.value
        #expect(system.calls == [true, true])

        try await session.deactivate(for: second)?.value
        #expect(system.calls == [true, true, false])
    }

    @Test func 켜는_도중에_끄면_켜기가_끝난_뒤에_끈다() async throws {
        system.hold()
        let activation = session.activate(for: first)
        await wait { system.calls == [true] }

        session.deactivate(for: first)
        #expect(system.calls == [true])
        system.release()
        try await activation.value
        await wait { system.calls.count == 2 }

        #expect(system.calls == [true, false])
    }

    @Test(arguments: [true, false])
    func 시작하기_전에_취소하거나_끈_켜기는_실행하지_않는다(cancels: Bool) async throws {
        let activation = session.activate(for: first)
        if cancels {
            activation.cancel()
        } else {
            session.deactivate(for: first)
        }

        await #expect(throws: CancellationError.self) { try await activation.value }
        #expect(system.calls.isEmpty)

        try await session.activate(for: second).value
        #expect(system.calls == [true])
    }

    @Test func 켜지_못하면_오류를_알리고_다음_요청은_처리한다() async throws {
        system.failsActivation = true
        await #expect(throws: FakeAudioSessionSwitch.ActivationError.self) {
            try await session.activate(for: first).value
        }

        system.failsActivation = false
        try await session.activate(for: first).value

        #expect(system.calls == [true, true])
    }

    private func wait(until condition: () -> Bool) async {
        while !condition(), !Task.isCancelled {
            await Task.yield()
        }
    }
}
