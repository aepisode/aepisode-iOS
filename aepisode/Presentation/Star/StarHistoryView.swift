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

    init(viewModel: StarHistoryViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        BottomActionScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SubtitledHeader(title: "별 사용 내역", subtitle: "매일 한국 시간 자정에 별 1개로 초기화돼요.")

                TitledCard(
                    title: "★   오늘 남은 별 \(viewModel.remainingStars)개",
                    message: "사용하지 않은 별은 다음 날로 넘어가지 않아요.",
                    background: .starBackground,
                    minHeight: 118,
                )
                .padding(.top, 33)

                // TODO(#48): 내역이 없을 때의 빈 화면을 추가한다.
                VStack(spacing: 0) {
                    ForEach(viewModel.rows) { row in
                        historyRow(row)
                    }
                }
                .padding(.top, 13)
            }
        } actions: {
            NavigationLink(value: AppRoute.storyCreation) {
                BottomActionLabel(title: "동화 만들기")
            }
            .buttonStyle(.plain)
        }
        .navigationTitleShownInBody("별 사용 내역")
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
