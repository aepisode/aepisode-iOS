//
//  StoryPlayerFailureDialog.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import SwiftUI

struct StoryPlayerFailureDialog: View {
    let title: String
    let onRetry: () -> Void
    let onStop: () -> Void

    var body: some View {
        StoryPlayerDialog(
            title: title,
            primaryAction: .init(title: "다시 시도", perform: onRetry),
            secondaryActions: [.init(title: "그만 보기", perform: onStop)],
        )
    }
}
