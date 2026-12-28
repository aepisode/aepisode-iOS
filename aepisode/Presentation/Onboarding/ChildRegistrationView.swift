//
//  ChildRegistrationView.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

struct ChildRegistrationView: View {
    @State private var viewModel: ChildRegistrationViewModel
    let onStart: () -> Void

    init(viewModel: ChildRegistrationViewModel = ChildRegistrationViewModel(), onStart: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onStart = onStart
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                OnboardingHeader(title: "아이를 소개해 주세요", message: "동의서를 이메일로 보냈어요. 주인공을 정해 주세요.")
                    .padding(.bottom, 48)

                nameField
                    .padding(.bottom, 16)

                VStack(alignment: .leading, spacing: 28) {
                    pickerField(
                        title: "출생연도",
                        value: viewModel.birthYear.map { "\($0)년" },
                        placeholder: "연도 선택",
                        picker: .birthYear,
                    )
                    pickerField(
                        title: "출생월",
                        value: viewModel.birthMonth.map { "\($0)월" },
                        placeholder: "월 선택",
                        picker: .birthMonth,
                    )
                    pickerField(
                        title: "성별",
                        value: viewModel.gender?.title,
                        placeholder: "성별 선택",
                        picker: .gender,
                    )
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            OnboardingBottomBar {
                Button("시작하기", action: onStart)
                    .buttonStyle(OnboardingPrimaryButtonStyle())
                    .disabled(!viewModel.canStart)
            }
        }
        .toolbarRole(.editor)
        .sheet(item: $viewModel.presentedPicker) { picker in
            optionSheet(for: picker)
        }
    }

    private var nameField: some View {
        return VStack(alignment: .leading, spacing: 8) {
            Text("동화에서 부를 이름 또는 별명")
                .font(.subheadline.weight(.semibold))
            TextField("이름 또는 별명", text: $viewModel.name)
                .onboardingField()
            Text("최대 \(ChildRegistrationViewModel.nameMaxLength)자")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func pickerField(
        title: String,
        value: String?,
        placeholder: String,
        picker: ChildRegistrationViewModel.Picker,
    ) -> some View {
        return VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Button {
                viewModel.present(picker)
            } label: {
                Text(value ?? placeholder)
                    .foregroundStyle(value == nil ? .tertiary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onboardingField()
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityValue(value ?? placeholder)
        }
    }

    @ViewBuilder
    private func optionSheet(for picker: ChildRegistrationViewModel.Picker) -> some View {
        switch picker {
        case .birthYear:
            OnboardingOptionSheet(
                title: "출생연도",
                options: viewModel.birthYears,
                selection: viewModel.birthYear,
                label: { "\($0)년" },
                onSelect: { year in
                    viewModel.birthYear = year
                    viewModel.presentedPicker = nil
                },
            )
        case .birthMonth:
            OnboardingOptionSheet(
                title: "출생월",
                options: ChildRegistrationViewModel.birthMonths,
                selection: viewModel.birthMonth,
                label: { "\($0)월" },
                onSelect: { month in
                    viewModel.birthMonth = month
                    viewModel.presentedPicker = nil
                },
            )
        case .gender:
            OnboardingOptionSheet(
                title: "성별",
                options: ChildRegistrationViewModel.Gender.allCases,
                selection: viewModel.gender,
                label: \.title,
                onSelect: { gender in
                    viewModel.gender = gender
                    viewModel.presentedPicker = nil
                },
            )
        }
    }
}

#Preview("입력 전") {
    NavigationStack {
        ChildRegistrationView(onStart: {})
    }
}

#Preview("입력 완료") {
    NavigationStack {
        ChildRegistrationView(
            viewModel: ChildRegistrationViewModel(name: "아름이", birthYear: 2021, birthMonth: 5, gender: .girl),
            onStart: {},
        )
    }
}

#Preview("출생연도 선택") {
    NavigationStack {
        ChildRegistrationView(
            viewModel: ChildRegistrationViewModel(
                name: "아름이",
                birthYear: 2021,
                presentedPicker: .birthYear,
                currentYear: 2026,
            ),
            onStart: {},
        )
    }
}

#Preview("출생월 선택") {
    NavigationStack {
        ChildRegistrationView(
            viewModel: ChildRegistrationViewModel(
                name: "아름이",
                birthYear: 2021,
                birthMonth: 5,
                presentedPicker: .birthMonth,
            ),
            onStart: {},
        )
    }
}

#Preview("성별 선택") {
    NavigationStack {
        ChildRegistrationView(
            viewModel: ChildRegistrationViewModel(
                name: "아름이",
                birthYear: 2021,
                birthMonth: 5,
                gender: .girl,
                presentedPicker: .gender,
            ),
            onStart: {},
        )
    }
}
