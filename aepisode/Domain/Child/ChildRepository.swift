//
//  ChildRepository.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

nonisolated protocol ChildRepository: Sendable {
    func fetchChild() async throws -> Child
    func updateChild(_ child: Child) async throws -> Child
}
