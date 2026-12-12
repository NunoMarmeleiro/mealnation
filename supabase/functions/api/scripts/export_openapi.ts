// Writes the API contract to contracts/openapi.json. Run: deno task openapi
import { app, openApiConfig } from "../app.ts";

const doc = app.getOpenAPI31Document(openApiConfig);
const target = new URL("../../../../contracts/openapi.json", import.meta.url);
await Deno.writeTextFile(target, JSON.stringify(doc, null, 2) + "\n");
console.log(`Wrote ${target.pathname}`);
