//
//  StoryPlayerView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct StoryPlayerView: View {
    let story: Story
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Text("동화 재생 화면이 들어갈 자리입니다")
            .navigationTitle(story.title)
            // 기본 뒤로 가기 버튼을 숨기면 화면을 밀어서 뒤로 가는 동작도 함께 막힌다.
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기", systemImage: "xmark") {
                        dismiss()
                    }
                }
            }
    }
}

#Preview {
    NavigationStack {
        StoryPlayerView(story: .preview)
    }
}
