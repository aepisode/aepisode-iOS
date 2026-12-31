//
//  StoryPlayerViewModel.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation
import Observation

@Observable
final class StoryPlayerViewModel {
    private enum SceneStatus {
        case notStarted
        case started
        case finished
    }

    let story: Story
    private(set) var flow: StoryPlayerFlow
    /// 불러오기 전이거나 불러오지 못했으면 nil이다.
    private(set) var playback: StoryPlayback?
    private(set) var hasFailed = false
    private(set) var isShowingCloseDialog = false
    private var sceneIndex = 0
    private var sceneStatus = SceneStatus.notStarted
    private var position: Duration = .zero
    private var isOnScreen = false
    private var loadTask: Task<Void, Never>?
    private var eventTask: Task<Void, Never>?
    private var narrationID: UUID?
    private let playbackRepository: any StoryPlaybackRepository
    private let narrationPlayer: any NarrationPlayer
    @ObservationIgnored private var viewing: StoryViewing?

    init(
        story: Story,
        playbackRepository: any StoryPlaybackRepository,
        viewingRepository: any StoryViewingRepository,
        narrationPlayer: any NarrationPlayer,
        flow: StoryPlayerFlow = StoryPlayerFlow(),
    ) {
        self.story = story
        self.playbackRepository = playbackRepository
        self.narrationPlayer = narrationPlayer
        self.flow = flow
        viewing = story.isRecommended ? nil : StoryViewing(storyID: story.id, repository: viewingRepository)
    }

    var isNarrating: Bool {
        guard playback != nil, case .playing = flow.step else {
            return false
        }
        return !flow.isPaused && !hasFailed
    }

    /// 화면에 그릴 장면. 갈림길과 결말 뒤에는 방금 끝난 구간의 마지막 장면을 그대로 보여 준다.
    var displayedScene: StoryPlayback.Scene? {
        switch flow.step {
        case .playing:
            return clipScenes.indices.contains(sceneIndex) ? clipScenes[sceneIndex] : nil
        case .choosing:
            return playback?.scenes(for: .opening).last
        case let .endingFinished(choice):
            return playback?.scenes(for: .ending(choice)).last
        case .offeringAnotherStory, .handingOver:
            return nil
        }
    }

    var subtitle: String? {
        guard case .playing = flow.step else {
            return nil
        }
        return displayedScene?.subtitle(at: position)?.text
    }

    /// 지금 재생하는 구간(공통 이야기나 결말 하나)에서 지난 시간이다.
    var elapsed: Duration {
        let finishedScenes = clipScenes.prefix(sceneIndex).reduce(Duration.zero) { $0 + $1.duration }
        return finishedScenes + min(position, displayedScene?.duration ?? .zero)
    }

    var clipDuration: Duration {
        return clipScenes.reduce(.zero) { $0 + $1.duration }
    }

    private var clipScenes: [StoryPlayback.Scene] {
        guard let playback, case let .playing(clip) = flow.step else {
            return []
        }
        return playback.scenes(for: clip)
    }

    func start() {
        guard !isOnScreen else {
            return
        }
        isOnScreen = true
        observeNarration()
        load()
    }

    func leave() {
        isOnScreen = false
        loadTask?.cancel()
        eventTask?.cancel()
        stopNarration()
        playback = nil
        hasFailed = false
        isShowingCloseDialog = false
        flow.restart()
        viewing?.reset()
    }

    /// 불러오지 못했으면 다시 불러오고, 재생하다 실패했으면 그 장면의 처음부터 재생한다.
    func retry() {
        guard hasFailed else {
            return
        }
        hasFailed = false
        flow.resume()
        if playback == nil {
            load()
        } else {
            playScene()
        }
    }

    func pause() {
        guard !hasFailed else {
            return
        }
        flow.pause()
        if flow.isPaused {
            narrationPlayer.pause()
        }
    }

