# 로컬 저장과 Keychain

- 상태: 확정
- 확인일: 2026-12-20(Xcode 27.3, iOS 27.3 SDK)
- 출처: https://developer.apple.com/documentation/security/restricting-keychain-item-accessibility , https://developer.apple.com/documentation/security/ksecattraccessibleafterfirstunlock , https://developer.apple.com/documentation/security/errsecduplicateitem , https://developer.apple.com/documentation/swiftdata/modelactor , https://developer.apple.com/documentation/swiftdata/attribute(_:originalname:hashmodifier:) , https://developer.apple.com/forums/thread/802755 (첫 잠금 해제 전 실행) , https://mjtsai.com/blog/2025/08/26/swiftdatas-modelactor-is-just-weird/ (2차)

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
- 접근성 등급이 백그라운드 동작을 정합니다. 기본인 `WhenUnlocked`는 기기가 잠기면 읽을 수 없습니다. 푸시 처리나 백그라운드 작업에서 토큰을 읽어야 하면 `AfterFirstUnlock`을 씁니다. `…ThisDeviceOnly`를 붙이면 백업에서 같은 기기로만 복원되고 새 기기로는 옮겨지지 않습니다.
- 재부팅한 뒤 첫 잠금 해제 전에 앱이 백그라운드로 실행되면(푸시 등) `AfterFirstUnlock` 항목도 읽지 못하고 `errSecInteractionNotAllowed`가 나옵니다. 읽기 실패를 로그아웃으로 처리하지 마세요.
- 앱을 지워도 Keychain 항목은 남을 수 있습니다(Apple이 보장하는 동작은 아님). 재설치 때 비워야 하면 UserDefaults의 첫 실행 표시로 판단합니다.

## SwiftData를 쓰게 되면

- `ModelContext`와 `@Model` 객체는 액터 경계를 넘기지 않습니다. `PersistentIdentifier`를 넘기고 받는 쪽에서 다시 가져옵니다.
- 백그라운드 작업은 `@ModelActor`에서 합니다. 메인 스레드에서 실행된다는 보고(2차 자료)가 있으니 대량 작업은 Instruments로 확인합니다.
- 프로퍼티 이름을 바꿀 때는 `@Attribute(originalName:)`로 이전 이름을 지정해야 기존 값이 옮겨집니다. 이전 버전 앱이 만든 저장소를 새 빌드로 열어 확인합니다.
- `@Query`는 화면에 묶이므로 쓰지 않습니다. Repository 구현에서 `FetchDescriptor`로 조회합니다.
