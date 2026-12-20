---
paths:
  - 'aepisode/Data/**/*.swift'
---

# data 규칙

계층의 역할과 참조 방향은 `AGENTS.md`의 "저장소 구조"가 원본입니다. 여기에는 이 계층에만 해당하는 규칙을 적습니다.

- DTO를 Data 밖으로 넘기지 마세요.
- 모듈 기본 격리가 MainActor이므로, 디코딩·I/O가 메인 액터 밖에서 실행되는지 확인하세요. 방법은 `.agents/agents/knowledge/mobile/swift-concurrency.md`를 참고하세요.
- 토큰·앱 데이터의 저장 위치는 `.agents/agents/knowledge/mobile/ios-data-security.md`를 참고하세요.
