//
//  StoryPlayerViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Observation

@Observable
final class StoryPlayerViewModel {
    let story: Story
    let playback: StoryPlayback
    var flow: StoryPlayerFlow

    init(story: Story, playback: StoryPlayback, flow: StoryPlayerFlow = StoryPlayerFlow()) {
        self.story = story
        self.playback = playback
        self.flow = flow
    }

    // TODO(#48): 영상의 마지막 자막과 겹치는지 서버에 확인하고, 겹치면 결말 문구를 지운다.
    func endingCaption(for choice: StoryChoice) -> String {
        let branch = playback.branch(for: choice)
        return choice == flow.firstChoice ? branch.firstEndingCaption : branch.secondEndingCaption
    }
}
