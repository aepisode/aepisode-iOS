//
//  StoryProductionRepository.swift
//  aepisode
//
//  Created by sieon on 1/1/27.
//

nonisolated protocol StoryProductionRepository: Sendable {
    /// 이미 제작 중인 동화가 있으면 새로 접수하지 않고 그 제작을 돌려준다.
    func requestProduction(of draft: StoryDraft) async throws -> StoryProduction
    /// 실패한 제작은 다시 제작하거나 새 대본을 보관할 때까지 계속 돌려준다.
    func fetchLatestProduction() async throws -> StoryProduction?
    /// 새로 만든 대본을 보관한다. 이전 대본과 끝난 제작 기록은 지운다.
    func saveNewDraft(_ draft: StoryDraft) async throws
    /// 보관한 대본을 직접 수정한 내용으로 바꾼다. 제작 기록은 그대로 둔다.
    func updateDraft(_ draft: StoryDraft) async throws
    /// 완성한 동화의 대본은 돌려주지 않는다.
    func fetchDraft() async throws -> StoryDraft?
}
