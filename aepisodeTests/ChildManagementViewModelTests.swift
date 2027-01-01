//
//  ChildManagementViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode
import Testing

@MainActor
struct ChildManagementViewModelTests {
    private let repository = FakeChildRepository()

    @Test func 출생연도는_서버가_받는_2018년부터_2023년까지_최근_순으로_보여_준다() {
        let viewModel = ChildManagementViewModel(childStore: ChildStore(repository: repository))

        #expect(viewModel.birthYears == [2023, 2022, 2021, 2020, 2019, 2018])
    }

    @Test func 저장된_값으로_채우고_바꾸기_전에는_저장할_수_없다() async {
        let viewModel = await makeLoadedViewModel()

        #expect(viewModel.state == .editing)
        #expect(viewModel.name == "하준")
        #expect(viewModel.birthYear == 2020)
        #expect(viewModel.birthMonth == 3)
        #expect(viewModel.gender == .boy)
        #expect(!viewModel.canSave)

        viewModel.name = " 하준 "
        #expect(!viewModel.canSave)

        viewModel.gender = .girl
        #expect(viewModel.canSave)
    }

    @Test func 조회에_실패하면_알리고_다시_시도할_수_있다() async {
        repository.remainingFetchFailures = 1
        let viewModel = ChildManagementViewModel(childStore: ChildStore(repository: repository))
        #expect(viewModel.state == .loading)

        await viewModel.load()
        #expect(viewModel.state == .failed)

        await viewModel.load()
        #expect(viewModel.state == .editing)
        #expect(viewModel.name == "하준")
    }

    @Test(arguments: ["", "   ", "\n"])
    func 이름이_비었거나_공백뿐이면_저장하지_않는다(name: String) async {
        let viewModel = await makeLoadedViewModel()

        viewModel.name = name
        await viewModel.save()

        #expect(viewModel.isNameEmpty)
        #expect(!viewModel.canSave)
        #expect(repository.updates.isEmpty)
    }

    @Test(arguments: [
        ("가나다라마바사아자차", "가나다라마바사아자차"),
        ("가나다라마바사아자차카", "가나다라마바사아자차"),
        ("👨‍👩‍👧가나다라마바사아자차", "👨‍👩‍👧가나다라마바사아자"),
        (" 준이 ", "준이"),
    ])
    func 이름은_10자까지만_남기고_앞뒤_공백을_지워_저장한다(input: String, expected: String) async {
        let viewModel = await makeLoadedViewModel()

        viewModel.name = input
        viewModel.truncateName()
        #expect(viewModel.name.count <= 10)
        await viewModel.save()

        #expect(repository.updates.map(\.name) == [expected])
    }

    @Test func 저장하면_홈과_마이페이지에_다시_조회하지_않고_반영한다() async {
        let container = DIContainer(
            storyRepository: FakeStoryRepository(onFetch: { [Story(id: "my", title: "내 동화", topic: "양치")] }),
            childRepository: repository,
        )
        let home = container.makeMainViewModel()
        await home.load()
        #expect(home.childName == "하준")
        let viewModel = container.makeChildManagementViewModel()

        viewModel.name = "준이"
        viewModel.birthYear = 2021
        viewModel.birthMonth = 5
        viewModel.gender = .girl
        await viewModel.save()

        #expect(viewModel.isSaved)
        #expect(!viewModel.canSave)
        #expect(home.childName == "준이")
        #expect(container.childStore.child == Child(name: "준이", birthYear: 2021, birthMonth: 5, gender: .girl))
        #expect(repository.fetchCount == 1)
    }

    @Test func 저장에_실패하면_알리고_입력을_남기며_다시_저장할_수_있다() async {
        let store = ChildStore(repository: repository)
        let viewModel = await makeLoadedViewModel(store: store)
        repository.remainingUpdateFailures = 1

        viewModel.name = "준이"
        await viewModel.save()
        #expect(viewModel.showsSaveFailure)
        #expect(!viewModel.isSaved)
        #expect(viewModel.name == "준이")
        #expect(viewModel.canSave)
        #expect(store.child == .sample)

        await viewModel.save()
        #expect(viewModel.isSaved)
        #expect(store.child?.name == "준이")
    }

    @Test func 저장하는_동안에는_다시_저장하지_않는다() async {
        let viewModel = await makeLoadedViewModel()
        repository.onUpdate = { [weak viewModel] in
            #expect(viewModel?.canSave == false)
            await viewModel?.save()
        }

        viewModel.name = "준이"
        await viewModel.save()

        #expect(repository.updates.count == 1)
        #expect(viewModel.isSaved)
    }

    @Test(arguments: [true, false])
    func 저장하는_동안_나갔다_돌아오면_저장이_끝난_뒤의_값으로_채운다(succeeds: Bool) async {
        let store = ChildStore(repository: repository)
        let viewModel = await makeLoadedViewModel(store: store)
        repository.remainingUpdateFailures = succeeds ? 0 : 1
        var reopened: ChildManagementViewModel?
        var reopenedLoad: Task<Void, Never>?
        repository.onUpdate = {
            let screen = ChildManagementViewModel(childStore: store)
            #expect(screen.state == .loading)
            reopened = screen
            reopenedLoad = Task { await screen.load() }
            await Task.yield()
        }

        viewModel.name = "준이"
        await viewModel.save()
        await reopenedLoad?.value

        #expect(reopened?.state == .editing)
        #expect(reopened?.name == (succeeds ? "준이" : "하준"))
    }

    private func makeLoadedViewModel(store: ChildStore? = nil) async -> ChildManagementViewModel {
        let viewModel = ChildManagementViewModel(childStore: store ?? ChildStore(repository: repository))
        await viewModel.load()
        return viewModel
    }
}
