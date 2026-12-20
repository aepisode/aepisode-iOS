# SwiftUI 상태와 내비게이션

- 상태: 확정
- 확인일: 2026-12-20(Xcode 27.3)
- 출처: https://developer.apple.com/documentation/swiftui/migrating-from-the-observable-object-protocol-to-the-observable-macro , https://developer.apple.com/documentation/swiftui/state() , https://developer.apple.com/documentation/swiftui/state , https://developer.apple.com/documentation/swiftui/view/navigationdestination(for:destination:) , https://developer.apple.com/documentation/swiftui/view/onopenurl(perform:) , https://developer.apple.com/documentation/swiftui/scenephase

화면 계층의 역할과 참조 방향은 `AGENTS.md` "저장소 구조", 그 밖의 계층 규칙은 `.claude/rules/presentation.md`가 원본입니다.

## 상태를 어디에 두나

| 하려는 일 | 방법 |
| --- | --- |
| 화면이 ViewModel을 소유 | `@State private var viewModel` |
| 전달받아 읽기만 | `let viewModel` |
| 전달받아 바인딩 | `@Bindable var viewModel` |
| 여러 화면이 공유 | `.environment(model)`, `@Environment(Model.self)` |

- `@Observable` 모델은 `body`가 직접 읽은 프로퍼티가 바뀔 때만 화면을 갱신합니다.
- `@Environment(Model.self)`는 주입하지 않으면 크래시합니다. 프리뷰와 테스트에서도 주입합니다.
- `init` 인자로 `@State`를 채우면 처음 값만 쓰입니다. 부모가 바꾸는 값은 `@Binding`이나 일반 프로퍼티로 받습니다.
- `@State` 기본값 식은 Xcode 26 이하에서는 화면 `init`마다, Xcode 27부터는 한 번만 실행됩니다. iOS 버전이 아니라 빌드한 Xcode에 따라 달라지므로 ViewModel의 `init`에서 네트워크 요청이나 알림 등록을 하지 말고 `.task`에서 시작합니다.

## 내비게이션

- `NavigationStack(path:)`과 `Hashable` enum인 `Route`를 씁니다. 딥링크로 들어와야 하면 경로를 화면 밖 모델에 둡니다.
- `navigationDestination(for:)`는 `List`나 `LazyVStack` 안에 두지 않습니다. 아직 그려지지 않은 행의 목적지는 등록되지 않습니다.
- 시트는 `isPresented`보다 `item:`이 안전합니다. 보여 줄 데이터와 표시 여부가 하나의 상태가 됩니다.
- 커스텀 스킴과 유니버설 링크는 모두 `.onOpenURL`로 받습니다. `.onContinueUserActivity`는 Handoff 같은 다른 활동을 받을 때 씁니다. URL은 외부 입력이므로 파싱에 실패하는 경우를 처리합니다.

## 생명주기

- 푸시 토큰 등록처럼 앱 델리게이트가 필요한 일은 `@UIApplicationDelegateAdaptor`로 처리합니다.
- 백그라운드로 간 뒤 실행 시간은 짧습니다. 저장은 `scenePhase`가 `inactive`나 `background`가 될 때 바로 합니다.

## 접근성

- 그림만 있는 버튼(갈림길 선택 등)에 `accessibilityLabel`을 붙입니다. `accessibilityIdentifier`는 읽히지 않으므로 대신할 수 없습니다.
- 글자 크기는 텍스트 스타일을 써서 Dynamic Type에 맞추고, 가장 큰 크기에서 잘리지 않는지 확인합니다.
