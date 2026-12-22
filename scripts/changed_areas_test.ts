import { assertEquals } from "jsr:@std/assert@^1";

const script = new URL("./changed_areas.sh", import.meta.url).pathname;

async function areas(path: string) {
  const out = await new Deno.Command("bash", {
    args: ["-c", 'echo "$1" | bash "$2"', "_", path, script],
  }).output();
  return new TextDecoder().decode(out.stdout).trim();
}

Deno.test("source files also run the docs area, which checks their names", async () => {
  assertEquals(await areas("apps/ios/MealNation/RootView.swift"), "ios docs");
  assertEquals(await areas("supabase/functions/api/app.ts"), "backend docs");
  assertEquals(await areas("supabase/schemas/private.sql"), "db docs");
});

Deno.test("the worktree's own stack is checked by the db area", async () => {
  assertEquals(await areas("scripts/worktree_stack.sh"), "db docs");
});

Deno.test("other files run only their own area", async () => {
  assertEquals(await areas("apps/ios/project.yml"), "ios");
  assertEquals(await areas("README.md"), "docs");
  assertEquals(await areas(".gitignore"), "");
});
