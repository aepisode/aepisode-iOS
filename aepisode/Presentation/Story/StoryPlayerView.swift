//
//  StoryPlayerView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct StoryPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var viewModel: StoryPlayerViewModel

    init(viewModel: StoryPlayerViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                content(proxy: proxy)
                    .accessibilityHidden(isShowingDialog)
                if viewModel.hasFailed {
                    StoryPlayerFailureDialog(
                        title: viewModel.playback == nil ? "동화를 불러오지 못했어요" : "이야기가 잠시 끊겼어요",
                        onRetry: { viewModel.retry() },
                        onStop: { dismiss() },
                    )
                } else if viewModel.isShowingCloseDialog {
                    StoryPlayerCloseDialog(
                        onResume: { viewModel.continueWatching() },
                        onRestart: { viewModel.restart() },
                        onStop: { dismiss() },
                    )
                }
            }
        }
        .background(.white)
        .navigationTitle(viewModel.story.title)
        .toolbar(.hidden, for: .navigationBar)
        // 기본 뒤로 가기 버튼을 숨기면 화면을 밀어서 뒤로 가는 동작도 함께 막힌다.
        .navigationBarBackButtonHidden()
        .landscapeOnly()
        .onAppear { viewModel.start() }
        .onDisappear {
            viewModel.leave()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                viewModel.enterBackground()
            }
        }
        .onChange(of: viewModel.playback) { _, playback in
            if let playback {
                StoryPlayerImages.prefetch(of: playback, storyID: viewModel.story.id)
            }
        }
        // 화면을 누르지 않고 끝까지 보므로, 재생하는 동안 자동 잠금으로 화면이 꺼지지 않게 한다.
        .onChange(of: viewModel.isNarrating) { _, isNarrating in
            UIApplication.shared.isIdleTimerDisabled = isNarrating
        }
    }

    private var isShowingDialog: Bool {
        return viewModel.hasFailed || viewModel.isShowingCloseDialog
    }

    @ViewBuilder
    private func content(proxy: GeometryProxy) -> some View {
        if let playback = viewModel.playback {
            stepContent(playback: playback, proxy: proxy)
        } else {
            ZStack {
                if !viewModel.hasFailed {
                    ProgressView()
                        .accessibilityLabel("동화를 불러오고 있어요")
                }
                closeButton(top: 18, trailing: max(0, 37 - proxy.safeAreaInsets.trailing)) {
                    dismiss()
                }
            }
        }
    }

    @ViewBuilder
    private var sceneBackdrop: some View {
        if let scene = viewModel.displayedScene {
            StoryPlayerSceneView(scene: scene, storyID: viewModel.story.id)
        }
    }

    @ViewBuilder
    private func stepContent(playback: StoryPlayback, proxy: GeometryProxy) -> some View {
        let safeAreaInsets = proxy.safeAreaInsets
        switch viewModel.flow.step {
        case .playing:
            playingContent(proxy: proxy)
        case .choosing:
            ZStack {
                sceneBackdrop
                StoryPlayerControls(
                    caption: playback.question,
                    captionStyle: .question,
                    safeAreaInsets: safeAreaInsets,
                ) {
                    choiceButtons(playback: playback)
                }
                closeButton(top: 12, trailing: max(0, 24 - safeAreaInsets.trailing)) {
                    viewModel.openCloseDialog()
                }
            }
        case let .endingFinished(choice):
            ZStack {
                sceneBackdrop
                StoryPlayerControls(
                    caption: viewModel.endingCaption(for: choice) ?? "",
                    captionStyle: .ending,
                    safeAreaInsets: safeAreaInsets,
                ) {
                    endingButtons(playback: playback)
                }
                closeButton(top: 12, trailing: max(0, 24 - safeAreaInsets.trailing)) {
                    viewModel.openCloseDialog()
                }
            }
        case .offeringAnotherStory:
            ZStack {
                StoryPlayerBackdrop(image: .storyPlayerOneMore)
                StoryPlayerControls(
                    caption: "우리, 동화를 한 편 더 볼까요?",
                    captionStyle: .announcement,
                    safeAreaInsets: safeAreaInsets,
                ) {
                    anotherStoryButtons
                }
            }
        case .handingOver:
            ZStack {
                StoryPlayerBackdrop(image: .storyPlayerHandOver)
                StoryPlayerControls(
                    caption: "이제 엄마 아빠에게 휴대폰을 건네주세요.",
                    captionStyle: .announcement,
                    safeAreaInsets: safeAreaInsets,
                ) {
                    handOverButton
                }
            }
        }
    }

    private func playingContent(proxy: GeometryProxy) -> some View {
        let safeAreaInsets = proxy.safeAreaInsets
        return ZStack {
            sceneBackdrop
            VStack(spacing: 12) {
                if let subtitle = viewModel.subtitle {
                    StoryPlayerSubtitle(text: subtitle, maxHeight: proxy.size.height * 0.3)
                        .padding(.leading, max(0, 16 - safeAreaInsets.leading))
                        .padding(.trailing, max(0, 16 - safeAreaInsets.trailing))
                }
                StoryPlayerPlaybackPanel(
                    elapsed: viewModel.elapsed,
                    duration: viewModel.clipDuration,
                    safeAreaInsets: safeAreaInsets,
                    isPaused: viewModel.flow.isPaused,
                    onPause: { viewModel.pause() },
                    onResume: { viewModel.resume() },
                )
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
            closeButton(top: 18, trailing: max(0, 37 - safeAreaInsets.trailing)) {
                viewModel.openCloseDialog()
            }
        }
    }

    private func closeButton(top: CGFloat, trailing: CGFloat, action: @escaping () -> Void) -> some View {
        let tapInset: CGFloat = 8
        return Button(action: action) {
            Image(.iconPlayerClose)
                .frame(width: 42, height: 42)
                .background(.white, in: Circle())
                .padding(tapInset)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("닫기")
        .padding(-tapInset)
        .padding(.top, top)
        .padding(.trailing, trailing)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }

    @ViewBuilder
    private func choiceButtons(playback: StoryPlayback) -> some View {
        StoryPlayerChoiceButton(
            title: playback.desirableBranch.choiceTitle,
            artwork: .choice(playback.desirableBranch.choiceImageSource(storyID: viewModel.story.id)),
            background: .playerMint,
        ) {
            viewModel.choose(.desirable)
        }
        .frame(maxWidth: 330)
        StoryPlayerChoiceButton(
            title: playback.undesirableBranch.choiceTitle,
            artwork: .choice(playback.undesirableBranch.choiceImageSource(storyID: viewModel.story.id)),
            background: .playerLavender,
        ) {
            viewModel.choose(.undesirable)
        }
        .frame(maxWidth: 330)
    }

    @ViewBuilder
    private func endingButtons(playback: StoryPlayback) -> some View {
        switch viewModel.flow.endingFollowUp {
        case .canWatchOther:
            StoryPlayerChoiceButton(title: "궁금해요", artwork: .icon(.iconPlayerMagnifier), background: .playerSky) {
                viewModel.watchOtherEnding()
            }
            .frame(maxWidth: 330)
            StoryPlayerChoiceButton(title: "오늘은 여기까지!", artwork: .icon(.iconPlayerBook), background: .playerCream) {
                viewModel.finishStory()
            }
            .frame(maxWidth: 330)
        case .mustWatchOther:
            StoryPlayerChoiceButton(
                title: playback.desirableEndingInvitation,
                artwork: .choice(playback.desirableBranch.choiceImageSource(storyID: viewModel.story.id)),
                background: .playerMint,
                titleSize: 21,
            ) {
                viewModel.watchOtherEnding()
            }
            .frame(maxWidth: 388)
        case .done:
            StoryPlayerChoiceButton(title: "다 봤어요", artwork: .icon(.iconPlayerCheck), background: .playerGreen) {
                viewModel.finishStory()
            }
            .frame(maxWidth: 388)
        case nil:
            EmptyView()
        }
    }

    @ViewBuilder
    private var anotherStoryButtons: some View {
        StoryPlayerChoiceButton(title: "한 편 더 볼래요", artwork: .icon(.iconPlayerBook), background: .playerMint) {
            // TODO(#49): 다음 동화를 고르는 화면으로 연결한다.
            dismiss()
        }
        .frame(maxWidth: 330)
        StoryPlayerChoiceButton(title: "그만 볼래요", artwork: .icon(.iconPlayerMoon), background: .playerLavender) {
            viewModel.declineAnotherStory()
        }
        .frame(maxWidth: 330)
    }

    private var handOverButton: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .circular)
        return Button {
            // TODO(#49): 내 동화는 함께 나눌 이야기로, 추천 동화는 추천 동화 목록으로 연결한다.
            dismiss()
        } label: {
            Text(viewModel.story.isRecommended ? "추천 동화 모음으로" : "함께 나눌 이야기 보기")
                .scaledTextStyle(size: 23, lineHeight: 32, weight: .bold, relativeTo: .title2)
                .foregroundStyle(.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: 390, minHeight: 77)
                .background(.white, in: shape)
                .overlay {
                    shape.strokeBorder(.dividerLine)
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
    }
}

private func previewPlayer(
    story: Story = .preview,
    advance: (inout StoryPlayerFlow) -> Void = { _ in },
) -> some View {
    var flow = StoryPlayerFlow()
    advance(&flow)
    return NavigationStack {
        StoryPlayerView(viewModel: .preview(story: story, flow: flow))
    }
}

private extension StoryPlayerFlow {
    mutating func advanceToFirstEnding(_ choice: StoryChoice) {
        finishClip()
        choose(choice)
        finishClip()
    }

    mutating func advanceToAnotherStory() {
        advanceToFirstEnding(.desirable)
        finishStory()
    }
}

#Preview("재생", traits: .landscapeLeft) {
    previewPlayer()
}

