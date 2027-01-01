//
//  SampleStoryScriptRepository.swift
//  aepisode
//
//  Created by sieon on 12/30/26.
//

import Foundation

// TODO(#51): 실제 대본 생성 API를 연결할 때 가짜 응답과 실패 재현 실행 인자를 지운다.
nonisolated struct SampleStoryScriptRepository: StoryScriptRepository {
    enum SampleError: Error {
        case failed
    }

    private let delay: Duration
    private let failsGeneration: Bool
    private let failsRewrite: Bool

    init(
        delay: Duration = .seconds(2),
        failsGeneration: Bool = UserDefaults.standard.bool(forKey: "failScriptGeneration"),
        failsRewrite: Bool = UserDefaults.standard.bool(forKey: "failScriptRewrite"),
    ) {
        self.delay = delay
        self.failsGeneration = failsGeneration
        self.failsRewrite = failsRewrite
    }

    func generateScript(worry: String, isRewrite: Bool) async throws -> StoryScript {
        try await Task.sleep(for: delay)
        guard !failsGeneration, !(isRewrite && failsRewrite) else {
            throw SampleError.failed
        }
        if worry.contains("잠") || worry.contains("놀고") {
            return isRewrite ? Self.bedtimeRewrittenScript : Self.bedtimeScript
        }
        return isRewrite ? Self.toothbrushingRewrittenScript : Self.toothbrushingScript
    }

    private static let toothbrushingScript = StoryScript(
        title: "아름이와 속삭이는 칫솔",
        body: "자기 전, 아름이는 달콤한 과자를 먹었어요.\n칫솔이 속삭였어요. “우리 같이 이를 닦을까?”",
        desirableEnding: .init(choice: "이를 닦고 자면", result: "개운한 기분으로 편안히 잠들어요."),
        undesirableEnding: .init(choice: "그냥 잠들면", result: "이 사이에 낀 과자가 자꾸 신경 쓰여요."),
    )

    private static let toothbrushingRewrittenScript = StoryScript(
        title: "칫솔 요정의 초대",
        body: "아름이가 이불에 쏙 들어가자 작은 칫솔 요정이 나타났어요. “함께 거품 구름을 만들어 볼까?”",
        desirableEnding: .init(choice: "이를 닦으면", result: "입안이 개운해져요."),
        undesirableEnding: .init(choice: "그냥 자면", result: "과자 조각이 자꾸 신경 쓰여요."),
    )

    private static let bedtimeScript = StoryScript(
        title: "잠나라로 가는 별 기차",
        body: "잠들기 전 어떤 선택을 할까요?",
        desirableEnding: .init(choice: "장난감을 내려놓으면", result: "잠나라 기차를 타고 꿈속으로 떠나요."),
        undesirableEnding: .init(choice: "계속 놀면", result: "기차가 떠나고 뒤늦게 하품이 나와요."),
    )

    private static let bedtimeRewrittenScript = StoryScript(
        title: "장난감들의 잘 자 인사",
        body: "아름이의 장난감들이 하나둘 하품을 했어요. “우리도 이제 자러 갈까?”",
        desirableEnding: .init(choice: "함께 누우면", result: "포근한 꿈을 꾸어요."),
        undesirableEnding: .init(choice: "더 놀면", result: "졸린 눈이 자꾸 감겨요."),
    )
}
