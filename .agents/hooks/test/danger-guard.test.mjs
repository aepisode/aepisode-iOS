import { test } from "node:test";
import assert from "node:assert/strict";
import { runHook, claudeInput, codexInput } from "./helpers.mjs";
import { findDangers } from "../danger-guard.mjs";

const SCRIPT = "danger-guard.mjs";
const bash = (command) => claudeInput("Bash", { command });

test("warn 모드(기본): 위험 명령은 막지 않고 모델 안내와 사용자 알림을 낸다", () => {
  const r = runHook(SCRIPT, bash("rm -rf dist"));
  assert.equal(r.code, 0);
  const out = JSON.parse(r.stdout);
  assert.equal(out.hookSpecificOutput.hookEventName, "PreToolUse");
  assert.match(out.hookSpecificOutput.additionalContext, /rm -rf/);
  assert.match(out.systemMessage, /rm -rf/);
});

test("block 모드: 위험 명령을 종료 코드 2로 막는다", () => {
  const r = runHook(SCRIPT, bash("git push --force origin main"), { config: { dangerGuard: { mode: "block" } } });
  assert.equal(r.code, 2);
  assert.match(r.stderr, /git push --force/);
  assert.equal(r.stdout, "");
});

test("mode가 채우지 않은 자리면 warn으로 동작한다", () => {
  const r = runHook(SCRIPT, bash("git reset --hard HEAD~1"), { config: { dangerGuard: { mode: "{{" + "hooks.danger-mode}}" } } });
  assert.equal(r.code, 0);
  assert.match(r.stdout, /git reset --hard/);
});

test("Codex shell·exec_command 입력도 같은 기준으로 판정한다", () => {
  const config = { dangerGuard: { mode: "block" } };
  assert.equal(runHook(SCRIPT, codexInput("shell", { command: ["bash", "-lc", "git clean -fdx"] }), { config }).code, 2);
  assert.equal(runHook(SCRIPT, codexInput("exec_command", { cmd: "cd app && rm -fr build" }), { config }).code, 2);
});

test("위험 명령 규칙: 옵션 묶음, git 전역 옵션, refspec 강제 푸시, SQL", () => {
  const dangers = (command) => findDangers(bash(command));
  assert.deepEqual(dangers("rm -r -f tmp").length, 1);
  assert.deepEqual(dangers("git -C ../x push -f").length, 1);
  assert.deepEqual(dangers("git push origin +main").length, 1);
  assert.deepEqual(dangers("git branch -D feature").length, 1);
  assert.deepEqual(dangers("git checkout -- src/a.ts").length, 1);
  assert.deepEqual(dangers("git restore src/a.ts").length, 1);
  assert.deepEqual(dangers('psql -c "DROP TABLE users"').length, 1);
});

test("안전한 명령은 통과한다", () => {
  for (const command of [
    "rm dist/a.js",
    "rm -r tmp",
    "git push --force-with-lease",
    "git push origin main",
    "git restore --staged a.ts",
    "git checkout main",
    "git status",
    "pnpm test",
  ]) {
    assert.deepEqual(findDangers(bash(command)), [], command);
  }
  const r = runHook(SCRIPT, bash("git status"));
  assert.equal(r.code, 0);
  assert.equal(r.stdout, "");
});

test("셸이 아닌 도구는 보지 않는다", () => {
  assert.deepEqual(findDangers(claudeInput("Write", { file_path: "rm -rf.md", content: "rm -rf /" })), []);
});

test("extraPatterns의 팀 규칙을 더하고, 잘못된 정규식은 건너뛴다", () => {
  const config = { extraPatterns: ["terraform\\s+destroy", "(unclosed"] };
  assert.deepEqual(findDangers(bash("terraform destroy -auto-approve"), config), ["팀 규칙: terraform\\s+destroy"]);
  assert.deepEqual(findDangers(bash("terraform plan"), config), []);
});

test("잘못된 JSON과 빈 입력은 출력 없이 통과한다", () => {
  for (const input of ["oops", undefined]) {
    const r = runHook(SCRIPT, input);
    assert.equal(r.code, 0);
    assert.equal(r.stdout, "");
  }
});

