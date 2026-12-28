//
//  StoryPlayback.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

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

nonisolated enum StoryClip: Hashable, Sendable {
    case opening
    case ending(StoryChoice)
}

nonisolated struct StoryPlayback: Hashable, Sendable {
    nonisolated struct Branch: Hashable, Sendable {
        let choiceTitle: String
        let firstEndingCaption: String
        let secondEndingCaption: String
    }

    let question: String
    let desirableBranch: Branch
    let undesirableBranch: Branch
    /// 바람직하지 않은 결말을 먼저 본 아이에게 바람직한 결말을 이어서 보여 주는 버튼의 문구.
    let desirableEndingInvitation: String

    func branch(for choice: StoryChoice) -> Branch {
        switch choice {
        case .desirable:
            return desirableBranch
        case .undesirable:
            return undesirableBranch
        }
    }
}
