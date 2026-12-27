# RootView에서 화면 이동을 하나로 관리

- 상태: 채택
- 날짜: 2026-12-27
- 결정한 사람: 성환

## 결정할 문제

12월 21일에는 엄마 모드와 아이 모드의 화면 이동을 나누기로 했습니다. 1차 출시에 넣을 화면 목록을 정리해 보니 이 구조를 계속 쓸지 다시 정해야 했습니다.

## 결정

`RootView`가 `NavigationStack` 하나와 이동 경로를 관리합니다. 엄마 모드와 아이 모드는 나누지 않습니다. 동화 재생 화면은 X 버튼으로만 닫습니다.

## 근거

- 사용자가 밝힌 이유: 출시할 화면을 부모용과 아이용으로 따로 나누지 않을 예정입니다.
- 에이전트가 덧붙인 이유: 화면 연결이 한 파일에 모여 있어 어떤 화면이 어디로 이어지는지 찾기 쉽습니다.

## 고려한 대안

| 선택지 | 장점 | 위험 |
| --- | --- | --- |
| `RootView`에서 하나로 관리(선택) | 구조가 단순하고 화면을 추가하는 방법이 하나임 | 동화를 보는 아이가 다른 화면으로 나가는 것을 구조로 막지 못해 재생 화면에서 따로 막아야 함. 화면이 늘면 `RootView`의 `switch`가 길어짐 |
| 모드마다 따로 관리(이전 결정) | 아이가 뒤로 가기로 엄마 화면에 들어갈 수 없음 | 부모용과 아이용 화면을 나누지 않으면 모드를 구분할 기준이 없음 |

## 영향 범위

- `aepisode/Presentation/Root/AppRoute.swift`: `AppRoute`에 이동할 수 있는 화면을 모두 정의합니다.
- `aepisode/Presentation/Root/RootView.swift`: `RootView`가 이동 경로(`path`)를 갖고 `AppRoute`마다 보여 줄 화면을 연결합니다.
- 화면을 추가할 때는 `AppRoute`에 case를 더하고 `RootView`의 `destination(for:)`에 연결합니다. 이동하는 쪽에서는 `NavigationLink(value: AppRoute...)`를 씁니다.
- 저장이 끝난 뒤 이동하는 것처럼 코드로 옮겨야 하면, 화면은 클로저로 알리고 `path`는 `RootView`가 바꿉니다.
- 다른 화면에서 `NavigationStack`을 새로 만들지 않습니다. 미리보기는 예외입니다.
- `aepisode/Presentation/Story/StoryPlayerView.swift`: `StoryPlayerView`는 `navigationBarBackButtonHidden()`으로 기본 뒤로 가기 버튼과 밀어서 뒤로 가기를 함께 막습니다. 이 수정자를 지우면 밀어서 뒤로 가기가 다시 살아납니다.
- `AppNavigation`, `AppMode`, `ParentRoute`, `ChildRoute`, `ParentNavigationView`, `ChildNavigationView`는 지웠습니다.

## 결과

- iOS 17.5 시뮬레이터에서 메인부터 모든 화면으로 들어갔다가 돌아오는 것을 확인했습니다.
- iOS 17.5와 27.2 시뮬레이터에서 같은 밀기 동작으로 동화 모음은 뒤로 가고 동화 재생은 그대로 있는 것을 확인했습니다. iOS 27.2에서는 화면 가운데를 밀어도 뒤로 가는데, 동화 재생에서는 이것도 막힙니다.
- 메인과 마이페이지의 메뉴 배치는 임시입니다. 로그인과 온보딩을 띄우는 시점과 방식은 정하지 않아 임시 링크로 열어 두었습니다.
- X 버튼은 아이도 누를 수 있습니다. 보호자 확인은 이 결정에 넣지 않았습니다.

## 재검토 조건

- 동화를 보는 아이가 X 버튼으로도 나가지 못하게 막아야 할 때
- 하단 탭을 넣기로 했을 때
- 딥링크나 푸시로 특정 화면을 바로 열어야 할 때(이동 경로를 화면 밖 모델로 옮겨야 함)

## 연결 문서

- 대체한 결정: [엄마 모드와 아이 모드의 화면 이동 분리](2026-12-21-separate-parent-child-navigation.md)
- 이슈 [#45](https://github.com/aepisode/aepisode-iOS/issues/45)
