//
//  StoryPlayerCloseDialog.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct StoryPlayerCloseDialog: View {
    let onResume: () -> Void
    let onRestart: () -> Void
    let onStop: () -> Void

    var body: some View {
        StoryPlayerDialog(
            title: "이야기를 잠시 멈췄어요",
            primaryAction: .init(title: "이어서 보기", perform: onResume),
            secondaryActions: [
                .init(title: "처음부터", perform: onRestart),
                .init(title: "그만 보기", perform: onStop),
            ],
        )
    }
}

#Preview(traits: .landscapeLeft) {
    StoryPlayerCloseDialog(onResume: {}, onRestart: {}, onStop: {})
}
