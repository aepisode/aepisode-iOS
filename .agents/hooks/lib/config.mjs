// 훅 설정(`.agents/hooks/hooks.config.json`)과 프로젝트 루트, 경로 패턴 판정.
// 팀마다 다른 값(비밀 파일 패턴, 패키지 매니저, 포매터 등)은 스크립트가 아니라 설정 파일에 둔다.

import { readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

export const HOOKS_DIR = resolve(dirname(fileURLToPath(import.meta.url)), "..");

// 설정 파일이 없거나 항목이 빠졌을 때 쓰는 값. 팀 값은 hooks.config.json이 원본이다.
const DEFAULTS = {
  secretGuard: {
    // 06 boundaries 칸 secret-patterns의 기본값과 같다.
    patterns: [".env*", "*.pem", "*.key", "*.p12", "*.p8", ".npmrc"],
    allow: [".env.example", ".env.sample", ".env.template"],
    // 에이전트가 쓰지 못하게 할 하네스 훅·설정 파일(프로젝트 루트 기준). 빈 배열이면 이 보호를 끈다.
    protectedWrites: [".agents/hooks/**", ".claude/settings.json", ".claude/settings.local.json", ".codex/hooks.json", ".codex/config.toml"],
  },
  dangerGuard: { mode: "warn", extraPatterns: [] },
  formatOnEdit: { command: "", extensions: [] },
  sessionContext: { message: "", setupCommand: "", setupTimeoutSec: 120 },
  stopCheck: {
    verifyCommands: [],
    codeExtensions: ["ts", "tsx", "js", "jsx", "mjs", "cjs", "py", "go", "rs", "java", "kt", "swift", "rb", "cs", "vue", "svelte"],
  },
  toolGuard: { packageManager: "" },
};

/** 프로젝트 루트. Claude Code가 주는 CLAUDE_PROJECT_DIR을 먼저 쓰고, 없으면 훅 폴더(`.agents/hooks`)의 두 단계 위다. */
export function projectRoot() {
  return process.env.HARNESS_PROJECT_DIR || process.env.CLAUDE_PROJECT_DIR || resolve(HOOKS_DIR, "..", "..");
}

const isPlainObject = (value) => Boolean(value) && typeof value === "object" && !Array.isArray(value);

/**
 * 설정 값 하나를 기본값의 형태와 맞춰 본다. 기본값은 문자열·숫자·문자열 배열 중 하나다.
 * 배열의 문자열이 아닌 항목은 버리고, 남는 항목이 없거나 형태가 다르면 기본값을 쓴다. 문제가 있으면 problem에 이유를 담는다.
 */
function checkValue(value, fallback) {
  if (Array.isArray(fallback)) {
    if (!Array.isArray(value)) return { value: fallback, problem: "문자열 배열이 아니어서 기본값을 씁니다" };
    const strings = value.filter((item) => typeof item === "string");
    if (strings.length === value.length) return { value };
    if (strings.length === 0) return { value: fallback, problem: "문자열 항목이 없어 기본값을 씁니다" };
    return { value: strings, problem: `문자열이 아닌 항목 ${value.length - strings.length}개를 버렸습니다` };
  }
  if (typeof fallback === "number") {
    return Number.isFinite(value) ? { value } : { value: fallback, problem: "숫자가 아니어서 기본값을 씁니다" };
  }
  return typeof value === "string" ? { value } : { value: fallback, problem: "문자열이 아니어서 기본값을 씁니다" };
}

function mergeSection(section, defaults, value, warn) {
  if (value === undefined) return { ...defaults };
  if (!isPlainObject(value)) {
    warn(section, `${section} 섹션이 객체가 아니어서 이 섹션은 기본값을 씁니다`);
    return { ...defaults };
  }
  const merged = { ...defaults, ...value };
  for (const [key, fallback] of Object.entries(defaults)) {
    if (!(key in value)) continue;
    const checked = checkValue(value[key], fallback);
    merged[key] = checked.value;
    if (checked.problem) warn(section, `${section}.${key}: ${checked.problem}`);
  }
  return merged;
}

/**
 * 설정을 읽어 기본값과 섹션 단위로 합치고, 문제를 warnings로 돌려준다. 예외를 던지지 않는다.
 * - 파일이 없으면 경고 없이 기본값만 쓴다.
 * - 읽을 수 없거나 JSON 객체가 아니면 기본값만 쓰고 파일 단위 경고(section: null)를 남긴다.
 * - 기본값이 있는 항목의 형태가 다르면 그 항목만 기본값으로 바꾸거나 잘못된 배열 항목을 버리고 섹션 경고를 남긴다.
 * - 기본값에 없는 섹션·항목(팀 고유 훅 설정)은 그대로 넘긴다.
 * HARNESS_HOOKS_CONFIG는 테스트에서 설정 위치를 바꾸기 위한 환경 변수다.
 */
export function readConfig() {
  const path = process.env.HARNESS_HOOKS_CONFIG || join(HOOKS_DIR, "hooks.config.json");
  const warnings = [];
  const warn = (section, problem) => warnings.push({ section, message: `[hooks] ${path}: ${problem}` });
  let file = {};
  let text = null;
  try {
    text = readFileSync(path, "utf8");
  } catch (error) {
    if (error?.code !== "ENOENT") warn(null, `파일을 읽을 수 없습니다(${error?.code ?? error?.message}).`);
  }
  if (text !== null) {
    try {
      const parsed = JSON.parse(text);
      if (isPlainObject(parsed)) file = parsed;
      else warn(null, "최상위 값이 JSON 객체가 아닙니다.");
    } catch (error) {
      warn(null, `JSON 형식 오류(${error.message}).`);
    }
  }
  if (warnings.length > 0) {
    warnings[0].message +=
      " 모든 훅이 기본값으로 동작해 팀 설정(위험 명령 차단 모드, 추가 비밀 파일 패턴, 패키지 매니저 고정 등)이 적용되지 않습니다. 파일을 고치세요.";
  }
  const config = {};
  for (const [section, value] of Object.entries(file)) if (!(section in DEFAULTS)) config[section] = value;
  for (const [section, defaults] of Object.entries(DEFAULTS)) config[section] = mergeSection(section, defaults, file[section], warn);
  return { config, warnings };
}

/** readConfig()의 설정만 돌려준다. 경고는 버리므로 훅 진입점에서는 runHook이 넘기는 설정을 쓴다. */
export function loadConfig() {
  return readConfig().config;
}

/** 제작 때 채우지 않은 `{{칸.값}}` 자리나 빈 값이면 true. 그런 설정은 "설정 안 됨"으로 본다. */
export function isUnset(value) {
  return value === undefined || value === null || String(value).trim() === "" || String(value).includes("{{");
}

/** 명령 문자열을 공백으로 나눈 인자 배열. 셸을 거치지 않고 실행하므로 따옴표·변수 확장은 지원하지 않는다. */
export function splitCommand(command) {
  return isUnset(command) ? [] : String(command).trim().split(/\s+/);
}

function globToRegExp(glob) {
  let re = "";
  for (let i = 0; i < glob.length; i++) {
    const c = glob[i];
    if (c === "*" && glob[i + 1] === "*") {
      re += ".*";
      i++;
      if (glob[i + 1] === "/") i++;
    } else if (c === "*") re += "[^/]*";
    else if (c === "?") re += "[^/]";
    else re += c.replace(/[.+^${}()|[\]\\]/g, "\\$&");
  }
  return re;
}

/**
 * 경로가 글롭 패턴에 맞으면 true. `/`가 없는 패턴(`.env.*`)은 파일 이름에, 있는 패턴(`config/secrets/**`)은
 * 경로 끝부분에 맞춘다. 절대 경로와 상대 경로를 모두 받는다. Windows 구분자 `\`는 `/`로 바꿔 비교한다.
 * anchored이면 `/`가 있는 패턴을 경로 전체에 맞춘다. 프로젝트 루트 기준 상대 경로를 넘길 때 쓴다.
 */
export function matchesGlob(path, pattern, { anchored = false } = {}) {
  const p = String(path).replaceAll("\\", "/");
  if (!pattern.includes("/")) return new RegExp(`^${globToRegExp(pattern)}$`).test(p.split("/").pop());
  return new RegExp(`${anchored ? "^" : "(?:^|/)"}${globToRegExp(pattern.replace(/^\.?\//, ""))}$`).test(p);
}
