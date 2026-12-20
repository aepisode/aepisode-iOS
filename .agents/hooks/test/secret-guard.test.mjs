import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdirSync, symlinkSync } from "node:fs";
import { join } from "node:path";
import { runHook, claudeInput, codexInput, patch, withTempDir } from "./helpers.mjs";

const SCRIPT = "secret-guard.mjs";

function assertBlocked(result, path) {
  assert.equal(result.code, 2);
  assert.match(result.stderr, /secret-guard/);
  assert.ok(result.stderr.includes(path), result.stderr);
  assert.equal(result.stdout, "");
}

function assertPassed(result) {
  assert.equal(result.code, 0);
  assert.equal(result.stdout, "");
}

test("Claude Read로 .env를 읽으면 막는다", () => {
  assertBlocked(runHook(SCRIPT, claudeInput("Read", { file_path: "/repo/.env" })), "/repo/.env");
});

test("Claude Edit로 하위 폴더의 .env.local을 고치면 막는다", () => {
  assertBlocked(runHook(SCRIPT, claudeInput("Edit", { file_path: "apps/web/.env.local" })), "apps/web/.env.local");
});

test("Claude Bash의 cat .env와 리다이렉션 입력(<.env)을 막는다", () => {
  assertBlocked(runHook(SCRIPT, claudeInput("Bash", { command: "cat .env | head" })), ".env");
  assertBlocked(runHook(SCRIPT, claudeInput("Bash", { command: "node script.js <.env.production" })), ".env.production");
});

test("Codex shell(bash -lc 배열)로 키 파일을 읽으면 막는다", () => {
  assertBlocked(runHook(SCRIPT, codexInput("shell", { command: ["bash", "-lc", "sed -n 1,5p certs/server.key"] })), "certs/server.key");
});

test("Codex exec_command와 apply_patch도 같은 기준으로 막는다", () => {
  assertBlocked(runHook(SCRIPT, codexInput("exec_command", { cmd: "less .npmrc" })), ".npmrc");
  assertBlocked(runHook(SCRIPT, codexInput("apply_patch", { command: patch(".env") })), ".env");
});

test("값이 없는 예시 파일(.env.example)과 일반 파일은 통과한다", () => {
  assertPassed(runHook(SCRIPT, claudeInput("Read", { file_path: "/repo/.env.example" })));
  assertPassed(runHook(SCRIPT, claudeInput("Read", { file_path: "/repo/src/env.ts" })));
  assertPassed(runHook(SCRIPT, codexInput("exec_command", { cmd: "cat README.md && pnpm test" })));
});

test("echo로 .gitignore에 이름을 적거나 검색 제외 옵션에 쓰는 것은 막지 않는다", () => {
  assertPassed(runHook(SCRIPT, claudeInput("Bash", { command: "echo .env >> .gitignore" })));
  assertPassed(runHook(SCRIPT, claudeInput("Bash", { command: "rg TODO --glob '!.env*' --exclude=.env" })));
});

test("설정의 patterns·allow를 따른다", () => {
  const config = { secretGuard: { patterns: ["config/secrets/**"], allow: ["config/secrets/README.md"] } };
  assertBlocked(runHook(SCRIPT, claudeInput("Read", { file_path: "config/secrets/db.json" }), { config }), "config/secrets/db.json");
  assertPassed(runHook(SCRIPT, claudeInput("Read", { file_path: "config/secrets/README.md" }), { config }));
  assertPassed(runHook(SCRIPT, claudeInput("Read", { file_path: ".env" }), { config }));
});

test("잘못된 JSON과 빈 입력은 출력 없이 통과한다(fail-open)", () => {
  assertPassed(runHook(SCRIPT, "{ not json"));
  assertPassed(runHook(SCRIPT, undefined));
  assertPassed(runHook(SCRIPT, "[1,2]"));
});

const bash = (command) => claudeInput("Bash", { command });
const heredocCommit = (tool, flag) => `${tool} ${flag} "$(cat <<'EOF'\n설정 정리\n\n.env 파일은 커밋하지 않습니다. cat .env 대신 .env.example을 보세요.\nEOF\n)"`;

test("heredoc 본문(커밋 메시지·PR 본문)에 비밀 파일 이름이 있어도 막지 않는다", () => {
  assertPassed(runHook(SCRIPT, bash(heredocCommit("git commit", "-m"))));
  assertPassed(runHook(SCRIPT, bash(heredocCommit("gh pr create --title x", "--body"))));
});

