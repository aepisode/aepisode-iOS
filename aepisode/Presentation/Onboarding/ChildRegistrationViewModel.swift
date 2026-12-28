//
//  ChildRegistrationViewModel.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import Foundation
import Observation

@Observable
final class ChildRegistrationViewModel {
    enum Gender: CaseIterable, Hashable {
        case girl
        case boy

        var title: String {
            return switch self {
            case .girl: "여아"
            case .boy: "남아"
            }
        }
    }

    enum Picker: Identifiable {
        case birthYear
        case birthMonth
        case gender

        var id: Self {
            return self
        }
    }

    static let nameMaxLength = 10
    // TODO: 기획에서 대상 나이가 확정되면 이 범위를 바꾼다. 지금은 와이어프레임(2026년 기준 2018~2023년)에 맞춘 값이다.
    static let youngestAge = 3
    static let oldestAge = 8
    static let birthMonths = Array(1 ... 12)

    /// 최근 연도부터 보여 준다. 해가 바뀌어도 대상 나이에 맞는 연도가 나오도록 올해에서 계산한다.
    static func birthYears(currentYear: Int) -> [Int] {
        return Array((currentYear - oldestAge ... currentYear - youngestAge).reversed())
    }

    /// 기기 달력이 불기·일본력 등이어도 서기 연도를 쓰도록 그레고리력으로 구한다.
    static var currentYear: Int {
        return Calendar(identifier: .gregorian).component(.year, from: .now)
    }

    private(set) var birthYears: [Int]

    var name: String {
        didSet {
            if name.count > Self.nameMaxLength {
                name = String(name.prefix(Self.nameMaxLength))
            }
        }
    }

    var birthYear: Int?
    var birthMonth: Int?
    var gender: Gender?
    var presentedPicker: Picker?

    init(
        name: String = "",
        birthYear: Int? = nil,
        birthMonth: Int? = nil,
        gender: Gender? = nil,
        presentedPicker: Picker? = nil,
        currentYear: Int = ChildRegistrationViewModel.currentYear,
    ) {
        birthYears = Self.birthYears(currentYear: currentYear)
        self.name = String(name.prefix(Self.nameMaxLength))
        self.birthYear = birthYear
        self.birthMonth = birthMonth
        self.gender = gender
        self.presentedPicker = presentedPicker
    }

    /// 화면을 연 채 해가 바뀔 수 있어, 출생연도는 목록을 열 때마다 다시 계산하고 범위를 벗어난 선택은 비운다.
    func present(_ picker: Picker, currentYear: Int = ChildRegistrationViewModel.currentYear) {
        if picker == .birthYear {
            birthYears = Self.birthYears(currentYear: currentYear)
            if let birthYear, !birthYears.contains(birthYear) {
                self.birthYear = nil
            }
        }
        presentedPicker = picker
    }

    var canStart: Bool {
        let hasName = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return hasName && birthYear != nil && birthMonth != nil && gender != nil
    }
}
