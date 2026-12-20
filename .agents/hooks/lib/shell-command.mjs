// 셸 명령 문자열을 명령 단위(세그먼트)로 나눠 "실제로 실행되는 프로그램과 인자"를 돌려준다.
// 따옴표·이스케이프·주석·heredoc·명령 치환($(), ``, <())·리다이렉션·래퍼(sudo, env, timeout 등)·
// 감싼 명령(bash -c, eval, xargs, find -exec)은 해석하지만 셸 문법 전체를 구현하지는 않는 근사치다.
// 변수 확장(`cat $F`)·글롭·별칭·함수·스크립트 파일 안의 명령은 해석하지 않는다.

const SHELLS = new Set(["bash", "sh", "zsh", "dash", "ksh"]);
// 다음 단어부터 실제 명령이 시작되는 예약어. `fi`·`done`·`}`처럼 명령 자리에 와도 아무것도 실행하지 않는 것은 두지 않는다.
const KEYWORDS = new Set(["if", "then", "elif", "else", "while", "until", "do", "{", "!"]);
// 실제 프로그램 앞에 붙어 감싸기만 하는 명령과, 그 명령에서 값을 따로 받는 옵션.
const WRAPPERS = new Map(
  Object.entries({
    sudo: "-u -g -C -D -h -p -r -t -T -U --user --group --close-from --chdir --host --prompt --role --type --command-timeout --other-user",
    doas: "-u -C",
    env: "-u -C -S --unset --chdir --split-string",
    nice: "-n --adjustment",
    ionice: "-c -n -p -P -u --class --classdata --pid --pgid --uid",
    timeout: "-s -k --signal --kill-after",
    stdbuf: "-i -o -e --input --output --error",
    time: "-o -f --output --format",
    nohup: "",
    command: "",
    builtin: "",
    exec: "-a",
  }).map(([name, options]) => [name, new Set(options.split(" ").filter(Boolean))]),
);
const XARGS_VALUE_OPTIONS = new Set(
  "-a -d -E -I -L -n -P -s --arg-file --delimiter --eof --replace --max-lines --max-args --max-procs --max-chars --process-slot-var".split(" "),
);
const FIND_EXEC = new Set(["-exec", "-execdir", "-ok", "-okdir"]);
const ASSIGNMENT = /^[A-Za-z_][A-Za-z0-9_]*(?:\[[^\]]*\])?\+?=/;
const DURATION = /^\d+(?:\.\d+)?[smhd]?$/;
// fd 복제(`2>&1`, `<&0`, `>&-`)의 대상은 파일이 아니다.
const FD_TARGET = /^(?:\d+-?|-)$/;
const WORD_BREAK = new Set([" ", "\t", "\r", "\n", ";", "&", "|", "(", ")", "<", ">"]);
// 감싼 명령(bash -c 안의 bash -c)과 명령 치환을 다시 읽는 깊이 제한. 비정상 입력에서 호출 스택이 넘치는 것을 막는다.
// 넘으면 그 안쪽은 해석하지 않는다.
const MAX_DEPTH = 8;
const MAX_NESTING = 32;
const SUBSTITUTION = "$(…)";

export function baseName(token) {
  return String(token).split("/").pop();
}

/**
 * 값을 따로 받는 옵션(valueOptions)을 고려해 `-`로 시작하는 옵션 토큰을 건너뛴 위치를 돌려준다.
 * `--`는 옵션 끝으로 보고 건너뛴다. 짧은 옵션 묶음(`-nu root`)은 마지막 글자가 값을 받는지 본다.
 */
function skipOptions(tokens, start, valueOptions) {
  let i = start;
  while (i < tokens.length && tokens[i].startsWith("-") && tokens[i] !== "-") {
    const token = tokens[i++];
    if (token === "--") break;
    const takesValue = valueOptions.has(token) || (/^-[A-Za-z]{2,}$/.test(token) && valueOptions.has(`-${token.at(-1)}`));
    if (takesValue) i++;
  }
  return i;
}

