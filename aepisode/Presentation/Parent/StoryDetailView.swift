//
//  StoryDetailView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct StoryDetailView: View {
    let story: Story
    let onStartChildMode: () -> Void

    var body: some View {
        Button("아이에게 보여 주기", action: onStartChildMode)
            .buttonStyle(.borderedProminent)
            .navigationTitle(story.title)
    }
}

#Preview {
    NavigationStack {
        StoryDetailView(story: .preview) {}
    }
}
