//
//  ReturnToForeground.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

import SwiftUI

extension View {
    /// 앱이 백그라운드에 갔다 돌아올 때 부른다. 알림 센터를 내렸다 올리는 것처럼 잠깐 비활성이 될 때는 부르지 않는다.
    func onReturnToForeground(perform action: @escaping () -> Void) -> some View {
        return modifier(ReturnToForeground(action: action))
    }
}

private struct ReturnToForeground: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    let action: () -> Void

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase) { oldPhase, _ in
            if oldPhase == .background {
                action()
            }
        }
    }
}
