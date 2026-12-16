import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1";

const script = new URL("./check_comments.sh", import.meta.url).pathname;

async function run(cmd: string, args: string[], cwd: string) {
  const out = await new Deno.Command(cmd, {
    args,
    cwd,
    stdout: "piped",
    stderr: "piped",
  })
    .output();
  const text = new TextDecoder();
  return {
    code: out.code,
    stdout: text.decode(out.stdout),
    stderr: text.decode(out.stderr),
  };
}

async function check(files: Record<string, string>) {
  const dir = await Deno.makeTempDir();
  try {
    await run("git", ["init", "-q"], dir);
    for (const [name, body] of Object.entries(files)) {
      await Deno.mkdir(`${dir}/${name}`.replace(/\/[^/]+$/, ""), {
        recursive: true,
      });
      await Deno.writeTextFile(`${dir}/${name}`, body);
    }
    return await run(script, ["."], dir);
  } finally {
    await Deno.remove(dir, { recursive: true });
  }
}

Deno.test("passes comment blocks of up to 2 lines", async () => {
  const result = await check({
    "a.sql": "-- one\n-- two\nselect 1;\n-- three\nselect 2;\n",
    "b.swift":
      "let x = 1\n/// doc\nlet y = 2 // trailing comments do not count\n",
  });
  assertEquals(result.code, 0, result.stdout);
});

Deno.test("fails a block of 3 lines and names file, line and length", async () => {
  const result = await check({
    "a.sql": "select 1;\n-- one\n-- two\n-- three\nselect 2;\n",
  });
  assertEquals(result.code, 1);
  assertStringIncludes(
    result.stdout,
    "a.sql:2: comment block of 3 lines (max 2)",
  );
});

Deno.test("exempts the opening header, also after a shebang", async () => {
  const result = await check({
    "run.sh": "#!/usr/bin/env bash\n# one\n#\n# three\nset -eu\n",
    "lib.ts": "// one\n// two\n// three\n\nexport const x = 1;\n",
  });
  assertEquals(result.code, 0, result.stdout);
});

Deno.test("a long block after code is not a header", async () => {
  const result = await check({
    "ci.yml": "name: CI\n\n# one\n# two\n# three\non: push\n",
  });
  assertEquals(result.code, 1);
  assertStringIncludes(result.stdout, "ci.yml:3:");
});

Deno.test("a blank line splits blocks", async () => {
  const result = await check({
    "a.sql": "select 1;\n-- one\n-- two\n\n-- three\nselect 2;\n",
  });
  assertEquals(result.code, 0, result.stdout);
});

Deno.test("ignores file types it does not know", async () => {
  const result = await check({ "notes.md": "# one\n# two\n# three\n" });
  assertEquals(result.code, 0, result.stdout);
});
