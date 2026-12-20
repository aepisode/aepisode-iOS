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
    private let story = Story(id: "1", title: "동화")

    @Test func 컨테이너에_넣은_Repository의_동화를_보여_준다() async {
        let container = DIContainer(storyRepository: FakeStoryRepository { [story] in
            return [story]
        })
        let viewModel = container.makeStoryListViewModel()

        await viewModel.load()

        #expect(viewModel.state == .loaded([story]))
    }

    @Test func 실패한_뒤_다시_시도하면_동화를_보여_준다() async {
        let responses = ResponseQueue([.failure(FakeError()), .success([story])])
        let viewModel = StoryListViewModel(storyRepository: FakeStoryRepository {
            return try await responses.next()
        })

        await viewModel.load()
        #expect(viewModel.state == .failed)

        await viewModel.load()
        #expect(viewModel.state == .loaded([story]))
    }

    @Test func 목록을_보여_준_뒤_다시_불러오다_실패하면_목록을_유지한다() async {
        let responses = ResponseQueue([.success([story]), .failure(FakeError())])
        let viewModel = StoryListViewModel(storyRepository: FakeStoryRepository {
            return try await responses.next()
        })

        await viewModel.load()
        await viewModel.load()

        #expect(viewModel.state == .loaded([story]))
    }

    @Test func 취소된_요청은_실패로_보여_주지_않는다() async {
        let viewModel = StoryListViewModel(storyRepository: FakeStoryRepository {
            try await Task.sleep(for: .seconds(60))
            return []
        })
        let task = Task {
            await viewModel.load()
        }

        task.cancel()
        await task.value

        #expect(viewModel.state == .loading)
    }
}

private struct FakeError: Error {}

private struct FakeStoryRepository: StoryRepository {
    let onFetch: @Sendable () async throws -> [Story]

    func fetchStories() async throws -> [Story] {
        return try await onFetch()
    }
}

private actor ResponseQueue {
    private var responses: [Result<[Story], FakeError>]

    init(_ responses: [Result<[Story], FakeError>]) {
        self.responses = responses
    }

    func next() throws -> [Story] {
        return try responses.removeFirst().get()
    }
}