/** 앞쪽의 환경 변수 대입, 예약어(then, do, `{` 등), 래퍼와 그 옵션을 벗겨 실제 프로그램부터 시작하게 한다. */
function unwrap(tokens) {
  let i = 0;
  while (i < tokens.length) {
    const token = tokens[i];
    if (ASSIGNMENT.test(token) || KEYWORDS.has(token)) {
      i++;
      continue;
    }
    const name = baseName(token);
    const valueOptions = WRAPPERS.get(name);
    if (!valueOptions) break;
    // `command -v npm`은 실행이 아니라 위치 조회다.
    if (name === "command" && /^-[pvV]*[vV]/.test(tokens[i + 1] ?? "")) break;
    i = skipOptions(tokens, i + 1, valueOptions);
    if (name === "timeout" && DURATION.test(tokens[i] ?? "")) i++;
  }
  return tokens.slice(i);
}

/** 셸 호출(`bash -lc "..."`)이면 스크립트를, 스크립트 파일 없이 표준 입력을 읽으면 readsStdin을 돌려준다. */
function shellInvocation(argv) {
  let hasScriptFlag = false;
  let i = 1;
  while (i < argv.length && /^[-+]/.test(argv[i])) {
    const token = argv[i++];
    if (token === "--") break;
    if (/^[-+][oO]$/.test(token) || token === "--rcfile" || token === "--init-file") i++;
    else if (/^-[A-Za-z]*c[A-Za-z]*$/.test(token)) hasScriptFlag = true;
  }
  if (hasScriptFlag) return { script: argv[i] ?? "", readsStdin: false };
  return { script: null, readsStdin: i >= argv.length };
}

function xargsCommand(argv) {
  return argv.slice(skipOptions(argv, 1, XARGS_VALUE_OPTIONS));
}

function findExecCommands(argv) {
  const commands = [];
  for (let i = 1; i < argv.length; i++) {
    if (!FIND_EXEC.has(argv[i])) continue;
    let end = i + 1;
    while (end < argv.length && argv[end] !== ";" && argv[end] !== "+") end++;
    commands.push(argv.slice(i + 1, end));
    i = end;
  }
  return commands;
}

/**
 * 명령 문자열을 읽어 날 세그먼트(래퍼를 벗기기 전 토큰)와 리다이렉션을 모은다.
 * heredoc 본문은 명령으로 읽지 않고 그 세그먼트의 input에 담는다.
 */
