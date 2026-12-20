# 하네스 구성

에이전트 지침, 훅, 개인 설정이 어떻게 구성되어 있는지와 고치는 방법입니다. 훅이 작업을 막았을 때, 지침이나 훅을 고칠 때 읽으세요.

## 지시 파일

- `AGENTS.md`가 팀 공용 지침의 원본입니다. Codex는 이 파일을 직접 읽고, Claude Code는 `CLAUDE.md`의 `@AGENTS.md`로 가져옵니다. 공용 규칙은 `CLAUDE.md`가 아니라 `AGENTS.md`에 쓰세요.
- 세부 규칙은 `docs/agents/`와 `.claude/rules/`에 나눠 두고(문서 전체 규칙과 목록은 `docs/README.md`), `AGENTS.md`의 "더 읽을 문서" 표가 언제 읽을지 알려 줍니다. 문서를 더하거나 옮기면 그 표도 함께 고치세요.
- 저장소에 `AGENTS.override.md`를 두지 마세요. Codex가 `AGENTS.md` 대신 그 파일을 읽습니다.
- 스킬 원본은 `.agents/skills/`이고 `.claude/skills`는 그 폴더를 가리키는 링크입니다. 하위 에이전트 역할 원본은 `.agents/agents/`입니다.

## 훅

아래 훅을 Claude Code와 Codex에 함께 등록합니다. 스크립트 원본은 `.agents/hooks/`, 팀 값은 `.agents/hooks/hooks.config.json`입니다.

| 훅 | 언제 | 하는 일 |
| --- | --- | --- |
| `secret-guard` | 도구 실행 전(PreToolUse) | 비밀 값 파일(`AGENTS.md`의 "읽지 않는 경로")을 읽거나 고치는 호출과, 훅·설정 파일(`.agents/hooks/`, `.claude/settings.json`, `.codex/hooks.json` 등)에 쓰는 호출을 막습니다 |
| `danger-guard` | 셸 명령 실행 전(PreToolUse) | `rm -rf`, `git push --force`, `git reset --hard` 같은 되돌리기 어려운 명령을 찾아 경고합니다(막지 않음) |
| `format-on-edit` | 파일 수정 후(PostToolUse) | 고친 `.swift` 파일에 `swiftformat`을 실행합니다(막지 않음) |
| `stop-check` | 응답을 마칠 때(Stop) | 코드 파일을 고친 뒤 `scripts/test.sh`를 실행한 기록이 없으면 경고합니다(막지 않음) |

- 훅이 작업을 막으면 다른 명령이나 경로로 우회하지 말고, 막힌 이유를 사용자에게 알리고 지시를 받으세요.
- 훅 스크립트를 고치면 `node --test '.agents/hooks/test/*.test.mjs'`로 확인하세요.

## 고치는 방법

- 지침, 스킬, 규칙 문서는 일반 코드처럼 브랜치에서 고쳐 PR로 올립니다.
- 훅 스크립트와 설정 파일(`.agents/hooks/`, `.claude/settings.json`, `.codex/hooks.json`)은 `secret-guard`가 에이전트의 쓰기를 막습니다. 사람이 직접 고쳐 PR로 올리세요.
- 팀 공용 파일을 개인 취향에 맞추려고 고치지 마세요.

## 개인 설정

개인 설정은 다음 위치에 두세요. 모두 커밋되지 않습니다.

- Claude Code: 저장소 루트의 `CLAUDE.local.md`(개인 지침), `.claude/settings.local.json`(개인 권한·설정)
- Codex: 사용자 전역 `~/.codex/AGENTS.md`
