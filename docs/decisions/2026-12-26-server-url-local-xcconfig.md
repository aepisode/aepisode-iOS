# 서버 주소를 Local.xcconfig에 두기

- 상태: 채택
- 날짜: 2026-12-26
- 결정한 사람: 시언

## 결정할 문제

서버 주소를 코드에 적지 않고 Debug와 Release에서 다르게 써야 합니다. 이 저장소는 공개 저장소라 주소를 어디에 둘지도 정해야 했습니다.

## 결정

실제 주소는 Git에 올리지 않는 `config/Local.xcconfig`에 적습니다. `config/Shared.xcconfig`가 빌드 구성에 맞는 값을 골라 `config/Info.plist`로 넘기고, 앱은 `APIConfiguration`으로 읽습니다.

## 근거

에이전트가 제시하고 사용자가 고른 이유입니다.

- 백엔드도 서버 주소를 배포 로그에 남기지 않으므로 공개 저장소에 먼저 드러내지 않습니다.
- 서명 설정에 이미 쓰는 파일이라 새 설정 방법을 익힐 필요가 없습니다.

## 고려한 대안

| 선택지 | 장점 | 위험 |
| --- | --- | --- |
| `Local.xcconfig`(선택) | 저장소에 주소가 남지 않음 | 팀원마다 주소를 받아 적어야 함. 빠뜨려도 빌드는 성공함 |
| `Shared.xcconfig`에 커밋 | 받자마자 서버에 연결됨 | 공개 저장소에 주소가 남고, 지워도 Git 기록에 남음 |

## 영향 범위

- `config/Shared.xcconfig`, `config/Local.xcconfig.example`: `API_BASE_URL_Debug`, `API_BASE_URL_Release`
- `config/Info.plist`: `APIBaseURL`. 나머지 값은 지금처럼 빌드 설정에서 생성합니다.
- `aepisode/Data/Network/APIConfiguration.swift`: 주소가 없거나 잘못되면 nil을 돌려주고, `APIClient`가 요청할 때 `AppError.serverNotConfigured`를 던집니다. 주소가 없어도 샘플 데이터로 앱을 실행할 수 있습니다.
- 주소는 빌드한 앱 안에 들어가므로 비밀 값이 아닙니다. 토큰이나 키를 같은 방법으로 넣지 마세요.

## 결과

- 두 구성에서 서로 다른 주소로 풀리는 것을 빌드 설정으로 확인했습니다. 실제 서버 주소로는 확인하지 않았습니다.

## 재검토 조건

- 서버를 쓰는 기능을 처음 배포하기 전. Release 빌드에서 `API_BASE_URL`이 비어 있으면 빌드가 실패하도록 막는 방법을 검토합니다.
- 서버 도메인이 공개될 때. `Shared.xcconfig`에 커밋하는 방법을 다시 검토합니다.

## 연결 문서

- 이슈 [#19](https://github.com/aepisode/aepisode-iOS/issues/19)
- [서버 통신으로 Alamofire 사용](2026-12-22-networking-alamofire.md)
