//
//  StoryPlayback.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation

nonisolated enum StoryChoice: Hashable, Sendable {
    case desirable
    case undesirable

    var other: StoryChoice {
        switch self {
        case .desirable:
            return .undesirable
        case .undesirable:
            return .desirable
        }
    }
}

nonisolated enum StoryChoiceID: String, Hashable, Sendable {
    case a = "A"
    case b = "B"
}

nonisolated enum StoryClip: Hashable, Sendable {
    case opening
    case ending(StoryChoice)
}

nonisolated struct StoryPlayback: Hashable, Sendable {
    nonisolated struct Subtitle: Hashable, Sendable {
        let text: String
        let start: Duration
        let end: Duration
    }

    nonisolated struct Scene: Hashable, Sendable {
        let id: String
        let imageURL: URL
        let audioURL: URL
        let duration: Duration
        let subtitles: [Subtitle]

        /// 문장 사이처럼 보여 줄 자막이 없으면 nil이다.
        func subtitle(at position: Duration) -> Subtitle? {
            return subtitles.first { $0.start <= position && position < $0.end }
        }
    }

    nonisolated struct Branch: Hashable, Sendable {
        let choiceID: StoryChoiceID
        let choiceImageURL: URL
        let choiceTitle: String
        let scenes: [Scene]
        let firstEndingCaption: String
        let secondEndingCaption: String
    }

    let openingScenes: [Scene]
    // TODO(#51): 갈림길 질문과 결말 뒤 문구(firstEndingCaption, secondEndingCaption)는 서버의 재생 정보에 없어 샘플 문구를 쓴다. 서버와 정하면 바꾼다.
    let question: String
    let desirableBranch: Branch
    let undesirableBranch: Branch
    /// 바람직하지 않은 결말을 먼저 본 아이에게 바람직한 결말을 이어서 보여 주는 버튼의 문구.
    let desirableEndingInvitation: String

    var allScenes: [Scene] {
        return openingScenes + desirableBranch.scenes + undesirableBranch.scenes
    }

    func branch(for choice: StoryChoice) -> Branch {
        switch choice {
        case .desirable:
            return desirableBranch
        case .undesirable:
            return undesirableBranch
        }
    }

    func scenes(for clip: StoryClip) -> [Scene] {
        switch clip {
        case .opening:
            return openingScenes
        case let .ending(choice):
            return branch(for: choice).scenes
        }
    }
}
