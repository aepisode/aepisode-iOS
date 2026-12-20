//
//  AppNavigation.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import Observation

enum AppMode: Equatable {
    case parent
    case child(Story)
}

enum ParentRoute: Hashable {
    case story(Story)
}

enum ChildRoute: Hashable {
    case reading(Story)
}

@Observable
final class AppNavigation {
    private(set) var mode: AppMode = .parent
    var parentPath: [ParentRoute] = []
    var childPath: [ChildRoute] = []

    func startChildMode(with story: Story) {
        childPath = []
        mode = .child(story)
    }

    func returnToParentMode() {
        childPath = []
        mode = .parent
    }
}
