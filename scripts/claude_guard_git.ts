// Claude Code PreToolUse hook for Bash (.claude/settings.json). Blocks two git commands that the
// permission rules in that file can't catch reliably, because those rules only match command text:
//   - a push that updates main, including a bare `git push` while main is checked out;
//   - a commit that skips the pre-commit hook (`--no-verify` / `-n`).
// A blocked call exits 2 with the reason on stderr, which Claude Code shows to the agent.
//
// Run: deno run --allow-run=git scripts/claude_guard_git.ts  (hook input JSON on stdin)

const PROTECTED = "main";

// blockReason returns why the command must not run, or null when it may. currentBranch is the
// branch checked out where the command runs ("" when detached or unknown).
export function blockReason(
  command: string,
  currentBranch: string,
): string | null {
  for (const words of commandWords(command)) {
    const git = gitSubcommand(words);
    if (!git) continue;
    if (git.sub === "push" && pushesProtected(git.args, currentBranch)) {
      return `Pushing to ${PROTECTED} is not allowed. Push a branch and open a pull request.`;
    }
    if (git.sub === "commit" && skipsHooks(git.args)) {
      return "Committing with --no-verify is not allowed: the pre-commit hook runs scripts/check.sh. " +
        "Fix the failing checks instead.";
    }
  }
  return null;
}

// commandWords splits a shell command into simple commands (at ; & | && || and newlines) and each
// into words, honouring quotes and backslashes. Approximate, but enough to read git arguments.
function commandWords(command: string): string[][] {
  const commands: string[][] = [];
  let words: string[] = [];
  let word: string | null = null;
  const endWord = () => {
    if (word !== null) words.push(word);
    word = null;
  };
  for (let i = 0; i < command.length; i++) {
    const c = command[i];
    if (c === "'" || c === '"') {
      const close = command.indexOf(c, i + 1);
      const end = close === -1 ? command.length : close;
      word = (word ?? "") + command.slice(i + 1, end);
      i = end;
    } else if (c === "\\" && i + 1 < command.length) {
      word = (word ?? "") + command[++i];
    } else if (";&|\n".includes(c)) {
      endWord();
      if (words.length) commands.push(words);
      words = [];
    } else if (/\s/.test(c)) {
      endWord();
    } else {
      word = (word ?? "") + c;
    }
  }
  endWord();
  if (words.length) commands.push(words);
  return commands;
}

// Options of `git` itself that take a separate value, e.g. `git -C dir push`.
const GIT_OPTS_WITH_VALUE = new Set([
  "-C",
  "-c",
  "--git-dir",
  "--work-tree",
  "--namespace",
]);

function gitSubcommand(
  words: string[],
): { sub: string; args: string[] } | null {
  let i = 0;
  while (i < words.length && /^[A-Za-z_][A-Za-z0-9_]*=/.test(words[i])) i++; // FOO=bar git ...
  if (i >= words.length || !/(^|\/)git$/.test(words[i])) return null;
  i++;
  while (i < words.length && words[i].startsWith("-")) {
    i += GIT_OPTS_WITH_VALUE.has(words[i]) ? 2 : 1;
  }
  if (i >= words.length) return null;
  return { sub: words[i], args: words.slice(i + 1) };
}

// Options of `git push` that take a separate value.
const PUSH_OPTS_WITH_VALUE = new Set([
  "-o",
  "--push-option",
  "--repo",
  "--receive-pack",
  "--exec",
]);

function pushesProtected(args: string[], currentBranch: string): boolean {
  const positional: string[] = [];
  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    if (arg === "--all" || arg === "--mirror" || arg === "--branches") {
      return true;
    }
    if (PUSH_OPTS_WITH_VALUE.has(arg)) {
      i++;
      continue;
    }
    if (!arg.startsWith("-")) positional.push(arg);
  }
  const [, ...refspecs] = positional; // the first positional is the remote
  if (refspecs.length === 0) return currentBranch === PROTECTED; // `git push [remote]`
  return refspecs.some((spec) => {
    const dst = spec.replace(/^\+/, "").split(":").at(-1) ?? "";
    const target = dst === "HEAD" || dst === "@" ? currentBranch : dst;
    return target === PROTECTED || target === `refs/heads/${PROTECTED}`;
  });
}

// Options of `git commit` that take a separate value.
const COMMIT_OPTS_WITH_VALUE = new Set([
  "--message",
  "--file",
  "--author",
  "--date",
  "--template",
]);
const COMMIT_SHORT_WITH_VALUE = "mFcCt";

function skipsHooks(args: string[]): boolean {
  for (let i = 0; i < args.length; i++) {
    const arg = args[i];
    if (arg === "--") return false;
    if (arg === "--no-verify") return true;
    if (COMMIT_OPTS_WITH_VALUE.has(arg)) {
      i++;
    } else if (/^-[^-]/.test(arg)) {
      // Short flags may be combined (`-nm msg`). A value-taking flag ends the cluster: its value
      // is the rest of the word (`-m-n`) or, when nothing follows it, the next word.
      for (let j = 1; j < arg.length; j++) {
        if (arg[j] === "n") return true;
        if (COMMIT_SHORT_WITH_VALUE.includes(arg[j])) {
          if (j === arg.length - 1) i++;
          break;
        }
      }
    }
  }
  return false;
}

async function currentBranchAt(cwd: string): Promise<string> {
  try {
    const out = await new Deno.Command("git", {
      args: ["-C", cwd, "branch", "--show-current"],
      stdout: "piped",
      stderr: "null",
    }).output();
    return new TextDecoder().decode(out.stdout).trim();
  } catch {
    return "";
  }
}

if (import.meta.main) {
  const input = JSON.parse(await new Response(Deno.stdin.readable).text());
  const command: string = input?.tool_input?.command ?? "";
  if (/\bgit\b/.test(command)) {
    const reason = blockReason(
      command,
      await currentBranchAt(input?.cwd ?? Deno.cwd()),
    );
    if (reason) {
      console.error(reason);
      Deno.exit(2);
    }
  }
}
