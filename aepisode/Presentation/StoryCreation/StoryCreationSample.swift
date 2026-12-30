//
//  StoryCreationSample.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

struct WorrySuggestion: Identifiable, Equatable {
    let title: String
    let worry: String

    var id: String {
        return title
    }
}

extension WorrySuggestion {
    static let samples = [toothbrushing, bedtime]

    static let toothbrushing = WorrySuggestion(
        title: "과자를 먹고 이를 닦지 않아요",
        worry: "아이가 과자를 먹고 이를 닦지 않아요.",
    )

    static let bedtime = WorrySuggestion(
        title: "잠들기 전에 더 놀고 싶어 해요",
        worry: "잠들기 전에 더 놀고 싶어 해요.",
    )
}
