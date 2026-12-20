---
paths:
  - 'aepisode/Presentation/**/*.swift'
---

# presentation 규칙

적용 범위: `aepisode/Presentation/**/*.swift`

이 문서는 Claude Code가 위 경로의 파일을 다룰 때 자동으로 불러오고, Codex는 `AGENTS.md`의 "더 읽을 문서" 표를 보고 직접 읽습니다. 적용 범위를 바꾸려면 이 파일의 `paths`와 `AGENTS.md`의 표를 함께 고치세요.

## 규칙

- View와 ViewModel을 둡니다. Domain만 참조하고, Data 계층의 타입(DTO, Repository 구현)은 쓰지 마세요. 구현체 연결은 `aepisode/App`의 DIContainer가 맡습니다.
- 화면 상태는 Observation(`@Observable`)으로 관리합니다.
- 비동기 작업은 Swift Concurrency(async/await)로 쓰고, 완료 핸들러와 Combine은 쓰지 마세요.
- 모듈 기본 격리는 MainActor입니다. UI 갱신은 메인 액터에서 합니다.
- 최소 지원 버전은 iOS 17입니다. 더 새 API는 `#available`로 분기하세요.
- 상태 소유·내비게이션·URL 진입을 고를 때는 `.agents/agents/knowledge/mobile/swiftui-state.md`를 참고하세요.

## 기준 예시

- (팀이 채웁니다) 새 코드를 쓸 때 따라 할 기존 파일 경로와, 따라 하면 안 되는 옛 방식이 남은 경로를 적으세요.
