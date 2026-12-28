# 서버 통신으로 Alamofire 사용

- 상태: 채택
- 날짜: 2026-12-22
- 결정한 사람: 성환

## 결정할 문제

서버 API를 연동하기 전에 요청을 보내는 방법을 정해야 했습니다. 첫 출시에 로그인이 들어가므로 요청마다 토큰을 붙이고, 만료되면 재발급한 뒤 다시 보내야 합니다.

## 결정

Alamofire를 씁니다(5.12.2부터). async/await와 `Codable`로 쓰고, `aepisode/Data` 안에서만 import합니다.

## 근거

- `AuthenticationInterceptor`가 재발급이 겹치지 않게 막고, 끝나면 기다리던 요청과 인증에 실패한 요청을 이어서 보냅니다. 토큰을 헤더에 붙이는 코드와 재발급 요청은 앱이 `Authenticator`로 구현합니다.
- 연결 실패 같은 일시적인 오류의 재시도는 `RetryPolicy`를 쓸 수 있습니다.

## 고려한 대안

| 선택지 | 장점 | 위험 |
| --- | --- | --- |
| Alamofire(선택) | 동시에 일어나는 재발급의 조율과 재시도가 내장됨 | 외부 패키지가 하나 늘어남. 토큰 첨부와 재발급 요청은 직접 구현해야 함 |
| `URLSession` | Apple 기본 제공이라 외부 패키지가 없음. API 수가 적으면 충분함 | 토큰 첨부와 재발급 요청에 더해, 재발급 조율과 재시도까지 직접 만들어야 함 |

## 영향 범위

- `aepisode.xcodeproj`: `aepisode` 타깃에 `Alamofire`를 연결했습니다.
- `aepisode/Data`: 서버 요청 코드를 둘 곳입니다. `aepisode/Domain`과 `aepisode/Presentation`에서는 `Alamofire`를 import하지 않고, Alamofire의 타입과 오류를 Data 밖으로 넘기지 않습니다.

## 결과

- 패키지를 추가했습니다(#36).
- `aepisode/Data/Network`에 공통 코드 `APIClient`를 추가했습니다(#19). Alamofire 오류는 `aepisode/Domain/Common/AppError.swift`의 `AppError`나 `CancellationError`로 바꿔 넘깁니다. 토큰 첨부와 재발급은 아직 없습니다.
- 딸려 오는 다른 패키지와 매크로는 없습니다. 버전은 `Package.resolved`로 고정했습니다.
- 전체 테스트와 Debug 빌드가 통과했습니다. 실제 서버 요청과 실기기 실행은 확인하지 않았습니다.

## 재검토 조건

- 로그인을 빼거나 토큰 재발급이 필요 없어질 때. `URLSession`만 쓰는 방법을 다시 검토합니다.

## 연결 문서

- 이슈 [#36](https://github.com/aepisode/aepisode-iOS/issues/36)
- 네트워크 공통 코드 이슈 [#19](https://github.com/aepisode/aepisode-iOS/issues/19)
- [Alamofire 5.12.2 릴리스](https://github.com/Alamofire/Alamofire/releases/tag/5.12.2)
