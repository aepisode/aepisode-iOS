import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { toolCall } from "../lib/hook-io.mjs";
import { commandSegments, parseShell } from "../lib/shell-command.mjs";
import { matchesGlob, loadConfig, readConfig, isUnset, splitCommand } from "../lib/config.mjs";
import { currentTurnToolCalls } from "../lib/transcript.mjs";
import { HOOKS_DIR, withTempDir, claudeInput, codexInput, patch, writeJsonl, claudeLog, codexLog } from "./helpers.mjs";

test("toolCall: Claude Bash는 shell로, command를 세그먼트로 나눈다", () => {
  const call = toolCall(claudeInput("Bash", { command: "cd app && FOO=1 pnpm test | tail" }));
  assert.equal(call.kind, "shell");
  assert.deepEqual(call.segments, [["cd", "app"], ["pnpm", "test"], ["tail"]]);
});

test("toolCall: Claude Read·Edit·Write는 file_path를 경로로 돌려준다", () => {
  const read = toolCall(claudeInput("Read", { file_path: "/repo/.env" }));
  assert.equal(read.kind, "read");
  assert.deepEqual(read.paths, ["/repo/.env"]);
  assert.deepEqual(toolCall(claudeInput("Grep", { pattern: "x", path: "config" })).paths, ["config"]);
  assert.deepEqual(toolCall(claudeInput("Write", { file_path: "a.ts", content: "" })).paths, ["a.ts"]);
  assert.equal(toolCall(claudeInput("Edit", { file_path: "a.ts" })).kind, "edit");
});

test("toolCall: Codex shell의 배열 명령(bash -lc)은 스크립트만 꺼낸다", () => {
  const call = toolCall(codexInput("shell", { command: ["bash", "-lc", "cat .env && ls"] }));
  assert.equal(call.command, "cat .env && ls");
  assert.deepEqual(call.segments, [["cat", ".env"], ["ls"]]);
});

test("toolCall: Codex exec_command의 cmd를 읽는다", () => {
  assert.equal(toolCall(codexInput("exec_command", { cmd: "git status" })).command, "git status");
});

test("toolCall: Codex apply_patch는 패치 헤더에서 경로를 꺼낸다(command·patch·문자열 입력)", () => {
  assert.deepEqual(toolCall(codexInput("apply_patch", { command: patch("src/a.ts") })).paths, ["src/a.ts"]);
  assert.deepEqual(toolCall(codexInput("apply_patch", { patch: patch("b.ts", "Add") })).paths, ["b.ts"]);
  assert.deepEqual(toolCall(codexInput("apply_patch", patch("c.ts", "Delete"))).paths, ["c.ts"]);
});

test("toolCall: 셸 안의 패치 적용은 shell이면서 대상 경로를 담는다", () => {
  const call = toolCall(codexInput("shell", { command: ["bash", "-lc", `apply_patch <<'EOF'\n${patch("x.ts")}\nEOF`] }));
  assert.equal(call.kind, "shell");
  assert.deepEqual(call.paths, ["x.ts"]);
});

test("toolCall: Codex exec(JS 원문)는 cmd 문자열을 셸 명령으로 꺼낸다", () => {
  const code = 'const r = await tools.exec_command({ cmd: "cat .env" });\nawait tools.exec_command({cmd: \'pnpm test\'});';
  const call = toolCall(codexInput("exec", code));
  assert.equal(call.kind, "shell");
  assert.deepEqual(call.segments, [["cat", ".env"], ["pnpm", "test"]]);
});

test("toolCall: Grep은 path와 함께 glob도 경로 후보로 담는다", () => {
  assert.deepEqual(toolCall(claudeInput("Grep", { pattern: "KEY", glob: ".env*" })).paths, [".env*"]);
  assert.deepEqual(toolCall(claudeInput("Grep", { pattern: "x", path: "src", glob: "*.ts" })).paths, ["src", "*.ts"]);
});

test("toolCall: 셸 호출은 파일 리다이렉션과 heredoc 본문을 shell에 담는다", () => {
  const call = toolCall(claudeInput("Bash", { command: "psql db <<'SQL' > out.txt 2>&1\nselect 1;\nSQL" }));
  assert.deepEqual(call.segments, [["psql", "db"]]);
  assert.deepEqual(call.shell.segments[0].input, ["select 1;"]);
  assert.deepEqual(call.shell.redirects, [{ op: ">", target: "out.txt" }]);
});

test("toolCall: 모르는 도구와 빈 입력은 other로 둔다", () => {
  assert.equal(toolCall(claudeInput("WebFetch", { url: "x" })).kind, "other");
  assert.equal(toolCall({}).kind, "other");
  assert.equal(toolCall(null).kind, "other");
});

