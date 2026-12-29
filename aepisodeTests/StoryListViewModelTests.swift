//
//  StoryListViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/21/26.
//

@testable import aepisode
import Testing

@MainActor
struct StoryListViewModelTests {
    private let story = Story(id: "1", title: "동화", topic: "양치 습관")

    @Test func 컨테이너에_넣은_Repository의_동화를_보여_준다() async {
        let recommendation = Story(id: "2", title: "추천 동화", topic: "인사하기")
        let repository = FakeStoryRepository(
            onFetchRecommended: { [recommendation] },
            onFetch: { [story] in [story] },
        )
        let container = DIContainer(storyRepository: repository)
        let viewModel = container.makeStoryListViewModel(initialTab: .recommended)

        #expect(viewModel.selectedTab == .recommended)
        await viewModel.load(.recommended)
        #expect(viewModel.state(for: .recommended) == .loaded([recommendation]))

        viewModel.selectedTab = .myStories
        await viewModel.load(.myStories)
        #expect(viewModel.state(for: .myStories) == .loaded([story]))
        #expect(viewModel.state(for: .recommended) == .loaded([recommendation]))
    }

    @Test func 내_동화를_불러오지_못해도_추천_동화를_볼_수_있다() async {
        let viewModel = StoryListViewModel(storyRepository: FakeStoryRepository(
            onFetchRecommended: { [story] in [story] },
            onFetch: { throw FakeError() },
        ))

        await viewModel.load(.myStories)
        await viewModel.load(.recommended)

        #expect(viewModel.state(for: .myStories) == .failed)
        #expect(viewModel.state(for: .recommended) == .loaded([story]))
    }

    @Test func 실패한_뒤_다시_시도하면_동화를_보여_준다() async {
        let responses = ResponseQueue([.failure(FakeError()), .success([story])])
        let viewModel = StoryListViewModel(storyRepository: FakeStoryRepository {
            return try await responses.next()
        })

        await viewModel.load(.myStories)
        #expect(viewModel.state(for: .myStories) == .failed)

        await viewModel.load(.myStories)
        #expect(viewModel.state(for: .myStories) == .loaded([story]))
    }

    @Test func 목록을_보여_준_뒤_다시_불러오다_실패하면_목록을_유지한다() async {
        let responses = ResponseQueue([.success([story]), .failure(FakeError())])
        let viewModel = StoryListViewModel(storyRepository: FakeStoryRepository {
            return try await responses.next()
        })

        await viewModel.load(.myStories)
        await viewModel.load(.myStories)

        #expect(viewModel.state(for: .myStories) == .loaded([story]))
    }

    @Test func 취소된_요청은_실패로_보여_주지_않는다() async {
        let viewModel = StoryListViewModel(storyRepository: FakeStoryRepository {
            try await Task.sleep(for: .seconds(60))
            return []
        })
        let task = Task {
            await viewModel.load(.myStories)
        }

        task.cancel()
        await task.value

        #expect(viewModel.state(for: .myStories) == .loading)
    }
}
