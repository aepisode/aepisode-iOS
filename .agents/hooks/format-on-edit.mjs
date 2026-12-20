#!/usr/bin/env node
// 수정한 파일에 팀 포매터(formatOnEdit.command)를 실행한다. 막지 않는다.
// - PostToolUse에 등록하면: 방금 수정 도구가 고친 파일만 포맷한다.
// - Stop에 등록하면: 작업 트리에서 바뀐 파일(git diff + 추적하지 않는 새 파일)을 한 번에 포맷한다.
// formatOnEdit.extensions가 있으면 그 확장자만 포맷한다. command가 비어 있거나 채우지 않은 자리면 아무것도 하지 않는다.
// 포매터는 셸을 거치지 않고 프로젝트 루트에서 `<command> <파일...>`로 실행한다. 실패해도 경고만 stderr에 남긴다.

import { existsSync } from "node:fs";
import { resolve, extname } from "node:path";
import { spawnSync } from "node:child_process";
import { runHook, toolCall, isDirectRun } from "./lib/hook-io.mjs";
import { projectRoot, splitCommand } from "./lib/config.mjs";

const FORMAT_TIMEOUT_MS = 60_000;

function changedFilesFromGit(root) {
  const run = (args) => spawnSync("git", args, { cwd: root, encoding: "utf8" });
  const tracked = run(["diff", "--name-only", "--diff-filter=ACMR", "HEAD"]);
  const untracked = run(["ls-files", "--others", "--exclude-standard"]);
  return [tracked, untracked].flatMap((r) => (r.status === 0 ? r.stdout.split("\n").filter(Boolean) : []));
}

/** 포맷할 파일의 절대 경로 목록. 존재하지 않는 파일(삭제된 파일)과 대상 확장자가 아닌 파일은 뺀다. */
export function filesToFormat(input, { extensions = [] }, root = projectRoot()) {
  const call = toolCall(input);
  const raw =
    input.hook_event_name === "Stop"
      ? changedFilesFromGit(root).map((p) => resolve(root, p))
      : call.kind === "edit" || call.paths.length > 0
        ? call.paths.map((p) => resolve(call.cwd, p))
        : [];
  const wanted = extensions.map((e) => (e.startsWith(".") ? e : `.${e}`).toLowerCase());
  return [...new Set(raw)].filter((p) => existsSync(p) && (wanted.length === 0 || wanted.includes(extname(p).toLowerCase())));
}

if (isDirectRun(import.meta.url)) {
  runHook(
    (input, { formatOnEdit: config }) => {
      const [program, ...args] = splitCommand(config.command);
      if (!program) return;
      const files = filesToFormat(input, config);
      if (files.length === 0) return;
      const r = spawnSync(program, [...args, ...files], { cwd: projectRoot(), encoding: "utf8", timeout: FORMAT_TIMEOUT_MS });
      if (r.status !== 0) {
        process.stderr.write(`[format-on-edit] 포매터 실행 실패(${config.command}): ${r.error?.message ?? r.stderr?.slice(0, 500) ?? ""}\n`);
      }
    },
    { configSection: "formatOnEdit" },
  );
}
