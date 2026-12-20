# 로컬 DB로 SQLiteData 사용

- 상태: 채택
- 날짜: 2026-12-21
- 결정한 사람: 성환

## 결정할 문제

동화처럼 구조가 있는 데이터를 기기에 저장할 로컬 DB를 골라야 했습니다. 앱은 Repository 뒤에 저장 방식을 숨기는 구조이고 최소 iOS 17을 지원합니다.

## 결정

SQLiteData를 씁니다(1.13.0부터). 저장할 데이터가 아직 정해지지 않아 DB를 여는 기반 코드까지만 만들고, 테이블은 기능을 만들 때 추가합니다.

## 근거

- 조회 결과가 `struct`라서 Repository 뒤에 숨기기 쉽고, 화면 밖에서도 조회와 변경 감지를 쓸 수 있습니다.
- 결정한 사람이 SQLite를 써 본 경험이 있어 배우는 부담이 적습니다.

## 고려한 대안

| 선택지 | 장점 | 위험 |
| --- | --- | --- |
| SQLiteData(선택) | `struct` 기반. 실행되는 SQL을 직접 볼 수 있음 | 외부 패키지가 많이 딸려 오고 매크로 승인이 필요함 |
| SwiftData | Apple 기본 제공이라 외부 패키지가 없음 | `@Model`이 `class`라서 Domain의 `struct`로 옮겨 담아야 함. 가장 편한 `@Query`는 SwiftUI 화면에 묶임. `#Unique` 등 일부 기능은 iOS 18부터 지원 |
| GRDB만 사용 | 패키지 하나로 끝남 | SQL을 더 많이 직접 써야 함 |

## 영향 범위

- `aepisode/Data/Database`: `AppDatabase`(DB 열기), `DatabaseMigrator+App.swift`(테이블 등록), `Configuration+App.swift`(연결 설정). DB 코드는 `aepisode/Data`에만 둡니다.
- `aepisode/App/DIContainer.swift`: `DIContainer`가 `AppDatabase`를 만들어 들고 있습니다. 아직 쓰는 Repository가 없고, 동화 저장 기능을 만들 때 Repository에 넘깁니다.
- 쓰는 규칙은 [로컬 저장과 Keychain](../../.agents/agents/knowledge/mobile/ios-data-security.md)의 "로컬 DB"를 따릅니다.

## 결과

- 외부 패키지가 없던 앱에 간접 의존을 포함해 15개가 늘었습니다. 버전은 `Package.resolved`로 고정했습니다.
- 처음 빌드할 때와 매크로가 든 패키지의 버전이 바뀔 때 사람이 Xcode에서 매크로를 승인해야 합니다. 라이브러리까지 새로 빌드하면 몇 분이 걸립니다.
- 테스트와 Debug·Release 빌드가 통과했고, 보안 리뷰에서 취약점 지적은 없었습니다. 실기기 실행은 확인하지 않았습니다.
- DB 파일의 보호 등급과 백업 포함 여부는 정하지 않았습니다. 아이 이름이나 동화를 저장하기 전에 정해야 합니다.

## 재검토 조건

- 패키지 관리나 빌드 시간이 부담될 때. SQLiteData가 GRDB 위에 만들어져 있으므로 GRDB만 쓰는 방법을 먼저 검토합니다.

## 연결 문서

- 이슈 [#30](https://github.com/aepisode/aepisode-iOS/issues/30), PR [#31](https://github.com/aepisode/aepisode-iOS/pull/31)
