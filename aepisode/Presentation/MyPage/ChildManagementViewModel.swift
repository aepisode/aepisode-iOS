//
//  ChildManagementViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Observation

@Observable
final class ChildManagementViewModel {
    enum State {
        case loading
        case editing
        case failed
    }

    var name = ""
    var birthYear = ChildBirthYear.options[0]
    var birthMonth = 1
    var gender = ChildGender.girl
    var showsSaveFailure = false
    private(set) var isSaving = false
    private(set) var isSaved = false

    let birthYears = ChildBirthYear.options
    let birthMonths = Array(1 ... 12)

    private var savedChild: Child?
    private let childStore: ChildStore

    init(childStore: ChildStore) {
        self.childStore = childStore
        // 저장이 끝나기 전에 나갔다 돌아오면, 이전 값으로 채운 입력이 방금 저장한 값을 되돌릴 수 있다.
        if !childStore.isSaving {
            fillWithSavedChild()
        }
    }

    var state: State {
        if savedChild != nil {
            return .editing
        }
        return childStore.state == .failed ? .failed : .loading
    }

    var isNameEmpty: Bool {
        return ChildName.normalized(name) == nil
    }

    var canSave: Bool {
        guard !isSaving, !isSaved, let editedChild else {
            return false
        }
        return editedChild != savedChild
    }

    func load() async {
        guard savedChild == nil else {
            return
        }
        await childStore.waitForSaving()
        await childStore.loadIfNeeded()
        fillWithSavedChild()
    }

    func truncateName() {
        name = ChildName.truncated(name)
    }

    func save() async {
        guard canSave, let editedChild else {
            return
        }
        isSaving = true
        defer { isSaving = false }
        do {
            try await childStore.save(editedChild)
            isSaved = true
        } catch {
            showsSaveFailure = true
        }
    }

    private var editedChild: Child? {
        guard let name = ChildName.normalized(name) else {
            return nil
        }
        return Child(name: name, birthYear: birthYear, birthMonth: birthMonth, gender: gender)
    }

    private func fillWithSavedChild() {
        guard let child = childStore.child else {
            return
        }
        savedChild = child
        name = child.name
        birthYear = child.birthYear
        birthMonth = child.birthMonth
        gender = child.gender
    }
}
