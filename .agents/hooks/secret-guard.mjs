#!/usr/bin/env node
// PreToolUse 훅: 두 가지 도구 호출을 막는다(종료 코드 2).
// - 비밀 값 파일(.env, 키·인증서 등)을 읽거나 고치는 호출. 패턴은 secretGuard.patterns, 예외는 secretGuard.allow.
// - 하네스 훅·설정 파일(secretGuard.protectedWrites)에 쓰거나 지우거나 옮기는 호출. 읽기는 막지 않는다.
//   훅 스크립트와 hooks.config.json의 명령은 다음 도구 호출 때 사용자 권한으로 실행되므로, 에이전트가 고치면
//   승인 창과 샌드박스를 거치지 않고 명령을 실행하는 길이 된다. Codex에는 경로 권한 설정이 없어 이 훅이 공통 방어선이다.
//
// 알려진 한계(실수를 줄이는 장치이지 보안 경계가 아니다)
// - 셸 명령은 lib/shell-command.mjs가 해석한 토큰만 본다. 변수로 만든 경로(`f=.env; cat $f`), 글롭(`cat .e*`),
//   스크립트 파일 안의 명령, 인코딩한 경로(base64 등)는 놓친다.
// - `-`로 시작하는 옵션 토큰(`--env-file=.env`)은 보지 않는다. `--exclude=.env*` 같은 검색 제외 옵션을 막지 않기 위해서다.
// - echo·printf·ls의 인자는 파일 내용을 읽지 않으므로 보지 않는다(`echo .env >> .gitignore` 허용). 다만 리다이렉션 대상은 보고,
//   명령 치환 안(`cat $(echo .env)`)이나 xargs와 함께 쓰면(`echo .env | xargs cat`) 인자도 본다.
// - 보호 경로 쓰기 판정도 해석한 토큰만 본다. 변수 경로, 스크립트 안 명령(`node -e`, `python -c` 포함), 표준 입력으로
//   넘긴 경로(`echo f | xargs rm`), `find -delete`, 아래 목록에 없는 프로그램(`git checkout`·`git apply`·`patch`·`tar -x` 등)의
//   쓰기는 놓친다. 명령 안의 `cd`는 순서를 따지지 않고 모든 이동 위치를 기준 폴더로 더해 본다.

import { realpathSync } from "node:fs";
import { basename, dirname, isAbsolute, join, relative, resolve, sep } from "node:path";
import { runHook, toolCall, block, isDirectRun } from "./lib/hook-io.mjs";
import { matchesGlob, projectRoot } from "./lib/config.mjs";
import { baseName } from "./lib/shell-command.mjs";

const INERT_PROGRAMS = new Set(["echo", "printf", "ls"]);

function shellPathCandidates({ segments, redirects }) {
  const feedsXargs = segments.some(({ argv }) => baseName(argv[0]) === "xargs");
  const args = segments.flatMap(({ argv, inSubstitution }) => {
    if (INERT_PROGRAMS.has(baseName(argv[0])) && !inSubstitution && !feedsXargs) return [];
    return argv.filter((t) => t && !t.startsWith("-"));
  });
  return [...args, ...redirects.map((r) => r.target)];
}

/** 도구 호출이 건드리는 비밀 값 파일 경로를 돌려준다. 없으면 null. */
export function findSecretPath(input, { patterns, allow }) {
  const call = toolCall(input);
  const candidates = [...call.paths, ...(call.kind === "shell" ? shellPathCandidates(call.shell) : [])];
  return (
    candidates.find((p) => patterns.some((g) => matchesGlob(p, g)) && !allow.some((g) => matchesGlob(p, g))) ?? null
  );
}

// ---- 보호 경로 쓰기 판정 ----

// 파일에 쓰는 리다이렉션. `<>`는 읽기·쓰기로 열고, `>&`는 대상이 fd가 아니면 `&>`와 같다(fd 복제는 parseShell이 뺀다).
const WRITE_REDIRECTS = new Set([">", ">>", ">|", "&>", "&>>", ">&", "<>"]);
// 인자 전체가 쓰기·삭제 대상인 프로그램.
const OPERAND_WRITERS = new Set(["tee", "rm", "rmdir", "unlink", "shred", "truncate", "chmod"]);
// 마지막 인자(또는 대상 폴더 옵션 값)에 쓰는 복사·이동·링크 프로그램. values: 값을 따로 받는 옵션, target: 대상 폴더 옵션.
const COPY_PROGRAMS = new Map(
  Object.entries({
    cp: { values: "-t -S --target-directory --suffix", target: "-t --target-directory" },
    mv: { values: "-t -S --target-directory --suffix", target: "-t --target-directory" },
    install: { values: "-t -S -m -o -g --target-directory --suffix --mode --owner --group", target: "-t --target-directory" },
    ln: { values: "-t -S --target-directory --suffix", target: "-t --target-directory" },
    rsync: { values: "-e -f --rsh --filter --exclude --include", target: "" },
  }).map(([name, { values, target }]) => [name, { values: new Set(values.split(" ")), target: new Set(target.split(" ").filter(Boolean)) }]),
);
// 어느 프로그램이든 출력 파일을 받는 옵션(`git log --output=…`, `sort -o …`, `curl -o …`).
const OUTPUT_OPTIONS = new Set(["-o", "--output", "--output-file", "--output-document"]);

