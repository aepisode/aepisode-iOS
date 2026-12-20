//
//  SampleStoryRepository.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

// TODO(#18): 장면과 갈림길이 있는 샘플 동화로 바꾸고, 느린 응답과 실패를 고를 수 있게 한다.
nonisolated struct SampleStoryRepository: StoryRepository {
    func fetchStories() async throws -> [Story] {
        return [Story(id: "sample", title: "양치하기 싫은 날")]
    }
}
