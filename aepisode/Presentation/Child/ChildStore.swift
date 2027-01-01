//
//  ChildStore.swift
//  aepisode
//
//  Created by 성환 on 1/1/27.
//

import Observation

/// 홈, 마이페이지, 아이 정보 관리가 같은 값을 보도록 앱이 켜져 있는 동안 한 인스턴스를 함께 쓴다.
// TODO(#48): 로그아웃과 탈퇴를 연결할 때 값을 비워, 다른 계정에 이전 계정의 아이 정보가 보이지 않게 한다.
@Observable
final class ChildStore {
    enum State: Equatable {
        case loading
        case loaded(Child)
        case failed
    }

    private(set) var state: State = .loading
    private(set) var isSaving = false

    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var saveTask: Task<Child, any Error>?
    private let repository: any ChildRepository

    init(repository: any ChildRepository) {
        self.repository = repository
    }

    var child: Child? {
        guard case let .loaded(child) = state else {
            return nil
        }
        return child
    }

    func loadIfNeeded() async {
        guard child == nil else {
            return
        }
        if loadTask == nil {
            state = .loading
            // 화면의 `.task`에서 바로 조회하면 화면을 나갈 때 다른 화면이 기다리는 조회까지 취소된다.
            loadTask = Task {
                await load()
            }
        }
        await loadTask?.value
    }

    func save(_ child: Child) async throws {
        let task = Task {
            try await repository.updateChild(child)
        }
        saveTask = task
        isSaving = true
        defer {
            saveTask = nil
            isSaving = false
        }
        state = try await .loaded(task.value)
    }

    func waitForSaving() async {
        while isSaving {
            _ = await saveTask?.result
            await Task.yield()
        }
    }

    private func load() async {
        defer { loadTask = nil }
        do {
            state = try await .loaded(repository.fetchChild())
        } catch {
            state = .failed
        }
    }
}