#Preview("일시정지", traits: .landscapeLeft) {
    previewPlayer { $0.pause() }
}

#Preview("갈림길", traits: .landscapeLeft) {
    previewPlayer { $0.finishClip() }
}

#Preview("바람직한 첫 결말", traits: .landscapeLeft) {
    previewPlayer { $0.advanceToFirstEnding(.desirable) }
}

#Preview("바람직하지 않은 첫 결말", traits: .landscapeLeft) {
    previewPlayer { $0.advanceToFirstEnding(.undesirable) }
}

#Preview("두 번째 결말", traits: .landscapeLeft) {
    previewPlayer {
        $0.advanceToFirstEnding(.undesirable)
        $0.watchOtherEnding()
        $0.finishClip()
    }
}

#Preview("한 편 더 보기", traits: .landscapeLeft) {
    previewPlayer { $0.advanceToAnotherStory() }
}

#Preview("건네기: 내 동화", traits: .landscapeLeft) {
    previewPlayer {
        $0.advanceToAnotherStory()
        $0.declineAnotherStory()
    }
}

#Preview("건네기: 추천 동화", traits: .landscapeLeft) {
    previewPlayer(story: Story(id: "preview-1", title: "사뿐사뿐 구름 신발", topic: "집에서 걷기", isRecommended: true)) {
        $0.advanceToAnotherStory()
        $0.declineAnotherStory()
    }
}
