# 하네스 구성

에이전트 지침, 훅, 개인 설정이 어떻게 구성되어 있는지와 고치는 방법입니다. 훅이 작업을 막았을 때, 지침이나 훅을 고칠 때 읽으세요.

## 지시 파일

- `AGENTS.md`가 팀 공용 지침의 원본입니다. Codex는 이 파일을 직접 읽고, Claude Code는 `CLAUDE.md`의 `@AGENTS.md`로 가져옵니다. 공용 규칙은 `CLAUDE.md`가 아니라 `AGENTS.md`에 쓰세요.
- 세부 규칙은 `docs/agents/`와 `.claude/rules/`에 나눠 두고(문서 전체 규칙과 목록은 `docs/agents/docs.md`), `AGENTS.md`의 "더 읽을 문서" 표가 언제 읽을지 알려 줍니다. `.claude/rules/`와 `docs/agents/`의 문서를 더하거나 옮기거나 규칙 문서의 `paths`를 바꾸면 `AGENTS.md`의 표를, 명세·가이드·조사 문서를 더하거나 옮기면 `docs/agents/docs.md`의 "문서 목록"을 함께 고치세요.
- Codex는 이 저장소를 신뢰 등록해야 `.codex/`의 훅과 명령 규칙을 읽습니다. 등록하지 않으면 건너뜁니다. 저장소 폴더에서 `codex`를 처음 실행할 때 묻는 신뢰 여부에 동의하면 됩니다.
- Codex의 훅은 저장소 신뢰와 별도로 `/hooks`에서 검토해 신뢰해야 실행됩니다. 그 전에는 `secret-guard`를 포함한 모든 훅을 건너뛰어 비밀 파일 보호가 꺼져 있습니다. `.codex/hooks.json`의 훅 정의가 바뀌면 다시 검토해야 합니다.
- 저장소에 `AGENTS.override.md`를 두지 마세요. Codex가 `AGENTS.md` 대신 그 파일을 읽습니다. 실수로 만들면 `git status`에 보이도록 `.gitignore`에 넣지 않았습니다.
- 스킬 원본은 `.agents/skills/`이고 `.claude/skills`는 그 폴더를 가리키는 링크입니다. 하위 에이전트 역할 원본은 `.agents/agents/`입니다.
- 지식 문서는 `.agents/agents/knowledge/`에 있습니다. `mobile/`은 구현과 리뷰에 함께 쓰므로 `AGENTS.md`의 "더 읽을 문서" 표가, `review/`와 `security/`는 리뷰어만 쓰므로 각 역할 파일이 언제 읽을지 알려 줍니다. 문서를 더하거나 옮기면 그 안내도 함께 고치세요.

## 훅

아래 훅을 Claude Code와 Codex에 함께 등록합니다. 스크립트 원본은 `.agents/hooks/`, 팀 값은 `.agents/hooks/hooks.config.json`입니다.

훅은 Node.js로 실행합니다. `node --version`이 실패하는 환경에서는 훅이 하나도 동작하지 않아 비밀 파일 보호도 꺼집니다. Node가 없으면 사용자에게 알리고 설치를 안내하세요.

| 훅 | 언제 | 하는 일 |
| --- | --- | --- |
| `secret-guard` | 도구 실행 전(PreToolUse) | 비밀 값 파일(`AGENTS.md`의 "읽지 않는 경로")을 읽거나 고치는 호출과, `hooks.config.json`의 `protectedWrites`에 적은 파일에 쓰는 호출을 막습니다(지금은 비워 두어 쓰기 차단은 꺼져 있습니다) |
| `format-on-edit` | 파일 수정 후(PostToolUse) | 고친 `.swift` 파일에 `swiftformat`을 실행합니다(막지 않음). 규칙은 `.swiftformat`을 따르고, 설치된 버전이 `--min-version`보다 낮으면 포맷하지 않으니 `brew upgrade swiftformat`으로 올리세요 |

- 훅이 작업을 막으면 다른 명령이나 경로로 우회하지 말고, 막힌 이유를 사용자에게 알리고 지시를 받으세요.
- 비밀 값 파일 목록은 `hooks.config.json`의 `secretGuard.patterns`, `.claude/settings.json`의 `deny`, `AGENTS.md`의 "읽지 않는 경로", `.gitignore` 네 곳에 있습니다. 하나를 바꾸면 넷을 함께 고치고 훅 테스트를 실행하세요. 네 곳이 다르면 `secret-patterns.test.mjs`가 실패합니다.
- 훅 스크립트를 고치면 `node --test '.agents/hooks/test/*.test.mjs'`로 확인하세요.

## Codex에서 공통 명세를 조회할 때

Codex의 기본 샌드박스는 네트워크를 막습니다([공식 문서](https://learn.chatgpt.com/docs/agent-approvals-security)). 그래서 `gh`에 로그인돼 있어도 `aepisode-context` 스킬의 조회 스크립트가 `AUTH_REQUIRED`로 실패할 수 있습니다.

- 먼저 일반 터미널에서 `node scripts/ai-context.mjs check`를 실행하세요. `READY`가 나오면 로그인이 아니라 샌드박스 문제이므로 다시 로그인하지 않아도 됩니다.
- 샌드박스 문제이면 에이전트는 같은 명령을 샌드박스 밖에서 실행하도록 승인을 요청하고, 사람은 `node scripts/ai-context.mjs` 명령인지 확인한 뒤 그때마다 승인하세요. `codex exec`처럼 승인할 사람이 없는 실행에서는 요청이 바로 거절됩니다.
- 네트워크를 항상 허용하는 설정(`sandbox_workspace_write.network_access`)은 이 스크립트뿐 아니라 샌드박스 안의 모든 명령에 적용되므로 팀 기본값으로 쓰지 않습니다.

## 고치는 방법

- 지침, 스킬, 규칙 문서는 일반 코드처럼 브랜치에서 고쳐 PR로 올립니다.
- 훅 스크립트, 설정 파일, 권한 규칙, 실행 스크립트(`.agents/hooks/`, `.claude/settings.json`, `.claude/settings.local.json`, `.codex/hooks.json`, `.codex/rules/`, `scripts/`, 지금은 없지만 만들게 되면 `.codex/config.toml`)와 스킬·하위 에이전트 등록 파일(`.agents/skills/`, `.claude/agents/`)은 고치기 전에 확인을 받습니다. 승인 없이 실행되거나 확인 규칙을 정하는 파일이기 때문입니다. Claude Code는 확인 창을 띄웁니다(`.claude/settings.json`의 `ask`). Codex는 환경에 따라 확인 없이 고칠 수 있으므로, 고치기 전에 바꿀 내용을 사용자에게 먼저 보여 주세요.
- 훅은 에이전트의 실수를 줄이는 장치이고 보안 경계가 아닙니다. MCP 도구로 읽고 쓰는 것은 훅이 검사하지 않으므로, 파일을 쓰는 MCP 도구를 자동 허용해 두지 마세요.
- 팀 공용 파일을 개인 취향에 맞추려고 고치지 마세요.

## 개인 설정

개인 설정은 다음 위치에 두세요. 모두 커밋되지 않습니다.

- Claude Code: 저장소 루트의 `CLAUDE.local.md`(개인 지침), `.claude/settings.local.json`(개인 권한·설정. 에이전트가 고치려 하면 확인 창이 뜹니다)
- Codex: 사용자 전역 `~/.codex/AGENTS.md`
