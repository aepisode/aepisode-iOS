//
//  StoryPlayerViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/31/26.
//

@testable import aepisode
import Foundation
import Observation
import os
import Testing

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct StoryPlayerViewModelTests {
    private let story = Story(id: "1", title: "동화", topic: "양치 습관")
    private let player = FakeNarrationPlayer()

    @Test func 음성이_끝날_때마다_다음_장면으로_넘어가고_마지막_장면_뒤에_갈림길이_나온다() async {
        let viewModel = await startedViewModel()
        #expect(viewModel.displayedScene?.id == "c1")

        await player.send(.finished)
        #expect(viewModel.displayedScene?.id == "c2")
        #expect(viewModel.flow.step == .playing(.opening))

        await player.send(.finished)

        #expect(player.playedNames == ["c1", "c2"])
        #expect(viewModel.displayedScene?.id == "c2")
        #expect(viewModel.subtitle == nil)
    }

    @Test(arguments: [(StoryChoice.desirable, ["a1", "a2"]), (.undesirable, ["b1", "b2"])])
    func 고른_행동의_결말_장면을_끝까지_재생한다(choice: StoryChoice, sceneIDs: [String]) async {
        let viewModel = await viewModelAtChoice()

        viewModel.choose(choice)
        viewModel.choose(choice.other)
        await player.send(.finished)
        await player.send(.finished)

        #expect(player.playedNames == ["c1", "c2"] + sceneIDs)
        #expect(viewModel.flow.firstChoice == choice)
        #expect(viewModel.displayedScene?.id == sceneIDs.last)
    }

    @Test func 다른_결말을_보면_그_결말의_첫_장면부터_재생한다() async {
        let viewModel = await viewModelAtChoice()
        viewModel.choose(.undesirable)
        await player.send(.finished)
        await player.send(.finished)

        viewModel.watchOtherEnding()

        #expect(player.playedNames.last == "a1")
        #expect(viewModel.displayedScene?.id == "a1")
    }

    @Test func 장면_길이만큼_지나도_음성이_끝나기_전에는_넘어가지_않는다() async {
        let viewModel = await startedViewModel()

        await player.send(.progressed(.seconds(30)))

        #expect(viewModel.elapsed == .seconds(4))
        #expect(viewModel.displayedScene?.id == "c1")
        #expect(player.playedNames == ["c1"])
    }

    @Test func 진행_시간은_구간에서_앞서_끝난_장면의_길이를_더한다() async {
        let viewModel = await startedViewModel()
        #expect(viewModel.elapsed == .zero)
        #expect(viewModel.clipDuration == .seconds(8))

        await player.send(.finished)
        #expect(viewModel.elapsed == .seconds(4))
        #expect(viewModel.subtitle == "c2 첫 문장")

        await player.send(.progressed(.seconds(3)))
        #expect(viewModel.elapsed == .seconds(7))
        #expect(viewModel.subtitle == "c2 둘째 문장")
    }

    @Test func 일시정지했다가_이어서_보면_멈춘_곳부터_재생한다() async {
        let viewModel = await startedViewModel()
        await player.send(.progressed(.seconds(3)))

        viewModel.pause()
        #expect(!player.isPlaying)
        #expect(!viewModel.isNarrating)
        #expect(viewModel.elapsed == .seconds(3))
        #expect(viewModel.subtitle == "c1 둘째 문장")

        viewModel.resume()
        #expect(player.isPlaying)
        #expect(viewModel.isNarrating)
        #expect(viewModel.elapsed == .seconds(3))
        #expect(player.playedNames == ["c1"])
    }

    @Test func 일시정지하는_순간_음성이_끝나면_이어서_볼_때_다음_장면으로_넘어간다() async {
        let viewModel = await startedViewModel()

        player.enqueue(.finished)
        viewModel.pause()
        await player.waitUntilHandled()
        #expect(viewModel.displayedScene?.id == "c1")
        #expect(player.playedNames == ["c1"])

        viewModel.resume()
        #expect(viewModel.displayedScene?.id == "c2")
        #expect(player.playedNames == ["c1", "c2"])
    }

    @Test func 시스템이_소리를_멈추면_창_없이_일시정지하고_이어서_볼_수_있다() async {
        let viewModel = await startedViewModel()

        player.enqueue(.interrupted)
        await player.waitUntilHandled()
        #expect(viewModel.flow.isPaused)
        #expect(!player.isPlaying)
        #expect(!viewModel.hasFailed)
        #expect(!viewModel.isShowingCloseDialog)

        viewModel.resume()
        #expect(player.isPlaying)
    }

    @Test func 장면이_끝나자마자_소리가_멈추면_다음_장면에서_일시정지한다() async {
        let viewModel = await startedViewModel()

        player.enqueue(.finished)
        player.enqueue(.interrupted)
        await player.waitUntilHandled()

        #expect(viewModel.displayedScene?.id == "c2")
        #expect(viewModel.flow.isPaused)
        #expect(!player.isPlaying)
    }

    @Test func 구간이_끝나면_갈림길과_결말_뒤에서_음성을_정리한다() async {
        let viewModel = await viewModelAtChoice()
        #expect(!player.isHoldingSession)

        viewModel.choose(.desirable)
        #expect(player.isHoldingSession)
        await player.send(.finished)
        #expect(player.isHoldingSession)
        await player.send(.finished)

        #expect(viewModel.flow.step == .endingFinished(.desirable))
        #expect(!player.isHoldingSession)
    }

    @Test func 백그라운드로_가면_세션을_돌려주고_돌아와_이어서_보면_같은_위치부터_재생한다() async {
        let viewModel = await startedViewModel()
        await player.send(.progressed(.seconds(3)))

        viewModel.enterBackground()
        #expect(viewModel.flow.isPaused)
        #expect(!player.isHoldingSession)
        #expect(!viewModel.isShowingCloseDialog)

        viewModel.resume()
        #expect(player.isPlaying)
        #expect(viewModel.elapsed == .seconds(3))
        #expect(player.playedNames == ["c1"])
    }

    @Test func 이미_일시정지한_뒤_백그라운드로_가도_세션을_돌려준다() async {
        let viewModel = await startedViewModel()
        viewModel.pause()
        #expect(player.isHoldingSession)

        viewModel.enterBackground()

        #expect(!player.isHoldingSession)
    }

    @Test func 처음부터_보면_첫_장면으로_돌아가고_이전_음성의_이벤트를_무시한다() async {
        let viewModel = await startedViewModel()
        await player.send(.finished)
        player.enqueue(.finished)
        viewModel.openCloseDialog()

        viewModel.restart()
        await player.waitUntilHandled()

        #expect(!viewModel.flow.isPaused)
        #expect(!viewModel.isShowingCloseDialog)
        #expect(viewModel.displayedScene?.id == "c1")
        #expect(viewModel.elapsed == .zero)
        #expect(player.playedNames == ["c1", "c2", "c1"])
    }

    @Test(arguments: [false, true])
    func 재생_중에_닫기를_누르면_멈추고_창을_띄우며_이어서_보면_다시_재생한다(alreadyPaused: Bool) async {
        let viewModel = await startedViewModel()
        await player.send(.progressed(.seconds(3)))
        if alreadyPaused {
            viewModel.pause()
            #expect(!viewModel.isShowingCloseDialog)
        }

        viewModel.openCloseDialog()
        #expect(viewModel.isShowingCloseDialog)
        #expect(!player.isPlaying)
        #expect(viewModel.elapsed == .seconds(3))

        viewModel.continueWatching()
        #expect(!viewModel.isShowingCloseDialog)
        #expect(viewModel.isNarrating)
        #expect(player.isPlaying)
        #expect(viewModel.elapsed == .seconds(3))
        #expect(player.playedNames == ["c1"])
    }

    @Test(arguments: [false, true])
    func 갈림길과_결말_뒤에서_닫기를_눌렀다가_이어서_보면_그_단계에_머문다(atEnding: Bool) async {
        let viewModel = await viewModelAtChoice()
        if atEnding {
            viewModel.choose(.undesirable)
            await player.send(.finished)
            await player.send(.finished)
        }
        let step = viewModel.flow.step
        let playedNames = player.playedNames

        viewModel.openCloseDialog()
        #expect(viewModel.isShowingCloseDialog)
        viewModel.continueWatching()

        #expect(!viewModel.isShowingCloseDialog)
        #expect(viewModel.flow.step == step)
        #expect(step == (atEnding ? .endingFinished(.undesirable) : .choosing))
        #expect(!player.isPlaying)
        #expect(player.playedNames == playedNames)
    }

    @Test(arguments: [false, true])
    func 갈림길과_결말_뒤에서_처음부터_보면_첫_선택_없이_첫_장면을_재생한다(atEnding: Bool) async {
        let viewModel = await viewModelAtChoice()
        if atEnding {
            viewModel.choose(.undesirable)
            await player.send(.finished)
            await player.send(.finished)
        }

        viewModel.openCloseDialog()
        viewModel.restart()

        #expect(!viewModel.isShowingCloseDialog)
        #expect(viewModel.flow == StoryPlayerFlow())
        #expect(viewModel.isNarrating)
        #expect(player.playedNames.last == "c1")
    }

    @Test func 닫기_창이_떠_있을_때_실패하면_창을_닫고_다시_시도해도_나타나지_않는다() async {
        let viewModel = await startedViewModel()
        viewModel.openCloseDialog()

        await player.send(.failed)
        #expect(viewModel.hasFailed)
        #expect(!viewModel.isShowingCloseDialog)
        viewModel.openCloseDialog()
        #expect(!viewModel.isShowingCloseDialog)

        viewModel.retry()
        #expect(!viewModel.isShowingCloseDialog)
        #expect(viewModel.isNarrating)
        #expect(player.playedNames == ["c1", "c1"])
    }

    @Test func 같은_실패가_다시_시도한_뒤에_또_와도_한_번만_처리한다() async throws {
        let viewModel = await startedViewModel()
        let failedID = try #require(player.narrationIDs.last)
        await player.send(.failed)

        viewModel.retry()
        player.enqueue(.narration(id: failedID, .failed))
        await player.waitUntilHandled()

        #expect(!viewModel.hasFailed)
        #expect(viewModel.isNarrating)
    }

    @Test func 불러오지_못했다가_다시_시도하면_첫_장면부터_재생한다() async {
        let viewModel = makeViewModel(results: [.failure(FakeError()), .success(.sample)])
        viewModel.start()
        await wait { viewModel.hasFailed }
        #expect(viewModel.playback == nil)
        #expect(player.playedNames.isEmpty)

        viewModel.retry()
        #expect(!viewModel.hasFailed)
        await wait { viewModel.isNarrating }

        #expect(player.playedNames == ["c1"])
    }

    @Test func 재생에_실패했다가_다시_시도하면_실패한_장면부터_재생한다() async {
        let viewModel = await startedViewModel()
        await player.send(.finished)
        await player.send(.progressed(.seconds(3)))
        await player.send(.failed)
        #expect(!player.isPlaying)
        #expect(!viewModel.isNarrating)

        viewModel.retry()

        #expect(!viewModel.hasFailed)
        #expect(viewModel.elapsed == .seconds(4))
        #expect(player.playedNames == ["c1", "c2", "c2"])
    }

    @Test func 멈춰_있는_동안_실패해도_다시_시도하면_바로_재생한다() async {
        let viewModel = await startedViewModel()
        viewModel.pause()
        await player.send(.failed)

        viewModel.retry()

        #expect(viewModel.isNarrating)
        #expect(player.playedNames == ["c1", "c1"])
    }

    @Test func 불러오는_동안_멈추면_이어서_보기를_누를_때_재생을_시작한다() async {
        let viewModel = makeViewModel(results: [.success(.sample)])
        viewModel.start()
        viewModel.pause()
        await wait { viewModel.playback != nil }
        #expect(player.playedNames.isEmpty)

        viewModel.resume()

        #expect(viewModel.isNarrating)
        #expect(player.playedNames == ["c1"])
    }

    @Test(arguments: [true, false])
    func 화면을_나간_뒤_늦게_온_불러오기_결과를_무시한다(succeeds: Bool) async {
        let (gate, gateContinuation) = AsyncStream.makeStream(of: Void.self)
        var viewModel: StoryPlayerViewModel? = StoryPlayerViewModel(
            story: story,
            playbackRepository: FakeStoryPlaybackRepository {
                // 취소에 반응하지 않는 요청을 흉내 내려고 취소가 전달되지 않는 Task에서 기다린다.
                await Task { for await _ in gate {} }.value
                return try succeeds ? .sample : { throw FakeError() }()
            },
            viewingRepository: FakeStoryViewingRepository(),
            narrationPlayer: player,
        )
        viewModel?.start()
        viewModel?.leave()

        let hasChanged = OSAllocatedUnfairLock(initialState: false)
        withObservationTracking {
            _ = (viewModel?.playback, viewModel?.hasFailed)
        } onChange: {
            hasChanged.withLock { $0 = true }
        }
        // 불러오는 작업이 ViewModel을 붙잡고 있으므로, ViewModel이 사라지면 그 작업도 끝난 것이다.
        weak let releasedViewModel = viewModel
        viewModel = nil
        #expect(releasedViewModel != nil)
        gateContinuation.finish()
        await wait { releasedViewModel == nil }

        #expect(!hasChanged.withLock { $0 })
        #expect(player.playedNames.isEmpty)
    }

    @Test func 화면을_나가면_음성을_멈추고_다시_들어와도_이전_음성의_이벤트를_무시한다() async throws {
        let viewModel = makeViewModel(results: [.success(.sample), .success(.sample)])
        viewModel.start()
        await wait { viewModel.isNarrating }
        let leftID = try #require(player.narrationIDs.last)

        viewModel.leave()
        #expect(!player.isPlaying)
        #expect(!player.isHoldingSession)

        viewModel.start()
        player.enqueue(.narration(id: leftID, .failed))
        await player.waitUntilHandled()
        await wait { viewModel.isNarrating }
        player.enqueue(.narration(id: leftID, .finished))
        await player.waitUntilHandled()

        #expect(!viewModel.hasFailed)
        #expect(viewModel.displayedScene?.id == "c1")
        #expect(player.playedNames == ["c1", "c1"])
    }

    @Test(arguments: [StoryChoice.desirable, .undesirable])
    func 선택한_즉시_그_동화와_실제_선택지_ID를_한_번만_저장한다(choice: StoryChoice) async {
        let viewing = FakeStoryViewingRepository()
        let viewModel = await viewModelAtChoice(viewing: viewing)
        #expect(viewing.firstChoices.isEmpty)

        viewModel.choose(choice)
        viewModel.choose(choice.other)
        await wait { viewing.firstChoices.count == 1 }
        #expect(player.isPlaying)
        #expect(viewing.firstChoices == [.init(storyID: story.id, choiceID: choice == .desirable ? .b : .a)])

        viewModel.pause()
        viewModel.resume()
        viewModel.openCloseDialog()
        viewModel.continueWatching()
        await player.send(.finished)
        await player.send(.finished)

        viewModel.watchOtherEnding()
        await player.send(.finished)
        await player.send(.finished)
        await wait { viewing.completions.count == 1 }

        #expect(viewing.firstChoices == [.init(storyID: story.id, choiceID: choice == .desirable ? .b : .a)])
        #expect(viewing.completions == ["viewing-0"])
        #expect(viewModel.flow.firstChoice == choice)
        #expect(viewModel.flow.step == .endingFinished(choice.other))
    }

    @Test func 바람직한_결말을_먼저_끝내면_버튼을_누르기_전에_완독을_저장한다() async {
        let viewing = FakeStoryViewingRepository()
        let viewModel = await viewModelAtChoice(viewing: viewing)

        viewModel.choose(.desirable)
        await player.send(.finished)
        await player.send(.finished)
        await wait { viewing.completions.count == 1 }

        #expect(viewModel.flow.step == .endingFinished(.desirable))
        #expect(viewing.completions == ["viewing-0"])
    }

    @Test func 마지막_음성이_끝나는_순간_일시정지하고_나가도_완독을_저장한다() async {
        let viewing = FakeStoryViewingRepository()
        let viewModel = await viewModelAtChoice(viewing: viewing)
        viewModel.choose(.desirable)
        await player.send(.finished)

        viewModel.openCloseDialog()
        await player.send(.finished)
        #expect(viewModel.flow.step == .playing(.ending(.desirable)))
        viewModel.leave()
        await wait { !viewing.completions.isEmpty }

        #expect(viewing.completions == ["viewing-0"])
    }

    @Test(arguments: [(StoryChoice.desirable, 1), (.undesirable, 2)], [false, true])
    func 바람직한_결말을_끝까지_보지_않은_감상에는_완독을_남기지_않는다(
        unfinished: (choice: StoryChoice, finishedScenes: Int),
        leavesScreen: Bool,
    ) async {
        let viewing = FakeStoryViewingRepository()
        let viewModel = makeViewModel(results: [.success(.sample), .success(.sample)], viewing: viewing)
        viewModel.start()
        await wait { viewModel.isNarrating }
        await player.send(.finished)
        await player.send(.finished)
        viewModel.choose(unfinished.choice)
        for _ in 0 ..< unfinished.finishedScenes {
            await player.send(.finished)
        }

        if leavesScreen {
            viewModel.leave()
            viewModel.start()
            await wait { viewModel.isNarrating }
        } else {
            viewModel.restart()
        }
        await player.send(.finished)
        await player.send(.finished)
        viewModel.choose(.desirable)
        await player.send(.finished)
        await player.send(.finished)
        // 앞 감상에서 완독을 잘못 저장했다면 이 완독보다 먼저 기록된다.
        await wait { !viewing.completions.isEmpty }

        #expect(viewing.completions == ["viewing-1"])
        #expect(viewing.firstChoices == [
            .init(storyID: story.id, choiceID: unfinished.choice == .desirable ? .b : .a),
            .init(storyID: story.id, choiceID: .b),
        ])
    }

    @Test func 처음부터_보고_다시_고르면_두_기록의_저장_결과가_섞이지_않는다() async {
        let viewing = FakeStoryViewingRepository(suspendFirstChoices: true)
        defer { viewing.releaseFirstChoices() }
        let viewModel = await viewModelAtChoice(viewing: viewing)
        viewModel.choose(.undesirable)
        await player.send(.finished)
        await player.send(.finished)
        viewModel.watchOtherEnding()
        await player.send(.finished)
        await player.send(.finished)
        await wait { viewing.suspendedFirstChoices.count == 1 }

        viewModel.restart()
        await player.send(.finished)
        await player.send(.finished)
        viewModel.choose(.desirable)
        await player.send(.finished)
        await player.send(.finished)
        await wait { viewing.suspendedFirstChoices.count == 2 }
        #expect(viewing.completions.isEmpty)

        viewing.resolveFirstChoice(at: 1, with: .success("new-viewing"))
        await wait { viewing.completions.count == 1 }
        viewing.resolveFirstChoice(at: 0, with: .success("old-viewing"))
        await wait { viewing.completions.count == 2 }

        #expect(viewing.firstChoices == [
            .init(storyID: story.id, choiceID: .a),
            .init(storyID: story.id, choiceID: .b),
        ])
        #expect(viewing.completions == ["new-viewing", "old-viewing"])
        #expect(viewModel.flow.firstChoice == .desirable)
        #expect(viewModel.flow.step == .endingFinished(.desirable))
    }

    @Test func 추천_동화는_바람직한_결말을_마쳐도_저장소를_부르지_않는다() async {
        var recommended = story
        recommended.isRecommended = true
        let viewing = FakeStoryViewingRepository()
        let viewModel = await viewModelAtChoice(viewing: viewing, story: recommended)

        viewModel.choose(.desirable)
        await player.send(.finished)
        await player.send(.finished)
        viewModel.watchOtherEnding()
        await player.send(.finished)
        await player.send(.finished)
        viewModel.finishStory()
        viewModel.leave()

        #expect(viewing.firstChoices.isEmpty)
        #expect(viewing.completions.isEmpty)
    }

    @Test func 첫_선택_저장이_실패해도_결말을_보며_완독을_보내지_않는다() async {
        let viewing = FakeStoryViewingRepository(suspendFirstChoices: true)
        defer { viewing.releaseFirstChoices() }
        let viewModel = await viewModelAtChoice(viewing: viewing)
        viewModel.choose(.desirable)
        await wait { viewing.suspendedFirstChoices.count == 1 }
        viewing.resolveFirstChoice(at: 0, with: .failure(FakeError()))

        await player.send(.finished)
        #expect(viewModel.isNarrating)
        await player.send(.finished)
        viewModel.watchOtherEnding()
        await player.send(.finished)
        await player.send(.finished)

        #expect(!viewModel.hasFailed)
        #expect(!viewModel.isShowingCloseDialog)
        #expect(viewModel.flow.step == .endingFinished(.undesirable))
        #expect(viewing.firstChoices.count == 1)
        #expect(viewing.completions.isEmpty)
    }

    @Test func 완독_저장이_실패해도_다른_결말을_이어서_본다() async {
        let viewing = FakeStoryViewingRepository(failsCompletion: true)
        let viewModel = await viewModelAtChoice(viewing: viewing)
        viewModel.choose(.desirable)
        await player.send(.finished)
        await player.send(.finished)
        await wait { viewing.completions.count == 1 }

        viewModel.watchOtherEnding()
        #expect(player.isPlaying)
        await player.send(.finished)
        await player.send(.finished)

        #expect(!viewModel.hasFailed)
        #expect(!viewModel.isShowingCloseDialog)
        #expect(viewModel.flow.step == .endingFinished(.undesirable))
        #expect(viewing.firstChoices.count == 1)
        #expect(viewing.completions == ["viewing-0"])
    }

    @Test(arguments: [false, true])
    func 첫_선택_저장_중_화면을_나가도_시작한_저장은_끝까지_진행한다(endingFinished: Bool) async {
        let viewing = FakeStoryViewingRepository(suspendFirstChoices: true)
        defer { viewing.releaseFirstChoices() }
        let viewModel = await viewModelAtChoice(viewing: viewing)
        viewModel.choose(.desirable)
        await wait { viewing.suspendedFirstChoices.count == 1 }
        if endingFinished {
            await player.send(.finished)
            await player.send(.finished)
        }
        #expect(viewing.completions.isEmpty)

        viewModel.leave()
        viewing.resolveFirstChoice(at: 0, with: .success("left-viewing"))
        await wait { viewing.savedFirstChoices.count == 1 }
        if endingFinished {
            await wait { viewing.completions.count == 1 }
            #expect(viewing.completions == ["left-viewing"])
        }

        #expect(viewing.savedFirstChoices == ["left-viewing"])
        #expect(viewModel.flow.step == .playing(.opening))
        #expect(!player.isPlaying)
    }

    private func makeViewModel(
        results: [Result<StoryPlayback, FakeError>],
        viewing: FakeStoryViewingRepository? = nil,
        story: Story? = nil,
    ) -> StoryPlayerViewModel {
        var remaining = results
        return StoryPlayerViewModel(
            story: story ?? self.story,
            playbackRepository: FakeStoryPlaybackRepository { @MainActor in
                return try remaining.removeFirst().get()
            },
            viewingRepository: viewing ?? FakeStoryViewingRepository(),
            narrationPlayer: player,
        )
    }

    private func startedViewModel(
        viewing: FakeStoryViewingRepository? = nil,
        story: Story? = nil,
    ) async -> StoryPlayerViewModel {
        let viewModel = makeViewModel(results: [.success(.sample)], viewing: viewing, story: story)
        viewModel.start()
        await wait { viewModel.isNarrating }
        return viewModel
    }

    private func viewModelAtChoice(
        viewing: FakeStoryViewingRepository? = nil,
        story: Story? = nil,
    ) async -> StoryPlayerViewModel {
        let viewModel = await startedViewModel(viewing: viewing, story: story)
        await player.send(.finished)
        await player.send(.finished)
        return viewModel
    }

    private func wait(until condition: () -> Bool) async {
        while !condition(), !Task.isCancelled {
            await Task.yield()
        }
    }
}

