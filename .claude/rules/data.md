---
paths:
  - 'aepisode/Data/**/*.swift'
---

# data 규칙

적용 범위: `aepisode/Data/**/*.swift`

이 문서는 Claude Code가 위 경로의 파일을 다룰 때 자동으로 불러오고, Codex는 `AGENTS.md`의 "더 읽을 문서" 표를 보고 직접 읽습니다. 적용 범위를 바꾸려면 이 파일의 `paths`와 `AGENTS.md`의 표를 함께 고치세요.

## 규칙

- DTO, Repository 구현, 서버 API와 로컬 저장소를 둡니다. Domain만 참조하고 Presentation은 참조하지 마세요.
- Domain의 Repository 프로토콜을 구현합니다. Presentation은 Domain만 참조하므로 DTO를 Data 밖으로 넘기지 마세요.
- 비동기 작업은 Swift Concurrency(async/await, actor)로 쓰고, 완료 핸들러와 Combine은 쓰지 마세요.
- 모듈 기본 격리가 MainActor이므로, 디코딩·I/O가 메인 액터 밖에서 실행되는지 확인하세요.
- 비밀 값이나 개인 정보를 코드·로그에 남기지 마세요.
- 토큰·앱 데이터의 저장 위치는 `.agents/agents/knowledge/mobile/ios-data-security.md`, 메인 액터 밖 실행은 `.agents/agents/knowledge/mobile/swift-concurrency.md`를 참고하세요.

## 기준 예시

- (팀이 채웁니다) 새 코드를 쓸 때 따라 할 기존 파일 경로와, 따라 하면 안 되는 옛 방식이 남은 경로를 적으세요.
