//
//  SampleStoryPlaybackRepository.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import struct SwiftUI.Image
import class SwiftUI.ImageRenderer
import UIKit

// TODO(#51): 재생 API를 연결할 때 이 파일과 Resources/SampleNarration을 지운다.
/// 실패는 실행 인자로 재현한다. `-storyPlaybackLoadFailures 1`은 불러오기를 처음 한 번 실패시키고,
/// `-brokenStoryNarration YES`는 두 번째 장면의 음성을 재생할 수 없게 한다.
actor SampleStoryPlaybackRepository: StoryPlaybackRepository {
    private var remainingLoadFailures = UserDefaults.standard.integer(forKey: "storyPlaybackLoadFailures")
    private let hasBrokenNarration = UserDefaults.standard.bool(forKey: "brokenStoryNarration")

    func fetchPlayback(storyID: String) async throws -> StoryPlayback {
        guard remainingLoadFailures <= 0 else {
            remainingLoadFailures -= 1
            throw AppError.connectionFailed
        }
        return try await StoryPlayback(
            openingScenes: [
                scene(id: "c1", image: .storyPlayerOneMore, audio: "SampleNarrationOpening1", seconds: 4, subtitles: [
                    "자기 전, 아름이는 달콤한 과자를 먹었어요.",
                ]),
                scene(
                    id: "c2",
                    image: .storyPlayerSceneChoice,
                    audio: hasBrokenNarration ? nil : "SampleNarrationOpening2",
                    seconds: 5,
                    subtitles: [
                        "그때 욕실에서 칫솔이 소곤소곤 속삭였어요.",
                        "“아름아, 우리 같이 이를 닦을까?”",
                    ],
                ),
            ],
            question: "잠잘 시간이 됐어요. 아름이는 어떻게 할까요?",
            desirableBranch: StoryPlayback.Branch(
                choiceID: .a,
                choiceImageURL: choiceImageFileURL(for: .iconPlayerToothbrush, name: "choice-a"),
                choiceTitle: "이를 닦고 잘래요",
                scenes: [
                    scene(
                        id: "a1",
                        image: .storyPlayerSceneChoice,
                        audio: "SampleNarrationDesirable1",
                        seconds: 4,
                        subtitles: ["치카치카! 아름이는 칫솔과 함께 이를 닦았어요."],
                    ),
                    scene(
                        id: "a2",
                        image: .storyPlayerSceneDesirable,
                        audio: "SampleNarrationDesirable2",
                        seconds: 4,
                        subtitles: ["입안이 개운해진 아름이는 새근새근 잠들었어요."],
                    ),
                ],
                firstEndingCaption: "아름이는 이를 닦고 새근새근 잠들었어요. 이를 안 닦고 잤다면 어땠을까요?",
                secondEndingCaption: "치카치카! 아름이는 깨끗해진 이를 보며 활짝 웃었어요.",
            ),
            undesirableBranch: StoryPlayback.Branch(
                choiceID: .b,
                choiceImageURL: choiceImageFileURL(for: .iconPlayerMoon, name: "choice-b"),
                choiceTitle: "그냥 잘래요",
                scenes: [
                    scene(
                        id: "b1",
                        image: .storyPlayerSceneChoice,
                        audio: "SampleNarrationUndesirable1",
                        seconds: 4,
                        subtitles: ["아름이는 이불 속에 쏙 들어갔어요."],
                    ),
                    scene(
                        id: "b2",
                        image: .storyPlayerSceneUndesirable,
                        audio: "SampleNarrationUndesirable2",
                        seconds: 5,
                        subtitles: ["그런데 이 사이에 낀 과자가 자꾸 신경 쓰였어요.", "아름이는 이리 뒤척, 저리 뒤척했어요."],
                    ),
                ],
                firstEndingCaption: "이불 속에 쏙 들어간 아름이, 이 사이에 낀 과자가 자꾸 신경 쓰였어요.",
                secondEndingCaption: "이불 속에 쏙 들어간 아름이, 이 사이에 낀 과자가 자꾸 신경 쓰였어요.",
            ),
            desirableEndingInvitation: "이를 닦으면 어떻게 될까?",
        )
    }

    /// 자막은 장면 길이를 문장 수로 똑같이 나눠 보여 준다. `audio`가 nil이면 재생할 수 없는 주소를 넣는다.
    private func scene(
        id: String,
        image: ImageResource,
        audio: String?,
        seconds: Int,
        subtitles: [String],
    ) throws -> StoryPlayback.Scene {
        let duration = Duration.seconds(seconds)
        let subtitleDuration = duration / subtitles.count
        return try StoryPlayback.Scene(
            id: id,
            imageURL: imageFileURL(for: image, name: "scene-\(id)"),
            audioURL: audioFileURL(named: audio),
            duration: duration,
            subtitles: subtitles.enumerated().map { index, text in
                return StoryPlayback.Subtitle(
                    text: text,
                    start: subtitleDuration * index,
                    end: subtitleDuration * (index + 1),
                )
            },
        )
    }

    private func audioFileURL(named name: String?) throws -> URL {
        guard let name else {
            return URL.temporaryDirectory.appending(path: "missing-narration.m4a")
        }
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return url
    }

    /// 화면은 서버처럼 주소로 그림을 받으므로, 에셋을 파일로 옮겨 주소를 만든다.
    private func imageFileURL(for image: ImageResource, name: String) throws -> URL {
        guard let data = UIImage(resource: image).pngData() else {
            throw CocoaError(.fileWriteUnknown)
        }
        return try writeImageFile(data, name: name)
    }

    private func choiceImageFileURL(for resource: ImageResource, name: String) async throws -> URL {
        guard let data = await Self.choiceImageData(for: resource) else {
            throw CocoaError(.fileWriteUnknown)
        }
        return try writeImageFile(data, name: name)
    }

    @MainActor private static func choiceImageData(for resource: ImageResource) -> Data? {
        // UIKit에서 벡터 에셋을 PNG로 변환하면 반투명 부분이 어두워진다.
        let renderer = ImageRenderer(content: Image(resource))
        renderer.scale = UIImage(resource: resource).scale
        return renderer.uiImage?.pngData()
    }

    private func writeImageFile(_ data: Data, name: String) throws -> URL {
        let url = URL.temporaryDirectory.appending(path: "sample-\(name).png")
        try data.write(to: url, options: .atomic)
        return url
    }
}
