//
//  TermsAndConsentView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct TermsAndConsentView: View {
    @State private var viewModel: TermsAndConsentViewModel
    @State private var retryCount = 0
    @State private var safariPresenter = SafariPresenter()

    init(viewModel: TermsAndConsentViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SettingsScreenTitle(title: "약관 및 동의")
                caption("항목을 누르면 자세한 내용을 볼 수 있어요.")
                    .padding(.top, 11)
                caption("동의 항목")
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 27)
                consentItems
                caption("그 밖의 안내")
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 72)
                if case let .loaded(_, privacyPolicy?) = viewModel.state {
                    documentRow(privacyPolicy, title: privacyPolicy.title, topPadding: 11)
                }
                Button {
                    // TODO(#48): 동의 철회의 동작을 기획에서 정하면 연결한다.
                } label: {
                    SettingsRowLabel(title: "동의 철회")
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 32)
            .padding(.top, 11)
            .padding(.bottom, 32)
        }
        .settingsScreenStyle(title: "약관 및 동의")
        .safariPresenter(safariPresenter)
        .task(id: retryCount) {
            await viewModel.load()
        }
    }

    @ViewBuilder
    private var consentItems: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 200)
        case let .loaded(consentItems, _):
            ForEach(consentItems) { item in
                documentRow(
                    item,
                    title: "\(item.isRequired ? "[필수]" : "[선택]") \(item.title)",
                    topPadding: item.id == consentItems.first?.id ? 11 : 17,
                )
            }
        case .failed:
            ContentUnavailableView {
                Label("약관을 불러오지 못했어요", systemImage: "exclamationmark.triangle")
            } actions: {
                Button("다시 시도") { retryCount += 1 }
                    .tint(.linkBlue)
            }
            .frame(minHeight: 200)
        }
    }

    private func caption(_ text: String) -> some View {
        return Text(text)
            .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
            .foregroundStyle(.inkSecondary)
    }

    private func documentRow(_ document: TermsDocument, title: String, topPadding: CGFloat) -> some View {
        return Button {
            safariPresenter.open(document.detailURL)
        } label: {
            SettingsRowLabel(title: title, topPadding: topPadding)
        }
        .buttonStyle(.plain)
    }
}

#Preview("목록") {
    NavigationStack {
        TermsAndConsentView(viewModel: PreviewViewModelFactory().makeTermsAndConsentViewModel())
    }
}

#Preview("불러오기 실패") {
    NavigationStack {
        TermsAndConsentView(viewModel: PreviewViewModelFactory(failsTerms: true).makeTermsAndConsentViewModel())
    }
}
