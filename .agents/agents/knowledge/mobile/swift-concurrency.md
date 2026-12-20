# Swift 동시성

- 상태: 확정
- 확인일: 2026-12-20(Xcode 27.3, Swift 6.4.4)
- 출처: https://github.com/swiftlang/swift-evolution/blob/main/proposals/0466-control-default-actor-isolation.md , https://github.com/swiftlang/swift-evolution/blob/main/proposals/0461-async-function-isolation.md , https://github.com/swiftlang/swift-evolution/blob/main/proposals/0371-isolated-synchronous-deinit.md , https://github.com/swiftlang/swift-evolution/blob/main/proposals/0337-support-incremental-migration-to-concurrency-checking.md , https://www.swift.org/blog/swift-6.2-released/ , https://developer.apple.com/documentation/swift/mainactor/assumeisolated(_:file:line:)

## 이 저장소의 설정 (2026-12-20 확인)

같은 코드도 빌드 설정에 따라 실행되는 곳이 달라집니다. 판단에 쓰기 전에 `aepisode.xcodeproj`에서 다시 확인하세요.

| 타깃 | 기본 격리 | 뜻 |
| --- | --- | --- |
| `aepisode` | `MainActor`(Swift 5 언어 모드, Approachable Concurrency 켜짐) | 표시가 없는 선언은 대부분 메인 액터. actor 안의 선언이나 `Sendable`을 직접 준수하는 타입 등은 예외 |
| `aepisodeTests` | 설정 없음(`nonisolated`) | 메인 액터 타입을 테스트하려면 `@MainActor`를 붙임 |

이 설정을 바꾸면 런타임 동작이 바뀝니다. `AGENTS.md` "먼저 묻기" 대상입니다.

### iOS 17 실행 확인 (2026-12-21)

`NonisolatedNonsendingByDefault`를 켠 앱이 iOS 17에서 크래시한다는 보고(https://forums.swift.org/t/86121)가 있어 확인했습니다. 지금 설정과 최소 버전 iOS 17을 그대로 씁니다.

- 결과: Xcode 27.3으로 빌드한 시험 앱이 iOS 17.5 시뮬레이터에서 Debug와 Release 모두 크래시 없이 실행됐습니다. SwiftUI 화면에 저장한 `async` 클로저, 화면 이동, actor, `isolated deinit`을 포함했습니다.
- 원인과 수정: iOS 17에 없는 런타임 함수 `swift_getExtendedFunctionTypeMetadata`를 확인 없이 불러서 생긴 문제입니다. Swift 6.3에서 함수가 없으면 다른 함수를 쓰도록 고쳤습니다(https://github.com/swiftlang/swift/pull/86852).
- 주의: 크래시가 보고된 Xcode 26.3(Swift 6.2)으로 빌드하지 마세요. Xcode 27을 씁니다.
- 확인 못 함: iOS 17 실기기, 17.5가 아닌 17.x 버전

## 무거운 작업을 메인 밖으로

- 앱 타깃의 코드는 기본으로 메인 액터에서 돕니다. 이미지 디코딩, 큰 JSON 파싱, 파일 입출력은 `@concurrent` 함수나 별도 actor로 옮깁니다.
- `nonisolated async`라고 해서 자동으로 백그라운드에서 돌지 않습니다. 이 저장소는 Approachable Concurrency가 `NonisolatedNonsendingByDefault`를 함께 켜므로 호출한 쪽 액터에서 실행됩니다.
- 메인 액터에서 만든 `Task { }`도 메인에서 돕니다. `Task.detached`는 우선순위까지 버리므로 이유가 있을 때만 씁니다.

## await 앞뒤의 상태

- `await` 동안 다른 작업이 같은 actor의 상태를 바꿀 수 있습니다. "확인 → await → 사용" 사이에 중복 요청과 중복 저장이 생깁니다. 진행 중인 `Task`를 저장해 합칩니다.
- 늦게 도착한 이전 응답이 최신 상태를 덮지 않게, 이전 작업을 취소하거나 요청을 구별합니다.

## 취소

- 취소는 협조적입니다. 긴 반복에서는 `try Task.checkCancellation()`을 부릅니다.
- SwiftUI `.task`는 화면이 사라지면 취소되고, `.task(id:)`는 id가 바뀌면 이전 작업을 취소하고 다시 시작합니다.
- 취소로 생긴 오류를 사용자에게 실패로 보여 주지 않습니다.

## 컴파일 오류를 없앨 때

1. 값 타입으로 바꿔 `Sendable`을 충족하거나, 상태를 actor나 `@MainActor` 타입 안으로 옮깁니다.
2. `@preconcurrency import`는 동시성 표시가 없는 외부 모듈에만 쓰고, 필요 없다는 경고가 나오면 지웁니다.
3. `@unchecked Sendable`과 `nonisolated(unsafe)`는 검사를 끄는 것입니다. 락으로 보호한다는 근거가 없으면 쓰지 않습니다.
4. `MainActor.assumeIsolated`는 실제로 메인 액터에서 실행 중이 아니면 크래시합니다.

## deinit

메인 액터 타입의 `deinit`은 기본으로 격리되지 않습니다. 메인 액터 상태를 정리해야 하면 `isolated deinit`을 쓰되 다음을 확인합니다.

- `@MainActor` 클래스는 iOS 17에서도 쓸 수 있지만, iOS 18.4 미만에서는 메인 스레드가 아닌 곳에서 해제되면 나중에 실행될 수 있습니다.
- `actor`와 다른 global actor의 `isolated deinit`은 iOS 18.4 이상에서만 쓸 수 있습니다.
- 실행 시점이 정해져 있지 않으므로 파일이나 연결은 `deinit`에 맡기지 말고 직접 닫습니다.
