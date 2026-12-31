# 테스트·빌드·서명

- 상태: 확정
- 확인일: 2026-12-30(Sign in with Apple 권한), 2026-12-26(서버 주소 설정), 2026-12-21(나머지, Xcode 27.3)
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

- 실기기에서 실행하려면 `cp config/Local.xcconfig.example config/Local.xcconfig`로 복사해 팀 ID(`DEVELOPMENT_TEAM`)와 번들 ID 접미사(`BUNDLE_ID_SUFFIX`)를 적습니다. Git에 올리지 않는 개인 파일이고, 이 두 값은 시뮬레이터에는 필요 없습니다. 서버 주소도 이 파일에 적습니다(`docs/decisions/2026-12-26-server-url-local-xcconfig.md`).
- 팀 ID는 Xcode의 Settings > Accounts에 로그인한 뒤 아래 명령으로 봅니다(Xcode 27.3에서 확인). 팀이 여럿이면 `teamType`으로 구분합니다.

  ```bash
  defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier | grep -E 'teamID|teamType'
  ```

- Automatically manage signing은 켜 두고 Team 메뉴는 건드리지 않습니다. 메뉴에서 고른 팀은 `project.pbxproj`에 기록되고 `Local.xcconfig`보다 우선합니다. 빈 값(`DEVELOPMENT_TEAM = ""`)이 기록돼도 `Local.xcconfig`가 무시되므로, `project.pbxproj`에 `DEVELOPMENT_TEAM`이 생기면 커밋하지 말고 지웁니다.
- 접미사를 비운 채 무료 개인 팀으로 실기기에서 실행하지 마세요. `com.aepisode.app`이 그 개인 팀에 등록되면 다른 팀원이나 나중에 만들 유료 팀이 쓰지 못할 수 있습니다. 접미사는 Debug 구성의 실기기 빌드에만 붙고, Release와 시뮬레이터는 항상 `com.aepisode.app`입니다.
- 무료 계정에서 쓸 수 없는 capability: 푸시, Associated Domains(유니버설 링크), Sign in with Apple, 인앱 결제, iCloud 등. Keychain Sharing, App Groups, Background Modes는 쓸 수 있습니다.
- Sign in with Apple 권한(`config/aepisode.entitlements`)은 Release에는 항상, Debug에는 `config/Local.xcconfig`에 `ENABLE_SIGN_IN_WITH_APPLE = YES`를 적었을 때만 들어갑니다. 실기기에서 실제 Apple 로그인을 확인할 때는 유료 팀으로 서명하고 `BUNDLE_ID_SUFFIX`를 비웁니다. 접미사가 남아 있으면 토큰의 `aud`가 `com.aepisode.app`과 달라 서버 검증에 실패합니다. 확인이 끝나면 두 값과 팀 ID를 되돌립니다.
- 위 기능이 필요하면 코드와 entitlement는 작성하고 실기기 확인은 못 했다고 보고합니다. 서명 오류를 없애려고 entitlement를 지우지 마세요. 기능이 조용히 사라집니다.
- 무료 계정으로 설치한 앱은 7일 뒤 만료되어 다시 빌드해 설치해야 합니다.
