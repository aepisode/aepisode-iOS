//
//  StoryListView.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SwiftUI

struct StoryListView: View {
    private struct LoadRequest: Equatable {
        let tab: StoryListTab
        let retryCount: Int
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var viewModel: StoryListViewModel
    @State private var retryCount = 0

    init(viewModel: StoryListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        let request = LoadRequest(tab: viewModel.selectedTab, retryCount: retryCount)
        VStack(alignment: .leading, spacing: 0) {
            Text("동화 모음")
                .scaledTextStyle(size: 23, lineHeight: 33, weight: .bold, relativeTo: .title2)
                .foregroundStyle(.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 32)
            tabSelector
                .padding(.top, 25)
                .padding(.horizontal, 32)
            content(for: request.tab)
                .id(request.tab)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay(alignment: .bottomTrailing) {
            StoryCreationButton()
        }
        .background(.white)
        .navigationTitle("동화 모음")
        .navigationBarTitleDisplayMode(.inline)
        // editor 역할은 뒤로 가기 버튼의 글자를 숨기고 화살표만 남긴다.
        .toolbarRole(.editor)
        .toolbar {
            // 본문에 큰 제목이 있어 막대의 제목 자리를 비운다. navigationTitle은 다음 화면의 뒤로 가기 버튼에 쓰인다.
            ToolbarItem(placement: .principal) {
                Color.clear
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
        }
        .task(id: request) {
            await viewModel.load(request.tab)
        }
    }

    private var tabSelector: some View {
        let layout = dynamicTypeSize
            .isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            ForEach(StoryListTab.allCases, id: \.self) { tab in
                let isSelected = viewModel.selectedTab == tab
                Button {
                    viewModel.selectedTab = tab
                } label: {
                    Text(tab.title)
                        .scaledTextStyle(size: 16, lineHeight: 23, weight: .bold, relativeTo: .callout)
                        .foregroundStyle(isSelected ? .ink : .inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                        .padding(.bottom, 16)
                        .contentShape(Rectangle())
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(isSelected ? .ink : .dividerLine)
                                .frame(height: isSelected ? 3 : 1)
                                .frame(height: 3, alignment: .top)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private func content(for tab: StoryListTab) -> some View {
        switch viewModel.state(for: tab) {
        case .loading:
            ProgressView()
        case let .loaded(stories) where tab == .myStories && stories.isEmpty:
            ScrollView {
                emptyStories
                    .padding(.top, 93)
                    .padding(.horizontal, 32)
                    .bottomSpaceForStoryCreationButton()
            }
        case let .loaded(stories):
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if tab == .recommended, !stories.isEmpty {
                        Text("\(stories.count)편 모두 별 없이 바로 볼 수 있어요.")
                            .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                            .foregroundStyle(.inkSecondary)
                            .padding(.top, 22)
                    }

                    LazyVStack(spacing: 23) {
                        ForEach(stories) { story in
                            storyRow(story, tab: tab)
                        }
                    }
                    .padding(.top, tab == .recommended ? 31 : 40)
                }
                .padding(.horizontal, 32)
                .bottomSpaceForStoryCreationButton()
            }
        case .failed:
            ContentUnavailableView {
                Label("동화를 불러오지 못했어요", systemImage: "exclamationmark.triangle")
            } actions: {
                Button("다시 시도") { retryCount += 1 }
                    .tint(.linkBlue)
            }
        }
    }

    private var emptyStories: some View {
        return VStack(spacing: 38) {
            VStack(alignment: .leading, spacing: 9) {
                Text("아직 만든 동화가 없어요")
                    .scaledTextStyle(size: 16, lineHeight: 23, weight: .bold, relativeTo: .callout)
                    .foregroundStyle(.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("오늘 있었던 일을 짧게 적어 보세요. 뭉뭉이가 우리 아이만의 동화책을 만들어 드려요.")
                    .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                    .foregroundStyle(.inkSecondary)
            }
            .padding(.horizontal, 17)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity, minHeight: 148, alignment: .topLeading)
            .background(.paperCard, in: RoundedRectangle(cornerRadius: 16, style: .circular))

            Button {
                viewModel.selectedTab = .recommended
            } label: {
                Text("추천 동화 둘러보기")
                    .scaledTextStyle(size: 15, lineHeight: 21, weight: .bold, relativeTo: .subheadline)
                    .foregroundStyle(.ink)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .circular))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .circular)
                            .strokeBorder(.dividerLine)
                    }
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func storyRow(_ story: Story, tab: StoryListTab) -> some View {
        switch tab {
        case .recommended:
            NavigationLink(value: AppRoute.storyPlayer(story)) {
                StoryRowLabel(story: story, showsNextIcon: true)
            }
            .buttonStyle(.plain)
        case .myStories where dynamicTypeSize.isAccessibilitySize:
            VStack(alignment: .trailing, spacing: 8) {
                NavigationLink(value: AppRoute.storyPlayer(story)) {
                    StoryRowLabel(story: story)
                }
                .buttonStyle(.plain)
                conversationGuideLink
            }
        case .myStories:
            NavigationLink(value: AppRoute.storyPlayer(story)) {
                StoryRowLabel(story: story) {
                    conversationGuideLabel
                        .padding(.trailing, 5)
                        .hidden()
                }
            }
            .buttonStyle(.plain)
            // 링크 안에 링크를 넣으면 따로 눌리지 않으므로, 자리만 비워 두고 위에 겹친다.
            .overlay(alignment: .bottomTrailing) {
                conversationGuideLink
                    .padding(.trailing, 5)
                    .padding(.bottom, 1)
            }
        }
    }

    private var conversationGuideLink: some View {
        let tapTopInset: CGFloat = 3
        let tapBottomInset: CGFloat = 11
        return NavigationLink(value: AppRoute.conversationGuideList) {
            conversationGuideLabel
                .padding(.top, tapTopInset)
                .padding(.bottom, tapBottomInset)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, -tapTopInset)
        .padding(.bottom, -tapBottomInset)
    }

    private var conversationGuideLabel: some View {
        return Text("함께 나눌 이야기")
            .scaledTextStyle(size: 12, lineHeight: 18, weight: .bold, relativeTo: .caption)
            .foregroundStyle(.linkBlue)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(minWidth: 123, minHeight: 30)
            .background(.chipBackground, in: RoundedRectangle(cornerRadius: 12, style: .circular))
    }
}

#Preview("내 동화") {
    NavigationStack {
        StoryListView(viewModel: PreviewViewModelFactory().makeStoryListViewModel(initialTab: .myStories))
    }
}

#Preview("추천 동화") {
    NavigationStack {
        StoryListView(viewModel: PreviewViewModelFactory().makeStoryListViewModel(initialTab: .recommended))
    }
}

#Preview("내 동화 없음") {
    NavigationStack {
        StoryListView(
            viewModel: PreviewViewModelFactory(emptyStories: true)
                .makeStoryListViewModel(initialTab: .myStories),
        )
    }
}
