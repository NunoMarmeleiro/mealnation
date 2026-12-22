// Test helper: finds routes that break the rules every non-public route of `api` follows.
//
// Hono lists `app.use` and `app.all` alike, as method "ALL". As Hono's own `inspectRoutes` does, this
// takes a function with a `next` parameter for middleware and any other for a handler, which must be
// in the OpenAPI document. So an `app.all` handler that declares `next` escapes that one check (it
// must still answer 401), and middleware that doesn't declare `next` is reported.
import { type Env, Hono } from "hono";
import { inspectRoutes } from "hono/dev";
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

    // "~" so that a value-restricted middleware is unlikely to match and hide an open route.
    const res = await withAnyValue(app, path).request(fillPath(path, () => "~probe~"), { method });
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

  // Read from the router, since the document omits plain Hono routes. "ALL" goes last so that
  // middleware on a route's own path can't pre-empt the route's check.
  const isAll = ({ method }: { method: string }) => method === "ALL";
  for (const { method, path } of app.routes.filter((r) => !isAll(r))) {
    await check(method, path, true);
  }
  for (const { path } of app.routes.filter(isAll)) {
    for (const method of METHODS) await check(method, path, false);
  }
  for (const { method, path, isMiddleware } of inspectRoutes(app)) {
    if (method === "ALL" && !isMiddleware) {
      violations.push(`ALL ${path} is not in the OpenAPI document`);
    }
  }
  return violations;
}

/** Hono's `:name` and `:name{regex}` segments; the regex may hold a "/" and a `{2}`. */
const PARAMETER = /:(\w+)(?:\{(?:[^{}]|\{[^{}]*\})*\})?[^/]*/g;

/** The same routes in the same order, but `path` takes any parameter value, so a probe reaches it. */
function withAnyValue<E extends Env>(app: OpenAPIHono<E>, path: string) {
  const copy = new Hono<E>();
  for (const route of app.routes) {
    const open = route.path === path ? path.replace(PARAMETER, ":$1") : route.path;
    copy.on(route.method, open, route.handler);
  }
  return copy;
}

/** Replaces each parameter, and any `*`. */
function fillPath(path: string, param: (name: string) => string) {
  return path.replace(PARAMETER, (_, name) => param(name)).replaceAll("*", "probe");
}
