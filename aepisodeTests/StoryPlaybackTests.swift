//
//  StoryPlaybackTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/31/26.
//

@testable import aepisode
import Foundation
import Testing

struct StoryPlaybackTests {
    @Test(arguments: [
        (0, "첫 문장"),
        (1999, "첫 문장"),
        (2000, nil),
        (2499, nil),
        (2500, "둘째 문장"),
        (3999, "둘째 문장"),
        (4000, nil),
    ] as [(Int, String?)])
    func 재생_위치에_맞는_자막을_고른다(milliseconds: Int, expected: String?) throws {
        let url = try #require(URL(string: "https://example.com/c1"))
        let scene = StoryPlayback.Scene(
            id: "c1",
            imageURL: url,
            audioURL: url,
            duration: .seconds(5),
            subtitles: [
                .init(text: "첫 문장", start: .zero, end: .seconds(2)),
                .init(text: "둘째 문장", start: .milliseconds(2500), end: .seconds(4)),
            ],
        )

        #expect(scene.subtitle(at: .milliseconds(milliseconds))?.text == expected)
    }

    @Test func 샘플_동화는_장면마다_앱에_있는_그림과_음성을_준다() async throws {
        let playback = try await SampleStoryPlaybackRepository().fetchPlayback(storyID: "my-1")

        for scenes in [playback.openingScenes, playback.desirableBranch.scenes, playback.undesirableBranch.scenes] {
            #expect(scenes.count >= 2)
        }
        for scene in playback.allScenes {
            #expect(FileManager.default.fileExists(atPath: scene.imageURL.path()))
            #expect(FileManager.default.fileExists(atPath: scene.audioURL.path()))
            #expect(scene.subtitles.last?.end == scene.duration)
        }
    }
}
