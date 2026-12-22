// Test helper: finds routes that break the rules every non-public route of `api` follows.
import type { Env } from "hono";
import type { OpenAPIHono } from "@hono/zod-openapi";
import { openApiConfig } from "./app.ts";

const METHODS = ["GET", "POST", "PUT", "PATCH", "DELETE"];
const ERROR_SCHEMA = "#/components/schemas/ErrorResponse";

type Operation = {
  responses: Record<string, { content?: Record<string, { schema?: { $ref?: string } }> }>;
};

/**
 * One line per broken rule, empty when `app` is sound. `publicRoutes` ("GET /api/health") are
 * not checked.
 */
export async function routeViolations<E extends Env>(
  app: OpenAPIHono<E>,
  publicRoutes: string[],
): Promise<string[]> {
  const paths = (app.getOpenAPI31Document(openApiConfig).paths ?? {}) as Record<
    string,
    Record<string, Operation>
  >;
  const violations: string[] = [];
  const checked = new Set(publicRoutes);

  const check = async (method: string, path: string, inContract: boolean) => {
    const route = `${method} ${path}`;
    if (checked.has(route)) return;
    checked.add(route);

    const res = await app.request(fillPath(path, () => "probe"), { method });
    await res.body?.cancel();
    if (res.status !== 401) {
      violations.push(`${route} answers ${res.status} without a token, not 401`);
    }

    if (!inContract) return;
    const operation = paths[fillPath(path, (name) => `{${name}}`)]?.[method.toLowerCase()];
    if (!operation) {
      violations.push(`${route} is not in the OpenAPI document`);
      return;
    }
    for (const status of ["401", "500"]) {
      const schema = operation.responses[status]?.content?.["application/json"]?.schema;
      if (schema?.$ref !== ERROR_SCHEMA) {
        violations.push(`${route} does not declare ${status} with the ErrorResponse body`);
      }
    }
  };

  // Read from the router, since the document omits plain Hono routes. "ALL" is middleware or a
  // catch-all, with no operation to document; it goes last so it can't pre-empt a route's check.
  const isAll = ({ method }: { method: string }) => method === "ALL";
  for (const { method, path } of app.routes.filter((r) => !isAll(r))) {
    await check(method, path, true);
  }
  for (const { path } of app.routes.filter(isAll)) {
    for (const method of METHODS) await check(method, path, false);
  }
  return violations;
}

/** Replaces Hono's `:name` and `:name{regex}` segments, and any `*`. */
function fillPath(path: string, param: (name: string) => string) {
  return path.replace(/:(\w+)[^/]*/g, (_, name) => param(name)).replaceAll("*", "probe");
}
