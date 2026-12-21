import { createRoute, OpenAPIHono, z } from "@hono/zod-openapi";
import type { MiddlewareHandler } from "hono";
import { withRequiredClaims } from "@supabase/server/middleware/required-claims";
import { withSupabaseClient } from "@supabase/server/middleware/client";
import { toHono } from "./hono_bridge.ts";

/**
 * The single HTTP API for MealNation (ADR-0005). Supabase routes requests for the
 * `api` function to `/api/*`, so every path is mounted under that base.
 *
 * `/health` and `/openapi.json` are public and registered first. Every route after the auth
 * middleware answers only a signed-in caller and reads through the caller-scoped client.
 */
const requireUser = toHono([withRequiredClaims(), withSupabaseClient()]);
type UserEnv = typeof requireUser extends MiddlewareHandler<infer E> ? E : never;

export const app = new OpenAPIHono<UserEnv>().basePath("/api");

const HealthResponse = z
  .object({ status: z.literal("ok"), time: z.iso.datetime() })
  .openapi("HealthResponse");

app.openapi(
  createRoute({
    method: "get",
    path: "/health",
    operationId: "getHealth",
    responses: {
      200: {
        description: "Service is up",
        content: { "application/json": { schema: HealthResponse } },
      },
    },
  }),
  (c) => c.json({ status: "ok" as const, time: new Date().toISOString() }, 200),
);

export const openApiConfig = {
  openapi: "3.1.0",
  info: { title: "MealNation API", version: "0.1.0" },
  servers: [{ url: "http://127.0.0.1:54321/functions/v1", description: "Local Supabase" }],
};

app.doc31("/openapi.json", openApiConfig);

// Hono runs middleware only for routes registered after it, so public routes stay above.
app.use("*", requireUser);

app.openAPIRegistry.registerComponent("securitySchemes", "bearerAuth", {
  type: "http",
  scheme: "bearer",
  description: "The signed-in user's Supabase access token.",
});

/** What every error response carries, including the auth middleware's 401. */
export const ErrorResponse = z
  .object({ message: z.string(), code: z.string() })
  .openapi("ErrorResponse");

const errorContent = { "application/json": { schema: ErrorResponse } };

const HouseholdRole = z.enum(["owner", "member"]);

type ProfileRow = {
  id: string;
  name: string | null;
  household_members: { household_id: string; role: z.infer<typeof HouseholdRole> }[];
};

const MeResponse = z
  .object({
    profile: z.object({ id: z.uuid(), name: z.string().nullable() }),
    households: z.array(z.object({ id: z.uuid(), role: HouseholdRole })),
  })
  .openapi("MeResponse");

// The deliberate API path probe from #5, an exception to "api only for LLM or external services".
// Plain reads go direct to Postgres; don't copy this (docs/architecture.md#request-paths).
app.openapi(
  createRoute({
    method: "get",
    path: "/me",
    operationId: "getMe",
    security: [{ bearerAuth: [] }],
    responses: {
      200: {
        description: "The caller's profile and the households they are a member of",
        content: { "application/json": { schema: MeResponse } },
      },
      401: { description: "No valid user token", content: errorContent },
      404: { description: "The caller has no profile", content: errorContent },
      500: { description: "Reading the caller's profile failed", content: errorContent },
    },
  }),
  async (c) => {
    const { supabase, jwtClaims } = c.var;
    const { data, error } = await supabase
      .from("profiles")
      .select("id, name, household_members(household_id, role)")
      .eq("id", jwtClaims.sub)
      .single<ProfileRow>();
    // PostgREST's code for `.single()` finding no row: no profile visible to the caller.
    if (error?.code === "PGRST116") {
      return c.json({ message: "You have no profile", code: "PROFILE_NOT_FOUND" }, 404);
    }
    if (error) {
      console.error("reading the caller's profile failed", error);
      return c.json({ message: "Reading your profile failed", code: "PROFILE_READ_FAILED" }, 500);
    }
    return c.json({
      profile: { id: data.id, name: data.name },
      households: data.household_members.map((m) => ({ id: m.household_id, role: m.role })),
    }, 200);
  },
);
