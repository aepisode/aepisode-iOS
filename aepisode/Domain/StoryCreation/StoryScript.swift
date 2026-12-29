//
//  StoryScript.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

nonisolated struct StoryScript: Hashable, Sendable {
    nonisolated struct Ending: Hashable, Sendable {
        let choice: String
        let result: String
    }

    var title: String
    var body: String
    let desirableEnding: Ending
    let undesirableEnding: Ending

    static func canSave(title: String, body: String) -> Bool {
        return !title.allSatisfy(\.isWhitespace) && !body.allSatisfy(\.isWhitespace)
    }
}