@MainActor
private final class FakeStoryViewingRepository: StoryViewingRepository {
    struct FirstChoice: Equatable {
        let storyID: String
        let choiceID: StoryChoiceID
    }

    private(set) var firstChoices: [FirstChoice] = []
    private(set) var savedFirstChoices: [String] = []
    private(set) var completions: [String] = []
    private(set) var suspendedFirstChoices: [Int: CheckedContinuation<String, any Error>] = [:]
    private let suspendFirstChoices: Bool
    private let failsCompletion: Bool

    init(suspendFirstChoices: Bool = false, failsCompletion: Bool = false) {
        self.suspendFirstChoices = suspendFirstChoices
        self.failsCompletion = failsCompletion
    }

    @MainActor func saveFirstChoice(storyID: String, choiceID: StoryChoiceID) async throws -> String {
        let index = firstChoices.count
        firstChoices.append(.init(storyID: storyID, choiceID: choiceID))
        let viewingID: String = if suspendFirstChoices {
            try await withCheckedThrowingContinuation { suspendedFirstChoices[index] = $0 }
        } else {
            "viewing-\(index)"
        }
        try Task.checkCancellation()
        savedFirstChoices.append(viewingID)
        return viewingID
    }

    @MainActor func saveCompletion(viewingID: String) async throws {
        try Task.checkCancellation()
        completions.append(viewingID)
        if failsCompletion {
            throw FakeError()
        }
    }

