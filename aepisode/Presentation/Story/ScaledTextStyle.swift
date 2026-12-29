//
//  ScaledTextStyle.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

private struct ScaledTextStyle: ViewModifier {
    @Environment(\.displayScale) private var displayScale
    @ScaledMetric private var size: CGFloat
    @ScaledMetric private var lineHeight: CGFloat
    private let weight: Font.Weight

    init(size: CGFloat, lineHeight: CGFloat, weight: Font.Weight, relativeTo textStyle: Font.TextStyle) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: textStyle)
        _lineHeight = ScaledMetric(wrappedValue: lineHeight, relativeTo: textStyle)
        self.weight = weight
    }

    func body(content: Content) -> some View {
        // Text의 높이는 픽셀 단위로 올림되므로, 같은 값으로 빼지 않으면 줄마다 오차가 쌓인다.
        let textHeight = (UIFont.systemFont(ofSize: size).lineHeight * displayScale).rounded(.up) / displayScale
        let extraLeading = max(0, lineHeight - textHeight)
        content
            .font(.system(size: size, weight: weight))
            .lineSpacing(extraLeading)
            .padding(.vertical, extraLeading / 2)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    /// 기본 글자 크기에서 `size`와 `lineHeight`가 그대로 나오고, 사용자의 글자 크기 설정을 따라 함께 커진다.
    func scaledTextStyle(
        size: CGFloat,
        lineHeight: CGFloat,
        weight: Font.Weight = .regular,
        relativeTo textStyle: Font.TextStyle,
    ) -> some View {
        return modifier(ScaledTextStyle(size: size, lineHeight: lineHeight, weight: weight, relativeTo: textStyle))
    }
}