/** 옵션을 건너뛰고 피연산자와 (옵션, 값) 목록을 돌려준다. 짧은 옵션 묶음(`-vt dir`)과 붙여 쓴 값(`-tdir`, `--opt=값`)을 다룬다. */
function splitOptions(argv, valueOptions) {
  const operands = [];
  const options = [];
  for (let i = 1; i < argv.length; i++) {
    const token = argv[i];
    if (token === "--") {
      operands.push(...argv.slice(i + 1));
      break;
    }
    if (!token.startsWith("-") || token === "-") {
      operands.push(token);
      continue;
    }
    const eq = token.indexOf("=");
    if (token.startsWith("--")) {
      if (eq > 0) options.push([token.slice(0, eq), token.slice(eq + 1)]);
      else if (valueOptions.has(token)) options.push([token, argv[++i] ?? ""]);
      continue;
    }
    for (let k = 1; k < token.length; k++) {
      const option = `-${token[k]}`;
      if (!valueOptions.has(option)) continue;
      options.push([option, token.slice(k + 1) || (argv[++i] ?? "")]);
      break;
    }
  }
  return { operands, options };
}

function copyTargets(program, argv) {
  const spec = COPY_PROGRAMS.get(program);
  const { operands, options } = splitOptions(argv, spec.values);
  const targetDir = options.find(([option]) => spec.target.has(option))?.[1];
  const dest = targetDir ?? operands.at(-1);
  if (!dest) return [];
  const sources = targetDir === undefined ? operands.slice(0, -1) : operands;
  const targets = [dest, ...sources.map((source) => join(dest, basename(source)))];
  // mv는 원본을 지우고, ln은 원본을 가리키는 별칭을 만들어 그 별칭으로 원본에 쓸 수 있게 한다.
  if (program === "mv" || program === "ln") targets.push(...sources);
  return targets;
}

function outputOptionTargets(program, argv) {
  const targets = [];
  for (let i = 1; i < argv.length; i++) {
    const token = argv[i];
    const eq = token.indexOf("=");
    if (token.startsWith("--") && eq > 0 && OUTPUT_OPTIONS.has(token.slice(0, eq))) targets.push(token.slice(eq + 1));
    else if (OUTPUT_OPTIONS.has(token) || (program === "wget" && token === "-O")) targets.push(argv[i + 1] ?? "");
    else if (/^-o./.test(token) || (program === "wget" && /^-O./.test(token))) targets.push(token.slice(2));
    // curl은 `-fsSLo 파일`처럼 짧은 옵션을 묶어 쓰는 일이 많다.
    else if (program === "curl" && /^-[A-Za-z]+o$/.test(token)) targets.push(argv[i + 1] ?? "");
  }
  return targets;
}

/** 셸 명령이 쓰거나 지우거나 옮기는 경로 후보. */
function shellWriteTargets({ segments, redirects }) {
  const targets = redirects.filter((r) => WRITE_REDIRECTS.has(r.op)).map((r) => r.target);
  for (const { argv } of segments) {
    const program = baseName(argv[0]);
    const plain = argv.slice(1).filter((t) => t && !t.startsWith("-"));
    if (OPERAND_WRITERS.has(program)) targets.push(...plain);
    else if (COPY_PROGRAMS.has(program)) targets.push(...copyTargets(program, argv));
    else if (program === "sed" && argv.some((t) => /^-[A-Za-z]*i/.test(t) || t.startsWith("--in-place"))) targets.push(...plain);
    else if (program === "perl" && argv.some((t) => /^-[A-Za-z]*i/.test(t))) targets.push(...plain);
    else if (program === "dd") targets.push(...argv.filter((t) => t.startsWith("of=")).map((t) => t.slice(3)));
    targets.push(...outputOptionTargets(program, argv));
  }
  return targets;
}

