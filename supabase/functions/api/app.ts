import { createRoute, OpenAPIHono, z } from "@hono/zod-openapi";

/**
 * The single HTTP API for MealNation (ADR-0005). Supabase routes requests for the
 * `api` function to `/api/*`, so every path is mounted under that base.
 *
 * `/health` and `/openapi.json` are public. Every other route must sit behind the
 * Supabase auth middleware (added with the first user route in M1, see architecture.md).
 */
export const app = new OpenAPIHono().basePath("/api");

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
