# 엄마 모드와 아이 모드의 화면 이동 분리

- 상태: 대체됨(→ [RootView에서 화면 이동을 하나로 관리](2026-12-27-root-view-single-navigation.md))
- 날짜: 2026-12-21
- 결정한 사람: 성환

## 결정할 문제

앱에는 엄마가 실랑이를 적고 동화를 고르는 화면과, 아이가 동화를 보는 화면이 함께 있습니다. 첫 화면 이동 코드를 만들면서 두 모드의 이동을 처음부터 나눌지 정해야 했습니다.

## 결정

앱 맨 위에서 모드를 바꾸고, 모드마다 이동 경로를 따로 둡니다.

## 근거

- 아이가 혼자 동화를 보다가 엄마가 적은 내용이나 설정 화면으로 넘어가면 안 됩니다. 경로를 나누면 뒤로 가기로 넘어갈 길이 구조에서 없어집니다.
- 화면이 거의 없을 때 나누는 비용이 가장 적습니다.

## 고려한 대안

| 선택지 | 장점 | 위험 |
| --- | --- | --- |
| 모드마다 따로 관리(선택) | 아이가 뒤로 가기로 엄마 화면에 들어갈 수 없음. 모드를 바꿔도 이전 화면 기록이 섞이지 않음 | 처음에 만들 코드가 조금 더 많음 |
| 경로 하나로 관리 | 코드가 적고 바로 시작할 수 있음 | 나중에 나누려면 화면 이동 코드를 다시 고쳐야 함 |

## 영향 범위

- `aepisode/Presentation/Root/AppNavigation.swift`: `AppNavigation`이 현재 모드(`AppMode`)와 `parentPath`, `childPath`를 관리합니다.
- `aepisode/Presentation/Root/RootView.swift`: `RootView`가 모드에 따라 화면 전체를 바꿉니다.
- `aepisode/Presentation/Parent/ParentNavigationView.swift`: `ParentNavigationView`가 `parentPath`로 엄마 모드의 `NavigationStack`을 만듭니다.
- `aepisode/Presentation/Child/ChildNavigationView.swift`: `ChildNavigationView`가 `childPath`로 아이 모드의 `NavigationStack`을 만듭니다.
- 아이 모드에서 볼 화면은 `ChildRoute`에만, 엄마 모드에서 볼 화면은 `ParentRoute`에만 추가합니다. 엄마 화면을 `ChildRoute`에 넣지 않습니다.

## 결과

- 아이 모드를 시작하거나 끝낼 때 아이 화면 기록을 지우고, 엄마 모드로 돌아오면 보던 화면이 그대로 남습니다. `AppNavigationTests`가 이 동작을 검사합니다.
- iOS 27.2 시뮬레이터에서 아이 첫 화면을 뒤로 밀어도 엄마 화면으로 가지 않는 것을 확인했습니다. iOS 17에서는 화면 이동을 눌러 보지 않았습니다.
- 지금은 아이도 "엄마 모드로" 버튼을 누를 수 있습니다. 보호자 확인은 이 결정에 넣지 않았으므로 따로 정해야 합니다.

## 재검토 조건

- 두 모드가 같은 화면을 많이 쓰게 되어 경로를 나눈 것이 부담될 때

## 연결 문서

- 이슈 [#17](https://github.com/aepisode/aepisode-iOS/issues/17), PR [#22](https://github.com/aepisode/aepisode-iOS/pull/22)
