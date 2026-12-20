// 훅 스크립트를 실제 프로세스로 실행하는 도우미와 Claude Code·Codex 입력 픽스처.
import { mkdtempSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

export const HOOKS_DIR = join(dirname(fileURLToPath(import.meta.url)), "..");

/** 임시 폴더를 만들어 fn에 넘기고 끝나면 지운다. */
export function withTempDir(fn) {
  const dir = mkdtempSync(join(tmpdir(), "harness-hooks-test-"));
  try {
    return fn(dir);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

/**
 * 훅을 실행한다. input이 문자열이면 그대로(잘못된 JSON 시험용), 객체면 JSON으로 stdin에 넣는다.
 * config를 주면 임시 설정 파일을 만들어 HARNESS_HOOKS_CONFIG로 넘긴다. 실제 설정 파일과 섞이지 않게 하기 위해서다.
 * config가 문자열이면 파일 내용으로 그대로 쓰고(깨진 설정 시험용), null이면 설정 파일을 만들지 않는다.
 */
export function runHook(script, input, { config = {}, env = {} } = {}) {
  return withTempDir((dir) => {
    const configPath = join(dir, "hooks.config.json");
    if (config !== null) writeFileSync(configPath, typeof config === "string" ? config : JSON.stringify(config));
    const r = spawnSync(process.execPath, [join(HOOKS_DIR, script)], {
      input: typeof input === "string" ? input : input === undefined ? "" : JSON.stringify(input),
      env: { ...process.env, CLAUDE_PROJECT_DIR: "", HARNESS_HOOKS_CONFIG: configPath, ...env },
      encoding: "utf8",
      timeout: 10000,
    });
    return { code: r.status, stdout: r.stdout, stderr: r.stderr };
  });
}

/** Claude Code PreToolUse·PostToolUse 입력. */
export function claudeInput(tool_name, tool_input, extra = {}) {
  return { session_id: "s1", hook_event_name: "PreToolUse", cwd: "/repo", tool_name, tool_input, ...extra };
}

/** Codex PreToolUse·PostToolUse 입력. Codex는 turn_id를 붙이고 tool_input을 중첩해 보낸다. */
export function codexInput(tool_name, tool_input, extra = {}) {
  return { session_id: "s1", turn_id: "t1", hook_event_name: "PreToolUse", cwd: "/repo", tool_name, tool_input, ...extra };
}

export function patch(path, kind = "Update") {
  return `*** Begin Patch\n*** ${kind} File: ${path}\n@@\n-a\n+b\n*** End Patch`;
}

/** 세션 기록(JSONL) 줄 픽스처. */
export const claudeLog = {
  user: (text = "요청") => ({ type: "user", message: { role: "user", content: text } }),
  tool: (name, input) => ({ type: "assistant", message: { role: "assistant", content: [{ type: "tool_use", id: "t", name, input }] } }),
  result: () => ({ type: "user", message: { role: "user", content: [{ type: "tool_result", tool_use_id: "t", content: "ok" }] } }),
};

export const codexLog = {
  user: () => ({ type: "response_item", payload: { type: "message", role: "user", content: [{ type: "input_text", text: "요청" }] } }),
  fn: (name, args) => ({ type: "response_item", payload: { type: "function_call", name, arguments: JSON.stringify(args) } }),
  custom: (name, input) => ({ type: "response_item", payload: { type: "custom_tool_call", name, input } }),
};

export function writeJsonl(path, entries) {
  writeFileSync(path, entries.map((e) => JSON.stringify(e)).join("\n") + "\n");
  return path;
}
