import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { HOOKS_DIR } from "./helpers.mjs";

const ROOT = join(HOOKS_DIR, "..", "..");
const read = (path) => readFileSync(join(ROOT, path), "utf8");
const patterns = JSON.parse(read(".agents/hooks/hooks.config.json")).secretGuard.patterns;
const sorted = (list) => [...list].sort();

test("비밀 값 목록: .claude/settings.json의 Read 금지 규칙이 훅 설정과 같다", () => {
  const denied = JSON.parse(read(".claude/settings.json"))
    .permissions.deny.map((rule) => /^Read\(\*\*\/(.+)\)$/.exec(rule)?.[1])
    .filter(Boolean);
  assert.deepEqual(sorted(denied), sorted(patterns));
});

test("비밀 값 목록: AGENTS.md의 \"읽지 않는 경로\"가 훅 설정과 같다", () => {
  const section = read("AGENTS.md").split("### 읽지 않는 경로")[1];
  assert.ok(section, "AGENTS.md에 \"읽지 않는 경로\" 절이 없습니다");
  const line = section.split("\n").find((l) => l.startsWith("`"));
  assert.ok(line, "\"읽지 않는 경로\" 절에 목록 줄이 없습니다");
  const listed = [...line.matchAll(/`([^`]+)`/g)].map((m) => m[1]);
  assert.deepEqual(sorted(listed), sorted(patterns));
});

test("비밀 값 목록: .gitignore의 \"비밀 값·서명 파일\" 구역이 훅 설정과 같다", () => {
  const section = read(".gitignore").split("# 비밀 값·서명 파일\n")[1];
  assert.ok(section, ".gitignore에 \"비밀 값·서명 파일\" 구역이 없습니다");
  const ignored = section.split("\n\n")[0].split("\n").filter(Boolean);
  assert.deepEqual(sorted(ignored), sorted(patterns));
});