test("commandSegments: bash -c 안쪽과 sudo·env 래퍼를 벗긴다", () => {
  assert.deepEqual(commandSegments('bash -c "sudo rm -rf dist; env A=1 git status"'), [
    ["rm", "-rf", "dist"],
    ["git", "status"],
  ]);
  assert.deepEqual(commandSegments(""), []);
  assert.deepEqual(commandSegments(undefined), []);
});

test("commandSegments: heredoc 본문은 명령으로 보지 않는다(git commit 메시지, apply_patch 본문)", () => {
  const commit = "git commit -m \"$(cat <<'EOF'\nfix: 정리\n\n.env 파일은 커밋하지 않습니다.\nrm -rf old\nEOF\n)\"";
  assert.deepEqual(commandSegments(commit), [["cat"], ["git", "commit", "-m", "$(…)"]]);
  const applyPatch = `apply_patch <<'EOF'\n${patch("README.md")}\n+cp .env.example .env\nEOF\npnpm test`;
  assert.deepEqual(commandSegments(applyPatch), [["apply_patch"], ["pnpm", "test"]]);
  assert.deepEqual(commandSegments("cat <<-END\n\trm -rf x\n\tEND\nls"), [["cat"], ["ls"]]);
});

test("commandSegments: 따옴표 안의 구분자와 주석은 자르지 않는다", () => {
  assert.deepEqual(commandSegments('git commit -m "fix; rm -rf old && (cache)"'), [["git", "commit", "-m", "fix; rm -rf old && (cache)"]]);
  assert.deepEqual(commandSegments("echo 'a | b' # rm -rf x"), [["echo", "a | b"]]);
  assert.deepEqual(commandSegments("ls \\\n  -la"), [["ls", "-la"]]);
});

test("commandSegments: 예약어(then, do, {, !)와 단일 & 뒤의 명령을 찾는다", () => {
  assert.deepEqual(commandSegments("if [ -d dist ]; then rm -rf dist; fi"), [["[", "-d", "dist", "]"], ["rm", "-rf", "dist"], ["fi"]]);
  assert.deepEqual(commandSegments('for d in a b; do rm -rf "$d"; done')[1], ["rm", "-rf", "$d"]);
  assert.deepEqual(commandSegments("{ npm install; }")[0], ["npm", "install"]);
  assert.deepEqual(commandSegments("! time npm test"), [["npm", "test"]]);
  assert.deepEqual(commandSegments("pnpm build & npm install"), [["pnpm", "build"], ["npm", "install"]]);
  assert.deepEqual(commandSegments("cmd 2>&1 | tee log &> all.log"), [["cmd"], ["tee", "log"]]);
});

test("commandSegments: 래퍼 뒤의 옵션과 timeout 시간을 건너뛴다", () => {
  assert.deepEqual(commandSegments("sudo -n rm -rf x"), [["rm", "-rf", "x"]]);
  assert.deepEqual(commandSegments("sudo -u root -- npm i"), [["npm", "i"]]);
  assert.deepEqual(commandSegments("env -u A B=1 npm i"), [["npm", "i"]]);
  assert.deepEqual(commandSegments("timeout -s KILL 10s npm i"), [["npm", "i"]]);
  assert.deepEqual(commandSegments("nice -n 5 nohup rm -rf a"), [["rm", "-rf", "a"]]);
  assert.deepEqual(commandSegments("command -v npm"), [["command", "-v", "npm"]]);
});

test("commandSegments: xargs·find -exec·eval·bash heredoc이 실행하는 명령을 세그먼트로 더한다", () => {
  assert.deepEqual(commandSegments("ls | xargs -I {} rm -rf {}"), [["ls"], ["xargs", "-I", "{}", "rm", "-rf", "{}"], ["rm", "-rf", "{}"]]);
  assert.deepEqual(commandSegments("find . -name tmp -exec rm -rf {} \\; -print").at(-1), ["rm", "-rf", "{}"]);
  assert.deepEqual(commandSegments("find . -execdir npm i ';'").at(-1), ["npm", "i"]);
  assert.deepEqual(commandSegments('eval "rm -rf x"'), [["rm", "-rf", "x"]]);
  assert.deepEqual(commandSegments("bash <<EOF\nrm -rf x\nEOF"), [["rm", "-rf", "x"], ["bash"]]);
});

