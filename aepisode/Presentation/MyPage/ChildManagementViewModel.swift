//
//  ChildManagementViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation
import Observation

enum ChildGender: CaseIterable {
    case girl
    case boy

    var title: String {
        switch self {
        case .girl:
            return "여아"
        case .boy:
            return "남아"
        }
    }
}

@Observable
final class ChildManagementViewModel {
    var name = MyPageSample.childName
    var birthYear = MyPageSample.birthYear
    var birthMonth = MyPageSample.birthMonth
    var gender = MyPageSample.childGender

    // TODO(#48): 화면을 연 채 해가 바뀌면 앱으로 돌아올 때 입력값은 두고 이 목록만 다시 계산한다.
    let birthYears: [Int]
    let birthMonths = Array(1 ... 12)

    init(now: Date = .now, timeZone: TimeZone = .current) {
        // 기기 달력이 불기·일본력이어도 서기 연도를 보여 준다.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let currentYear = calendar.component(.year, from: now)
        // 만 14세 미만 아동이 태어났을 수 있는 해까지만 보여 준다.
        birthYears = Array(stride(from: currentYear, through: currentYear - 14, by: -1))
    }
}
