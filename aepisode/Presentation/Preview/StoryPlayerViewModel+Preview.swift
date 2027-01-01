//
//  StoryPlayerViewModel+Preview.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import Foundation
import Kingfisher
import UIKit

extension StoryPlayerViewModel {
    static func preview(story: Story, flow: StoryPlayerFlow = StoryPlayerFlow()) -> StoryPlayerViewModel {
        return StoryPlayerViewModel(
            story: story,
            playbackRepository: PreviewStoryPlaybackRepository(),
            viewingRepository: PreviewStoryViewingRepository(),
            narrationPlayer: PreviewNarrationPlayer(),
            flow: flow,
        )
    }
}

private struct PreviewStoryPlaybackRepository: StoryPlaybackRepository {
    func fetchPlayback(storyID: String) async throws -> StoryPlayback {
        let playback = StoryPlayback.preview
        // 미리보기에는 그림을 받을 주소가 없어, 화면이 찾는 캐시 이름으로 에셋을 넣어 둔다.
        let images = await [
            UIImage(resource: .storyPlayerSceneChoice),
            UIImage(resource: .storyPlayerSceneDesirable),
            UIImage(resource: .storyPlayerSceneUndesirable),
        ]
        for (scene, image) in zip(playback.allScenes, images) {
            try await ImageCache.default.store(image, forKey: scene.imageCacheKey(storyID: storyID), toDisk: false)
        }
        let choices = await [
            UIImage(resource: .iconPlayerToothbrush),
            UIImage(resource: .iconPlayerMoon),
        ]
        for (branch, image) in zip([playback.desirableBranch, playback.undesirableBranch], choices) {
            try await ImageCache.default.store(
                image,
                forKey: branch.choiceImageCacheKey(storyID: storyID),
                toDisk: false,
            )
        }
        return playback
    }
}

private struct PreviewStoryViewingRepository: StoryViewingRepository {
    func saveFirstChoice(storyID: String, choiceID: StoryChoiceID) async throws -> String {
        return UUID().uuidString
    }

    func saveCompletion(viewingID: String) async throws {}
}

private final class PreviewNarrationPlayer: NarrationPlayer {
    private var continuation: AsyncStream<NarrationPlayerEvent>.Continuation?

    func events() -> AsyncStream<NarrationPlayerEvent> {
        let (stream, continuation) = AsyncStream.makeStream(of: NarrationPlayerEvent.self)
        self.continuation = continuation
        return stream
    }

    func play(_ url: URL) -> UUID {
        let id = UUID()
        continuation?.yield(.narration(id: id, .progressed(.seconds(4))))
        return id
    }

    func pause() {}
    func suspend() {}
    func resume() {}
    func stop() {}
}

private nonisolated extension StoryPlayback {
    static let preview = StoryPlayback(
        openingScenes: [.preview(id: "c1", subtitle: "자기 전, 아름이는 달콤한 과자를 먹었어요.")],
        question: "잠잘 시간이 됐어요. 아름이는 어떻게 할까요?",
        desirableBranch: Branch(
            choiceID: .a,
            choiceImageURL: URL.temporaryDirectory.appending(path: "choice-a"),
            choiceTitle: "이를 닦고 잘래요",
            scenes: [.preview(id: "a1", subtitle: "치카치카! 아름이는 칫솔과 함께 이를 닦았어요.")],
            firstEndingCaption: "아름이는 이를 닦고 새근새근 잠들었어요. 이를 안 닦고 잤다면 어땠을까요?",
            secondEndingCaption: "치카치카! 아름이는 깨끗해진 이를 보며 활짝 웃었어요.",
        ),
        undesirableBranch: Branch(
            choiceID: .b,
            choiceImageURL: URL.temporaryDirectory.appending(path: "choice-b"),
            choiceTitle: "그냥 잘래요",
            scenes: [.preview(id: "b1", subtitle: "아름이는 이불 속에 쏙 들어갔어요.")],
            firstEndingCaption: "이불 속에 쏙 들어간 아름이, 이 사이에 낀 과자가 자꾸 신경 쓰였어요.",
            secondEndingCaption: "이불 속에 쏙 들어간 아름이, 이 사이에 낀 과자가 자꾸 신경 쓰였어요.",
        ),
        desirableEndingInvitation: "이를 닦으면 어떻게 될까?",
    )
}

private nonisolated extension StoryPlayback.Scene {
    static func preview(id: String, subtitle: String) -> StoryPlayback.Scene {
        let url = URL.temporaryDirectory.appending(path: id)
        let duration = Duration.seconds(12)
        return StoryPlayback.Scene(
            id: id,
            imageURL: url,
            audioURL: url,
            duration: duration,
            subtitles: [StoryPlayback.Subtitle(text: subtitle, start: .zero, end: duration)],
        )
    }
}
