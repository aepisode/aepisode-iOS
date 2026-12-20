//
//  StoryReadingView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct StoryReadingView: View {
    let story: Story

    var body: some View {
        Text("동화 화면이 들어갈 자리입니다")
            .navigationTitle(story.title)
    }
}

#Preview {
    NavigationStack {
        StoryReadingView(story: .preview)
    }
}
