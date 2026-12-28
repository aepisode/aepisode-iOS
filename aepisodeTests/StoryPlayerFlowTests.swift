//
//  StoryPlayerFlowTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode
import Testing

struct StoryPlayerFlowTests {
    private func flowAfterFirstEnding(_ choice: StoryChoice) -> StoryPlayerFlow {
        var flow = StoryPlayerFlow()
        flow.finishClip()
        flow.choose(choice)
        flow.finishClip()
        return flow
    }

    @Test(arguments: [StoryChoice.desirable, .undesirable])
    func 갈림길에서_고른_행동의_결말을_보여_준다(choice: StoryChoice) {
        var flow = StoryPlayerFlow()
        #expect(flow.step == .playing(.opening))

        flow.finishClip()
        #expect(flow.step == .choosing)

        flow.choose(choice)
        #expect(flow.step == .playing(.ending(choice)))

        flow.finishClip()
        #expect(flow.step == .endingFinished(choice))
    }

    @Test func 선택지를_연달아_눌러도_첫_선택이_바뀌지_않는다() {
        var flow = StoryPlayerFlow()
        flow.finishClip()

        flow.choose(.undesirable)
        flow.choose(.desirable)
        #expect(flow.firstChoice == .undesirable)
        #expect(flow.step == .playing(.ending(.undesirable)))

        flow.finishClip()
        flow.choose(.desirable)
        #expect(flow.firstChoice == .undesirable)
        #expect(flow.endingFollowUp == .mustWatchOther)
    }

    @Test func 바람직한_선택이면_다른_결말을_보지_않고_끝낼_수_있다() {
        var flow = flowAfterFirstEnding(.desirable)
        #expect(flow.endingFollowUp == .canWatchOther)

        flow.finishStory()

        #expect(flow.step == .offeringAnotherStory)
    }

    @Test func 바람직한_선택_뒤에_다른_결말을_보면_더_볼_결말_없이_끝난다() {
        var flow = flowAfterFirstEnding(.desirable)

        flow.watchOtherEnding()
        #expect(flow.step == .playing(.ending(.undesirable)))

        flow.finishClip()
        #expect(flow.step == .endingFinished(.undesirable))
        #expect(flow.endingFollowUp == .done)

        flow.watchOtherEnding()
        #expect(flow.step == .endingFinished(.undesirable))

        flow.finishStory()
        #expect(flow.step == .offeringAnotherStory)
    }

    @Test func 바람직하지_않은_선택이면_바람직한_결말을_다_봐야_끝낼_수_있다() {
        var flow = flowAfterFirstEnding(.undesirable)
        #expect(flow.endingFollowUp == .mustWatchOther)

        flow.finishStory()
        #expect(flow.step == .endingFinished(.undesirable))

        flow.watchOtherEnding()
        #expect(flow.step == .playing(.ending(.desirable)))

        flow.finishStory()
        #expect(flow.step == .playing(.ending(.desirable)))

        flow.finishClip()
        #expect(flow.endingFollowUp == .done)

        flow.finishStory()
        #expect(flow.step == .offeringAnotherStory)
    }

    @Test func 한_편_더_보지_않으면_보호자에게_건넨다() {
        var flow = flowAfterFirstEnding(.desirable)
        flow.declineAnotherStory()
        #expect(flow.step == .endingFinished(.desirable))

        flow.finishStory()
        flow.declineAnotherStory()

        #expect(flow.step == .handingOver)
    }

    @Test func 일시정지한_동안에는_넘어가지_않고_이어서_보면_보던_영상으로_돌아간다() {
        var flow = StoryPlayerFlow()
        flow.finishClip()
        flow.choose(.undesirable)

        flow.pause()
        flow.finishClip()
        #expect(flow.isPaused)
        #expect(flow.step == .playing(.ending(.undesirable)))

        flow.resume()
        #expect(!flow.isPaused)
        #expect(flow.step == .playing(.ending(.undesirable)))
    }

    @Test func 처음부터_보면_첫_선택을_지우고_갈림길을_다시_고른다() {
        var flow = flowAfterFirstEnding(.undesirable)
        flow.watchOtherEnding()
        flow.pause()

        flow.restart()
        #expect(flow == StoryPlayerFlow())

        flow.finishClip()
        flow.choose(.desirable)
        flow.finishClip()
        #expect(flow.endingFollowUp == .canWatchOther)
    }

    @Test func 영상이_재생_중이_아니면_일시정지하지_않는다() {
        var flow = StoryPlayerFlow()
        flow.finishClip()

        flow.pause()

        #expect(!flow.isPaused)
        #expect(flow.step == .choosing)
    }
}
