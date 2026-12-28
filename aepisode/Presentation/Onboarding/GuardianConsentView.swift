//
//  GuardianConsentView.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

struct GuardianConsentView: View {
    @State private var viewModel: GuardianConsentViewModel
    let onSent: () -> Void

    init(viewModel: GuardianConsentViewModel = GuardianConsentViewModel(), onSent: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onSent = onSent
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                OnboardingHeader(title: "보호자 동의", message: "보호자 본인의 이메일 주소를 입력해 주세요.")
                    .padding(.bottom, 56)

                emailField
                    .padding(.bottom, 16)

                OnboardingCheckbox(title: "저는 아이의 법정대리인입니다.", isOn: viewModel.isLegalGuardian) {
                    viewModel.isLegalGuardian.toggle()
                }
                .padding(.bottom, 56)

                OnboardingInfoCard(
                    title: "이메일로 동의서를 보내 드려요",
                    message: "입력한 주소로 동의 내용을 보내 드려요. 메일을 보내면 바로 아이 정보를 입력할 수 있어요.",
                )
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            OnboardingBottomBar {
                Button(viewModel.submitTitle) {
                    // TODO(#48): viewModel.trimmedEmail을 먼저 상수에 담아 그 주소로 동의서 메일을 보내고, 성공했을 때만 onSent를 부른다.
                    // 실패하면 보낸 주소를 viewModel.markSendFailed(email:)에 넘겨 이 화면에 실패 상태를 보여 준다.
                    onSent()
                }
                .buttonStyle(OnboardingPrimaryButtonStyle())
                .disabled(!viewModel.canSubmit)
            }
        }
        .toolbarRole(.editor)
    }

    private var emailField: some View {
        return VStack(alignment: .leading, spacing: 8) {
            Text("이메일 주소")
                .font(.subheadline.weight(.semibold))
            TextField("이메일 주소를 입력해 주세요", text: $viewModel.email)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onboardingField(isError: viewModel.errorMessage != nil)
            // 안내가 없을 때도 한 줄 자리를 비워 둔다. 안내가 나타나도 아래 체크와 안내 상자가 밀려 내려가지 않게 하기 위해서다.
            Text(viewModel.errorMessage ?? " ")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.red)
                .opacity(viewModel.errorMessage == nil ? 0 : 1)
                .accessibilityHidden(viewModel.errorMessage == nil)
        }
    }
}

#Preview("입력 전") {
    NavigationStack {
        GuardianConsentView(onSent: {})
    }
}

#Preview("입력 완료") {
    NavigationStack {
        GuardianConsentView(
            viewModel: GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true),
            onSent: {},
        )
    }
}

#Preview("이메일 형식 오류") {
    NavigationStack {
        GuardianConsentView(
            viewModel: GuardianConsentViewModel(
                email: "parent@example",
                isLegalGuardian: true,
                isEmailFormatInvalid: true,
            ),
            onSent: {},
        )
    }
}

#Preview("메일 발송 실패") {
    NavigationStack {
        GuardianConsentView(
            viewModel: GuardianConsentViewModel(
                email: "parent@example.com",
                isLegalGuardian: true,
                failedEmail: "parent@example.com",
            ),
            onSent: {},
        )
    }
}
