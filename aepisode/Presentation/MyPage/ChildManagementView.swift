//
//  ChildManagementView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct ChildManagementView: View {
    @State private var viewModel = ChildManagementViewModel()
    @FocusState private var isNameFocused: Bool

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    SettingsScreenTitle(title: "아이 정보 관리")
                    Text("다음 동화부터 변경한 정보를 사용해요.")
                        .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                        .foregroundStyle(.inkSecondary)
                        .padding(.top, 9)
                    nameInput
                        .padding(.top, 54)
                    birthYearInput
                        .padding(.top, 10)
                    birthMonthInput
                        .padding(.top, 29)
                    genderInput
                        .padding(.top, 29)
                    Spacer(minLength: 32)
                    saveButton
                }
                .padding(.horizontal, 32)
                .padding(.top, 11)
                .padding(.bottom, 34)
                .frame(minHeight: proxy.size.height, alignment: .top)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .settingsScreenStyle(title: "아이 정보 관리")
    }

    private var nameInput: some View {
        return VStack(alignment: .leading, spacing: 0) {
            fieldTitle("동화에서 부를 이름 또는 별명")
                .accessibilityHidden(true)
            inputBox {
                TextField("", text: $viewModel.name)
                    .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                    .foregroundStyle(.inkSecondary)
                    .focused($isNameFocused)
                    .submitLabel(.done)
                    .accessibilityLabel("동화에서 부를 이름 또는 별명")
            }
            .onTapGesture { isNameFocused = true }
            .padding(.top, 9)
            Text("최대 10자")
                .scaledTextStyle(size: 13, lineHeight: 19, relativeTo: .footnote)
                .foregroundStyle(.inkSecondary)
                .padding(.top, 6)
        }
    }

    private var birthYearInput: some View {
        return selectionInput(
            "출생연도",
            selection: $viewModel.birthYear,
            options: viewModel.birthYears,
            label: { "\($0)년" },
        )
    }

    private var birthMonthInput: some View {
        return selectionInput(
            "출생월",
            selection: $viewModel.birthMonth,
            options: viewModel.birthMonths,
            label: { "\($0)월" },
        )
    }

    private var genderInput: some View {
        return selectionInput(
            "성별",
            selection: $viewModel.gender,
            options: ChildGender.allCases,
            label: { $0.title },
        )
    }

    private var saveButton: some View {
        return Button {
            // TODO(#48): 입력을 검사하고 아이 정보를 저장한다.
        } label: {
            Text("저장하기")
                .scaledTextStyle(size: 15, lineHeight: 21, weight: .bold, relativeTo: .subheadline)
                .foregroundStyle(.white)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(.ink, in: RoundedRectangle(cornerRadius: 12, style: .circular))
        }
        .buttonStyle(.plain)
    }

    private func selectionInput<Value: Hashable>(
        _ title: String,
        selection: Binding<Value>,
        options: [Value],
        label: @escaping (Value) -> String,
    ) -> some View {
        return VStack(alignment: .leading, spacing: 9) {
            fieldTitle(title)
                .accessibilityHidden(true)
            Menu {
                Picker(title, selection: selection) {
                    ForEach(options, id: \.self) { option in
                        Text(label(option)).tag(option)
                    }
                }
            } label: {
                inputBox {
                    Text(label(selection.wrappedValue))
                        .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                        .foregroundStyle(.inkSecondary)
                }
            }
            // 위로 열려도 목록 순서가 뒤집히지 않게 한다.
            .menuOrder(.fixed)
            .accessibilityLabel(title)
            .accessibilityValue(label(selection.wrappedValue))
        }
    }

    private func fieldTitle(_ title: String) -> some View {
        return Text(title)
            .scaledTextStyle(size: 14, lineHeight: 20, weight: .bold, relativeTo: .subheadline)
            .foregroundStyle(.ink)
    }

    private func inputBox(@ViewBuilder content: () -> some View) -> some View {
        return content()
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .circular))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .circular)
                    .strokeBorder(.dividerLine)
            }
            .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack {
        ChildManagementView()
    }
}
