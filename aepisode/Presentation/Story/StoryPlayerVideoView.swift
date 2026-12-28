//
//  StoryPlayerVideoView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct StoryPlayerVideoView: View {
    let clip: StoryClip

    var body: some View {
        StoryPlayerBackdrop(image: sampleScene)
    }

    // TODO(#48): 영상 재생이 연결되면 샘플 장면 그림을 영상으로 바꾼다.
    private var sampleScene: ImageResource {
        switch clip {
        case .opening:
            return .storyPlayerSceneChoice
        case .ending(.desirable):
            return .storyPlayerSceneDesirable
        case .ending(.undesirable):
            return .storyPlayerSceneUndesirable
        }
    }
}

struct StoryPlayerBackdrop: View {
    let image: ImageResource

    var body: some View {
        Color.clear
            .overlay {
                Image(image)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
