// 훅 스크립트 공통 입출력: stdin JSON 읽기, Claude Code·Codex 도구 호출 정규화, 경고·차단 응답.
//
// 응답 규약(두 도구 공통으로 쓰는 형식만 쓴다)
// - 차단: 사유를 stderr에 쓰고 종료 코드 2. PreToolUse에서 도구 실행을 막고 사유가 모델에 전달된다.
// - 모델에 안내 추가: stdout에 {"hookSpecificOutput":{"hookEventName", "additionalContext"}}. PreToolUse·SessionStart.
// - 사용자에게 알림: stdout에 {"systemMessage"}. Stop.
// stdout에는 JSON 객체 하나만 써야 하므로 addContext·notifyUser는 모아 두었다가 runHook이 끝날 때 한 번에 쓴다.
// hooks.config.json에 문제가 있으면 기본값으로 계속 판정하면서 사용자 알림과 모델 안내(차단 시에는 stderr)로 알린다.
// 그 밖의 내부 오류는 작업을 막지 않도록(fail-open) 종료 코드 0으로 끝내고 사용자 알림만 남긴다.

import { realpathSync } from "node:fs";
import { pathToFileURL } from "node:url";
import { parseShell, baseName } from "./shell-command.mjs";
import { readConfig } from "./config.mjs";

// Claude Code: Bash. Codex: shell·exec_command(버전에 따라 다름), local_shell.
const SHELL_TOOLS = new Set(["Bash", "shell", "exec_command", "local_shell"]);
// Claude Code: Edit·MultiEdit·Write·NotebookEdit. Codex: apply_patch(Edit·Write 별칭으로 올 수도 있음).
const EDIT_TOOLS = new Set(["Edit", "MultiEdit", "Write", "NotebookEdit", "apply_patch"]);
// Claude Code 전용. Codex는 파일을 셸 명령(cat, sed 등)으로 읽는다.
const READ_TOOLS = new Set(["Read", "Grep", "Glob"]);

