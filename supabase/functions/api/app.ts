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

const ErrorResponse = z
  .object({ message: z.string(), code: z.string() })
  .openapi("ErrorResponse");

type ProfileRow = {
  id: string;
  name: string | null;
  household_members: { household_id: string; role: "owner" | "member" }[];
};

const MeResponse = z
  .object({
    profile: z.object({ id: z.uuid(), name: z.string().nullable() }),
    households: z.array(z.object({ id: z.uuid(), role: z.enum(["owner", "member"]) })),
  })
  .openapi("MeResponse");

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
      401: {
        description: "No valid user token",
        content: { "application/json": { schema: ErrorResponse } },
      },
    },
  }),
  async (c) => {
    const { supabase, jwtClaims } = c.var;
    const { data, error } = await supabase
      .from("profiles")
      .select("id, name, household_members(household_id, role)")
      .eq("id", jwtClaims.sub)
      .single<ProfileRow>();
    if (error) throw new Error(`reading the caller's profile failed: ${error.message}`);
    return c.json({
      profile: { id: data.id, name: data.name },
      households: data.household_members.map((m) => ({ id: m.household_id, role: m.role })),
    }, 200);
  },
);