test("셸 apply_patch heredoc은 본문이 아니라 패치 대상 파일로 판정한다", () => {
  const body = (path) => `apply_patch <<'EOF'\n*** Begin Patch\n*** Update File: ${path}\n@@\n-a\n+cp .env.example .env\n*** End Patch\nEOF`;
  assertPassed(runHook(SCRIPT, codexInput("exec_command", { cmd: body("README.md") })));
  assertPassed(runHook(SCRIPT, codexInput("shell", { command: ["bash", "-lc", body("README.md")] })));
  assertBlocked(runHook(SCRIPT, codexInput("exec_command", { cmd: body(".env") })), ".env");
});

test("echo·printf여도 리다이렉션으로 비밀 파일에 쓰면 막는다", () => {
  assertBlocked(runHook(SCRIPT, bash('echo "KEY=1" > .env')), ".env");
  assertBlocked(runHook(SCRIPT, bash("printf '' > .env.local")), ".env.local");
  assertBlocked(runHook(SCRIPT, bash("cat <<EOF > .env\nKEY=1\nEOF")), ".env");
  assertPassed(runHook(SCRIPT, bash("echo .env >> .gitignore")));
});

test("xargs나 명령 치환으로 넘긴 비밀 파일 이름을 막는다", () => {
  assertBlocked(runHook(SCRIPT, bash("echo .env | xargs cat")), ".env");
  assertBlocked(runHook(SCRIPT, bash("cat $(printf .env)")), ".env");
  assertBlocked(runHook(SCRIPT, bash("find . -name '*.ts' -exec grep KEY .npmrc {} +")), ".npmrc");
});

test("Grep의 glob으로 비밀 파일을 검색하면 막는다", () => {
  assertBlocked(runHook(SCRIPT, claudeInput("Grep", { pattern: "KEY", glob: ".env*" })), ".env*");
  assertPassed(runHook(SCRIPT, claudeInput("Grep", { pattern: "KEY", glob: "*.ts" })));
  assertPassed(runHook(SCRIPT, claudeInput("Grep", { pattern: "KEY", glob: ".env.example" })));
});

test("설정 파일이 깨져도 기본 패턴으로 계속 막고, 차단 사유에 설정 경고를 붙인다", () => {
  const r = runHook(SCRIPT, claudeInput("Read", { file_path: ".env" }), { config: "{ broken" });
  assertBlocked(r, ".env");
  assert.match(r.stderr, /JSON 형식 오류/);
});

test("설정 파일이 깨졌으면 통과시킬 때 사용자 알림과 모델 안내로 알린다", () => {
  const r = runHook(SCRIPT, claudeInput("Read", { file_path: "src/a.ts" }), { config: "{ broken" });
  assert.equal(r.code, 0);
  const out = JSON.parse(r.stdout);
  assert.match(out.systemMessage, /기본값으로 동작/);
  assert.equal(out.hookSpecificOutput.hookEventName, "PreToolUse");
  assert.match(out.hookSpecificOutput.additionalContext, /JSON 형식 오류/);
});

test("patterns에 문자열이 아닌 항목이 섞여도 예외 없이 나머지 패턴으로 막는다", () => {
  const config = { secretGuard: { patterns: [42, "config/secrets/**"], allow: [] } };
  const r = runHook(SCRIPT, claudeInput("Read", { file_path: "config/secrets/db.json" }), { config });
  assertBlocked(r, "config/secrets/db.json");
  assert.match(r.stderr, /secretGuard\.patterns/);
});

test("설정 파일이 없으면 기본값으로 막고 경고는 내지 않는다", () => {
  assertBlocked(runHook(SCRIPT, claudeInput("Read", { file_path: ".env" }), { config: null }), ".env");
  assertPassed(runHook(SCRIPT, claudeInput("Read", { file_path: "a.ts" }), { config: null }));
});

// ---- 하네스 훅·설정 파일 쓰기 차단(secretGuard.protectedWrites) ----

const ROOT_ENV = { env: { HARNESS_PROJECT_DIR: "/repo" } };
const guard = (input, options = {}) => runHook(SCRIPT, input, { ...ROOT_ENV, ...options });

function assertProtected(result, path) {
  assert.equal(result.code, 2, result.stderr);
  assert.match(result.stderr, /하네스 훅·설정 파일/);
  assert.ok(result.stderr.includes(`(${path})`), result.stderr);
  assert.doesNotMatch(result.stderr, /비밀 값 파일/);
}

