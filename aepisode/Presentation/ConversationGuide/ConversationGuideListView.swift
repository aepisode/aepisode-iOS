//
//  ConversationGuideListView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct ConversationGuideListView: View {
    @State private var viewModel: ConversationGuideListViewModel

    init(viewModel: ConversationGuideListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        // TODO(#48): 감상 기록도 아직 보지 않은 동화도 없을 때의 빈 화면을 추가한다.
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SubtitledHeader(title: "함께 나눌 이야기", subtitle: "감상별 첫 선택과 질문을 확인해요.")

                ForEach(viewModel.sections) { section in
                    dayBadge(section.id.title)
                        .padding(.top, section.id == viewModel.sections.first?.id ? 39 : 14)
                    ForEach(section.rows) { row in
                        NavigationLink(value: AppRoute.conversationGuideDetail(row.guide)) {
                            guideRow(row)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if let story = viewModel.unviewedStory {
                    NavigationLink(value: AppRoute.conversationGuideBeforeViewing(story)) {
                        unviewedRow
                    }
                    .buttonStyle(.plain)
                }

                Text("같은 동화를 다시 봐도 감상별로 따로 남겨요.")
                    .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                    .foregroundStyle(.inkSecondary)
                    .padding(.top, 47)
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 32)
        }
        .background(.white)
        .navigationTitleShownInBody("함께 나눌 이야기")
    }

    private func dayBadge(_ title: String) -> some View {
        return Text(title)
            .scaledTextStyle(size: 13, lineHeight: 18, weight: .bold, relativeTo: .footnote)
            .foregroundStyle(.mintText)
            .padding(.horizontal, 22)
            .padding(.vertical, 7)
            .frame(minWidth: 68, minHeight: 32)
            .background(.mintBackground, in: Capsule(style: .circular))
            .accessibilityAddTraits(.isHeader)
    }

    private func guideRow(_ row: ConversationGuideListViewModel.Row) -> some View {
        return VStack(alignment: .leading, spacing: 18) {
            titleRow(title: row.choice, caption: row.caption)
            Text(row.question)
                .scaledTextStyle(size: 14, lineHeight: 20, weight: .bold, relativeTo: .subheadline)
                .foregroundStyle(.linkBlue)
        }
        .padding(.top, 31)
        .padding(.bottom, 13)
        .modifier(RowDivider())
    }

    private var unviewedRow: some View {
        return titleRow(title: "아직 보지 않은 동화", caption: "감상 후 함께 나눌 이야기가 생겨요.")
            .padding(.top, 38)
            .padding(.bottom, 11)
            .modifier(RowDivider())
    }

    private func titleRow(title: String, caption: String) -> some View {
        return HStack(spacing: 13) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .scaledTextStyle(size: 15, lineHeight: 22, weight: .bold, relativeTo: .subheadline)
                    .foregroundStyle(.ink)
                Text(caption)
                    .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
                    .foregroundStyle(.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(.iconNext)
                .padding(.trailing, 9)
                .accessibilityHidden(true)
        }
    }
}

private struct RowDivider: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .padding(.bottom, 1)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(.dividerLine)
                    .frame(height: 1)
            }
    }
}

#Preview {
    NavigationStack {
        ConversationGuideListView(viewModel: PreviewViewModelFactory().makeConversationGuideListViewModel())
    }
}
