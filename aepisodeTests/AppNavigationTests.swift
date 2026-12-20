//
//  AppNavigationTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/21/26.
//

@testable import aepisode
import Testing

@MainActor
struct AppNavigationTests {
    private let story = Story(id: "1", title: "동화")
    private let otherStory = Story(id: "2", title: "다른 동화")

    @Test func 처음에는_엄마_모드로_시작한다() {
        let navigation = AppNavigation()

        #expect(navigation.mode == .parent)
        #expect(navigation.parentPath.isEmpty)
    }

    @Test func 아이_모드는_고른_동화의_첫_화면에서_시작한다() {
        let navigation = AppNavigation()
        navigation.childPath = [.reading(otherStory)]

        navigation.startChildMode(with: story)

        #expect(navigation.mode == .child(story))
        #expect(navigation.childPath.isEmpty)
    }

    @Test func 엄마_모드로_돌아오면_보던_화면은_남고_아이_화면_기록은_지운다() {
        let navigation = AppNavigation()
        navigation.parentPath = [.story(story)]
        navigation.startChildMode(with: story)
        navigation.childPath = [.reading(story)]

        navigation.returnToParentMode()

        #expect(navigation.mode == .parent)
        #expect(navigation.parentPath == [.story(story)])
        #expect(navigation.childPath.isEmpty)
    }
}
