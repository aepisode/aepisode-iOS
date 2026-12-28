//
//  StoryCreationComponents.swift
//  aepisode
//
//  Created by sieon on 12/29/26.
//

import SwiftUI

// TODO(#50): 확정 디자인과 공통 컴포넌트가 나오면 이 파일의 임시 컴포넌트를 바꾼다.

/// 제목과 안내 아래에 내용을 놓고 버튼을 화면 아래에 고정한다. 글자가 커져 내용이 길어지면 스크롤된다.
struct StoryCreationLayout<Content: View, Actions: View>: View {
    let title: String
    let message: String
    let contentTopPadding: CGFloat
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, contentTopPadding)

                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)
            .padding(.vertical, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            actions
                .padding(.horizontal, 32)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .background(Color(.systemBackground))
        }
    }
}

struct StoryCreationCard: View {
    let title: String
    let message: String
    let minHeight: CGFloat
    var color = Color(.secondarySystemBackground)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.callout.bold())
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        .background(color, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

struct StoryCreationBadge: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.footnote.bold())
            .padding(.horizontal, 22)
            .frame(minWidth: 110, minHeight: 32)
            .background(.mint.opacity(0.2), in: Capsule())
    }
}

struct StoryCreationRowButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.subheadline.bold())
                    .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
                    .accessibilityHidden(true)
            }
            .padding(.leading, 2)
            .padding(.trailing, 12)
            .frame(minHeight: 57)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }
}

struct StoryCreationButtonStyle: ButtonStyle {
    enum Kind {
        case primary
        case secondary
    }

    let kind: Kind
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.bold())
            .multilineTextAlignment(.center)
            .foregroundStyle(kind == .primary ? Color(.systemBackground) : Color(.label))
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(kind == .primary ? Color(.label) : Color(.systemBackground), in: shape)
            .overlay {
                if kind == .secondary {
                    shape.strokeBorder(Color(.systemGray4))
                }
            }
            .contentShape(shape)
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }

    private var shape: RoundedRectangle {
        return RoundedRectangle(cornerRadius: 12)
    }
}

extension ButtonStyle where Self == StoryCreationButtonStyle {
    static var storyCreationPrimary: StoryCreationButtonStyle {
        return StoryCreationButtonStyle(kind: .primary)
    }

    static var storyCreationSecondary: StoryCreationButtonStyle {
        return StoryCreationButtonStyle(kind: .secondary)
    }
}

struct StoryCreationTextField: View {
    let title: String
    var prompt = ""
    var lineCount = 1
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.bold())
                .accessibilityHidden(true)
            TextField(title, text: $text, prompt: Text(prompt), axis: lineCount > 1 ? .vertical : .horizontal)
                .font(.subheadline)
                .lineLimit(lineCount, reservesSpace: true)
                .padding(16)
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color(.systemGray4))
                }
        }
    }
}
