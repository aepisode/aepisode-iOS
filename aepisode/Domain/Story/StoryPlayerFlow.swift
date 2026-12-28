//
//  StoryPlayerFlow.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

nonisolated struct StoryPlayerFlow: Equatable, Sendable {
    nonisolated enum Step: Hashable, Sendable {
        case playing(StoryClip)
        case choosing
        case endingFinished(StoryChoice)
        case offeringAnotherStory
        case handingOver
    }

    nonisolated enum EndingFollowUp: Equatable, Sendable {
        case canWatchOther
        case mustWatchOther
        case done
    }

    private(set) var step: Step = .playing(.opening)
    private(set) var firstChoice: StoryChoice?
    private(set) var isPaused = false

    /// 결말이 끝난 단계가 아니면 nil이다.
    var endingFollowUp: EndingFollowUp? {
        guard case let .endingFinished(ending) = step else {
            return nil
        }
        guard ending == firstChoice else {
            return .done
        }
        return ending == .desirable ? .canWatchOther : .mustWatchOther
    }

    mutating func finishClip() {
        guard !isPaused, case let .playing(clip) = step else {
            return
        }
        switch clip {
        case .opening:
            step = .choosing
        case let .ending(choice):
            step = .endingFinished(choice)
        }
    }

    mutating func choose(_ choice: StoryChoice) {
        guard step == .choosing else {
            return
        }
        firstChoice = choice
        step = .playing(.ending(choice))
    }

    mutating func watchOtherEnding() {
        guard let firstChoice, step == .endingFinished(firstChoice) else {
            return
        }
        step = .playing(.ending(firstChoice.other))
    }

    mutating func finishStory() {
        guard endingFollowUp == .canWatchOther || endingFollowUp == .done else {
            return
        }
        step = .offeringAnotherStory
    }

    mutating func declineAnotherStory() {
        guard step == .offeringAnotherStory else {
            return
        }
        step = .handingOver
    }

    mutating func pause() {
        guard case .playing = step else {
            return
        }
        isPaused = true
    }

    mutating func resume() {
        isPaused = false
    }

    mutating func restart() {
        self = StoryPlayerFlow()
    }
}
