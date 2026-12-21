import { assertEquals } from "@std/assert";
import { app } from "./app.ts";
import { newSigningKey } from "./test_auth.ts";

const supabaseUrl = "http://supabase.test";
const projectKey = await newSigningKey("project-key");
Deno.env.set("SUPABASE_URL", supabaseUrl);
Deno.env.set("SUPABASE_PUBLISHABLE_KEY", "sb_publishable_test");
Deno.env.set("SUPABASE_JWKS", JSON.stringify(projectKey.jwks));

/** Stands in for PostgREST: answers each request with `answer`, restoring `fetch` afterwards. */
async function withFakePostgrest(
  answer: (req: Request) => Response,
  run: () => Promise<void>,
) {
  const realFetch = globalThis.fetch;
  globalThis.fetch = (input, init) => Promise.resolve(answer(new Request(input, init)));
  try {
    await run();
  } finally {
    globalThis.fetch = realFetch;
  }
}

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

Deno.test("GET /api/me without a token is 401", async () => {
  const res = await app.request("/api/me");
  assertEquals(res.status, 401);
  await res.body?.cancel();
});

Deno.test("GET /api/me with a token signed by another key is 401", async () => {
  const otherKey = await newSigningKey("project-key");
  const token = await otherKey.sign("8d0c8b8e-0000-4000-8000-000000000001");
  const res = await app.request("/api/me", { headers: { Authorization: `Bearer ${token}` } });
  assertEquals(res.status, 401);
  await res.body?.cancel();
});

Deno.test("GET /api/me returns the caller's profile and households, read as the caller", async () => {
  const userId = "8d0c8b8e-0000-4000-8000-000000000001";
  const householdId = "5f1e2d3c-0000-4000-8000-000000000002";
  const token = await projectKey.sign(userId);
  const tokensSeen: (string | null)[] = [];

  await withFakePostgrest((req) => {
    tokensSeen.push(req.headers.get("Authorization"));
    return Response.json({
      id: userId,
      name: "Ana",
      household_members: [{ household_id: householdId, role: "owner" }],
    });
  }, async () => {
    const res = await app.request("/api/me", { headers: { Authorization: `Bearer ${token}` } });
    assertEquals(res.status, 200);
    assertEquals(await res.json(), {
      profile: { id: userId, name: "Ana" },
      households: [{ id: householdId, role: "owner" }],
    });
  });

  assertEquals(tokensSeen, [`Bearer ${token}`]);
});