test("parseShell: 명령 치환·프로세스 치환 안의 명령은 inSubstitution으로 표시한다", () => {
  const { segments } = parseShell("cat $(echo .env) `ls` <(cat a)");
  assert.deepEqual(
    segments.map((s) => [s.argv, s.inSubstitution]),
    [
      [["echo", ".env"], true],
      [["ls"], true],
      [["cat", "a"], true],
      [["cat", "$(…)", "$(…)", "$(…)"], false],
    ],
  );
  assert.deepEqual(commandSegments("echo $((1 + 2)) && ls"), [["echo", "$((…))"], ["ls"]]);
});

test("parseShell: 깊게 중첩된 명령 치환·괄호도 예외 없이 끝낸다", () => {
  for (const command of ["echo $(".repeat(5000), "(".repeat(20000) + "ls", '"$('.repeat(5000)]) {
    assert.doesNotThrow(() => parseShell(command));
  }
});

test("parseShell: 파일 리다이렉션 대상을 모으고 fd 복제는 뺀다", () => {
  assert.deepEqual(parseShell('echo "KEY=1" > .env 2>&1 <in.txt >>log 2> err').redirects, [
    { op: ">", target: ".env" },
    { op: "<", target: "in.txt" },
    { op: ">>", target: "log" },
    { op: ">", target: "err" },
  ]);
});

test("matchesGlob: 슬래시 없는 패턴은 파일 이름에, 있는 패턴은 경로 끝에 맞춘다", () => {
  assert.ok(matchesGlob("/repo/apps/web/.env.local", ".env.*"));
  assert.ok(matchesGlob(".env", ".env"));
  assert.ok(!matchesGlob(".envrc", ".env"));
  assert.ok(matchesGlob("certs/server.pem", "*.pem"));
  assert.ok(matchesGlob("/repo/config/secrets/db.json", "config/secrets/**"));
  assert.ok(!matchesGlob("/repo/other/secrets/db.json", "config/secrets/**"));
  assert.ok(matchesGlob("C:\\repo\\.env", ".env"));
});

test("matchesGlob anchored: 슬래시 있는 패턴을 경로 전체에 맞춘다", () => {
  assert.ok(matchesGlob(".agents/hooks/lib/a.mjs", ".agents/hooks/**", { anchored: true }));
  assert.ok(matchesGlob(".claude/settings.json", "./.claude/settings.json", { anchored: true }));
  assert.ok(!matchesGlob("packages/x/.agents/hooks/a.mjs", ".agents/hooks/**", { anchored: true }));
  assert.ok(matchesGlob("packages/x/.agents/hooks/a.mjs", ".agents/hooks/**"));
  assert.ok(matchesGlob("src/.env", ".env", { anchored: true }));
});

function readConfigFrom(content) {
  return withTempDir((dir) => {
    const path = join(dir, "c.json");
    if (content !== undefined) writeFileSync(path, content);
    process.env.HARNESS_HOOKS_CONFIG = path;
    try {
      return readConfig();
    } finally {
      delete process.env.HARNESS_HOOKS_CONFIG;
    }
  });
}

test("readConfig: 설정 파일이 없으면 경고 없이 기본값을 쓴다", () => {
  const { config, warnings } = readConfigFrom(undefined);
  assert.deepEqual(warnings, []);
  assert.equal(config.dangerGuard.mode, "warn");
});

test("readConfig: JSON이 깨졌거나 객체가 아니면 기본값을 쓰고 파일 단위 경고를 낸다", () => {
  for (const [content, reason] of [["{ not json", /JSON 형식 오류/], ["[1, 2]", /JSON 객체가 아닙니다/]]) {
    const { config, warnings } = readConfigFrom(content);
    assert.equal(config.dangerGuard.mode, "warn");
    assert.ok(config.secretGuard.patterns.includes(".env*"));
    assert.equal(warnings.length, 1);
    assert.equal(warnings[0].section, null);
    assert.match(warnings[0].message, reason);
    assert.match(warnings[0].message, /기본값으로 동작/);
  }
});

test("readConfig: 형태가 틀린 항목은 버리거나 기본값으로 바꾸고 섹션 경고를 낸다", () => {
  const { config, warnings } = readConfigFrom(
    JSON.stringify({
      secretGuard: { patterns: [".env*", 42, null, "config/secrets/**"], allow: "x" },
      dangerGuard: "block",
      toolGuard: { packageManager: 1 },
      stopCheck: { verifyCommands: [1, 2] },
      sessionContext: { setupTimeoutSec: "60" },
    }),
  );
  assert.deepEqual(config.secretGuard.patterns, [".env*", "config/secrets/**"]);
  assert.ok(config.secretGuard.allow.includes(".env.example"));
  assert.equal(config.dangerGuard.mode, "warn");
  assert.equal(config.toolGuard.packageManager, "");
  assert.deepEqual(config.stopCheck.verifyCommands, []);
  assert.equal(config.sessionContext.setupTimeoutSec, 120);
  assert.deepEqual(
    warnings.map((w) => w.section),
    ["secretGuard", "secretGuard", "dangerGuard", "sessionContext", "stopCheck", "toolGuard"],
  );
  assert.match(warnings[0].message, /secretGuard\.patterns: 문자열이 아닌 항목 2개를 버렸습니다/);
});

