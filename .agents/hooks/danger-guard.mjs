#!/usr/bin/env node
// PreToolUse 훅: 되돌리기 어려운 셸 명령(rm -rf, git push --force, git reset --hard 등)을 찾는다.
// dangerGuard.mode가 "block"이면 막고(종료 코드 2), "warn"(기본)이면 실행은 그대로 두고 모델과 사용자에게 알린다.
// dangerGuard.extraPatterns에는 명령 원문에 맞출 정규식 문자열을 팀이 더할 수 있다.
//
// 알려진 한계(실수를 줄이는 장치이지 보안 경계가 아니다): lib/shell-command.mjs가 해석한 명령만 본다.
// 변수·별칭·함수·스크립트 파일 안의 명령, 파일로 넘긴 SQL(`psql < drop.sql`)은 보지 않는다.
// extraPatterns는 명령 원문 전체에 맞추므로 따옴표·heredoc 안의 글자에도 맞을 수 있다.

import { runHook, toolCall, block, addContext, isDirectRun } from "./lib/hook-io.mjs";
import { isUnset } from "./lib/config.mjs";
import { baseName } from "./lib/shell-command.mjs";

const MODES = new Set(["warn", "block"]);

// git 전역 옵션 중 값을 받는 것. `git -C dir push`에서 하위 명령을 찾을 때 함께 건너뛴다.
const GIT_OPTIONS_WITH_VALUE = new Set(["-C", "-c", "--git-dir", "--work-tree", "--namespace"]);

function gitSubcommand(args) {
  for (let i = 0; i < args.length; i++) {
    if (GIT_OPTIONS_WITH_VALUE.has(args[i])) i++;
    else if (!args[i].startsWith("-")) return { sub: args[i], rest: args.slice(i + 1) };
  }
  return { sub: "", rest: [] };
}

/** 짧은 옵션 묶음(`-rf`)과 긴 옵션(`--force`)에서 특정 플래그가 있는지 본다. */
function hasFlag(args, short, long) {
  return args.some((a) => a === long || (/^-[A-Za-z]+$/.test(a) && short.some((s) => a.includes(s))));
}

const SEGMENT_RULES = [
  {
    label: "rm -rf(재귀 강제 삭제)",
    test: (p, args) => p === "rm" && hasFlag(args, ["r", "R"], "--recursive") && hasFlag(args, ["f"], "--force"),
  },
  {
    label: "git push --force(원격 기록 덮어쓰기)",
    test: (p, args, git) =>
      git.sub === "push" && (hasFlag(git.rest, ["f"], "--force") || git.rest.some((a) => /^\+[^+]/.test(a))),
  },
  { label: "git reset --hard(작업 내용 버리기)", test: (p, args, git) => git.sub === "reset" && git.rest.includes("--hard") },
  { label: "git clean -f(추적하지 않는 파일 삭제)", test: (p, args, git) => git.sub === "clean" && hasFlag(git.rest, ["f"], "--force") },
  { label: "git branch -D(병합 안 된 브랜치 삭제)", test: (p, args, git) => git.sub === "branch" && git.rest.includes("-D") },
  {
    label: "git checkout -- / git restore(작업 내용 버리기)",
    test: (p, args, git) =>
      (git.sub === "checkout" && git.rest.includes("--")) || (git.sub === "restore" && !git.rest.includes("--staged")),
  },
];

// SQL 규칙은 명령 어딘가에서 DB 클라이언트를 실행할 때(`psql -c ...`, `docker exec db psql ...`, `echo ... | psql`)만 맞춘다.
// 클라이언트가 있으면 모든 세그먼트의 인자와 heredoc을 합쳐 본다. 파이프 앞 세그먼트가 SQL을 넘기는 경우를 잡기 위해서다.
// 클라이언트가 없는 검색어(`rg "drop table"`)나 커밋 메시지는 위험 명령으로 보지 않는다.
const SQL_CLIENTS = new Set(["psql", "pgcli", "mysql", "mariadb", "mycli", "sqlite3", "litecli", "sqlcmd", "duckdb", "clickhouse-client", "cockroach"]);
const SQL_RULES = [{ label: "SQL DROP/TRUNCATE", pattern: /\b(?:drop\s+(?:table|database|schema)|truncate\s+table)\b/i }];

/** 위험 명령 설명 목록을 돌려준다. 없으면 빈 배열. extraPatterns 중 정규식으로 읽을 수 없는 것은 건너뛴다. */
export function findDangers(input, { extraPatterns = [] } = {}) {
  const call = toolCall(input);
  if (call.kind !== "shell") return [];
  const found = new Set();
  const segments = call.shell.segments;
  for (const { argv } of segments) {
    const [program, ...args] = argv;
    const p = baseName(program);
    const git = p === "git" ? gitSubcommand(args) : { sub: "", rest: [] };
    for (const rule of SEGMENT_RULES) if (rule.test(p, args, git)) found.add(rule.label);
  }
  if (segments.some(({ argv }) => argv.some((token) => SQL_CLIENTS.has(baseName(token))))) {
    const sql = segments.flatMap(({ argv, input: stdin }) => [...argv, ...stdin]).join("\n");
    for (const rule of SQL_RULES) if (rule.pattern.test(sql)) found.add(rule.label);
  }
  for (const source of extraPatterns) {
    try {
      if (new RegExp(source).test(call.command)) found.add(`팀 규칙: ${source}`);
    } catch {}
  }
  return [...found];
}

if (isDirectRun(import.meta.url)) {
  runHook(
    (input, { dangerGuard: config }) => {
      const dangers = findDangers(input, config);
      if (dangers.length === 0) return;
      const list = dangers.join(", ");
      if (config.mode === "block") {
        block(`[danger-guard] 위험 명령(${list})은 훅이 막습니다. 꼭 필요하면 이유와 영향 범위를 사용자에게 설명하고 사용자가 직접 실행하게 하세요.`);
        return;
      }
      // 오타(`Block`)로 차단 모드가 조용히 경고 모드가 되지 않도록 알린다. 채우지 않은 자리와 빈 값은 기본(warn)이다.
      const modeNote =
        isUnset(config.mode) || MODES.has(config.mode) ? "" : ` (dangerGuard.mode 값 "${config.mode}"을 알 수 없어 warn으로 동작합니다)`;
      addContext(
        "PreToolUse",
        `[danger-guard] 위험 명령(${list})을 실행하려 합니다. 사용자가 명시적으로 요청한 작업이 아니라면 멈추고 확인을 받으세요.`,
        `위험 명령 감지: ${list}${modeNote}`,
      );
    },
    { configSection: "dangerGuard" },
  );
}
