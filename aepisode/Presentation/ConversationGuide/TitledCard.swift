//
//  TitledCard.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

struct TitledCard: View {
    let title: String
    let message: String
    let background: ColorResource
    let minHeight: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .scaledTextStyle(size: 16, lineHeight: 23, weight: .bold, relativeTo: .callout)
                .foregroundStyle(.ink)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .scaledTextStyle(size: 14, lineHeight: 20, relativeTo: .subheadline)
                .foregroundStyle(.inkSecondary)
        }
        .padding(.horizontal, 17)
        .padding(.vertical, 15)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        .background(Color(background), in: RoundedRectangle(cornerRadius: 16, style: .circular))
    }
}