    func resolveFirstChoice(at index: Int, with result: Result<String, any Error>) {
        suspendedFirstChoices.removeValue(forKey: index)?.resume(with: result)
    }

    func releaseFirstChoices() {
        let continuations = suspendedFirstChoices.values
        suspendedFirstChoices.removeAll()
        for continuation in continuations {
            continuation.resume(throwing: FakeError())
        }
    }
}

private struct FakeStoryPlaybackRepository: StoryPlaybackRepository {
    let onFetch: @Sendable () async throws -> StoryPlayback

    func fetchPlayback(storyID: String) async throws -> StoryPlayback {
        return try await onFetch()
    }
}

private extension FakeNarrationPlayer {
    var playedNames: [String] {
        return playedURLs.map(\.lastPathComponent)
    }
}

private extension StoryPlayback {
    static let sample = StoryPlayback(
        openingScenes: [.sample("c1"), .sample("c2")],
        question: "어떻게 할까요?",
        desirableBranch: Branch(
            choiceID: .b,
            choiceImageURL: URL(filePath: "/brush"),
            choiceTitle: "이를 닦아요",
            scenes: [.sample("a1"), .sample("a2")],
            firstEndingCaption: "먼저 본 결말",
            secondEndingCaption: "나중에 본 결말",
        ),
        undesirableBranch: Branch(
            choiceID: .a,
            choiceImageURL: URL(filePath: "/moon"),
            choiceTitle: "그냥 자요",
            scenes: [.sample("b1"), .sample("b2")],
            firstEndingCaption: "먼저 본 결말",
            secondEndingCaption: "나중에 본 결말",
        ),
        desirableEndingInvitation: "이를 닦으면 어떻게 될까?",
    )
}

private extension StoryPlayback.Scene {
    static func sample(_ id: String) -> StoryPlayback.Scene {
        let url = URL(filePath: "/\(id)")
        return StoryPlayback.Scene(
            id: id,
            imageURL: url,
            audioURL: url,
            duration: .seconds(4),
            subtitles: [
                .init(text: "\(id) 첫 문장", start: .zero, end: .seconds(2)),
                .init(text: "\(id) 둘째 문장", start: .seconds(2), end: .seconds(4)),
            ],
        )
    }
}
