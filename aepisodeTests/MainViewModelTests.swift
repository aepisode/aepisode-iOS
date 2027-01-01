//
//  MainViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode
import Testing

@MainActor
struct MainViewModelTests {
    private let recommendations = (1 ... 4).map { Story(id: "recommendation-\($0)", title: "추천 동화", topic: "인사하기") }

    @Test(arguments: [0, 1, 4])
    func 내_동화가_없으면_추천_있으면_최근_동화를_세_편까지_보여_준다(count: Int) async {
        let stories = (0 ..< count).map { Story(id: "my-\($0)", title: "내 동화", topic: "양치 습관") }
        let container = DIContainer(storyRepository: FakeStoryRepository(
            onFetchRecommended: { [recommendations] in recommendations },
            onFetch: { stories },
        ))
        let viewModel = container.makeMainViewModel()

        await viewModel.load()

        if count == 0 {
            #expect(viewModel.state == .loaded(.recommended, Array(recommendations.prefix(3))))
        } else {
            #expect(viewModel.state == .loaded(.myStories, Array(stories.prefix(3))))
        }
    }

    @Test func 내_동화가_있으면_추천_조회_실패와_관계없이_최근_동화를_보여_준다() async {
        let story = Story(id: "my-1", title: "내 동화", topic: "양치 습관")
        let viewModel = MainViewModel(storyRepository: FakeStoryRepository(
            onFetchRecommended: { throw FakeError() },
            onFetch: { [story] },
        ), childStore: ChildStore(repository: FakeChildRepository()))

        await viewModel.load()

        #expect(viewModel.state == .loaded(.myStories, [story]))
    }

    @Test func 추천_조회에_실패해도_다시_시도하고_재조회에_실패하면_목록을_유지한다() async {
        let responses = ResponseQueue([.failure(FakeError()), .success(recommendations), .failure(FakeError())])
        let viewModel = MainViewModel(storyRepository: FakeStoryRepository(
            onFetchRecommended: { try await responses.next() },
            onFetch: { [] },
        ), childStore: ChildStore(repository: FakeChildRepository()))

        await viewModel.load()
        #expect(viewModel.state == .failed)

        await viewModel.load()
        #expect(viewModel.state == .loaded(.recommended, Array(recommendations.prefix(3))))

        await viewModel.load()
        #expect(viewModel.state == .loaded(.recommended, Array(recommendations.prefix(3))))
    }

    @Test func 취소된_요청은_실패나_늦게_돌아온_목록을_보여_주지_않는다() async {
        let viewModel = MainViewModel(storyRepository: FakeStoryRepository { [recommendations] in
            return recommendations
        }, childStore: ChildStore(repository: FakeChildRepository()))
        let task = Task {
            await viewModel.load()
        }

        task.cancel()
        await task.value

        #expect(viewModel.state == .loading)
    }

    @Test func 아이_이름_조회가_끝난_뒤에_최근_동화를_보여_준다() async {
        let story = Story(id: "my-1", title: "내 동화", topic: "양치 습관")
        let childRepository = FakeChildRepository()
        let viewModel = MainViewModel(
            storyRepository: FakeStoryRepository(onFetch: { [story] }),
            childStore: ChildStore(repository: childRepository),
        )
        childRepository.onFetch = { [weak viewModel] in
            for _ in 0 ..< 20 {
                await Task.yield()
            }
            #expect(viewModel?.state == .loading)
        }

        await viewModel.load()

        #expect(viewModel.childName == "하준")
        #expect(viewModel.state == .loaded(.myStories, [story]))
    }

    @Test func 아이_이름_조회에_실패해도_최근_동화를_보여_준다() async {
        let story = Story(id: "my-1", title: "내 동화", topic: "양치 습관")
        let childRepository = FakeChildRepository()
        childRepository.remainingFetchFailures = 1
        let viewModel = MainViewModel(
            storyRepository: FakeStoryRepository(onFetch: { [story] }),
            childStore: ChildStore(repository: childRepository),
        )

        await viewModel.load()

        #expect(viewModel.childName == nil)
        #expect(viewModel.state == .loaded(.myStories, [story]))
    }
}
