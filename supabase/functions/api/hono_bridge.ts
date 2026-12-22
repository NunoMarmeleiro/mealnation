// Runs @supabase/middleware entries as one Hono middleware. It replaces the deprecated Hono adapter.
//
// Copied from supabase/server; only comments and formatting differ:
// https://github.com/supabase/server/blob/f3a0e3c75fe638a8a12087a79b34348d54e2868c/examples/frameworks/hono/supabase-middleware.ts
//
// MIT License
//
// Copyright (c) 2026 Supabase
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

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
