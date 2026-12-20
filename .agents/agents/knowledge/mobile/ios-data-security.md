# 로컬 저장과 Keychain

- 상태: 확정
- 확인일: 2026-11-14(iOS 27 SDK 기준)
- 출처: https://developer.apple.com/documentation/security/keychain-services , https://developer.apple.com/documentation/security/ksecattraccessibleafterfirstunlock , https://developer.apple.com/documentation/uikit/about-the-app-launch-sequence , https://mjtsai.com/blog/2026/06/23/swiftdata-in-appleos-27/ (2차 요약)

저장 코드는 `aepisode/Data`에 둡니다(`.claude/rules/data.md`).

## 어디에 저장하나

| 데이터 | 저장 위치 |
| --- | --- |
| 토큰, 비밀번호 | Keychain. UserDefaults, 평문 파일, 로그에 남기지 않음 |
| 작은 설정값 | UserDefaults |
| 목록처럼 구조가 있는 데이터 | 로컬 DB |
| 그림, 음성 | 파일. DB에는 상대 경로만 저장 |

로컬 DB의 종류는 아직 정하지 않았습니다. 고르거나 바꾸는 일과 스키마 변경은 `AGENTS.md` "먼저 묻기" 대상이고, 정한 뒤 `docs/decisions/`의 결정을 따릅니다.

## Keychain

- `SecItemAdd`가 `errSecDuplicateItem`을 돌려주면 `SecItemUpdate`로 갱신합니다. 지우고 다시 추가하면 중간에 실패할 때 값을 잃습니다.
- 접근성 등급이 백그라운드 동작을 정합니다. 기본인 `WhenUnlocked`는 기기가 잠기면 읽을 수 없습니다. 푸시 처리나 백그라운드 작업에서 토큰을 읽어야 하면 `AfterFirstUnlock`을 씁니다. `…ThisDeviceOnly`를 붙이면 백업과 새 기기로 옮겨지지 않습니다.
- 시스템이 사용자가 앱을 열기 전에 프로세스를 미리 띄울 수 있어, 앱 시작 때 Keychain을 읽지 못할 수 있습니다. 읽기 실패를 로그아웃으로 처리하지 마세요.
- 앱을 지워도 Keychain 항목은 남을 수 있습니다. 재설치 때 비워야 하면 UserDefaults의 첫 실행 표시로 판단합니다.

## SwiftData를 쓰게 되면

- `ModelContext`와 `@Model` 객체는 액터 경계를 넘기지 않습니다. `PersistentIdentifier`를 넘기고 받는 쪽에서 다시 가져옵니다.
- 백그라운드 작업은 `@ModelActor`에서 합니다. 메인 스레드에서 실행된다는 보고가 있으니 대량 작업은 Instruments로 확인합니다.
- 프로퍼티 이름을 바꿀 때 `@Attribute(originalName:)`을 붙이지 않으면 기존 데이터를 잃습니다. 이전 버전 앱이 만든 저장소를 새 빌드로 열어 확인합니다.
- `@Query`는 화면에 묶이므로 쓰지 않습니다. Repository 구현에서 `FetchDescriptor`로 조회합니다.
