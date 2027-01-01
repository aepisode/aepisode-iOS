//
//  ChildName.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

import Foundation

nonisolated enum ChildName {
    static let maxLength = 10

    static func truncated(_ input: String) -> String {
        return String(input.prefix(maxLength))
    }

    /// 저장할 수 없는 이름(빈 값, 공백뿐)이면 nil이다.
    static func normalized(_ input: String) -> String? {
        let name = truncated(input.trimmingCharacters(in: .whitespacesAndNewlines))
        return name.isEmpty ? nil : name
    }
}
