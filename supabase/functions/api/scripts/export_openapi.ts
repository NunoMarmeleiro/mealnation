// Writes the API contract to contracts/openapi.json. Run: deno task openapi
// With --check, compares instead of writing and fails if the committed contract is stale.
import { app, openApiConfig } from "../app.ts";

const doc = app.getOpenAPI31Document(openApiConfig);
const json = JSON.stringify(doc, null, 2) + "\n";
const target = new URL("../../../../contracts/openapi.json", import.meta.url);

if (Deno.args.includes("--check")) {
  if (await Deno.readTextFile(target) !== json) {
    console.error("contracts/openapi.json is stale: run `deno task openapi`");
    Deno.exit(1);
  }
  console.log("contracts/openapi.json is up to date.");
} else {
  await Deno.writeTextFile(target, json);
  console.log(`Wrote ${target.pathname}`);
}
