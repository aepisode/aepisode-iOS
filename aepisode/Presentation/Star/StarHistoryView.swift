//
//  StarHistoryView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct StarHistoryView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var viewModel: StarHistoryViewModel
    @State private var loadCount = 0

    init(viewModel: StarHistoryViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case let .loaded(rows):
                history(rows)
            case .failed:
                ContentUnavailableView {
                    Label("별 내역을 불러오지 못했어요", systemImage: "exclamationmark.triangle")
                } actions: {
                    Button("다시 시도") { loadCount += 1 }
                        .tint(.linkBlue)
                }
            }
        }
        .navigationTitleShownInBody("별 사용 내역")
        .task(id: loadCount) {
            await viewModel.load()
        }
        .onReturnToForeground { loadCount += 1 }
    }

    private func history(_ rows: [StarHistoryViewModel.Row]) -> some View {
        return BottomActionScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SubtitledHeader(title: "별 사용 내역", subtitle: "매일 한국 시간 자정에 별 1개로 초기화돼요.")

                TitledCard(
                    title: viewModel.remainingStarsTitle,
                    message: "사용하지 않은 별은 다음 날로 넘어가지 않아요.",
                    background: .starBackground,
                    minHeight: 118,
                )
                .padding(.top, 33)

                if rows.isEmpty {
                    emptyMessage
                        .padding(.top, 56)
                } else {
                    VStack(spacing: 0) {
                        ForEach(rows) { row in
                            historyRow(row)
                        }
                    }
                    .padding(.top, 13)
                }
            }
        } actions: {
            NavigationLink(value: AppRoute.storyCreation) {
                BottomActionLabel(title: "동화 만들기")
            }
            .buttonStyle(.plain)
        }
    }

    // TODO(#50): 빈 화면의 문구와 디자인이 확정되면 임시 문구를 바꾼다.
    private var emptyMessage: some View {
        return VStack(spacing: 5) {
            rowTitle("아직 별 내역이 없어요")
            Text("별을 받거나 사용하면 여기에 보여요.")
                .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
                .foregroundStyle(.inkSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func historyRow(_ row: StarHistoryViewModel.Row) -> some View {
        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                rowTitle(row.title)
                    .frame(maxWidth: .infinity, alignment: .leading)
                rowTitle(row.amount)
            }
            // Figma의 개수 열은 화면 오른쪽에서 떨어져 있다. 글자가 아주 크면 제목 자리를 위해 끝에 붙인다.
            .padding(.trailing, dynamicTypeSize.isAccessibilitySize ? 0 : 105)

            Text(row.time)
                .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
                .foregroundStyle(.inkSecondary)
        }
        .padding(.top, 15)
        .padding(.bottom, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 1)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(.dividerLine)
                .frame(height: 1)
        }
        .accessibilityElement(children: .combine)
    }

    private func rowTitle(_ text: String) -> some View {
        return Text(text)
            .scaledTextStyle(size: 15, lineHeight: 22, weight: .bold, relativeTo: .subheadline)
            .foregroundStyle(.ink)
    }
}

#Preview {
    NavigationStack {
        StarHistoryView(viewModel: PreviewViewModelFactory().makeStarHistoryViewModel())
    }
}
