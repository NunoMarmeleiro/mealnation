import { assertEquals } from "@std/assert";
import { app } from "./app.ts";

Deno.test("GET /api/health returns ok", async () => {
  const res = await app.request("/api/health");
  assertEquals(res.status, 200);
  const body = await res.json();
  assertEquals(body.status, "ok");
});

Deno.test("GET /api/openapi.json documents the health route", async () => {
  const res = await app.request("/api/openapi.json");
  assertEquals(res.status, 200);
  const doc = await res.json();
  assertEquals(doc.paths["/api/health"].get.operationId, "getHealth");
});
