//
//  StoryPlayerImages.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

import Kingfisher

enum StoryPlayerImages {
    static func prefetch(of playback: StoryPlayback, storyID: String) {
        let scenes = playback.allScenes.map { $0.imageSource(storyID: storyID) }
        let choices = [playback.desirableBranch, playback.undesirableBranch]
            .map { $0.choiceImageSource(storyID: storyID) }
        ImagePrefetcher(sources: scenes + choices, options: [.alsoPrefetchToMemory]).start()
    }
}

extension StoryPlayback.Scene {
    /// 서버의 그림 주소는 만료될 때마다 바뀌므로 주소를 캐시 이름으로 쓰면 같은 그림을 다시 받는다.
    func imageCacheKey(storyID: String) -> String {
        return "story-\(storyID)-scene-\(id)"
    }

    func imageSource(storyID: String) -> Source {
        return KF.ImageResource(downloadURL: imageURL, cacheKey: imageCacheKey(storyID: storyID)).convertToSource()
    }
}

extension StoryPlayback.Branch {
    func choiceImageCacheKey(storyID: String) -> String {
        return "story-\(storyID)-choice-\(choiceID.rawValue)"
    }

    func choiceImageSource(storyID: String) -> Source {
        return KF.ImageResource(downloadURL: choiceImageURL, cacheKey: choiceImageCacheKey(storyID: storyID))
            .convertToSource()
    }
}
