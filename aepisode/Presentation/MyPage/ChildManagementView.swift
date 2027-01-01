//
//  ChildManagementView.swift
//  aepisode
//
//  Created by 성환 on 12/27/26.
//

import SwiftUI

struct ChildManagementView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ChildManagementViewModel
    @State private var retryCount = 0
    @FocusState private var isNameFocused: Bool

    init(viewModel: ChildManagementViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                ProgressView()
            case .editing:
                form
            case .failed:
                ContentUnavailableView {
                    Label("아이 정보를 불러오지 못했어요", systemImage: "exclamationmark.triangle")
                } actions: {
                    Button("다시 시도") { retryCount += 1 }
                        .tint(.linkBlue)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .settingsScreenStyle(title: "아이 정보 관리")
        .task(id: retryCount) {
            await viewModel.load()
        }
        .onChange(of: viewModel.isSaved) {
            dismiss()
        }
        .alert("저장하지 못했어요", isPresented: $viewModel.showsSaveFailure) {
            Button("확인", role: .cancel) {}
        } message: {
            Text("잠시 후 다시 시도해 주세요.")
        }
    }

    private var form: some View {
        return GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    SettingsScreenTitle(title: "아이 정보 관리")
                    Text("다음 동화부터 변경한 정보를 사용해요.")
                        .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                        .foregroundStyle(.inkSecondary)
                        .padding(.top, 9)
                    inputs
                        .padding(.top, 54)
                        // disabled를 쓰면 짧은 저장에도 입력 칸이 모두 흐려졌다 돌아온다.
                        .allowsHitTesting(!viewModel.isSaving)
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
    }

    private var inputs: some View {
        return VStack(alignment: .leading, spacing: 0) {
            nameInput
            birthYearInput
                .padding(.top, 10)
            birthMonthInput
                .padding(.top, 29)
            genderInput
                .padding(.top, 29)
        }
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
                    // name의 didSet에서 자르면 TextField에는 10자를 넘긴 글자가 그대로 남는다.
                    .onChange(of: viewModel.name) {
                        viewModel.truncateName()
                    }
                    .accessibilityLabel("동화에서 부를 이름 또는 별명")
            }
            .onTapGesture { isNameFocused = true }
            .padding(.top, 9)
            Text(viewModel.isNameEmpty ? "이름을 입력해 주세요" : "최대 \(ChildName.maxLength)자")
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
            isNameFocused = false
            Task {
                await viewModel.save()
            }
        } label: {
            Text("저장하기")
                .scaledTextStyle(size: 15, lineHeight: 21, weight: .bold, relativeTo: .subheadline)
                .foregroundStyle(.white)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(.ink, in: RoundedRectangle(cornerRadius: 12, style: .circular))
        }
        .buttonStyle(.plain)
        .disabled(!viewModel.canSave)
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
        ChildManagementView(viewModel: PreviewViewModelFactory().makeChildManagementViewModel())
    }
}

private extension ChildGender {
    var title: String {
        switch self {
        case .girl:
            return "여아"
        case .boy:
            return "남아"
        }
    }
}
