// Runs `scripts/check.sh db` in a throwaway repository with a fake `supabase` and `docker`. The fake
// logs each command with the project id and ports of the config it was pointed at.
import { assert, assertEquals, assertStringIncludes } from "jsr:@std/assert@1";

const repo = new URL("..", import.meta.url).pathname;

const fakeSupabase = `#!/usr/bin/env bash
workdir=$PWD
if [ "$1" = --workdir ]; then workdir=$2; shift 2; fi
[ "$1" = --version ] && { sed -n '/setup-cli/,/version:/s/.*version: *//p' "$ROOT/main/.github/workflows/ci.yml"; exit; }
config=$workdir/supabase/config.jsonc
id=\${SUPABASE_PROJECT_ID:-$(sed -n 's/^  "project_id": "\\(.*\\)",/\\1/p' "$config")}
ports=$(sed -nE '/^ *\\/\\//d; s/.*port": ([0-9]+).*/\\1/p' "$config" | paste -sd, -)
echo "$id|$ports|$*" >>"$ROOT/log"
case $1 in
  status) exit 1 ;;
  start)
    # With MEET=n, wait until n stacks have started, so that the runs overlap.
    for _ in $(seq 100); do
      [ "$(grep -c '|start$' "$ROOT/log")" -ge "\${MEET:-1}" ] && break
      sleep 0.1
    done
    # With SIGNAL_START=name, check.sh gets that signal while this command goes on starting.
    if [ -n "\${SIGNAL_START:-}" ]; then
      kill -"$SIGNAL_START" $PPID
      sleep 1
      echo "$id|$ports|started" >>"$ROOT/log"
    fi
    exit 0
    ;;
esac
[ "$1 $2" = "\${KILL_AT:-}" ] && kill -9 $PPID
[ "$1 $2" != "\${FAIL:-}" ]
`;

type Call = { project: string; ports: string[]; command: string };

class Sandbox {
  constructor(readonly root: string) {}

  static async use(body: (sandbox: Sandbox) => Promise<void>) {
    const root = await Deno.realPath(await Deno.makeTempDir());
    try {
      const sandbox = new Sandbox(root);
      await sandbox.create();
      await body(sandbox);
    } finally {
      await Deno.remove(root, { recursive: true });
    }
  }

  async bash(script: string, cwd = this.root) {
    const out = await new Deno.Command("bash", {
      args: ["-c", script],
      cwd,
      stdout: "piped",
      stderr: "piped",
    }).output();
    const text = new TextDecoder();
    return {
      code: out.code,
      output: text.decode(out.stdout) + text.decode(out.stderr),
    };
  }

  private async create() {
    await Deno.mkdir(`${this.root}/bin`);
    await Deno.writeTextFile(`${this.root}/bin/supabase`, fakeSupabase);
    await Deno.writeTextFile(`${this.root}/bin/docker`, "#!/bin/sh\n");
    await Deno.writeTextFile(`${this.root}/log`, "");
    const result = await this.bash(`set -e
      chmod +x bin/*
      mkdir -p main/scripts main/.github/workflows main/supabase
      cp '${repo}'scripts/{check,check_comments,worktree_stack}.sh main/scripts/
      cp '${repo}.github/workflows/ci.yml' main/.github/workflows/
      cp '${repo}supabase/config.jsonc' main/supabase/
      cd main
      git init -q
      git add .
      git -c user.name=t -c user.email=t@example.com -c core.hooksPath=/dev/null \\
        -c commit.gpgsign=false commit -qm x
      git worktree add -q ../one
      git worktree add -q ../two`);
    assertEquals(result.code, 0, result.output);
  }

  checkDb(checkout: string, env = "") {
    return this.bash(
      `export ROOT='${this.root}' PATH='${this.root}/bin':"$PATH" ${env}
       scripts/check.sh db`,
      `${this.root}/${checkout}`,
    );
  }

  async calls(): Promise<Call[]> {
    const log = (await Deno.readTextFile(`${this.root}/log`)).trim();
    return log.split("\n").map((line) => {
      const [project, ports, command] = line.split("|");
      return { project, ports: ports.split(","), command };
    });
  }
}

const checks = [
  "db reset",
  "db schema declarative sync --exit-code --strict-coverage",
  "db lint --schema public,private --fail-on error",
  "test db",
];