    func resume() {
        guard flow.isPaused else {
            return
        }
        flow.resume()
        guard playback != nil else {
            return
        }
        switch sceneStatus {
        case .notStarted:
            playScene()
        case .started:
            narrationPlayer.resume()
        case .finished:
            advanceScene()
        }
    }

    /// 앱이 화면에서 사라지면 다른 앱이 소리를 쓸 수 있게 하고, 돌아와도 저절로 이어지지 않는다.
    func enterBackground() {
        pause()
        narrationPlayer.suspend()
    }

    func openCloseDialog() {
        guard playback != nil, !hasFailed else {
            return
        }
        pause()
        isShowingCloseDialog = true
    }

    func continueWatching() {
        isShowingCloseDialog = false
        resume()
    }

    func restart() {
        isShowingCloseDialog = false
        flow.restart()
        viewing?.reset()
        playClip()
    }

    func choose(_ choice: StoryChoice) {
        guard flow.step == .choosing, let playback else {
            return
        }
        flow.choose(choice)
        viewing?.saveFirstChoice(playback.branch(for: choice).choiceID)
        playClip()
    }

    func watchOtherEnding() {
        let previousStep = flow.step
        flow.watchOtherEnding()
        if flow.step != previousStep {
            playClip()
        }
    }

    func finishStory() {
        flow.finishStory()
    }

    func declineAnotherStory() {
        flow.declineAnotherStory()
    }

    func endingCaption(for choice: StoryChoice) -> String? {
        let branch = playback?.branch(for: choice)
        return choice == flow.firstChoice ? branch?.firstEndingCaption : branch?.secondEndingCaption
    }

    private func load() {
        loadTask = Task {
            do {
                let playback = try await playbackRepository.fetchPlayback(storyID: story.id)
                guard !Task.isCancelled else {
                    return
                }
                self.playback = playback
                // 불러오는 동안 앱이 백그라운드로 갔으면 이어서 보기를 누를 때 시작한다.
                if isNarrating {
                    playClip()
                }
            } catch {
                guard !Task.isCancelled else {
                    return
                }
                hasFailed = true
            }
        }
    }

    private func playClip() {
        sceneIndex = 0
        playScene()
    }

    private func playScene() {
        position = .zero
        guard let displayedScene else {
            fail()
            return
        }
        sceneStatus = .started
        narrationID = narrationPlayer.play(displayedScene.audioURL)
    }

    private func observeNarration() {
        let events = narrationPlayer.events()
        eventTask = Task { [weak self] in
            for await event in events {
                guard let self, !Task.isCancelled else {
                    return
                }
                switch event {
                case let .narration(id, event):
                    if id == narrationID {
                        handle(event)
                    }
                case .interrupted:
                    pause()
                }
            }
        }
    }

    private func handle(_ event: NarrationEvent) {
        switch event {
        case let .progressed(position):
            self.position = position
        case .finished:
            sceneStatus = .finished
            // 끝나는 순간 일시정지하고 나가면 다음 단계로 넘어가지 않으므로, 넘어가기 전에 완독을 저장한다.
            if flow.step == .playing(.ending(.desirable)), sceneIndex == clipScenes.count - 1 {
                viewing?.saveCompletion()
            }
            // 일시정지를 누른 순간 음성이 끝날 수 있다. 그때는 이어서 볼 때 다음 장면으로 넘어간다.
            if !flow.isPaused {
                advanceScene()
            }
        case .failed:
            fail()
        }
    }

    private func advanceScene() {
        if sceneIndex + 1 < clipScenes.count {
            sceneIndex += 1
            playScene()
        } else {
            stopNarration()
            flow.finishClip()
        }
    }

    private func fail() {
        stopNarration()
        isShowingCloseDialog = false
        hasFailed = true
    }

    private func stopNarration() {
        narrationID = nil
        narrationPlayer.stop()
        sceneStatus = .notStarted
    }
}
