//
//  StoryPlayerSceneView.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import Kingfisher
import SwiftUI

struct StoryPlayerSceneView: View {
    let scene: StoryPlayback.Scene
    let storyID: String

    var body: some View {
        Color.playerSky
            .overlay {
                KFImage(source: scene.imageSource(storyID: storyID))
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
