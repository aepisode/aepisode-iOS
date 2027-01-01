//
//  ChildManagementViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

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

    let birthYears = ChildBirthYear.options
    let birthMonths = Array(1 ... 12)
}
