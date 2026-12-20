# Swift 동시성

- 상태: 확정
- 확인일: 2026-11-14(Swift 6.4, Xcode 27.1 기준. 그 뒤 버전의 변경은 확인하지 않음)
- 출처: https://www.swift.org/blog/swift-6.2-released/ , https://github.com/swiftlang/swift-evolution/blob/main/proposals/0466-control-default-actor-isolation.md , https://github.com/swiftlang/swift-evolution/blob/main/proposals/0461-async-function-isolation.md , https://github.com/swiftlang/swift-evolution/blob/main/proposals/0371-isolated-synchronous-deinit.md , https://github.com/swiftlang/swift-migration-guide

## 이 저장소의 설정 (2026-12-20 확인)

같은 코드도 빌드 설정에 따라 실행되는 곳이 달라집니다. 판단에 쓰기 전에 `aepisode.xcodeproj`에서 다시 확인하세요.

| 타깃 | 기본 격리 | 뜻 |
| --- | --- | --- |
| `aepisode` | `MainActor`(Swift 5 언어 모드, Approachable Concurrency 켜짐) | 표시가 없는 선언은 모두 메인 액터 |
| `aepisodeTests` | 설정 없음(`nonisolated`) | 메인 액터 타입을 테스트하려면 `@MainActor`를 붙임 |

이 설정을 바꾸면 런타임 동작이 바뀝니다. `AGENTS.md` "먼저 묻기" 대상입니다.

## 무거운 작업을 메인 밖으로

- 앱 타깃의 코드는 기본으로 메인 액터에서 돕니다. 이미지 디코딩, 큰 JSON 파싱, 파일 입출력은 `@concurrent` 함수나 별도 actor로 옮깁니다.
- `nonisolated async`라고 해서 자동으로 백그라운드에서 돌지 않습니다. `NonisolatedNonsendingByDefault`가 켜져 있으면 호출한 쪽 액터에서 실행됩니다.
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
2. `@preconcurrency import`는 동시성 표시가 없는 외부 모듈에만 씁니다.
3. `@unchecked Sendable`과 `nonisolated(unsafe)`는 검사를 끄는 것입니다. 락으로 보호한다는 근거가 없으면 쓰지 않습니다.
4. `MainActor.assumeIsolated`는 실제로 메인이 아니면 크래시합니다.

메인 액터 타입의 `deinit`은 기본으로 격리되지 않습니다. 메인 액터 상태를 정리해야 하면 `isolated deinit`을 씁니다.