/** 명령 안의 `cd 폴더`·`pushd 폴더` 대상. 상대 경로 후보를 이 폴더들 기준으로도 풀어 본다. */
function changedDirs(segments) {
  return segments
    .filter(({ argv }) => ["cd", "pushd"].includes(argv[0]) && argv[1] && !argv[1].startsWith("-") && !argv[1].startsWith("~"))
    .map(({ argv }) => argv[1]);
}

function realPath(path) {
  try {
    return realpathSync.native(path);
  } catch {
    return null;
  }
}

/**
 * 절대 경로와, 심볼릭 링크·대소문자를 실제 경로로 푼 경로. 아직 없는 파일은 가장 가까운 기존 상위 폴더를 풀어 잇는다.
 * 이미 있는 링크(`h -> .agents/hooks`)를 거쳐 쓰거나, 대소문자를 구분하지 않는 파일 시스템에서 이름을 바꿔 쓰는 것을 잡기 위해서다.
 */
function pathVariants(abs) {
  let existing = abs;
  let rest = "";
  while (true) {
    const real = realPath(existing);
    if (real) return [abs, rest ? join(real, rest) : real];
    const parent = dirname(existing);
    if (parent === existing) return [abs];
    rest = rest ? join(basename(existing), rest) : basename(existing);
    existing = parent;
  }
}

// 패턴의 글롭 앞 고정 폴더(`.agents/hooks/**` → `.agents/hooks/`). 이 폴더나 그 상위 폴더를 지우거나 옮기거나 덮는 것도 막는다.
function fixedDir(pattern) {
  const text = pattern.replace(/^\.?\//, "");
  const globAt = text.search(/[*?[]/);
  const fixed = globAt < 0 ? text : text.slice(0, globAt);
  return fixed.slice(0, fixed.lastIndexOf("/") + 1);
}

function isProtected(rel, patterns) {
  return patterns.some(
    (pattern) =>
      matchesGlob(rel, pattern, { anchored: true }) || (rel !== "" && pattern.includes("/") && fixedDir(pattern).startsWith(`${rel}/`)),
  );
}

/**
 * 도구 호출이 쓰거나 지우거나 옮기는 보호 경로를 프로젝트 루트 기준 상대 경로로 돌려준다. 없으면 null.
 * 상대 경로는 입력의 cwd(없으면 프로젝트 루트) 기준으로 풀고, 프로젝트 밖 경로는 보지 않는다.
 */
export function findProtectedWrite(input, { protectedWrites }, root = projectRoot()) {
  if (protectedWrites.length === 0) return null;
  const call = toolCall(input);
  if (call.kind !== "edit" && call.kind !== "shell") return null;
  const cwd = typeof input?.cwd === "string" && isAbsolute(input.cwd) ? input.cwd : root;
  const shellTargets = call.kind === "shell" ? shellWriteTargets(call.shell) : [];
  const bases = [cwd, ...(call.kind === "shell" ? changedDirs(call.shell.segments).map((dir) => resolve(cwd, dir)) : [])];
  const roots = [...new Set([root, realPath(root)].filter(Boolean))];
  for (const target of [...call.paths, ...shellTargets]) {
    if (typeof target !== "string" || target === "") continue;
    const absolutes = isAbsolute(target) ? [target] : bases.map((base) => resolve(base, target));
    for (const abs of new Set(absolutes.flatMap(pathVariants))) {
      for (const base of roots) {
        const rel = relative(base, abs);
        if (rel === ".." || rel.startsWith(`..${sep}`) || isAbsolute(rel)) continue;
        const relPosix = rel.split(sep).join("/");
        if (isProtected(relPosix, protectedWrites)) return relPosix;
      }
    }
  }
  return null;
}

if (isDirectRun(import.meta.url)) {
  runHook(
    (input, config) => {
      const secret = findSecretPath(input, config.secretGuard);
      if (secret) {
        block(
          `[secret-guard] 비밀 값 파일(${secret})은 읽거나 고칠 수 없습니다. 값이 필요하면 사용자에게 환경 변수 이름으로 확인하세요. ` +
            "값이 없는 예시 파일이라면 .agents/hooks/hooks.config.json의 secretGuard.allow에 추가할 수 있습니다.",
        );
        return;
      }
      const harnessFile = findProtectedWrite(input, config.secretGuard);
      if (!harnessFile) return;
      block(
        `[secret-guard] 보호 대상 파일(${harnessFile})은 에이전트가 고치지 않습니다. 필요한 변경 내용을 사용자에게 알리고, 사람이 직접 고쳐 PR로 올리게 하세요(docs/agents/harness.md).`,
      );
    },
    { configSection: "secretGuard" },
  );
}