function scan(src, inSubstitution, nesting = 0) {
  const segments = [];
  const redirects = [];
  const pendingHeredocs = [];
  let i = 0;
  let level = nesting;

  function readQuoted(ansi) {
    i++;
    let text = "";
    while (i < src.length && src[i] !== "'") {
      if (ansi && src[i] === "\\" && i + 1 < src.length) {
        text += src[i + 1];
        i += 2;
      } else text += src[i++];
    }
    i++;
    return text;
  }

  function readDoubleQuoted() {
    i++;
    let text = "";
    while (i < src.length && src[i] !== '"') {
      const c = src[i];
      if (c === "\\" && i + 1 < src.length) {
        const next = src[i + 1];
        if (next !== "\n") text += '$`"\\'.includes(next) ? next : `\\${next}`;
        i += 2;
      } else if (c === "$" && src[i + 1] === "(") text += readDollarParen();
      else if (c === "`") text += readBackquoted();
      else text += src[i++];
    }
    i++;
    return text;
  }

  // i가 `(`를 가리킬 때 짝이 맞는 `)`까지를 명령 목록으로 읽는다.
  function readSubstitution() {
    i++;
    if (level >= MAX_NESTING) {
      i = src.length;
      return SUBSTITUTION;
    }
    level++;
    parseList(true, true);
    level--;
    return SUBSTITUTION;
  }

  function readDollarParen() {
    if (src[i + 2] !== "(") {
      i++;
      return readSubstitution();
    }
    // 산술 확장 `$((...))`은 명령이 아니므로 짝이 맞는 괄호까지 건너뛴다.
    let depth = 0;
    i++;
    while (i < src.length) {
      if (src[i] === "(") depth++;
      else if (src[i] === ")" && --depth === 0) {
        i++;
        break;
      }
      i++;
    }
    return "$((…))";
  }

  function readBackquoted() {
    i++;
    let body = "";
    while (i < src.length && src[i] !== "`") {
      if (src[i] === "\\" && i + 1 < src.length) {
        body += src[i + 1] === "`" ? "`" : `\\${src[i + 1]}`;
        i += 2;
      } else body += src[i++];
    }
    i++;
    if (level >= MAX_NESTING) return SUBSTITUTION;
    const inner = scan(body, true, level + 1);
    segments.push(...inner.segments);
    redirects.push(...inner.redirects);
    return SUBSTITUTION;
  }

  /** 단어 하나를 읽어 따옴표를 벗긴 글자를 돌려준다. 단어가 없으면 null. */
  function readWord() {
    let word = "";
    let started = false;
    while (i < src.length && !WORD_BREAK.has(src[i])) {
      const c = src[i];
      if (c === "\\" && src[i + 1] === "\n") {
        i += 2;
        continue;
      }
      started = true;
      if (c === "\\") {
        word += src[i + 1] ?? "";
        i += 2;
      } else if (c === "'") word += readQuoted(false);
      else if (c === "$" && src[i + 1] === "'") {
        i++;
        word += readQuoted(true);
      } else if (c === '"') word += readDoubleQuoted();
      else if (c === "$" && src[i + 1] === "(") word += readDollarParen();
      else if (c === "`") word += readBackquoted();
      else word += src[i++];
    }
    return started ? word : null;
  }

  function skipBlanks() {
    while (i < src.length) {
      if (src[i] === " " || src[i] === "\t" || src[i] === "\r") i++;
      else if (src[i] === "\\" && src[i + 1] === "\n") i += 2;
      else break;
    }
  }

  function readRedirect(segment, inSub) {
    let op = "";
    if (src[i] === "&") op = src[i + 2] === ">" ? "&>>" : "&>";
    else {
      const m = /^(?:<<<|<<-|<<|<>|<&|<|>>|>&|>\||>)/.exec(src.slice(i, i + 3));
      op = m[0];
    }
    i += op.length;
    skipBlanks();
    const target = readWord() ?? "";
    if (op === "<<" || op === "<<-") pendingHeredocs.push({ delimiter: target, stripTabs: op === "<<-", segment, inSub });
    else if (op === "<<<") segment.input.push(target);
    else if (!((op === ">&" || op === "<&") && FD_TARGET.test(target))) redirects.push({ op, target });
  }

  // 줄바꿈 다음에 걸린 heredoc 본문을 종료 줄까지 읽어 세그먼트 input에 담는다.
  function readHeredocBodies() {
    while (pendingHeredocs.length > 0) {
      const heredoc = pendingHeredocs.shift();
      const lines = [];
      while (i < src.length) {
        const newline = src.indexOf("\n", i);
        const end = newline < 0 ? src.length : newline;
        const line = src.slice(i, end);
        const compared = heredoc.stripTabs ? line.replace(/^\t+/, "") : line;
        if (compared === heredoc.delimiter) {
          i = end + 1;
          break;
        }
        // `$(cat <<EOF ... EOF)`처럼 종료 줄 바로 뒤에서 명령 치환을 닫는 형태.
        if (heredoc.inSub && compared.startsWith(`${heredoc.delimiter})`)) {
          i += line.length - compared.length + heredoc.delimiter.length;
          break;
        }
        lines.push(line);
        i = end + 1;
      }
      heredoc.segment.input.push(lines.join("\n"));
    }
  }

  // 명령 목록을 읽는다. stopAtParen이면 짝 없는 `)`에서 멈춘다(명령 치환 안쪽).
  function parseList(inSub, stopAtParen) {
    let segment = { tokens: [], input: [], inSubstitution: inSub };
    let depth = 0;
    const endSegment = () => {
      if (segment.tokens.length > 0) segments.push(segment);
      segment = { tokens: [], input: [], inSubstitution: inSub };
    };
    while (i < src.length) {
      skipBlanks();
      if (i >= src.length) break;
      const c = src[i];
      const next = src[i + 1];
      if (c === "#") {
        while (i < src.length && src[i] !== "\n") i++;
      } else if (c === "\n") {
        endSegment();
        i++;
        readHeredocBodies();
      } else if ((c === "<" || c === ">") && next === "(") {
        i++;
        segment.tokens.push(readSubstitution());
      } else if (c === "<" || c === ">" || (c === "&" && next === ">")) {
        readRedirect(segment, inSub);
      } else if (/\d/.test(c) && /^\d+[<>]/.test(src.slice(i, i + 12))) {
        while (/\d/.test(src[i])) i++;
        readRedirect(segment, inSub);
      } else if (c === ";" || c === "&" || c === "|") {
        endSegment();
        i += next === c || (c === "|" && next === "&") || (c === ";" && next === "&") ? 2 : 1;
      } else if (c === "(") {
        endSegment();
        depth++;
        i++;
      } else if (c === ")") {
        endSegment();
        i++;
        if (depth > 0) depth--;
        else if (stopAtParen) return;
      } else {
        const start = i;
        const word = readWord();
        if (word !== null) segment.tokens.push(word);
        else if (i === start) i++;
      }
    }
    endSegment();
  }

  parseList(inSubstitution, false);
  return { segments, redirects };
}