test("readConfig: 기본값에 없는 섹션과 항목(팀 고유 훅 설정)은 그대로 넘기고, loadConfig는 설정만 돌려준다", () => {
  const content = JSON.stringify({ migrationGuard: { dirs: ["migrations"] }, dangerGuard: { mode: "block", note: "x" } });
  const { config, warnings } = readConfigFrom(content);
  assert.deepEqual(warnings, []);
  assert.deepEqual(config.migrationGuard, { dirs: ["migrations"] });
  assert.equal(config.dangerGuard.note, "x");
  withTempDir((dir) => {
    const path = join(dir, "c.json");
    writeFileSync(path, content);
    process.env.HARNESS_HOOKS_CONFIG = path;
    try {
      assert.equal(loadConfig().dangerGuard.mode, "block");
    } finally {
      delete process.env.HARNESS_HOOKS_CONFIG;
    }
  });
});

test("loadConfig: 섹션 안에서 파일 값이 기본값을 덮는다", () => {
  withTempDir((dir) => {
    const path = join(dir, "c.json");
    writeFileSync(path, JSON.stringify({ dangerGuard: { mode: "block" } }));
    process.env.HARNESS_HOOKS_CONFIG = path;
    try {
      const config = loadConfig();
      assert.equal(config.dangerGuard.mode, "block");
      assert.deepEqual(config.dangerGuard.extraPatterns, []);
    } finally {
      delete process.env.HARNESS_HOOKS_CONFIG;
    }
  });
});

test("hooks.config.json은 JSON 객체이고, 있는 섹션은 객체다", () => {
  const config = JSON.parse(readFileSync(join(HOOKS_DIR, "hooks.config.json"), "utf8"));
  assert.equal(typeof config, "object");
  assert.ok(!Array.isArray(config));
  for (const [section, values] of Object.entries(config)) assert.equal(typeof values, "object", section);
});

test("isUnset·splitCommand: 채우지 않은 자리와 빈 값은 설정 안 됨으로 본다", () => {
  assert.ok(isUnset("{{" + "hooks.formatter}}"));
  assert.ok(isUnset("  "));
  assert.ok(!isUnset("pnpm prettier --write"));
  assert.deepEqual(splitCommand("pnpm  prettier --write"), ["pnpm", "prettier", "--write"]);
  assert.deepEqual(splitCommand("{{" + "hooks.formatter}}"), []);
});

test("currentTurnToolCalls: Claude 기록에서 마지막 사용자 입력 이후 호출만 돌려준다(도구 결과는 턴 경계가 아님)", () => {
  withTempDir((dir) => {
    const path = writeJsonl(join(dir, "c.jsonl"), [
      claudeLog.user(),
      claudeLog.tool("Bash", { command: "old" }),
      claudeLog.user(),
      claudeLog.tool("Edit", { file_path: "a.ts" }),
      claudeLog.result(),
      claudeLog.tool("Bash", { command: "pnpm test" }),
    ]);
    assert.deepEqual(
      currentTurnToolCalls(path).map((c) => c.tool_name),
      ["Edit", "Bash"],
    );
  });
});

test("currentTurnToolCalls: Codex 기록의 function_call·custom_tool_call을 읽고, 깨진 줄은 건너뛴다", () => {
  withTempDir((dir) => {
    const path = join(dir, "x.jsonl");
    writeFileSync(
      path,
      [codexLog.user(), codexLog.custom("apply_patch", patch("a.ts")), codexLog.fn("exec_command", { cmd: "pnpm test" })]
        .map((e) => JSON.stringify(e))
        .join("\n") + "\n{broken\n",
    );
    const calls = currentTurnToolCalls(path);
    assert.deepEqual(calls.map((c) => c.tool_name), ["apply_patch", "exec_command"]);
    assert.equal(calls[1].tool_input.cmd, "pnpm test");
  });
});

test("currentTurnToolCalls: 기록이 없거나 경로가 아니면 빈 배열", () => {
  assert.deepEqual(currentTurnToolCalls("/no/such/file.jsonl"), []);
  assert.deepEqual(currentTurnToolCalls(undefined), []);
  assert.deepEqual(currentTurnToolCalls("/x/rollout.jsonl.zst"), []);
});
