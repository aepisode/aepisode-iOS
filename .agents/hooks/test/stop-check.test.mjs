import { test } from "node:test";
import assert from "node:assert/strict";
import { join } from "node:path";
import { runHook, withTempDir, writeJsonl, claudeLog, codexLog, patch } from "./helpers.mjs";

const SCRIPT = "stop-check.mjs";
const config = { stopCheck: { verifyCommands: ["pnpm test", "pnpm typecheck"] } };

function runStop(entries, options = { config }) {
  return withTempDir((dir) => {
    const transcript_path = writeJsonl(join(dir, "t.jsonl"), entries);
    return runHook(SCRIPT, { session_id: "s1", hook_event_name: "Stop", transcript_path }, options);
  });
}

test("Claude: 코드 파일을 고친 뒤 검증 명령이 없으면 사용자 알림만 띄운다(막지 않음)", () => {
  const r = runStop([claudeLog.user(), claudeLog.tool("Edit", { file_path: "src/a.ts" }), claudeLog.result()]);
  assert.equal(r.code, 0);
  assert.match(JSON.parse(r.stdout).systemMessage, /코드 파일 1개/);
});

test("Claude: 고친 뒤 검증 명령을 실행했으면 조용히 끝낸다(공백 차이·추가 인자 허용)", () => {
  const r = runStop([
    claudeLog.user(),
    claudeLog.tool("Edit", { file_path: "src/a.ts" }),
    claudeLog.tool("Bash", { command: "pnpm  test -- src/a.test.ts" }),
  ]);
  assert.equal(r.stdout, "");
});

test("검증이 마지막 수정보다 앞에만 있으면 경고한다", () => {
  const r = runStop([
    claudeLog.user(),
    claudeLog.tool("Bash", { command: "pnpm test" }),
    claudeLog.tool("Write", { file_path: "src/b.tsx" }),
  ]);
  assert.match(r.stdout, /마무리 점검/);
});

test("코드가 아닌 파일만 고쳤거나 이전 턴에서 고쳤으면 경고하지 않는다", () => {
  assert.equal(runStop([claudeLog.user(), claudeLog.tool("Edit", { file_path: "README.md" })]).stdout, "");
  assert.equal(
    runStop([claudeLog.user(), claudeLog.tool("Edit", { file_path: "a.ts" }), claudeLog.user("다음 요청")]).stdout,
    "",
  );
});

test("Codex: apply_patch 뒤 exec_command로 검증했으면 조용하고, 없으면 경고한다", () => {
  const edited = [codexLog.user(), codexLog.custom("apply_patch", patch("src/a.ts"))];
  assert.equal(runStop([...edited, codexLog.fn("exec_command", { cmd: "pnpm typecheck" })]).stdout, "");
  assert.match(runStop([...edited, codexLog.fn("shell", { command: ["bash", "-lc", "git status"] })]).stdout, /마무리 점검/);
});

test("Codex: 코드 실행 도구(exec) 안의 패치와 검증 명령도 읽는다", () => {
  const code = `await tools.apply_patch(${JSON.stringify(patch("src/a.ts"))});\nawait tools.exec_command({ cmd: "pnpm test" });`;
  assert.equal(runStop([codexLog.user(), codexLog.custom("exec", code)]).stdout, "");
});

test("verifyCommands가 비었거나 채우지 않은 자리면 아무것도 하지 않는다", () => {
  const entries = [claudeLog.user(), claudeLog.tool("Edit", { file_path: "a.ts" })];
  assert.equal(runStop(entries, { config: { stopCheck: { verifyCommands: [] } } }).stdout, "");
  assert.equal(runStop(entries, { config: { stopCheck: { verifyCommands: ["{{" + "commands.test}}"] } } }).stdout, "");
});

test("세션 기록이 없거나 입력이 JSON이 아니면 출력 없이 통과한다", () => {
  const missing = runHook(SCRIPT, { hook_event_name: "Stop", transcript_path: "/no/such.jsonl" }, { config });
  assert.equal(missing.code, 0);
  assert.equal(missing.stdout, "");
  assert.equal(runHook(SCRIPT, "{bad", { config }).code, 0);
});

test("설정 파일이 깨졌으면 Stop에서는 사용자 알림(systemMessage)으로만 알린다", () => {
  const r = runStop([claudeLog.user()], { config: "{ broken" });
  assert.equal(r.code, 0);
  const out = JSON.parse(r.stdout);
  assert.match(out.systemMessage, /JSON 형식 오류/);
  assert.equal(out.hookSpecificOutput, undefined);
});
