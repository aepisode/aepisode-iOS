//
//  StarHistory.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

nonisolated struct StarHistory: Equatable, Sendable {
    let balance: Int
    let transactions: [StarTransaction]
}
