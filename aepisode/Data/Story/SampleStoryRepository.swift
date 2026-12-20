//
//  SampleStoryRepository.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

// TODO: 화면 이동을 확인하려고 넣은 임시 구현이다. 동화 기능을 만들 때 실제 구현으로 교체한다.
nonisolated struct SampleStoryRepository: StoryRepository {
    func fetchStories() async throws -> [Story] {
        return [Story(id: "sample", title: "양치하기 싫은 날")]
    }
}
