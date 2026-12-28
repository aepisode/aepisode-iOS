//
//  TermsAgreementView.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

struct TermsAgreementView: View {
    @State private var viewModel: TermsAgreementViewModel
    let onContinue: () -> Void

    init(viewModel: TermsAgreementViewModel = TermsAgreementViewModel(), onContinue: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onContinue = onContinue
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                OnboardingHeader(title: "약관을 확인해 주세요", message: "항목을 누르면 자세한 내용을 볼 수 있어요.")
                    .padding(.bottom, 56)

                OnboardingCheckbox(title: "모두 동의 (선택 포함)", isOn: viewModel.isAllAgreed) {
                    viewModel.toggleAll()
                }
                .padding(.vertical, 12)

                Divider()
                    .padding(.vertical, 12)

                ForEach(TermsAgreementViewModel.Term.allCases, id: \.self) { term in
                    termRow(term)
                }

                Text("선택 항목에 동의하지 않아도 이용할 수 있어요.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 40)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }
        .safeAreaInset(edge: .bottom) {
            OnboardingBottomBar {
                Button("동의하고 계속하기", action: onContinue)
                    .buttonStyle(OnboardingPrimaryButtonStyle())
                    .disabled(!viewModel.canContinue)
            }
        }
        .toolbarRole(.editor)
    }

    private func termRow(_ term: TermsAgreementViewModel.Term) -> some View {
        HStack(spacing: 12) {
            OnboardingCheckbox(title: term.title, isOn: viewModel.isAgreed(term)) {
                viewModel.toggle(term)
            }
            // TODO: 약관 본문을 보여 줄 화면이 기획에서 정해지면 이 표시를 눌러 열 수 있게 한다.
            Image(systemName: "chevron.right")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 18)
    }
}

#Preview("처음 상태") {
    NavigationStack {
        TermsAgreementView(onContinue: {})
    }
}

#Preview("필수 4개 동의") {
    NavigationStack {
        TermsAgreementView(
            viewModel: TermsAgreementViewModel(
                agreedTerms: Set(TermsAgreementViewModel.Term.allCases.filter(\.isRequired)),
            ),
            onContinue: {},
        )
    }
}

#Preview("모두 동의") {
    NavigationStack {
        TermsAgreementView(
            viewModel: TermsAgreementViewModel(agreedTerms: Set(TermsAgreementViewModel.Term.allCases)),
            onContinue: {},
        )
    }
}
