//
//  StoryCreationSample.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

// TODO(#48): 대본 생성과 제작 요청을 붙이면 고민 추천 문장만 남기고 샘플 대본은 지운다.
struct WorrySuggestion: Identifiable, Equatable {
    let title: String
    let worry: String
    let sampleScript: StoryScript
    let sampleRewrittenScript: StoryScript

    var id: String {
        return title
    }
}

extension WorrySuggestion {
    static let samples = [toothbrushing, bedtime]

    static let toothbrushing = WorrySuggestion(
        title: "과자를 먹고 이를 닦지 않아요",
        worry: "아이가 과자를 먹고 이를 닦지 않아요.",
        sampleScript: StoryScript(
            title: "아름이와 속삭이는 칫솔",
            body: "자기 전, 아름이는 달콤한 과자를 먹었어요.\n칫솔이 속삭였어요. “우리 같이 이를 닦을까?”",
            desirableEnding: .init(choice: "이를 닦고 자면", result: "개운한 기분으로 편안히 잠들어요."),
            undesirableEnding: .init(choice: "그냥 잠들면", result: "이 사이에 낀 과자가 자꾸 신경 쓰여요."),
        ),
        sampleRewrittenScript: StoryScript(
            title: "칫솔 요정의 초대",
            body: "아름이가 이불에 쏙 들어가자 작은 칫솔 요정이 나타났어요. “함께 거품 구름을 만들어 볼까?”",
            desirableEnding: .init(choice: "이를 닦으면", result: "입안이 개운해져요."),
            undesirableEnding: .init(choice: "그냥 자면", result: "과자 조각이 자꾸 신경 쓰여요."),
        ),
    )

    static let bedtime = WorrySuggestion(
        title: "잠들기 전에 더 놀고 싶어 해요",
        worry: "잠들기 전에 더 놀고 싶어 해요.",
        sampleScript: StoryScript(
            title: "잠나라로 가는 별 기차",
            body: "잠들기 전 어떤 선택을 할까요?",
            desirableEnding: .init(choice: "장난감을 내려놓으면", result: "잠나라 기차를 타고 꿈속으로 떠나요."),
            undesirableEnding: .init(choice: "계속 놀면", result: "기차가 떠나고 뒤늦게 하품이 나와요."),
        ),
        sampleRewrittenScript: StoryScript(
            title: "장난감들의 잘 자 인사",
            body: "아름이의 장난감들이 하나둘 하품을 했어요. “우리도 이제 자러 갈까?”",
            desirableEnding: .init(choice: "함께 누우면", result: "포근한 꿈을 꾸어요."),
            undesirableEnding: .init(choice: "더 놀면", result: "졸린 눈이 자꾸 감겨요."),
        ),
    )
}
