# 로컬 저장과 Keychain

- 상태: 확정
- 확인일: 2026-12-21(Xcode 27.3, iOS 27.3 SDK)
- 출처: https://developer.apple.com/documentation/security/restricting-keychain-item-accessibility , https://developer.apple.com/documentation/security/ksecattraccessibleafterfirstunlock , https://developer.apple.com/documentation/security/errsecduplicateitem , https://developer.apple.com/forums/thread/802755 (첫 잠금 해제 전 실행) , https://github.com/pointfreeco/sqlite-data/blob/1.13.0/Sources/SQLiteData/Documentation.docc/Articles/PreparingDatabase.md , https://swiftpackageindex.com/groue/grdb.swift/v7.12.1/documentation/grdb/migrations

저장 코드는 `aepisode/Data`에 둡니다(`.claude/rules/data.md`).

## 어디에 저장하나

| 데이터 | 저장 위치 |
| --- | --- |
| 토큰, 비밀번호 | Keychain. UserDefaults, 평문 파일, 로그에 남기지 않음 |
| 작은 설정값 | UserDefaults |
| 목록처럼 구조가 있는 데이터 | 로컬 DB |
| 그림, 음성 | 파일. DB에는 상대 경로만 저장 |

로컬 DB는 SQLiteData를 씁니다. 다른 것으로 바꾸는 일과 스키마 변경은 `AGENTS.md` "먼저 묻기" 대상입니다.

## Keychain

- `SecItemAdd`가 `errSecDuplicateItem`을 돌려주면 `SecItemUpdate`로 갱신합니다. 지우고 다시 추가하면 중간에 실패할 때 값을 잃습니다.
- 접근성 등급이 백그라운드 동작을 정합니다. 기본인 `WhenUnlocked`는 기기가 잠기면 읽을 수 없습니다. 푸시 처리나 백그라운드 작업에서 토큰을 읽어야 하면 `AfterFirstUnlock`을 씁니다. `…ThisDeviceOnly`를 붙이면 백업에서 같은 기기로만 복원되고 새 기기로는 옮겨지지 않습니다.
- 재부팅한 뒤 첫 잠금 해제 전에 앱이 백그라운드로 실행되면(푸시 등) `AfterFirstUnlock` 항목도 읽지 못하고 `errSecInteractionNotAllowed`가 나옵니다. 읽기 실패를 로그아웃으로 처리하지 마세요.
- 앱을 지워도 Keychain 항목은 남을 수 있습니다(Apple이 보장하는 동작은 아님). 재설치 때 비워야 하면 UserDefaults의 첫 실행 표시로 판단합니다.

## 로컬 DB (SQLiteData)

- 고른 이유는 `docs/decisions/2026-12-21-local-db-sqlite-data.md`에 있습니다.
- DB는 `aepisode/Data/Database/AppDatabase.swift`의 `writer()`로만 엽니다. 처음 쓸 때 열리므로, 실패는 Repository가 오류로 넘겨 화면에서 다시 시도하게 합니다.
- 테이블은 `DatabaseMigrator+App.swift`에 마이그레이션을 등록해 만듭니다. 배포한 마이그레이션은 고치지 말고 뒤에 새로 추가하고, 이전 버전 앱이 만든 DB를 새 빌드로 열어 확인합니다.
- `@Table` 타입은 DTO처럼 Data 안에만 두고 Domain Entity로 바꿔 넘깁니다. 앱 타깃의 기본 격리가 MainActor이므로 `nonisolated`를 붙여 선언합니다(`@Table nonisolated struct …`). `@FetchAll`·`@FetchOne`은 화면이 DB에 직접 묶이므로 Presentation에서 쓰지 않습니다.
- `@Dependency(\.defaultDatabase)`는 쓰지 않습니다. DB는 `DIContainer`가 Repository에 넘깁니다.
- 테스트와 미리보기에는 `AppDatabase.inMemory()`를 씁니다.
- SQL에 값을 문자열로 이어 붙이지 말고 인자로 넘깁니다. 동화 내용과 아이 이름이 남을 수 있으니 SQL 로그를 켠 채 배포하지 않습니다.
- `DatabaseError`에는 SQL과 테이블·컬럼 이름이 들어 있습니다. Repository에서 앱 오류로 바꿔 넘기고, 화면이나 오류 수집 도구에 그대로 넘기지 않습니다.
- 스키마가 바뀌면 DB를 지우는 `eraseDatabaseOnSchemaChange`는 출시 빌드에 켜지 않습니다. 사용자의 동화가 지워집니다.
- 전체 삭제 기능은 DB 파일과 함께 `-wal`, `-shm` 파일, DB 밖에 저장한 그림·음성 파일까지 지웁니다.
- DB 파일의 보호 등급과 백업 포함 여부는 아직 정하지 않았습니다. 아이 이름이나 동화를 저장하는 기능을 만들기 전에 사용자에게 물어 정하고 결정 문서로 남깁니다. 설정은 DB를 처음 열기 전에 `Database` 폴더에 겁니다.
