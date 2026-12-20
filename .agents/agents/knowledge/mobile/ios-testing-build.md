# 테스트·빌드·서명

- 상태: 확정
- 확인일: 2026-12-20(Xcode 27.3)
- 출처: https://developer.apple.com/documentation/testing/migratingfromxctest , https://developer.apple.com/documentation/testing/parallelization , https://developer.apple.com/documentation/xctest , https://developer.apple.com/documentation/xcode-release-notes/xcode-14-release-notes , https://developer.apple.com/help/account/reference/supported-capabilities-ios , https://developer.apple.com/help/account/basics/about-your-developer-account/

언제 테스트를 쓰는지는 `.claude/rules/quality.md`, 실행 명령은 `AGENTS.md` "주요 명령"이 원본입니다.

## Swift Testing

- 단위 테스트는 Swift Testing(`@Test`, `#expect`, `#require`)으로 씁니다. 성능 측정은 XCTest만 지원합니다. UI 테스트는 Swift Testing으로도 쓸 수 있습니다.
- 테스트는 기본으로 병렬 실행됩니다. 싱글턴, UserDefaults, 파일을 공유하면 간헐적으로 실패합니다. 상태를 테스트마다 주입합니다. 어려우면 경합하는 테스트를 한 suite에 모으고 `@Suite(.serialized)`를 붙이되, 다른 suite와 공유하는 상태는 이것으로 막지 못합니다.
- `scripts/test.sh`도 테스트를 병렬로 실행합니다. 간헐적으로 실패하면 다시 돌려 넘기지 말고 공유하는 상태를 먼저 찾습니다.
- 메인 액터에서 돌지 않습니다. ViewModel을 테스트하면 `@MainActor`를 붙입니다.
- 전제 조건은 `try #require(...)`로 중단하고, 콜백 횟수는 `confirmation`으로 검사합니다.

## 빌드 실패

첫 번째 오류부터 봅니다. 뒤의 오류는 대개 연쇄 결과입니다. DerivedData 삭제는 원인을 확인한 뒤의 마지막 수단입니다.

## 시뮬레이터

- 딥링크는 `xcrun simctl openurl booted "<url>"`, 푸시 표시는 `xcrun simctl push booted <bundleId> payload.apns`로 확인합니다.
- Apple silicon Mac의 시뮬레이터(iOS 16 이상)는 APNs 토큰을 발급받고 샌드박스 푸시를 받을 수 있습니다. 프로덕션 푸시는 실기기에서 확인합니다.
- 확인할 수 없는 것: 카메라, 실제 생체 인증, 실기기 성능. 해당하면 "시뮬레이터 확인 불가"로 보고합니다.

## 서명과 무료 Apple 계정

- 팀 ID는 `Config/Local.xcconfig`에 적습니다(`cp Config/Local.xcconfig.example Config/Local.xcconfig`). Git에 올리지 않는 개인 파일입니다. Xcode에서 팀을 고르면 `project.pbxproj`에 `DEVELOPMENT_TEAM`이 기록되므로, 그 변경은 커밋하지 않습니다. 시뮬레이터에는 필요 없습니다.
- 무료 계정에서 쓸 수 없는 capability: 푸시, Associated Domains(유니버설 링크), Sign in with Apple, 인앱 결제, iCloud 등. Keychain Sharing, App Groups, Background Modes는 쓸 수 있습니다.
- 위 기능이 필요하면 코드와 entitlement는 작성하고 실기기 확인은 못 했다고 보고합니다. 서명 오류를 없애려고 entitlement를 지우지 마세요. 기능이 조용히 사라집니다.
- 무료 계정으로 설치한 앱은 7일 뒤 만료되어 다시 빌드해 설치해야 합니다.
