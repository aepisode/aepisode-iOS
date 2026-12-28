//
//  SampleStoryRepository.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import Foundation

// TODO(#48): 실제 Repository를 연결할 때 샘플과 빈 목록 실행 인자를 지운다.
nonisolated struct SampleStoryRepository: StoryRepository {
    private let emptyStories = UserDefaults.standard.bool(forKey: "emptyStories")

    func fetchStories() async throws -> [Story] {
        guard !emptyStories else {
            return []
        }
        return [
            Story(id: "my-1", title: "아름이와 속삭이는 칫솔", topic: "양치 습관"),
            Story(id: "my-2", title: "사뿐사뿐 구름 신발", topic: "집에서 걷기"),
            Story(id: "my-3", title: "장난감들이 집을 잃었어요", topic: "장난감 정리"),
        ]
    }

    func fetchRecommendedStories() async throws -> [Story] {
        return [
            Story(id: "recommended-1", title: "사뿐사뿐 구름 신발", topic: "집에서 걷기", isRecommended: true),
            Story(id: "recommended-2", title: "장난감들이 집을 잃었어요", topic: "장난감 정리", isRecommended: true),
            Story(id: "recommended-3", title: "무지개 밭의 일곱 가지 맛", topic: "골고루 먹기", isRecommended: true),
            Story(id: "recommended-4", title: "안녕, 메아리야!", topic: "인사하기", isRecommended: true),
            Story(id: "recommended-5", title: "잠나라로 가는 별 기차", topic: "잠자리 습관", isRecommended: true),
            Story(id: "recommended-6", title: "말꽃이 피는 숲", topic: "말하기", isRecommended: true),
            Story(id: "recommended-7", title: "단추야, 어디 가니?", topic: "옷 입기", isRecommended: true),
            Story(id: "recommended-8", title: "욕조에 고래가 나타났다!", topic: "목욕 습관", isRecommended: true),
            Story(id: "recommended-9", title: "꼬마 용은 몇 번째일까?", topic: "차례 지키기", isRecommended: true),
            Story(id: "recommended-10", title: "비누 거품 수비대 출동!", topic: "손 씻기", isRecommended: true),
        ]
    }
}
