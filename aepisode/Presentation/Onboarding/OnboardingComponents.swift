//
//  OnboardingComponents.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

// TODO(#50): 확정 디자인과 공통 컴포넌트가 나오면 이 파일의 임시 컴포넌트를 바꾼다.

struct OnboardingHeader: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title.bold())
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct OnboardingCheckbox: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                OnboardingCheckboxIcon(isOn: isOn)
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

struct OnboardingCheckboxIcon: View {
    let isOn: Bool

    var body: some View {
        Image(systemName: isOn ? "checkmark.square.fill" : "square")
            .font(.title2)
            .foregroundStyle(isOn ? Color.primary : Color.secondary)
    }
}

struct OnboardingInfoCard: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }
}

/// 입력 칸과 목록 선택 칸이 같은 테두리를 쓰도록 한 곳에 둔다.
struct OnboardingFieldBackground: ViewModifier {
    var isError = false

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 16)
            .frame(minHeight: 52)
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(isError ? Color.red : Color(.systemGray4), lineWidth: isError ? 1.5 : 1)
            }
    }
}

extension View {
    func onboardingField(isError: Bool = false) -> some View {
        return modifier(OnboardingFieldBackground(isError: isError))
    }
}

struct OnboardingPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(isEnabled ? Color(.systemBackground) : Color.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                isEnabled ? Color(.label) : Color(.systemGray3),
                in: RoundedRectangle(cornerRadius: 12),
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// 화면 아래에 고정되는 버튼 영역. 내용이 길어져도 버튼이 가려지지 않게 safeAreaInset으로 붙인다.
struct OnboardingBottomBar<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(Color(.systemBackground))
    }
}
