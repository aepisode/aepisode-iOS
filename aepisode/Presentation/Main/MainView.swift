//
//  MainView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct MainView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var viewModel: MainViewModel
    @State private var retryCount = 0
    private let starStore: StarStore

    init(viewModel: MainViewModel, starStore: StarStore) {
        _viewModel = State(initialValue: viewModel)
        self.starStore = starStore
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch viewModel.state {
                case .loading:
                    ProgressView()
                case let .loaded(tab, stories):
                    homeContent(tab: tab, stories: stories)
                case .failed:
                    ContentUnavailableView {
                        Label("동화를 불러오지 못했어요", systemImage: "exclamationmark.triangle")
                    } actions: {
                        Button("다시 시도") { retryCount += 1 }
                            .tint(.linkBlue)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .overlay(alignment: .bottomTrailing) {
            StoryCreationButton()
        }
        .background(.white)
        .navigationTitle("애피소드")
        .toolbar(.hidden, for: .navigationBar)
        .task(id: retryCount) {
            await viewModel.load()
        }
        .task(id: retryCount) {
            await starStore.loadIfNeeded()
        }
    }

    private var header: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            Text("애피소드")
                .scaledTextStyle(size: 23, lineHeight: 33, weight: .bold, relativeTo: .title2)
                .foregroundStyle(.ink)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)

            NavigationLink(value: AppRoute.starHistory) {
                starCountLabel
                    .scaledTextStyle(size: 13, lineHeight: 18, weight: .bold, relativeTo: .footnote)
                    .foregroundStyle(.ink)
                    .padding(.horizontal, 16)
                    .frame(minWidth: 115, minHeight: 32)
                    .background(.chipBackground, in: Capsule(style: .circular))
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.vertical, -6)
            .accessibilityLabel(starStore.balance.map { "별 \($0)개, 별 사용 내역" } ?? "별 사용 내역")
        }
        .padding(.top, 24)
        .padding(.horizontal, 32)
    }

    @ViewBuilder
    private var starCountLabel: some View {
        if starStore.state == .failed {
            Text("★  별   ›")
        } else {
            let count = Text("\(starStore.balance ?? 1)개")
            // 개수를 받기 전에도 자리를 잡아 두어, 개수가 나타날 때 나머지 글자가 움직이지 않게 한다.
            Text("★  별 \(count.foregroundStyle(.clear))   ›")
                .overlay {
                    Text("\(Text("★  별 ").foregroundStyle(.clear))\(count)\(Text("   ›").foregroundStyle(.clear))")
                        .opacity(starStore.balance == nil ? 0 : 1)
                        .animation(.easeOut(duration: 0.2), value: starStore.balance == nil)
                }
        }
    }

    private func homeContent(tab: StoryListTab, stories: [Story]) -> some View {
        let isFirstVisit = tab == .recommended
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 11) {
                    Text(isFirstVisit ? "우리 아이가 주인공이 돼요" : "\(viewModel.childName ?? "우리 아이")의 오늘을 들려주세요")
                        .scaledTextStyle(size: 20, lineHeight: 29, weight: .bold, relativeTo: .title3)
                        .foregroundStyle(.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("오늘의 고민을 적으면 아이가 결말을 골라요.")
                        .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                        .foregroundStyle(.inkSecondary)
                }
                .padding(.horizontal, 17)
                .padding(.vertical, 44)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.paperCard, in: RoundedRectangle(cornerRadius: 20, style: .circular))

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(isFirstVisit ? "추천 동화" : "최근 동화")
                        .scaledTextStyle(size: 18, lineHeight: 26, weight: .bold, relativeTo: .headline)
                        .foregroundStyle(.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    NavigationLink(value: AppRoute.storyList(tab)) {
                        Text("더보기")
                            .scaledTextStyle(size: 14, lineHeight: 20, weight: .bold, relativeTo: .subheadline)
                            .foregroundStyle(.linkBlue)
                            .frame(minWidth: 54, alignment: .leading)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, -12)
                }
                .padding(.top, 40)

                VStack(spacing: 23) {
                    ForEach(stories) { story in
                        NavigationLink(value: AppRoute.storyPlayer(story)) {
                            StoryRowLabel(story: story, showsNextIcon: true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 30)
            }
            .padding(.top, 32)
            .padding(.horizontal, 32)
            .bottomSpaceForStoryCreationButton()
        }
    }
}

#Preview("첫 방문 홈") {
    RootView(viewModelFactory: PreviewViewModelFactory(emptyStories: true))
}

#Preview("기존 사용자 홈") {
    RootView(viewModelFactory: PreviewViewModelFactory())
}
