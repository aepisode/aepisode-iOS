// Claude Code와 Codex의 세션 기록(JSONL)에서 현재 턴(마지막 사용자 입력 이후)의 도구 호출을 꺼낸다.
// 기록 형식은 공개 계약이 아니므로 모르는 줄은 건너뛰고, 읽을 수 없으면 빈 목록을 돌려준다.
//
// 알려진 한계
// - 압축된 Codex 기록(.zst)은 읽지 않는다(빈 목록).
// - Codex 코드 실행 도구(exec)의 JS 원문은 호출 하나로 본다. 그 안의 하위 호출 순서는 구분하지 않는다.

import { readFileSync } from "node:fs";

function parseMaybe(value) {
  if (typeof value !== "string") return value ?? {};
  try {
    return JSON.parse(value);
  } catch {
    return value;
  }
}

/** 기록 한 줄을 { kind: "user" } 또는 { kind: "tool", tool_name, tool_input } 목록으로 바꾼다. */
function eventsOf(entry) {
  const p = entry.payload;
  if (p && typeof p === "object") {
    if (p.type === "message" && p.role === "user") return [{ kind: "user" }];
    if (p.type === "function_call" || p.type === "custom_tool_call") {
      const input = parseMaybe(p.arguments ?? p.input);
      return [{ kind: "tool", tool_name: p.name, tool_input: typeof input === "string" ? { command: input } : input }];
    }
    if (p.type === "local_shell_call") return [{ kind: "tool", tool_name: "local_shell", tool_input: p.action ?? {} }];
    return [];
  }
  const content = entry.message?.content;
  if (entry.type === "user" && !entry.isMeta) {
    // 도구 결과도 user 메시지로 기록되므로 사용자 입력과 구분한다.
    if (Array.isArray(content) && content.some((b) => b?.type === "tool_result")) return [];
    return typeof content === "string" || Array.isArray(content) ? [{ kind: "user" }] : [];
  }
  if (entry.type === "assistant" && Array.isArray(content)) {
    return content
      .filter((b) => b?.type === "tool_use")
      .map((b) => ({ kind: "tool", tool_name: b.name, tool_input: b.input ?? {} }));
  }
  return [];
}

/** 현재 턴의 도구 호출 목록(훅 입력과 같은 tool_name·tool_input 모양). 기록이 없거나 읽을 수 없으면 빈 배열. */
export function currentTurnToolCalls(transcriptPath) {
  if (typeof transcriptPath !== "string" || !transcriptPath || transcriptPath.endsWith(".zst")) return [];
  let text;
  try {
    text = readFileSync(transcriptPath, "utf8");
  } catch {
    return [];
  }
  let turn = [];
  for (const line of text.split("\n")) {
    if (!line.trim()) continue;
    let entry;
    try {
      entry = JSON.parse(line);
    } catch {
      continue;
    }
    for (const event of eventsOf(entry)) {
      if (event.kind === "user") turn = [];
      else turn.push(event);
    }
  }
  return turn;
}