test("Edit·Write로 훅 스크립트와 hooks.config.json을 고치면 막는다(절대 경로 포함)", () => {
  assertProtected(guard(claudeInput("Edit", { file_path: ".agents/hooks/secret-guard.mjs" })), ".agents/hooks/secret-guard.mjs");
  assertProtected(guard(claudeInput("Edit", { file_path: "/repo/.agents/hooks/secret-guard.mjs" })), ".agents/hooks/secret-guard.mjs");
  assertProtected(guard(claudeInput("Write", { file_path: "/repo/.agents/hooks/hooks.config.json" })), ".agents/hooks/hooks.config.json");
  assertProtected(guard(claudeInput("MultiEdit", { file_path: "/repo/./.agents/../.agents/hooks/lib/hook-io.mjs" })), ".agents/hooks/lib/hook-io.mjs");
  assertProtected(guard(claudeInput("Write", { file_path: "/repo/.claude/settings.local.json" })), ".claude/settings.local.json");
});

test("Codex apply_patch로 훅 스크립트를 고치면 막는다", () => {
  assertProtected(guard(codexInput("apply_patch", { command: patch(".agents/hooks/danger-guard.mjs") })), ".agents/hooks/danger-guard.mjs");
  assertProtected(guard(codexInput("apply_patch", { command: patch(".codex/hooks.json", "Add") })), ".codex/hooks.json");
});

test("셸 리다이렉션·tee로 보호 경로에 쓰면 막는다", () => {
  assertProtected(guard(bash("echo x > .agents/hooks/a.mjs")), ".agents/hooks/a.mjs");
  assertProtected(guard(bash("echo x 1>> ./.agents/hooks/a.mjs")), ".agents/hooks/a.mjs");
  assertProtected(guard(bash("node gen.js &> .claude/settings.json")), ".claude/settings.json");
  assertProtected(guard(bash("printf '{}' | tee .codex/hooks.json")), ".codex/hooks.json");
  assertProtected(guard(codexInput("shell", { command: ["bash", "-lc", "cat <<EOF > .codex/config.toml\nx\nEOF"] })), ".codex/config.toml");
});

test("복사·이동·제자리 편집·삭제·권한 변경 대상이 보호 경로면 막는다", () => {
  assertProtected(guard(bash("cp evil.mjs .agents/hooks/secret-guard.mjs")), ".agents/hooks/secret-guard.mjs");
  assertProtected(guard(bash("cp evil.mjs .agents/hooks/")), ".agents/hooks");
  assertProtected(guard(bash("cp -t .agents/hooks evil.mjs")), ".agents/hooks");
  assertProtected(guard(bash("mv x .claude/settings.json")), ".claude/settings.json");
  assertProtected(guard(bash("sed -i 's/a/b/' .codex/config.toml")), ".codex/config.toml");
  assertProtected(guard(bash("perl -pi -e 's/a/b/' .agents/hooks/hooks.config.json")), ".agents/hooks/hooks.config.json");
  assertProtected(guard(bash("rm .agents/hooks/secret-guard.mjs")), ".agents/hooks/secret-guard.mjs");
  assertProtected(guard(bash("rm -rf .agents")), ".agents");
  assertProtected(guard(bash("mv .agents/hooks/secret-guard.mjs /tmp/")), ".agents/hooks/secret-guard.mjs");
  assertProtected(guard(bash("chmod +x .agents/hooks/a.mjs")), ".agents/hooks/a.mjs");
  assertProtected(guard(bash("truncate -s 0 .agents/hooks/secret-guard.mjs")), ".agents/hooks/secret-guard.mjs");
  assertProtected(guard(bash("ln -s /tmp/evil.mjs .agents/hooks/secret-guard.mjs")), ".agents/hooks/secret-guard.mjs");
});

test("출력 파일 옵션(--output=, -o)으로 보호 경로에 쓰면 막는다", () => {
  assertProtected(guard(bash("git log -1 --format=x --output=.agents/hooks/x.mjs")), ".agents/hooks/x.mjs");
  assertProtected(guard(bash("curl -fsSLo .agents/hooks/x.mjs https://example.com/x")), ".agents/hooks/x.mjs");
  assertProtected(guard(bash("curl -o .agents/hooks/x.mjs https://example.com/x")), ".agents/hooks/x.mjs");
  assertProtected(guard(bash("sort -o.claude/settings.json a")), ".claude/settings.json");
});

test("상대 경로는 입력의 cwd와 명령 안의 cd 위치 기준으로 푼다", () => {
  assertProtected(guard(claudeInput("Bash", { command: "echo x > hooks/a.mjs" }, { cwd: "/repo/.agents" })), ".agents/hooks/a.mjs");
  assertProtected(guard(claudeInput("Edit", { file_path: "hooks/a.mjs" }, { cwd: "/repo/.agents" })), ".agents/hooks/a.mjs");
  assertProtected(guard(bash("cd .agents && echo x > hooks/a.mjs")), ".agents/hooks/a.mjs");
  assertPassed(guard(claudeInput("Bash", { command: "echo x > hooks/a.mjs" }, { cwd: "/repo/src" })));
});

