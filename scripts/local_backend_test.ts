import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1";

const script = new URL("local_backend.sh", import.meta.url).pathname;

/** Stands in for the Supabase CLI: files in the test directory decide and record what it does. */
const supabaseStub = `#!/usr/bin/env bash
echo "$*" >>calls
case $1 in
  status) [ -f running ] ;;
  start) [ ! -f start_fails ] && touch running ;;
  functions)
    trap 'echo "runtime removed"; touch cleaned_up; exit 0' TERM
    echo "request served"
    echo "request failed" >&2
    [ -f serve_fails ] && exit 3
    echo $$ >server_pid
    while [ -f server_pid ]; do sleep 0.05; done
    ;;
esac
`;

type Backend = {
  dir: string;
  process: Deno.ChildProcess;
  exists: (file: string) => Promise<boolean>;
  read: (file: string) => Promise<string>;
};

/** Runs a copy of the script in a new directory that holds `files`, with the stub on its PATH. */
async function withBackend(
  files: string[],
  test: (backend: Backend) => Promise<void>,
) {
  const dir = await Deno.makeTempDir();
  await Deno.mkdir(`${dir}/scripts`);
  await Deno.mkdir(`${dir}/bin`);
  await Deno.copyFile(script, `${dir}/scripts/local_backend.sh`);
  await Deno.writeTextFile(`${dir}/bin/supabase`, supabaseStub, {
    mode: 0o755,
  });
  for (const file of files) await Deno.writeTextFile(`${dir}/${file}`, "");
  const process = new Deno.Command("bash", {
    args: [
      "-c",
      'PATH="$PWD/bin:/usr/bin:/bin" exec bash scripts/local_backend.sh',
    ],
    cwd: dir,
    stdin: "null",
    stdout: "piped",
    stderr: "piped",
  }).spawn();
  const read = (file: string) => Deno.readTextFile(`${dir}/${file}`);
  const exists = (file: string) => read(file).then(() => true, () => false);
  try {
    await test({ dir, process, read, exists });
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
}

async function finish(process: Deno.ChildProcess) {
  const { code, stdout, stderr } = await process.output();
  const text = new TextDecoder();
  return { code, output: text.decode(stdout) + text.decode(stderr) };
}

async function untilStarted({ exists }: Backend) {
  for (let i = 0; i < 200; i++) {
    if (await exists("server_pid")) return;
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
  throw new Error("the function server never started");
}

Deno.test("starts a stopped stack, then serves the api function", async () => {
  await withBackend(["serve_fails"], async ({ process, read }) => {
    await finish(process);
    assertEquals(
      await read("calls"),
      "status\nstart\nfunctions serve api\n",
    );
  });
});

Deno.test("leaves a running stack alone", async () => {
  await withBackend(["running", "serve_fails"], async ({ process, read }) => {
    await finish(process);
    assertEquals(await read("calls"), "status\nfunctions serve api\n");
  });
});

Deno.test("fails with a clear message when the stack cannot start", async () => {
  await withBackend(["start_fails"], async ({ process, read }) => {
    const { code, output } = await finish(process);
    assertEquals(code, 1);
    assertStringIncludes(output, "supabase start failed");
    assertEquals(await read("calls"), "status\nstart\n");
  });
});

Deno.test("sends function output to the terminal and the log file", async () => {
  await withBackend(["running", "serve_fails"], async ({ process, read }) => {
    const { code, output } = await finish(process);
    const log = await read(".logs/api.log");
    for (const line of ["request served", "request failed"]) {
      assertStringIncludes(output, line);
      assertStringIncludes(log, line);
    }
    assertEquals(code, 3, "the exit code is the function server's");
  });
});

for (const signal of ["SIGINT", "SIGTERM"] as const) {
  Deno.test(`${signal} stops the function server and waits for its cleanup`, async () => {
    await withBackend(["running"], async (backend) => {
      await untilStarted(backend);
      backend.process.kill(signal);
      // Removing server_pid ends the stub, so a missed signal fails the test instead of hanging it.
      const giveUp = setTimeout(
        () => Deno.remove(`${backend.dir}/server_pid`),
        10_000,
      );
      await backend.process.status;
      clearTimeout(giveUp);
      assertEquals(await backend.exists("cleaned_up"), true);
      const { code } = await finish(backend.process);
      assertEquals(code, 0);
      assertStringIncludes(
        await backend.read(".logs/api.log"),
        "runtime removed",
      );
      assertEquals(
        await backend.read("calls"),
        "status\nfunctions serve api\n",
      );
    });
  });
}