function parse(command, inSubstitution, depth) {
  const result = { segments: [], redirects: [] };
  if (typeof command !== "string" || command.trim() === "" || depth > MAX_DEPTH) return result;
  const raw = scan(command, inSubstitution);
  result.redirects.push(...raw.redirects);
  for (const segment of raw.segments) expand(segment.tokens, segment, result, depth);
  return result;
}

// 래퍼를 벗기고, 셸·eval이 실행하는 스크립트와 xargs·find -exec가 실행하는 명령을 다시 세그먼트로 만든다.
function expand(tokens, raw, result, depth) {
  const argv = unwrap(tokens);
  if (argv.length === 0) return;
  const program = baseName(argv[0]);
  const addScript = (script) => {
    const inner = parse(script, raw.inSubstitution, depth + 1);
    result.segments.push(...inner.segments);
    result.redirects.push(...inner.redirects);
  };
  if (SHELLS.has(program)) {
    const { script, readsStdin } = shellInvocation(argv);
    if (script !== null) return addScript(script);
    if (readsStdin) raw.input.forEach(addScript);
  }
  if (program === "eval") return addScript(argv.slice(1).join(" "));
  result.segments.push({ argv, input: raw.input, inSubstitution: raw.inSubstitution });
  const nested = program === "xargs" ? [xargsCommand(argv)] : program === "find" ? findExecCommands(argv) : [];
  for (const command of nested) expand(command, { input: [], inSubstitution: raw.inSubstitution }, result, depth);
}

/**
 * 셸 명령을 해석한다.
 * - segments: 실행되는 명령마다 { argv(래퍼를 벗긴 프로그램과 인자), input(heredoc·here-string 본문), inSubstitution(명령 치환 안) }.
 *   xargs·find -exec는 자기 세그먼트와 함께 실행할 명령을 별도 세그먼트로 더한다. bash -c·eval은 안쪽 명령만 남긴다.
 * - redirects: 파일 리다이렉션 { op, target }. heredoc과 fd 복제(`2>&1`)는 뺀다.
 */
export function parseShell(command) {
  return parse(command, false, 0);
}

/** 명령 문자열을 세그먼트별 토큰 목록(argv)으로 나눈다. */
export function commandSegments(command) {
  return parseShell(command).segments.map((segment) => segment.argv);
}
