import { assertEquals } from "jsr:@std/assert@^1";
import { blockReason } from "./claude_guard_git.ts";

const blocked = (command: string, branch = "feature") =>
  blockReason(command, branch) !== null;

Deno.test("blocks pushes that name main as the destination", () => {
  for (
    const cmd of [
      "git push origin main",
      "git push -u origin main",
      "git push --force origin main",
      "git push origin +main",
      "git push origin HEAD:main",
      "git push origin feature:refs/heads/main",
      "git -C . push origin main",
      "git -c push.default=current push origin main",
      "cd apps && git push origin main",
      "git push origin feature main",
      "git push --all origin",
      "git push --mirror",
    ]
  ) assertEquals(blocked(cmd), true, cmd);
});

Deno.test("blocks an implicit push while main is checked out", () => {
  assertEquals(blocked("git push", "main"), true);
  assertEquals(blocked("git push origin", "main"), true);
  assertEquals(blocked("git push origin HEAD", "main"), true);
});

Deno.test("allows pushes of other branches", () => {
  for (
    const cmd of [
      "git push",
      "git push origin",
      "git push -u origin feature",
      "git push origin main-fix",
      "git push origin main:feature",
      "git push origin HEAD",
      "git push --tags origin",
      "git push -o ci.skip origin feature",
    ]
  ) assertEquals(blocked(cmd), false, cmd);
  assertEquals(blocked("git push origin feature", "main"), false);
});

Deno.test("blocks commits that skip the pre-commit hook", () => {
  for (
    const cmd of [
      "git commit --no-verify -m wip",
      "git commit -m wip --no-verify",
      "git commit -n -m wip",
      "git commit -nm wip",
      "git commit -an -m wip",
      "git add . && git commit -nm wip",
      'git commit -m "msg" -n',
      "git commit -m msg --no-verify",
    ]
  ) assertEquals(blocked(cmd), true, cmd);
});

Deno.test("allows ordinary commits and other commands", () => {
  for (
    const cmd of [
      "git commit -m wip",
      "git commit -am 'fix -n flag'",
      "git commit -m-n",
      'git commit -m "use --no-verify carefully"',
      "git commit --message -n",
      "echo 'a; git push origin main'",
      "git status",
      "git log -n 5",
      "echo git push origin main",
      "deno test",
    ]
  ) assertEquals(blocked(cmd), false, cmd);
});
