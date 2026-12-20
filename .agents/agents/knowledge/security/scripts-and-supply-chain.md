# 훅·스크립트·의존성·비밀 값

- 상태: 확정
- 확인일: 2026-12-20
- 출처: https://nodejs.org/api/child_process.html , https://code.claude.com/docs/en/hooks , https://firebase.google.com/docs/projects/api-keys , https://github.com/swiftlang/swift-evolution/blob/main/proposals/0303-swiftpm-extensible-build-tools.md , https://github.com/swiftlang/swift-evolution/blob/main/proposals/0382-expression-macros.md , https://github.com/swiftlang/swift-package-manager/blob/main/Sources/PackageGraph/ResolvedPackagesStore.swift

훅 구성과 "훅은 보안 경계가 아니다"라는 전제는 `docs/agents/harness.md`가 원본입니다.

## 훅과 스크립트

훅은 사용자 권한으로 실행되고, 저장소를 한 번 신뢰한 뒤에는 실행할 때마다 승인을 받지 않습니다. `claude -p`는 신뢰 확인도 거치지 않습니다. 훅이 받는 `tool_input`은 모델이 만든 값이고, 모델은 읽은 웹 페이지나 이슈 본문의 영향을 받으므로 믿지 않습니다.

- **명령 주입**: 믿지 않는 값이 셸 문자열에 이어 붙는지 봅니다(`exec`, `shell: true`, `eval`, 따옴표 없는 `$VAR`). `execFile`·`spawn`에 인자 배열로 넘기면 막힌 경로입니다.
- **인자 주입**: 셸이 없어도 `-`로 시작하는 값은 실행되는 프로그램이 옵션으로 해석할 수 있습니다. 절대 경로로 바꾸거나, 그 프로그램이 지원하면 앞에 `--`를 두는지 봅니다.
- **경로**: 받은 경로에 쓰거나 지우기 전에 프로젝트 안인지 확인하는지 봅니다. `startsWith`만으로는 `/proj-evil`이 `/proj`를 통과합니다.
- **유출**: 비밀 파일 내용이나 세션 기록을 모델 컨텍스트나 외부 서버로 보내는 변경.
- **보호 약화**: 차단 목록은 `hooks.config.json`의 `secretGuard.patterns`, `.claude/settings.json`의 `deny`, `AGENTS.md`의 "읽지 않는 경로", `.gitignore` 네 곳에 있습니다. 한 곳에서만 빠지거나, 네 곳이 같은지 확인하는 훅 테스트(`secret-patterns.test.mjs`)가 지워지거나 약해지거나, `allow`가 넓어지거나, `ask`가 줄어드는 변경을 봅니다.
- 오탐: 사용자가 직접 넣은 인자만으로 닿는 경로, 훅 필터를 다른 표기로 우회하는 것.

## 의존성

- 바뀐 패키지의 이름, 주소, 버전을 `Package.resolved`에서 뽑아 목록으로 적습니다. 버전 없이 브랜치나 커밋으로 고정한 것, 유명 패키지와 이름이 비슷한 것을 표시합니다.
- SwiftPM plugin과 macro는 네트워크와 파일 쓰기가 제한된 샌드박스에서 실행됩니다. 그래도 만들어 내는 코드는 앱에 들어가므로 새로 추가되면 출처를 봅니다.
- Xcode Run Script는 `ENABLE_USER_SCRIPT_SANDBOXING`이 꺼져 있으면 사용자 권한으로 실행됩니다. 이 설정을 끄는 변경과 새 스크립트는 훅과 같은 기준으로 읽습니다.

CI를 추가하면 외부인이 연 PR의 코드와 제목이 실행에 닿는지 보는 기준을 이 문서에 추가합니다.

## 비밀 값

- 검색은 `rg -l --hidden -g '!.git' '<검색어>' .`으로 파일 이름만 봅니다. 저장소에 올라갔는지는 `git ls-files`로 확인합니다.
- AI 서비스 키나 APNs 개인 키가 앱 코드나 번들에 들어가면 Critical 후보입니다. 누구나 앱에서 꺼낼 수 있으므로 서버에 두어야 합니다.
- Google API 키(`AIza…`)는 Firebase 전용으로 제한했으면 공개해도 됩니다. 같은 키로 다른 Google API를 부르면 비밀입니다. 특히 Gemini API를 부를 수 있는 키는 앱에 넣지 않습니다.
- 문서와 테스트의 예시 키는 오탐입니다. 형식만 보고 운영 키라고 단정하지 않습니다.
