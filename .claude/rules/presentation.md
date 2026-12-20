---
paths:
  - 'aepisode/Presentation/**/*.swift'
---

# presentation 규칙

계층의 역할과 참조 방향은 `AGENTS.md`의 "저장소 구조"가 원본입니다. 여기에는 이 계층에만 해당하는 규칙을 적습니다.

- Data 계층의 타입(DTO, Repository 구현)을 쓰지 마세요. 구현체는 `aepisode/App`의 DIContainer가 연결합니다.
- 상태 소유·내비게이션·URL 진입을 고를 때는 `.agents/agents/knowledge/mobile/swiftui-state.md`를 참고하세요.
