//
//  OnboardingOptionSheet.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import SwiftUI

/// 출생연도·출생월·성별처럼 목록에서 하나를 고르는 바텀 시트.
/// 높이는 항목 수에 맞추고, 항목이 많으면 `maxVisibleRows`개 높이에서 멈추고 스크롤한다.
struct OnboardingOptionSheet<Value: Hashable>: View {
    let title: String
    let options: [Value]
    let selection: Value?
    let label: (Value) -> String
    let onSelect: (Value) -> Void

    /// 와이어프레임의 출생연도 시트가 6개를 모두 보여 주는 높이라, 출생월도 같은 높이에서 스크롤한다.
    static var maxVisibleRows: Int {
        return 6
    }

    /// 마지막 항목 아래 여백. 시스템이 이 값 위에 아래 안전 영역(홈 인디케이터)을 더하므로, 와이어프레임의
    /// 아래 여백 54pt에서 iPhone 18 Pro 시뮬레이터에서 잰 안전 영역 34pt를 뺐다.
    private static var bottomSpace: CGFloat {
        return 20
    }

    // 처음 그릴 때 쓰는 값. 실제 높이는 글자 크기에 따라 달라지므로 그린 뒤 잰 값으로 바꾼다.
    @State private var headerHeight: CGFloat = 82
    @State private var rowsHeight: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.title3.bold())
                .padding(.horizontal, 24)
                .padding(.top, 32)
                .padding(.bottom, 24)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }

            ScrollView {
                VStack(spacing: 0) {
                    ForEach(options, id: \.self) { option in
                        row(option)
                        Divider()
                    }
                }
                .padding(.horizontal, 24)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowsHeight = $0 }
                .padding(.bottom, Self.bottomSpace)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .presentationDetents([.height(sheetHeight)])
        .presentationDragIndicator(.visible)
    }

    private var sheetHeight: CGFloat {
        guard !options.isEmpty else {
            return headerHeight + Self.bottomSpace
        }
        // 항목은 모두 같은 높이(행 + 구분선)라, 전체 높이를 항목 수로 나눠 보이는 만큼만 쓴다.
        let rowHeight = rowsHeight > 0 ? rowsHeight / CGFloat(options.count) : 52
        let visibleRows = min(options.count, Self.maxVisibleRows)
        return headerHeight + rowHeight * CGFloat(visibleRows) + Self.bottomSpace
    }

    private func row(_ option: Value) -> some View {
        let isSelected = option == selection
        return Button {
            onSelect(option)
        } label: {
            HStack {
                Text(label(option))
                    .fontWeight(isSelected ? .bold : .regular)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                }
            }
            .foregroundStyle(.primary)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
