//
//  BottomActionScrollView.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

/// 내용이 짧으면 `actions`를 화면 아래에 붙이고, 길면 내용 뒤에서 함께 스크롤한다.
struct BottomActionScrollView<Content: View, Actions: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    content
                    Spacer(minLength: 32)
                    VStack(spacing: 18) {
                        actions
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 34)
                .frame(minHeight: proxy.size.height, alignment: .top)
            }
        }
        .background(.white)
    }
}

struct BottomActionLabel: View {
    let title: String
    var isOutlined = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .circular)
        Text(title)
            .scaledTextStyle(size: 15, lineHeight: 21, weight: .bold, relativeTo: .subheadline)
            .foregroundStyle(isOutlined ? .ink : .white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(isOutlined ? Color.white : Color.ink, in: shape)
            .overlay {
                if isOutlined {
                    shape.strokeBorder(.dividerLine)
                }
            }
            .contentShape(Rectangle())
    }
}
