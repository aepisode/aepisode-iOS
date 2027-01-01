//
//  Child.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

nonisolated struct Child: Equatable, Sendable {
    var name: String
    var birthYear: Int
    var birthMonth: Int
    var gender: ChildGender
}

nonisolated enum ChildGender: CaseIterable, Sendable {
    case girl
    case boy
}
