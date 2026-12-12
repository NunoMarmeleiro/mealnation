// Fails if a relative Markdown link points at a file that does not exist.
// Run: deno run --allow-read scripts/check_links.ts
import { walk } from "jsr:@std/fs@^1/walk";
import { dirname, fromFileUrl, join, relative } from "jsr:@std/path@^1";

const root = join(dirname(fromFileUrl(import.meta.url)), "..");
const skip = [/node_modules/, /\.git\//, /\.build/, /\.xcodeproj/];
const link = /\]\(([^)\s]+)\)/g;
let broken = 0;

for await (const entry of walk(root, { exts: [".md"], skip })) {
  const text = await Deno.readTextFile(entry.path);
  for (const [, target] of text.matchAll(link)) {
    if (/^(https?:|mailto:|#)/.test(target)) continue;
    const path = join(dirname(entry.path), decodeURI(target.split("#")[0]));
    try {
      await Deno.stat(path);
    } catch {
      broken++;
      console.error(`${relative(root, entry.path)}: broken link → ${target}`);
    }
  }
}

if (broken > 0) Deno.exit(1);
console.log("All relative Markdown links resolve.");
