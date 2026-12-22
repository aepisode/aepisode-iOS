# 그림 로딩과 캐시로 Kingfisher 사용

- 상태: 채택
- 날짜: 2026-12-22
- 결정한 사람: 성환

## 결정할 문제

서버가 주는 동화 그림과 썸네일을 화면에 띄우고, 다시 볼 때 새로 받지 않게 할 방법을 정해야 했습니다.

## 결정

Kingfisher를 씁니다(8.17.2부터).

## 근거

- 디스크 캐시가 기본으로 켜져 있습니다.
- SwiftUI용 `KFImage`가 있고, 다음 장면의 그림을 미리 받을 수 있습니다.

## 고려한 대안

| 선택지 | 장점 | 위험 |
| --- | --- | --- |
| Kingfisher(선택) | 디스크 캐시와 미리 받기, SwiftUI 화면을 함께 제공 | 외부 패키지가 하나 늘어남. 디스크 보관 기간이 기본 7일 |
| Nuke | SwiftUI용 `LazyImage`가 있고 로딩을 세밀하게 조정할 수 있음 | 기본 디스크 캐시가 서버의 캐시 헤더를 따름 |
| AlamofireImage | Alamofire와 함께 쓰기 쉬움 | UIKit 중심이라 SwiftUI 화면을 직접 만들어야 함 |
| `AsyncImage` | Apple 기본 제공이라 외부 패키지가 없음 | 캐시 제어와 미리 받기가 약함 |

## 영향 범위

- `aepisode.xcodeproj`: `aepisode` 타깃에 `Kingfisher`를 연결했습니다.
- `aepisode/Domain`에서는 `Kingfisher`를 import하지 않습니다.
- 그림 주소가 만료되거나 매번 바뀌면 주소 대신 그림마다 고유한 캐시 이름을 정해야 합니다(예: 동화 ID + 장면 번호 + 그림 종류). 동화 ID만 쓰면 한 동화의 여러 그림이 같은 캐시를 써서 다른 장면의 그림이 나옵니다.
- 로그아웃과 계정 삭제를 만들 때 그림 캐시도 비워야 합니다.

## 결과

- 패키지만 추가했습니다. 앱에서 Kingfisher를 쓰는 코드와 캐시 설정은 아직 없습니다.
- 딸려 오는 다른 패키지와 매크로는 없습니다. 버전은 `Package.resolved`로 고정했습니다.
- 전체 테스트와 Debug 빌드가 통과했습니다. 실제 그림 로딩과 실기기 실행은 확인하지 않았습니다.

## 재검토 조건

- 오프라인 다시 보기를 약속할 때. 캐시는 지워질 수 있으므로 그림을 파일로 저장하는 방법을 따로 정해야 합니다.

## 연결 문서

- 이슈 [#36](https://github.com/aepisode/aepisode-iOS/issues/36)
- [Kingfisher 8.17.2 릴리스](https://github.com/onevcat/Kingfisher/releases/tag/8.17.2)