test("따옴표·heredoc 안의 위험 명령 글자와 SQL 검색어는 위험 명령으로 보지 않는다", () => {
  const block = { config: { dangerGuard: { mode: "block" } } };
  for (const command of [
    'git commit -m "fix; rm -rf old cache"',
    "git commit -m \"$(cat <<'EOF'\n캐시 정리\n\nrm -rf old cache && git push --force\nDROP TABLE users;\nEOF\n)\"",
    'rg "drop table" db/',
    "grep -ri 'truncate table' migrations",
    "cat <<EOF > notes.md\nrm -rf dist\nEOF",
  ]) {
    assert.deepEqual(findDangers(bash(command)), [], command);
    const r = runHook(SCRIPT, bash(command), block);
    assert.equal(r.code, 0, command);
    assert.equal(r.stdout, "", command);
  }
});

test("SQL DROP/TRUNCATE는 DB 클라이언트 세그먼트(인자·heredoc)에서 찾는다", () => {
  for (const command of [
    "psql -c 'TRUNCATE TABLE logs'",
    "docker compose exec db mysql -e 'drop database app'",
    "psql app <<'SQL'\nDROP TABLE users;\nSQL",
    "sqlite3 app.db <<< 'drop table t'",
  ]) {
    assert.deepEqual(findDangers(bash(command)), ["SQL DROP/TRUNCATE"], command);
  }
});

test("파이프로 DB 클라이언트에 넘긴 SQL도 찾는다", () => {
  for (const command of [
    'echo "DROP TABLE users;" | psql mydb',
    "printf 'truncate table logs' | mysql app",
    "cat <<'SQL' | psql app\nDROP SCHEMA old CASCADE;\nSQL",
  ]) {
    assert.deepEqual(findDangers(bash(command)), ["SQL DROP/TRUNCATE"], command);
  }
});

test("DB 클라이언트를 실행하지 않으면 SQL 글자가 있어도 위험 명령이 아니다", () => {
  for (const command of [
    'echo "DROP TABLE users;" | tee notes.md',
    'git commit -m "psql: drop table 경고 문구 수정"',
    'rg "drop table" db/ | head',
  ]) {
    assert.deepEqual(findDangers(bash(command)), [], command);
  }
});

test("조건문·반복문·그룹·래퍼 옵션·xargs·find -exec 안의 위험 명령을 찾는다", () => {
  for (const command of [
    "if [ -d dist ]; then rm -rf dist; fi",
    'for d in a b; do rm -rf "$d"; done',
    "{ git reset --hard; }",
    "pnpm build & rm -rf out",
    "sudo -n rm -rf x",
    "timeout 30 git push -f",
    "ls | xargs rm -rf",
    "find . -name tmp -exec rm -rf {} +",
    "bash <<EOF\nrm -rf build\nEOF",
  ]) {
    assert.equal(findDangers(bash(command)).length, 1, command);
  }
});

test("block 모드에서 설정 경고가 있으면 차단 사유 뒤에 붙인다", () => {
  const config = JSON.stringify({ dangerGuard: { mode: "block", extraPatterns: "terraform" } });
  const r = runHook(SCRIPT, bash("rm -rf dist"), { config });
  assert.equal(r.code, 2);
  assert.match(r.stderr, /dangerGuard\.extraPatterns/);
});

test("설정 파일이 깨졌으면 warn으로 동작하면서 그 사실을 알린다", () => {
  const r = runHook(SCRIPT, bash("rm -rf dist"), { config: '{ "dangerGuard": { "mode": "block" }' });
  assert.equal(r.code, 0);
  const out = JSON.parse(r.stdout);
  assert.match(out.systemMessage, /JSON 형식 오류/);
  assert.match(out.systemMessage, /rm -rf/);
  assert.match(out.hookSpecificOutput.additionalContext, /rm -rf/);
  assert.match(out.hookSpecificOutput.additionalContext, /기본값으로 동작/);
});

test("mode 값을 알 수 없으면 warn으로 동작하고 사용자 알림에 적는다", () => {
  const r = runHook(SCRIPT, bash("rm -rf dist"), { config: { dangerGuard: { mode: "Block" } } });
  assert.equal(r.code, 0);
  assert.match(JSON.parse(r.stdout).systemMessage, /dangerGuard\.mode 값 "Block"/);
});
