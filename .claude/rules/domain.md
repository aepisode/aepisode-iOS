---
paths:
  - 'aepisode/Domain/**/*.swift'
---

# domain 규칙

계층의 역할과 참조 방향은 `AGENTS.md`의 "저장소 구조"가 원본입니다. 여기에는 이 계층에만 해당하는 규칙을 적습니다.

- UseCase는 규칙이 있는 곳에만 둡니다.
- 규칙이 있는 로직(생성 상태, 갈림길, 재전송)에는 테스트를 씁니다. Swift Testing 사용법과 병렬 실행·격리 주의점은 `.agents/agents/knowledge/mobile/ios-testing-build.md`를 참고하세요.
