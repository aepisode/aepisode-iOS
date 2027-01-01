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
    case containsPhoneNumber
    case tooShort
    case tooLong(excess: Int)

    /// 최소 글자 수는 공백을 빼고, 최대 글자 수는 앞뒤 공백만 빼고 센다. 고칠 것이 없으면 nil이다.
    init?(in text: String) {
        let count = text.count(where: { !$0.isWhitespace })
        let trimmedCount = text.trimmingWhitespace().count
        if count == 0 {
            self = .empty
        } else if text.containsPhoneNumber {
            self = .containsPhoneNumber
        } else if count < Self.minimumCount {
            self = .tooShort
        } else if trimmedCount > Self.maximumCount {
            self = .tooLong(excess: trimmedCount - Self.maximumCount)
        } else {
            return nil
        }
    }
}

nonisolated extension String {
    /// 휴대폰, 지역번호, 070, 050 번호를 찾는다. 1588 같은 대표번호는 개인 연락처가 아니라서 막지 않는다.
    fileprivate var containsPhoneNumber: Bool {
        // 더 긴 숫자의 일부를 전화번호로 보지 않도록 앞뒤에 숫자가 없는지 함께 확인한다.
        // 점 뒤의 공백은 받지 않는다. 받으면 “02. 1000-1000”의 목록 번호를 지역번호로 본다.
        let phoneNumber = #/
            (?: ^ | [^0-9] )
            (?: \+82 \)? (?: \s* [\-\u{2010}-\u{2015}] \s* | \. | \s* ) (?: \(? 0 \)? (?: \s* [\-\u{2010}-\u{2015}] \s* | \. | \s* ) )? \(? | 0 )
            (?: 1[016789] | 2 | [3-6][1-5] | 70 | 50[0-9] )
            \)? (?: \s* [\-\u{2010}-\u{2015}] \s* | \. | \s* )
            \(? [0-9]{3,4} \)? (?: \s* [\-\u{2010}-\u{2015}] \s* | \. | \s* )
            [0-9]{4}
            (?! [0-9] )
        /#
        return contains(phoneNumber)
    }

    func trimmingWhitespace() -> Substring {
        let withoutLeading = drop(while: \.isWhitespace)
        guard let lastIndex = withoutLeading.lastIndex(where: { !$0.isWhitespace }) else {
            return ""
        }
        return withoutLeading[...lastIndex]
    }
}
