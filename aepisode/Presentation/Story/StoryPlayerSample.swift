//
//  StoryPlayerSample.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

// TODO(#48): 동화별 재생 정보와 영상 재생이 연결되면 이 파일을 지운다.
enum StoryPlayerSample {
    static let elapsed: Duration = .seconds(23)
    static let duration: Duration = .seconds(60)

    static let playback = StoryPlayback(
        question: "잠잘 시간이 됐어요. 아름이는 어떻게 할까요?",
        desirableBranch: StoryPlayback.Branch(
            choiceTitle: "이를 닦고 잘래요",
            firstEndingCaption: "아름이는 이를 닦고 새근새근 잠들었어요. 이를 안 닦고 잤다면 어땠을까요?",
            secondEndingCaption: "치카치카! 아름이는 깨끗해진 이를 보며 활짝 웃었어요.",
        ),
        undesirableBranch: StoryPlayback.Branch(
            choiceTitle: "그냥 잘래요",
            firstEndingCaption: "이불 속에 쏙 들어간 아름이, 이 사이에 낀 과자가 자꾸 신경 쓰였어요.",
            secondEndingCaption: "이불 속에 쏙 들어간 아름이, 이 사이에 낀 과자가 자꾸 신경 쓰였어요.",
        ),
        desirableEndingInvitation: "이를 닦으면 어떻게 될까?",
    )
}
