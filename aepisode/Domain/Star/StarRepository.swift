//
//  StarRepository.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

nonisolated protocol StarRepository: Sendable {
    func fetchBalance() async throws -> Int
    func fetchHistory() async throws -> StarHistory
}
