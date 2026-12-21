import { assert, assertEquals } from "@std/assert";
import { app, ErrorResponse } from "./app.ts";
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

Deno.test("GET /api/me with an expired token is 401 with the contract's error body", async () => {
  const token = await projectKey.sign("8d0c8b8e-0000-4000-8000-000000000001", { expiresIn: -60 });
  const res = await app.request("/api/me", { headers: { Authorization: `Bearer ${token}` } });
  assertEquals(res.status, 401);
  assert(ErrorResponse.safeParse(await res.json()).success, "body is not an ErrorResponse");
});

Deno.test("GET /api/me when the caller has no profile row is 404", async () => {
  const token = await projectKey.sign("8d0c8b8e-0000-4000-8000-000000000001");
  await withFakePostgrest(
    // What PostgREST answers `.single()` when no row is visible.
    () =>
      Response.json({
        code: "PGRST116",
        details: "The result contains 0 rows",
        hint: null,
        message: "JSON object requested, multiple (or no) rows returned",
      }, { status: 406 }),
    async () => {
      const res = await app.request("/api/me", { headers: { Authorization: `Bearer ${token}` } });
      assertEquals(res.status, 404);
      assertEquals((await res.json()).code, "PROFILE_NOT_FOUND");
    },
  );
});

Deno.test("GET /api/me when the profile query fails is 500 with the contract's error body", async () => {
  const token = await projectKey.sign("8d0c8b8e-0000-4000-8000-000000000001");
  await withFakePostgrest(
    () => Response.json({ code: "57014", message: "canceling statement" }, { status: 500 }),
    async () => {
      const res = await app.request("/api/me", { headers: { Authorization: `Bearer ${token}` } });
      assertEquals(res.status, 500);
      assert(ErrorResponse.safeParse(await res.json()).success, "body is not an ErrorResponse");
    },
  );
});

Deno.test("the contract documents /api/me's error responses", async () => {
  const doc = await (await app.request("/api/openapi.json")).json();
  assertEquals(Object.keys(doc.paths["/api/me"].get.responses).sort(), [
    "200",
    "401",
    "404",
    "500",
  ]);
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
