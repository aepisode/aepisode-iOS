//
//  StoryPlayerOrientation.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import SwiftUI

/// App의 델리게이트가 `supportedOrientations(in:)`를 시스템에 알려야 잠금이 동작한다.
final class LandscapeLock {
    /// 시스템이 백그라운드에서 화면을 정리하면 unlock 없이 끝날 수 있어, 잠근 장면에만 적용되도록 장면을 약하게 잡는다.
    private weak var lockedScene: UIWindowScene?
    private var orientationBeforeLock: UIInterfaceOrientation = .portrait

    func supportedOrientations(in scene: UIWindowScene?) -> UIInterfaceOrientationMask {
        guard let lockedScene, scene == nil || scene === lockedScene else {
            return .allButUpsideDown
        }
        return .landscape
    }

    /// 이미 잠근 장면에 다시 부르면 처음 방향은 그대로 두고 회전만 다시 요청한다.
    func lock() {
        guard let scene = connectedScene else {
            return
        }
        if lockedScene !== scene {
            lockedScene = scene
            orientationBeforeLock = scene.effectiveGeometry.interfaceOrientation
        }
        requestUpdate(of: scene, to: .landscape)
    }

    func unlock() {
        guard let scene = lockedScene else {
            return
        }
        lockedScene = nil
        // 허용 방향만 넓히면 가로에 머무르고, 기기의 방향 잠금이 켜져 있으면 돌려도 세로로 돌아오지 않는다.
        requestUpdate(of: scene, to: orientationBeforeLock.isPortrait ? .portrait : nil)
    }

    private var connectedScene: UIWindowScene? {
        return UIApplication.shared.connectedScenes.lazy.compactMap { $0 as? UIWindowScene }.first
    }

    private func requestUpdate(of scene: UIWindowScene, to orientations: UIInterfaceOrientationMask?) {
        scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        if let orientations {
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations))
        }
    }
}

extension EnvironmentValues {
    @Entry var landscapeLock: LandscapeLock?
}

private struct LandscapeOnlyModifier: ViewModifier {
    @Environment(\.landscapeLock) private var landscapeLock
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onAppear { landscapeLock?.lock() }
            // 앱이 비활성일 때 요청한 회전은 거절될 수 있어 활성화될 때 다시 요청한다.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    landscapeLock?.lock()
                }
            }
            .onDisappear { landscapeLock?.unlock() }
    }
}

extension View {
    func landscapeOnly() -> some View {
        return modifier(LandscapeOnlyModifier())
    }
}
