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

    /// 장면이 바뀔 때 빈 화면이 비치지 않게 그림을 미리 메모리에 올린다.
    static func prefetchImages(of playback: StoryPlayback, storyID: String) {
        let sources = playback.allScenes.map { $0.imageSource(storyID: storyID) }
        ImagePrefetcher(sources: sources, options: [.alsoPrefetchToMemory]).start()
    }
}

extension StoryPlayback.Scene {
    /// 서버의 그림 주소는 만료될 때마다 바뀌므로 주소를 캐시 이름으로 쓰면 같은 그림을 다시 받는다.
    func imageCacheKey(storyID: String) -> String {
        return "story-\(storyID)-scene-\(id)"
    }

    fileprivate func imageSource(storyID: String) -> Source {
        return KF.ImageResource(downloadURL: imageURL, cacheKey: imageCacheKey(storyID: storyID)).convertToSource()
    }
}
