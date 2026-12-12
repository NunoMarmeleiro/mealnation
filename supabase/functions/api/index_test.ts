import { assertEquals } from "@std/assert";
import handler from "./index.ts";

// The Supabase runtime calls the entry point's default `fetch`; this guards its shape.
Deno.test("entry point serves /api/health", async () => {
  const res = await handler.fetch(new Request("http://localhost/api/health"));
  assertEquals(res.status, 200);
  await res.body?.cancel();
});