// Codex 코드 실행 도구. 입력이 JS 원문이고 그 안에서 `tools.exec_command({ cmd: "..." })`처럼 하위 도구를 부른다.
// 훅 입력으로 어떤 모양이 오는지는 확인하지 못해, 원문에서 명령 문자열과 패치를 찾아 셸 호출처럼 다룬다.
const CODE_TOOLS = new Set(["exec"]);
const JS_CMD_PROPERTY = /\b(?:cmd|command)\s*:\s*(["'`])((?:\\.|(?!\1)[^\\])*)\1/gs;

const PATCH_FILE_LINE = /^\*\*\* (?:Update File|Add File|Delete File|Move to): (.+)$/gm;

function unescapeJs(text) {
  return text.replace(/\\(.)/gs, (_, c) => ({ n: "\n", t: "\t" })[c] ?? c);
}

function codeToolText(toolInput) {
  if (typeof toolInput === "string") return toolInput;
  return [toolInput?.code, toolInput?.input, toolInput?.command].filter((v) => typeof v === "string").join("\n");
}

/** stdin 전체를 JSON으로 읽는다. 비었거나 JSON 객체가 아니면 null. */
export async function readHookInput(stream = process.stdin) {
  let raw = "";
  stream.setEncoding("utf8");
  for await (const chunk of stream) raw += chunk;
  try {
    const parsed = JSON.parse(raw);
    return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : null;
  } catch {
    return null;
  }
}

/** 도구 입력에서 셸 명령 문자열을 꺼낸다. `command`·`cmd`의 문자열과 배열(`["bash","-lc","..."]`)을 모두 다룬다. */
function extractCommand(toolInput) {
  if (typeof toolInput === "string") return toolInput;
  const cmd = toolInput?.command ?? toolInput?.cmd ?? "";
  if (!Array.isArray(cmd)) return String(cmd);
  const [shell, flag, script] = cmd.map(String);
  if (cmd.length === 3 && ["bash", "sh", "zsh"].includes(baseName(shell)) && /^-\w*c$/.test(flag)) return script;
  return cmd.join(" ");
}

/** 패치 본문(`*** Update File: 경로`)이 든 텍스트에서 파일 경로를 꺼낸다. */
function patchPaths(text) {
  return [...String(text).matchAll(PATCH_FILE_LINE)].map((m) => m[1].trim());
}

function patchText(toolInput) {
  if (typeof toolInput === "string") return toolInput;
  return [toolInput?.patch, toolInput?.input, toolInput?.command].filter((v) => typeof v === "string").join("\n");
}

function mergeShell(commands) {
  const shell = { segments: [], redirects: [] };
  for (const command of commands) {
    const parsed = parseShell(command);
    shell.segments.push(...parsed.segments);
    shell.redirects.push(...parsed.redirects);
  }
  return shell;
}

/**
 * 훅 입력의 도구 호출을 도구와 무관한 형태로 바꾼다.
 * - kind: "shell" | "edit" | "read" | "other"
 * - command: 셸 명령 원문(shell일 때), segments: 실행되는 명령마다 래퍼를 벗긴 토큰 목록(argv)
 * - shell: 셸 해석 전체(`parseShell` 결과). 세그먼트별 heredoc 본문(input)과 파일 리다이렉션(redirects)을 담는다.
 * - paths: 도구가 읽거나 고치는 파일 경로(입력에 적힌 그대로. 상대 경로면 cwd 기준). Grep은 glob도 담는다.
 * 셸 안에서 패치를 적용하는 호출(`apply_patch <<EOF`)은 shell이면서 paths에 패치 대상 파일을 담는다.
 */
export function toolCall(input) {
  const name = String(input?.tool_name ?? "");
  const toolInput = input?.tool_input ?? {};
  const call = {
    name,
    kind: "other",
    command: "",
    segments: [],
    shell: { segments: [], redirects: [] },
    paths: [],
    cwd: input?.cwd ?? process.cwd(),
  };
  if (SHELL_TOOLS.has(name)) {
    call.kind = "shell";
    call.command = extractCommand(toolInput);
    call.shell = mergeShell([call.command]);
    call.paths = patchPaths(call.command);
  } else if (CODE_TOOLS.has(name)) {
    const code = codeToolText(toolInput);
    const commands = [...code.matchAll(JS_CMD_PROPERTY)].map((m) => unescapeJs(m[2]));
    call.kind = "shell";
    call.command = commands.join("\n");
    call.shell = mergeShell(commands);
    call.paths = patchPaths(unescapeJs(code));
  } else if (EDIT_TOOLS.has(name)) {
    call.kind = "edit";
    const direct = toolInput?.file_path ?? toolInput?.notebook_path;
    call.paths = typeof direct === "string" ? [direct] : patchPaths(patchText(toolInput));
  } else if (READ_TOOLS.has(name)) {
    call.kind = "read";
    const target = toolInput?.file_path ?? toolInput?.path;
    if (typeof target === "string") call.paths.push(target);
    if (name === "Grep" && typeof toolInput?.glob === "string") call.paths.push(toolInput.glob);
  }
  call.segments = call.shell.segments.map((segment) => segment.argv);
  return call;
}

// runHook이 끝날 때 stdout에 한 번에 쓸 출력.
const pending = { event: "", context: [], user: [], config: [] };
// hookSpecificOutput.additionalContext를 받는 이벤트.
const CONTEXT_EVENTS = new Set(["PreToolUse", "SessionStart"]);

/** 도구 실행을 막는다. 사유는 stderr로 나가 모델에 전달된다. */
export function block(reason) {
  process.stderr.write(`${reason}\n`);
  process.exitCode = 2;
}

/** 모델 컨텍스트에 안내를 덧붙인다. userMessage를 주면 사용자 화면 알림도 함께 띄운다. 막지 않는다. runHook 안에서만 출력된다. */
export function addContext(hookEventName, text, userMessage) {
  pending.event = hookEventName;
  pending.context.push(text);
  if (userMessage) pending.user.push(userMessage);
}

/** 사용자 화면에 알림을 띄운다. 막지 않는다. runHook 안에서만 출력된다. */
export function notifyUser(text) {
  pending.user.push(text);
}

// 차단했으면 설정 경고를 차단 사유 뒤(stderr)에 붙인다. 종료 코드 2에서는 Claude Code와 Codex 모두 stderr를 차단 사유로 쓴다.
function flushOutput(eventName) {
  if (process.exitCode === 2) {
    if (pending.config.length > 0) process.stderr.write(`${pending.config.join("\n")}\n`);
    return;
  }
  const event = pending.event || eventName;
  const context = [...pending.context, ...(CONTEXT_EVENTS.has(event) ? pending.config : [])];
  const user = [...pending.config, ...pending.user];
  const output = {};
  if (context.length > 0) output.hookSpecificOutput = { hookEventName: event, additionalContext: context.join("\n\n") };
  if (user.length > 0) output.systemMessage = user.join("\n");
  if (Object.keys(output).length > 0) process.stdout.write(JSON.stringify(output));
}

/** 이 모듈을 import한 스크립트가 직접 실행됐는지. 테스트에서 import할 때는 main을 돌리지 않기 위해 쓴다. */
export function isDirectRun(importMetaUrl) {
  try {
    return importMetaUrl === pathToFileURL(realpathSync(process.argv[1])).href;
  } catch {
    return false;
  }
}

/**
 * 훅 진입점. 입력과 설정(readConfig)을 읽어 handler(input, config)를 부른다. 차단은 handler가 block()으로만 한다.
 * - 입력이 JSON 객체가 아니면 handler를 부르지 않고 아무것도 출력하지 않는다.
 * - 설정 경고는 파일 단위 경고와 configSection 섹션의 경고만 알린다. configSection이 없으면 모든 경고를 알린다.
 * - handler가 예외를 던지면 종료 코드 0으로 끝내고(fail-open) 사용자 알림을 남긴다.
 */
export async function runHook(handler, { configSection } = {}) {
  let input = null;
  try {
    input = await readHookInput();
    if (!input) return;
    const { config, warnings } = readConfig();
    for (const w of warnings) if (!configSection || !w.section || w.section === configSection) pending.config.push(w.message);
    await handler(input, config);
  } catch (error) {
    const message = `[hook] 내부 오류로 점검을 건너뜁니다: ${error?.message ?? error}`;
    process.stderr.write(`${message}\n`);
    process.exitCode = 0;
    pending.user.push(message);
  } finally {
    flushOutput(input?.hook_event_name);
  }
}