Deno.test("the main checkout checks its own stack and leaves it running", async () => {
  await Sandbox.use(async (sandbox) => {
    const result = await sandbox.checkDb("main");
    assertEquals(result.code, 0, result.output);
    const calls = await sandbox.calls();
    assertEquals(calls.map((c) => c.command), ["status", "start", ...checks]);
    for (const call of calls) {
      assertEquals(call.project, "mealnation");
      assert(call.ports.includes("54322"));
    }
  });
});

Deno.test("a worktree never points a command at the main checkout's stack", async () => {
  await Sandbox.use(async (sandbox) => {
    const main = await sandbox.checkDb("main");
    assertEquals(main.code, 0, main.output);
    const mainPorts = (await sandbox.calls())[0].ports;

    await Deno.writeTextFile(`${sandbox.root}/log`, "");
    const result = await sandbox.checkDb(
      "one",
      "SUPABASE_PROJECT_ID=mealnation",
    );
    assertEquals(result.code, 0, result.output);
    const calls = await sandbox.calls();
    const commands = calls.map((c) => c.command);
    for (const check of checks) assert(commands.includes(check), check);
    for (const call of calls) {
      assert(call.project !== "mealnation", call.command);
      assertEquals(call.ports.length, mainPorts.length);
      assertEquals(new Set(call.ports).size, call.ports.length);
      assertEquals(call.ports.filter((p) => mainPorts.includes(p)), []);
    }
  });
});

Deno.test("a worktree's stack is removed and its files are unchanged, also after a failure", async () => {
  await Sandbox.use(async (sandbox) => {
    const result = await sandbox.checkDb("one", "FAIL='db reset'");
    assertEquals(result.code, 1, result.output);
    assertStringIncludes(result.output, "FAIL  db: reset");
    const calls = await sandbox.calls();
    const last = calls[calls.length - 1];
    assertEquals(last.command, `stop --project-id ${last.project} --no-backup`);
    const status = await sandbox.bash(
      "git status --porcelain",
      `${sandbox.root}/one`,
    );
    assertEquals(status.output, "");
  });
});

Deno.test("worktrees checked at the same time get different projects and ports", async () => {
  await Sandbox.use(async (sandbox) => {
    const results = await Promise.all(
      ["one", "two"].map((name) => sandbox.checkDb(name, "MEET=2")),
    );
    for (const result of results) assertEquals(result.code, 0, result.output);
    const [a, b] = (await sandbox.calls()).filter((c) => c.command === "start");
    assert(a.project !== b.project);
    assertEquals(a.ports.filter((p) => b.ports.includes(p)), []);
  });
});

for (const [signal, code] of [["HUP", 129], ["INT", 130], ["TERM", 143]]) {
  Deno.test(`a SIG${signal} while the stack starts removes it once it has started`, async () => {
    await Sandbox.use(async (sandbox) => {
      const result = await sandbox.checkDb("one", `SIGNAL_START=${signal}`);
      assertEquals(result.code, code, result.output);
      const calls = await sandbox.calls();
      assertEquals(calls.map((c) => c.command), [
        "status",
        "start",
        "started",
        `stop --project-id ${calls[0].project} --no-backup`,
      ]);
      const slots = await sandbox.bash("ls main/.git/check-db");
      assertEquals(slots.output, "1.lock\n");
    });
  });
}

Deno.test("the next run removes every stack that killed runs left behind", async () => {
  await Sandbox.use(async (sandbox) => {
    await Promise.all(
      ["one", "two"].map((name) =>
        sandbox.checkDb(name, "MEET=2 KILL_AT='db reset'")
      ),
    );
    const started = (await sandbox.calls()).filter((c) =>
      c.command === "start"
    );
    assertEquals(started.length, 2);

    await Deno.writeTextFile(`${sandbox.root}/log`, "");
    const result = await sandbox.checkDb("one");
    assertEquals(result.code, 0, result.output);
    const commands = (await sandbox.calls()).map((c) => c.command);
    for (const { project } of started) {
      assert(commands.includes(`stop --project-id ${project} --no-backup`));
    }
  });
});

Deno.test("a worktree fails before touching any stack when the config has no project id", async () => {
  await Sandbox.use(async (sandbox) => {
    const config = `${sandbox.root}/one/supabase/config.jsonc`;
    const text = await Deno.readTextFile(config);
    await Deno.writeTextFile(config, text.replace('"project_id"', '"other"'));
    const result = await sandbox.checkDb("one");
    assertEquals(result.code, 1, result.output);
    assertStringIncludes(result.output, "FAIL  db: a stack for this worktree");
    assertEquals(await Deno.readTextFile(`${sandbox.root}/log`), "");
  });
});
