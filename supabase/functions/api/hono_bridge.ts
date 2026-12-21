// Runs @supabase/middleware entries as one Hono middleware. Copied from the Hono bridge in
// supabase/server examples/frameworks/hono, which replaces the deprecated Hono adapter.
import type { Context, MiddlewareHandler, Next } from "hono";
import { createMiddleware } from "hono/factory";
import { bufferRequest, pipeline, seedContext } from "@supabase/middleware";
import type { AnyEntry, Contributions, ValidateEntries } from "@supabase/middleware";

// The engine's conflict message instead of a middleware type when the entries don't compose.
type Bridge<Entries extends readonly AnyEntry[]> = [ValidateEntries<Entries>] extends [true]
  ? MiddlewareHandler<{ Variables: Contributions<Entries> }>
  : ValidateEntries<Entries>;

const HANDOFF = Symbol("toHono.handoff");
interface Handoff {
  c: Context;
  next: Next;
}

/** Folds the entries once; each request carries its Hono context through them under a symbol. */
export function toHono<const Entries extends readonly AnyEntry[]>(
  entries: Entries,
): Bridge<Entries> {
  const run = pipeline(entries as readonly AnyEntry[], async (_req, ctx) => {
    const { c, next } = (ctx as Record<symbol, Handoff>)[HANDOFF];
    for (const [key, value] of Object.entries(ctx)) {
      c.set(key as never, value as never);
    }
    await next();
    return c.res;
  });

  return createMiddleware(async (c, next) => {
    // An entry and the route must read the same cached body.
    if (c.req.raw.body) c.req.raw = bufferRequest(c.req.raw);
    const res = await run(c.req.raw, {
      ...seedContext(c.env),
      [HANDOFF]: { c, next } satisfies Handoff,
    });
    if (res !== c.res) {
      // Hono's `res` setter copies the old headers onto the new response; clear it first.
      c.res = undefined as never;
      c.res = res;
    }
  }) as never;
}
