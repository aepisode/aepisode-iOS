//
//  ConversationGuideDetailView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct ConversationGuideDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ConversationGuideDetailViewModel

    init(viewModel: ConversationGuideDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        BottomActionScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SubtitledHeader(title: "함께 나눌 이야기", subtitle: viewModel.storyTitle)

                Text(viewModel.badge)
                    .scaledTextStyle(size: 13, lineHeight: 18, weight: .bold, relativeTo: .footnote)
                    .foregroundStyle(.mintText)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 7)
                    .frame(minWidth: 146, minHeight: 32)
                    .background(.mintBackground, in: Capsule(style: .circular))
                    .padding(.top, 39)

                Text(viewModel.choiceLine)
                    .scaledTextStyle(size: 15, lineHeight: 35, weight: .bold, relativeTo: .subheadline)
                    .foregroundStyle(.ink)
                    .padding(.top, 20)

                TitledCard(
                    title: "먼저 이렇게 물어보세요",
                    message: viewModel.question,
                    background: viewModel.kind == .praise ? .mintBackground : .paperCard,
                    minHeight: 130,
                )
                .padding(.top, 36)

                TitledCard(
                    title: "오늘 함께 할 일",
                    message: viewModel.activity,
                    background: .chipBackground,
                    minHeight: 140,
                )
                .padding(.top, 25)
            }
        } actions: {
            // TODO(#49): 재생 화면에서 바로 들어온 경우에는 닫는 대신 목록으로 이동한다.
            Button {
                dismiss()
            } label: {
                BottomActionLabel(title: "함께 나눌 이야기", isOutlined: true)
            }
            .buttonStyle(.plain)

            // TODO(#49): 홈으로 이동한다.
            Button {} label: {
                BottomActionLabel(title: "홈으로")
            }
            .buttonStyle(.plain)
        }
        .navigationTitleShownInBody("함께 나눌 이야기")
    }
}

private func previewDetail(_ kind: ConversationGuide.Kind) -> some View {
    let guides = [ConversationGuide].samples(now: .now, calendar: ConversationGuide.dayCalendar)
    return NavigationStack {
        if let guide = guides.first(where: { $0.kind == kind }) {
            ConversationGuideDetailView(
                viewModel: PreviewViewModelFactory().makeConversationGuideDetailViewModel(guide: guide),
            )
        }
    }
}

#Preview("칭찬") {
    previewDetail(.praise)
}

#Preview("마음 듣기") {
    previewDetail(.listening)
}
