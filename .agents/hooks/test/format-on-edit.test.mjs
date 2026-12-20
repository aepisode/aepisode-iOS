import { test } from "node:test";
import assert from "node:assert/strict";
import { writeFileSync, readFileSync, existsSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import { spawnSync } from "node:child_process";
import { runHook, withTempDir, claudeInput, codexInput, patch } from "./helpers.mjs";

const SCRIPT = "format-on-edit.mjs";

/** 받은 파일 경로를 로그 파일에 한 줄씩 남기는 가짜 포매터를 만들고, 포매터 명령 문자열을 돌려준다. */
function fakeFormatter(dir) {
  const script = join(dir, "fake-formatter.mjs");
  writeFileSync(
    script,
    `import { appendFileSync } from "node:fs";\nfor (const f of process.argv.slice(2)) appendFileSync(${JSON.stringify(join(dir, "formatted.log"))}, f + "\\n");\n`,
  );
  return `${process.execPath} ${script}`;
}

function formatted(dir) {
  const log = join(dir, "formatted.log");
  return existsSync(log) ? readFileSync(log, "utf8").trim().split("\n") : [];
}

function touch(path) {
  writeFileSync(path, "x\n");
  return path;
}

test("PostToolUse: Claude Write로 고친 파일을 포매터에 넘긴다", () => {
  withTempDir((dir) => {
    const file = touch(join(dir, "a.ts"));
    const config = { formatOnEdit: { command: fakeFormatter(dir), extensions: ["ts"] } };
    const r = runHook(SCRIPT, claudeInput("Write", { file_path: file }, { hook_event_name: "PostToolUse" }), { config });
    assert.equal(r.code, 0);
    assert.deepEqual(formatted(dir), [file]);
  });
});

test("PostToolUse: Codex apply_patch의 상대 경로는 cwd 기준으로 푼다", () => {
  withTempDir((dir) => {
    mkdirSync(join(dir, "src"));
    const file = touch(join(dir, "src", "b.ts"));
    const config = { formatOnEdit: { command: fakeFormatter(dir) } };
    const input = codexInput("apply_patch", { command: patch("src/b.ts") }, { hook_event_name: "PostToolUse", cwd: dir });
    assert.equal(runHook(SCRIPT, input, { config }).code, 0);
    assert.deepEqual(formatted(dir), [file]);
  });
});

test("대상 확장자가 아니거나 없는 파일(삭제)은 넘기지 않는다", () => {
  withTempDir((dir) => {
    const md = touch(join(dir, "README.md"));
    const config = { formatOnEdit: { command: fakeFormatter(dir), extensions: [".ts"] } };
    runHook(SCRIPT, claudeInput("Edit", { file_path: md }, { hook_event_name: "PostToolUse" }), { config });
    runHook(SCRIPT, claudeInput("Edit", { file_path: join(dir, "gone.ts") }, { hook_event_name: "PostToolUse" }), { config });
    assert.deepEqual(formatted(dir), []);
  });
});

test("Stop: git 작업 트리의 바뀐 파일과 새 파일을 한 번에 포맷한다", () => {
  withTempDir((dir) => {
    const git = (...args) => spawnSync("git", args, { cwd: dir, encoding: "utf8" });
    git("init", "-q");
    touch(join(dir, "kept.ts"));
    touch(join(dir, "changed.ts"));
    git("add", ".");
    git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-qm", "init");
    writeFileSync(join(dir, "changed.ts"), "y\n");
    touch(join(dir, "new.ts"));
    const config = { formatOnEdit: { command: fakeFormatter(dir), extensions: ["ts"] } };
    const r = runHook(SCRIPT, { hook_event_name: "Stop", cwd: dir }, { config, env: { HARNESS_PROJECT_DIR: dir } });
    assert.equal(r.code, 0);
    assert.deepEqual(
      formatted(dir).map((p) => p.split("/").pop()).sort(),
      ["changed.ts", "new.ts"],
    );
  });
});

test("포매터가 설정되지 않았으면(빈 값·채우지 않은 자리) 아무것도 하지 않는다", () => {
  withTempDir((dir) => {
    const file = touch(join(dir, "a.ts"));
    for (const command of ["", "{{" + "hooks.formatter}}"]) {
      const r = runHook(SCRIPT, claudeInput("Write", { file_path: file }, { hook_event_name: "PostToolUse" }), {
        config: { formatOnEdit: { command } },
      });
      assert.equal(r.code, 0);
      assert.equal(r.stdout, "");
    }
  });
});

test("포매터가 실패해도 막지 않고 stderr에만 남긴다", () => {
  withTempDir((dir) => {
    const file = touch(join(dir, "a.ts"));
    const config = { formatOnEdit: { command: "definitely-not-a-formatter-xyz --write" } };
    const r = runHook(SCRIPT, claudeInput("Write", { file_path: file }, { hook_event_name: "PostToolUse" }), { config });
    assert.equal(r.code, 0);
    assert.match(r.stderr, /format-on-edit/);
  });
});

test("잘못된 JSON 입력은 통과한다", () => {
  assert.equal(runHook(SCRIPT, "{").code, 0);
});
