//
//  StoryPlayerView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct StoryPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: StoryPlayerViewModel
    private let onStop: () -> Void

    init(viewModel: StoryPlayerViewModel, onStop: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onStop = onStop
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                stepContent(safeAreaInsets: proxy.safeAreaInsets)
                    .accessibilityHidden(viewModel.flow.isPaused)
                if viewModel.flow.isPaused {
                    StoryPlayerPauseDialog(
                        onResume: { viewModel.flow.resume() },
                        onRestart: { viewModel.flow.restart() },
                        onStop: onStop,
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
    }

    @ViewBuilder
    private func stepContent(safeAreaInsets: EdgeInsets) -> some View {
        switch viewModel.flow.step {
        case let .playing(clip):
            playingContent(clip: clip, safeAreaInsets: safeAreaInsets)
        case .choosing:
            ZStack {
                StoryPlayerVideoView(clip: .opening)
                StoryPlayerControls(
                    caption: viewModel.playback.question,
                    captionStyle: .question,
                    safeAreaInsets: safeAreaInsets,
                ) {
                    choiceButtons
                }
                closeButton(top: 12, trailing: max(0, 24 - safeAreaInsets.trailing))
            }
        case let .endingFinished(choice):
            ZStack {
                StoryPlayerVideoView(clip: .ending(choice))
                StoryPlayerControls(
                    caption: viewModel.endingCaption(for: choice),
                    captionStyle: .ending,
                    safeAreaInsets: safeAreaInsets,
                ) {
                    endingButtons
                }
                closeButton(top: 12, trailing: max(0, 24 - safeAreaInsets.trailing))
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

    private func playingContent(clip: StoryClip, safeAreaInsets: EdgeInsets) -> some View {
        return ZStack {
            // TODO(#48): 영상 재생이 연결되면 장면을 눌러 넘기는 대신 영상이 끝났을 때 finishClip을 호출한다.
            Button {
                viewModel.flow.finishClip()
            } label: {
                StoryPlayerVideoView(clip: clip)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("영상 끝으로 넘기기")
            StoryPlayerPlaybackPanel(
                elapsed: StoryPlayerSample.elapsed,
                duration: StoryPlayerSample.duration,
                safeAreaInsets: safeAreaInsets,
                onPause: { viewModel.flow.pause() },
            )
            .frame(maxHeight: .infinity, alignment: .bottom)
            closeButton(top: 18, trailing: max(0, 37 - safeAreaInsets.trailing))
        }
    }

    private func closeButton(top: CGFloat, trailing: CGFloat) -> some View {
        let tapInset: CGFloat = 8
        return Button {
            dismiss()
        } label: {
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
    private var choiceButtons: some View {
        // TODO(#48): 선택지 그림은 동화마다 다르므로 서버에서 받은 그림으로 바꾼다.
        StoryPlayerChoiceButton(
            title: viewModel.playback.desirableBranch.choiceTitle,
            icon: .iconPlayerToothbrush,
            background: .playerMint,
        ) {
            viewModel.flow.choose(.desirable)
        }
        .frame(maxWidth: 330)
        StoryPlayerChoiceButton(
            title: viewModel.playback.undesirableBranch.choiceTitle,
            icon: .iconPlayerMoon,
            background: .playerLavender,
        ) {
            viewModel.flow.choose(.undesirable)
        }
        .frame(maxWidth: 330)
    }

    @ViewBuilder
    private var endingButtons: some View {
        switch viewModel.flow.endingFollowUp {
        case .canWatchOther:
            StoryPlayerChoiceButton(title: "궁금해요", icon: .iconPlayerMagnifier, background: .playerSky) {
                viewModel.flow.watchOtherEnding()
            }
            .frame(maxWidth: 330)
            StoryPlayerChoiceButton(title: "오늘은 여기까지!", icon: .iconPlayerBook, background: .playerCream) {
                viewModel.flow.finishStory()
            }
            .frame(maxWidth: 330)
        case .mustWatchOther:
            StoryPlayerChoiceButton(
                title: viewModel.playback.desirableEndingInvitation,
                icon: .iconPlayerToothbrush,
                background: .playerMint,
                titleSize: 21,
            ) {
                viewModel.flow.watchOtherEnding()
            }
            .frame(maxWidth: 388)
        case .done:
            StoryPlayerChoiceButton(title: "다 봤어요", icon: .iconPlayerCheck, background: .playerGreen) {
                viewModel.flow.finishStory()
            }
            .frame(maxWidth: 388)
        case nil:
            EmptyView()
        }
    }

    @ViewBuilder
    private var anotherStoryButtons: some View {
        StoryPlayerChoiceButton(title: "한 편 더 볼래요", icon: .iconPlayerBook, background: .playerMint) {
            // TODO(#49): 다음 동화를 고르는 화면으로 연결한다.
            dismiss()
        }
        .frame(maxWidth: 330)
        StoryPlayerChoiceButton(title: "그만 볼래요", icon: .iconPlayerMoon, background: .playerLavender) {
            viewModel.flow.declineAnotherStory()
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
        StoryPlayerView(
            viewModel: StoryPlayerViewModel(story: story, playback: StoryPlayerSample.playback, flow: flow),
            onStop: {},
        )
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
