import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1";

const scripts = new URL(".", import.meta.url).pathname;

async function run(cmd: string, args: string[], cwd: string, stdin = "") {
  const child = new Deno.Command(cmd, {
    args,
    cwd,
    stdin: "piped",
    stdout: "piped",
    stderr: "piped",
  }).spawn();
  const writer = child.stdin.getWriter();
  await writer.write(new TextEncoder().encode(stdin));
  await writer.close();
  const out = await child.output();
  const text = new TextDecoder();
  return {
    code: out.code,
    stdout: text.decode(out.stdout),
    stderr: text.decode(out.stderr),
  };
}

/** Runs a copy of the hook in a new repository whose only commit holds the scripts. */
async function stop(input: Record<string, unknown>, breakGit: boolean) {
  const dir = await Deno.makeTempDir();
  const git = async (...args: string[]) => {
    const result = await run("git", args, dir);
    assertEquals(result.code, 0, result.stderr);
  };
  try {
    await Deno.mkdir(`${dir}/scripts`);
    for (const name of ["claude_stop_check.sh", "changed_areas.sh"]) {
      await Deno.copyFile(`${scripts}${name}`, `${dir}/scripts/${name}`);
    }
    await git("init", "-q");
    await git("add", ".");
    await git(
      ...["-c", "user.name=t", "-c", "user.email=t@example.com"],
      ...["-c", "core.hooksPath=/dev/null", "-c", "commit.gpgsign=false"],
      ...["commit", "-qm", "x"],
    );
    if (breakGit) await git("config", "core.bare", "true");
    return await run(
      "bash",
      ["scripts/claude_stop_check.sh"],
      dir,
      JSON.stringify(input),
    );
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
}

Deno.test("lets the turn end when nothing changed", async () => {
  const result = await stop({ stop_hook_active: false }, false);
  assertEquals(result.code, 0, result.stderr);
  assertEquals(result.stdout, "");
});

Deno.test("blocks the turn when git status fails", async () => {
  const result = await stop({ stop_hook_active: false }, true);
  assertEquals(result.code, 2);
  assertStringIncludes(result.stderr, "git status failed");
});

Deno.test("only warns when git still fails after blocking once", async () => {
  const result = await stop({ stop_hook_active: true }, true);
  assertEquals(result.code, 0, result.stderr);
  assertStringIncludes(
    JSON.parse(result.stdout).systemMessage,
    "nothing was checked",
  );
});
