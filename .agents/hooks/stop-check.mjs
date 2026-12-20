#!/usr/bin/env node
// Stop 훅(경고 전용): 이번 턴에 코드 파일을 고친 뒤 팀 검증 명령(stopCheck.verifyCommands)을 실행한 기록이 없으면
// 사용자 화면에 경고만 띄운다. 종료를 막지 않는다. 차단형 Stop 훅은 오탐일 때 에이전트를 멈추지 못하게 만들기 때문이다.
// verifyCommands가 비어 있거나 세션 기록을 읽을 수 없으면 아무것도 하지 않는다.
//
// 알려진 한계: 주 세션 기록만 읽으므로 하위 에이전트가 한 수정·검증은 보지 않는다.
// 검증 여부는 명령 원문에 verifyCommands 중 하나가 들어 있는지로만 본다(`pnpm test`는 `pnpm test -- foo`도 인정).

import { extname } from "node:path";
import { runHook, toolCall, notifyUser, isDirectRun } from "./lib/hook-io.mjs";
import { isUnset } from "./lib/config.mjs";
import { currentTurnToolCalls } from "./lib/transcript.mjs";

function normalizeSpaces(text) {
  return String(text).replace(/\s+/g, " ").trim();
}

function codePaths(call, codeExtensions) {
  const wanted = codeExtensions.map((e) => (e.startsWith(".") ? e : `.${e}`).toLowerCase());
  return call.paths.filter((p) => wanted.includes(extname(p).toLowerCase()));
}

/** 현재 턴 도구 호출 목록(transcript 결과)을 보고 경고 문구를, 경고할 것이 없으면 null을 돌려준다. */
export function verifyWarning(toolCalls, { verifyCommands = [], codeExtensions = [] }) {
  const commands = verifyCommands.filter((c) => !isUnset(c)).map(normalizeSpaces);
  if (commands.length === 0) return null;
  const calls = toolCalls.map((c) => toolCall(c));
  const lastEdit = calls.findLastIndex((c) => codePaths(c, codeExtensions).length > 0);
  if (lastEdit < 0) return null;
  // 패치와 검증을 한 번에 실행한 셸·exec 호출(`apply_patch ... && pnpm test`)도 인정하려고 마지막 수정 호출부터 본다.
  const verified = calls
    .slice(lastEdit)
    .some((c) => c.kind === "shell" && commands.some((v) => normalizeSpaces(c.command).includes(v)));
  if (verified) return null;
  const files = new Set(calls.flatMap((c) => codePaths(c, codeExtensions)));
  return `마무리 점검: 코드 파일 ${files.size}개를 고친 뒤 검증 명령(${commands.join(", ")})을 실행한 기록이 없습니다.`;
}

if (isDirectRun(import.meta.url)) {
  runHook(
    (input, config) => {
      const message = verifyWarning(currentTurnToolCalls(input.transcript_path), config.stopCheck);
      if (message) notifyUser(message);
    },
    { configSection: "stopCheck" },
  );
}
