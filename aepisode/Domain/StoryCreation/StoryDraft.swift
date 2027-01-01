//
//  StoryDraft.swift
//  aepisode
//
//  Created by sieon on 1/1/27.
//

/// 나갔다 들어와도 이어서 쓸 수 있게 보관하는 대본. 대본을 만들 때 쓴 고민을 함께 담는다.
nonisolated struct StoryDraft: Equatable, Sendable {
    let worry: String
    let script: StoryScript
    let hasUsedFreeRewrite: Bool
}
