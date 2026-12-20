//
//  ChildHomeView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct ChildHomeView: View {
    let story: Story
    let onReturnToParentMode: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Text(story.title)
                .font(.largeTitle.bold())
            NavigationLink("동화 시작", value: ChildRoute.reading(story))
                .buttonStyle(.borderedProminent)
        }
        .toolbar {
            Button("엄마 모드로", action: onReturnToParentMode)
        }
    }
}

#Preview {
    NavigationStack {
        ChildHomeView(story: .preview) {}
    }
}
