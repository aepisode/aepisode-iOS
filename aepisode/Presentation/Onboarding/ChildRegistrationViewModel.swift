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
    static let birthMonths = Array(1 ... 12)

    let birthYears = ChildBirthYear.options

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
    ) {
        self.name = String(name.prefix(Self.nameMaxLength))
        self.birthYear = birthYear
        self.birthMonth = birthMonth
        self.gender = gender
        self.presentedPicker = presentedPicker
    }

    func present(_ picker: Picker) {
        presentedPicker = picker
    }

    var canStart: Bool {
        let hasName = !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return hasName && birthYear != nil && birthMonth != nil && gender != nil
    }
}
