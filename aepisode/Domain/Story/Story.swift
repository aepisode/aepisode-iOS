//
//  Story.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

nonisolated struct Story: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let topic: String
    var isRecommended = false
}
