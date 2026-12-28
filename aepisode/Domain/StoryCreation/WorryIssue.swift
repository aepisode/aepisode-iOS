//
//  WorryIssue.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

nonisolated enum WorryIssue: Equatable, Sendable {
    static let minimumCount = 5
    static let maximumCount = 300

    case empty
    case tooShort
    case tooLong(excess: Int)

    /// 최소 글자 수는 공백을 빼고, 최대 글자 수는 앞뒤 공백만 빼고 센다. 고칠 것이 없으면 nil이다.
    init?(in text: String) {
        let count = text.count(where: { !$0.isWhitespace })
        let trimmedCount = text.trimmingWhitespace().count
        if count == 0 {
            self = .empty
        } else if count < Self.minimumCount {
            self = .tooShort
        } else if trimmedCount > Self.maximumCount {
            self = .tooLong(excess: trimmedCount - Self.maximumCount)
        } else {
            return nil
        }
    }
}

private nonisolated extension String {
    func trimmingWhitespace() -> Substring {
        let withoutLeading = drop(while: \.isWhitespace)
        guard let lastIndex = withoutLeading.lastIndex(where: { !$0.isWhitespace }) else {
            return ""
        }
        return withoutLeading[...lastIndex]
    }
}
