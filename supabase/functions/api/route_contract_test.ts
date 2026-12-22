import { assertEquals } from "@std/assert";
import type { MiddlewareHandler } from "hono";
import { createRoute, OpenAPIHono } from "@hono/zod-openapi";
import { app, ErrorResponse } from "./app.ts";
import { routeViolations } from "./route_violations.ts";

/** The only routes that answer without a user token. Every other route is checked. */
const PUBLIC_ROUTES = ["GET /api/health", "GET /api/openapi.json"];

const errorResponse = {
  description: "An error",
  content: { "application/json": { schema: ErrorResponse } },
};
const declaredErrors = { 401: errorResponse, 500: errorResponse };

/** An app shaped like the real one: `above` registers routes before the auth middleware. */
function sampleApp(
  { above, below }: Partial<Record<"above" | "below", (app: OpenAPIHono) => void>>,
) {
  const sample = new OpenAPIHono().basePath("/api");
  sample.get("/health", (c) => c.text("ok"));
  above?.(sample);
  sample.use("*", refuse);
  below?.(sample);
  return sample;
}

/** Stands in for the auth middleware: no request here carries a token. */
const refuse: MiddlewareHandler = (c, _next) =>
  Promise.resolve(c.json({ message: "No token", code: "NO_TOKEN" }, 401));

const documented = (
  method: "get" | "post" | "delete",
  path: string,
  responses: Parameters<typeof createRoute>[0]["responses"] = declaredErrors,
) =>
(sample: OpenAPIHono) => {
  sample.openapi(createRoute({ method, path, responses }), (c) => c.text("reached"));
};

Deno.test("every route of the api that is not public requires a token and declares its errors", async () => {
  assertEquals(await routeViolations(app, PUBLIC_ROUTES), []);
});

Deno.test("a route below the auth middleware that declares its errors is accepted", async () => {
  const sample = sampleApp({ below: documented("delete", "/batches/{id}") });
  assertEquals(await routeViolations(sample, PUBLIC_ROUTES), []);
});

Deno.test("a route above the auth middleware is reported, whatever its method and parameters", async () => {
  const sample = sampleApp({ above: documented("post", "/batches/{id}/portions") });
  assertEquals(await routeViolations(sample, PUBLIC_ROUTES), [
    "POST /api/batches/:id/portions answers 200 without a token, not 401",
  ]);
});

Deno.test("a catch-all above the auth middleware is reported for every method", async () => {
  const sample = sampleApp({ above: (s) => s.all("/files/*", (c) => c.text("reached")) });
  assertEquals(
    await routeViolations(sample, PUBLIC_ROUTES),
    [
      ...["GET", "POST", "PUT", "PATCH", "DELETE"].map((method) =>
        `${method} /api/files/* answers 200 without a token, not 401`
      ),
      "ALL /api/files/* is not in the OpenAPI document",
    ],
  );
});

for (const pattern of ["[0-9]+", "[0-9]{4}", "[a-z]+/[a-z]+"]) {
  Deno.test(`routes above the auth middleware whose parameter must match ${pattern} are reported`, async () => {
    const path = `/files/:id{${pattern}}`;
    const sample = sampleApp({
      above: (s) => {
        s.get(path, (c) => c.text("reached"));
        s.all(`${path}/pages`, (c) => c.text("reached"));
      },
    });
    assertEquals(await routeViolations(sample, PUBLIC_ROUTES), [
      `GET /api${path} answers 200 without a token, not 401`,
      `GET /api${path} is not in the OpenAPI document`,
      ...["GET", "POST", "PUT", "PATCH", "DELETE"].map((method) =>
        `${method} /api${path}/pages answers 200 without a token, not 401`
      ),
      `ALL /api${path}/pages is not in the OpenAPI document`,
    ]);
  });
}

Deno.test("auth on some values of a parameter does not guard a route for other values", async () => {
  const sample = sampleApp({
    above: (s) => {
      s.use("/files/:slug{[a-z]+}", refuse);
      s.get("/files/:id{[0-9]+}", (c) => c.text("reached"));
    },
  });
  assertEquals(await routeViolations(sample, PUBLIC_ROUTES), [
    "GET /api/files/:id{[0-9]+} answers 200 without a token, not 401",
    "GET /api/files/:id{[0-9]+} is not in the OpenAPI document",
  ]);
});

Deno.test("a handler for all methods below the auth middleware is reported, middleware is not", async () => {
  const sample = sampleApp({
    below: (s) => {
      s.use("/files", (_c, next) => next());
      s.all("/files", (c) => c.text("reached"));
    },
  });
  assertEquals(await routeViolations(sample, PUBLIC_ROUTES), [
    "ALL /api/files is not in the OpenAPI document",
  ]);
});

for (const status of [401, 500] as const) {
  Deno.test(`a route that does not declare its ${status} is reported`, async () => {
    const { [status]: _, ...others } = declaredErrors;
    const sample = sampleApp({ below: documented("delete", "/batches/{id}", others) });
    assertEquals(await routeViolations(sample, PUBLIC_ROUTES), [
      `DELETE /api/batches/:id does not declare ${status} with the ErrorResponse body`,
    ]);
  });

  Deno.test(`a route that declares its ${status} with another body is reported`, async () => {
    const responses = { ...declaredErrors, [status]: { description: "No body" } };
    const sample = sampleApp({ below: documented("delete", "/batches/{id}", responses) });
    assertEquals(await routeViolations(sample, PUBLIC_ROUTES), [
      `DELETE /api/batches/:id does not declare ${status} with the ErrorResponse body`,
    ]);
  });
}

Deno.test("middleware on a route's own path does not hide its missing declarations", async () => {
  const sample = sampleApp({
    below: (s) => {
      s.use("/batches", (_c, next) => next());
      documented("get", "/batches", { 401: errorResponse })(s);
    },
  });
  assertEquals(await routeViolations(sample, PUBLIC_ROUTES), [
    "GET /api/batches does not declare 500 with the ErrorResponse body",
  ]);
});

Deno.test("a plain Hono route, absent from the contract, is reported", async () => {
  const sample = sampleApp({ below: (s) => s.get("/batches/:id{[0-9]+}", (c) => c.text("ok")) });
  assertEquals(await routeViolations(sample, PUBLIC_ROUTES), [
    "GET /api/batches/:id{[0-9]+} is not in the OpenAPI document",
  ]);
});