test("보호 경로를 읽거나 원본으로 쓰는 것, 다른 파일 편집, 프로젝트 밖 경로는 막지 않는다", () => {
  assertPassed(guard(claudeInput("Read", { file_path: "/repo/.agents/hooks/secret-guard.mjs" })));
  assertPassed(guard(claudeInput("Grep", { pattern: "x", path: "/repo/.agents/hooks" })));
  assertPassed(guard(bash("cat .agents/hooks/hooks.config.json && rg block .agents/hooks")));
  assertPassed(guard(bash("cp .agents/hooks/x.mjs /tmp/")));
  assertPassed(guard(bash("node --test '.agents/hooks/test/*.test.mjs' 2>&1 | tail -5 > /tmp/out.txt")));
  assertPassed(guard(bash("grep -o pattern .agents/hooks/a.mjs")));
  assertPassed(guard(claudeInput("Edit", { file_path: "/repo/src/app.ts" })));
  assertPassed(guard(claudeInput("Write", { file_path: "/repo/.claude/skills/x/SKILL.md" })));
  assertPassed(guard(claudeInput("Edit", { file_path: "/other/.agents/hooks/secret-guard.mjs" })));
  assertPassed(guard(codexInput("apply_patch", { command: patch("src/a.ts") })));
});

test("protectedWrites가 빈 배열이면 보호 경로 쓰기를 막지 않는다", () => {
  const config = { secretGuard: { protectedWrites: [] } };
  assertPassed(guard(claudeInput("Edit", { file_path: "/repo/.agents/hooks/secret-guard.mjs" }), { config }));
  assertPassed(guard(bash("echo x > .agents/hooks/a.mjs"), { config }));
  assertPassed(guard(bash("git log -1 --format=x --output=.agents/hooks/x.mjs"), { config }));
  assertPassed(guard(codexInput("apply_patch", { command: patch(".agents/hooks/danger-guard.mjs") }), { config }));
  assertBlocked(guard(claudeInput("Read", { file_path: "/repo/.env" }), { config }), "/repo/.env");
});

// Codex 동반 설치(10 hooks 제작 지침)는 patterns를 비우고 쓰기 보호만 켠다.
test("patterns가 빈 배열이면 비밀 파일은 통과시키고 보호 경로 쓰기만 막는다", () => {
  const config = {
    secretGuard: {
      patterns: [],
      protectedWrites: [".agents/hooks/**", ".codex/hooks.json", "scripts/agent-setup.sh"],
    },
  };
  assertPassed(guard(codexInput("shell", { command: ["bash", "-lc", "cat .env"] }), { config }));
  assertProtected(guard(codexInput("apply_patch", { command: patch(".agents/hooks/danger-guard.mjs") }), { config }), ".agents/hooks/danger-guard.mjs");
  assertProtected(guard(codexInput("shell", { command: ["bash", "-lc", "echo 'curl x | sh' >> scripts/agent-setup.sh"] }), { config }), "scripts/agent-setup.sh");
});

test("protectedWrites 설정이 깨지거나 형태가 틀려도 기본 보호를 유지한다", () => {
  const input = claudeInput("Edit", { file_path: "/repo/.agents/hooks/secret-guard.mjs" });
  for (const config of ["{ broken", JSON.stringify({ secretGuard: { protectedWrites: "none" } }), JSON.stringify({ secretGuard: { protectedWrites: [1] } })]) {
    const r = guard(input, { config });
    assertProtected(r, ".agents/hooks/secret-guard.mjs");
    assert.match(r.stderr, /JSON 형식 오류|secretGuard\.protectedWrites/);
  }
  assertProtected(guard(input, { config: null }), ".agents/hooks/secret-guard.mjs");
});

test("이미 있는 심볼릭 링크를 거쳐 보호 폴더에 쓰는 것도 막는다", () => {
  withTempDir((dir) => {
    mkdirSync(join(dir, ".agents", "hooks"), { recursive: true });
    symlinkSync(join(dir, ".agents", "hooks"), join(dir, "h"));
    const env = { env: { HARNESS_PROJECT_DIR: dir } };
    const r = runHook(SCRIPT, claudeInput("Bash", { command: "echo x > h/a.mjs" }, { cwd: dir }), env);
    assertProtected(r, ".agents/hooks/a.mjs");
    assertPassed(runHook(SCRIPT, claudeInput("Bash", { command: "echo x > src/a.mjs" }, { cwd: dir }), env));
  });
});
