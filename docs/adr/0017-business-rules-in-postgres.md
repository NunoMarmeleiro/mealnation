# ADR-0017: Keep business rules in Postgres, and the API for AI and external services

- Status: Accepted
- Date: 2026-12-18

Supersedes [ADR-0008](0008-data-access-split.md).

## Context

iOS now and Android later share one Supabase backend. ADR-0008 let shared rules live in "SQL or the API", so the same kind of rule could end up in two places. It also did not say when a rule should be a constraint, a view, a function or a trigger, or how a refused action reaches the screen.

## Decision

**Placement**

- Every business rule lives in Postgres. The `api` Edge Function handles AI and external services, makes no business decisions and returns proposals only. A confirmed proposal is saved by a Postgres function.
- Use the first tool that can express the rule: type, key or constraint; RLS policy or grant; view; function; trigger. [architecture.md](../architecture.md#where-a-rule-goes) says what each is for. No stored procedures.
- Simple single-table edits stay direct writes under constraints and RLS. Once an action has a function, direct writes to the columns it controls are revoked.
- A table or view in `public` grants nothing by default: its schema file states what signed-in users may do, and `anon` gets nothing. A request without a user token then fails instead of returning no rows, which a client could mistake for empty data (added in #44).
- A function that writes columns its caller cannot write runs with definer rights, which can bypass RLS. It fixes its `search_path`, checks for itself that the caller may act on the household, and is executable only by signed-in users. Views run with the caller's rights.

**Names and schemas**

- Two schemas: `public` for what clients may use, `private` for helpers and trigger functions.
- Glossary names: nouns for tables and views (`planned_meals`), verb and noun for actions (`copy_week`), the rule being kept for triggers (`household_goes_with_last_member`).
- The boundaries are households, recipes (with foods), planning, stock, shopping and nutrition. They do not get a schema each.

**Errors**

- The database decides that an action fails and why. It raises a stable snake_case code, such as `not_enough_portions`, as the exception's message, because a SQLSTATE holds only five characters. Developer detail goes in the detail field.

**What this replaces in other ADRs**

- ADR-0008: all of it. Direct access under RLS is kept and restated here; "SQL or the API" and API routes that orchestrate steps are gone.
- [ADR-0002](0002-native-clients-swiftui-first.md): only "on the server or in SQL (see ADR-0008)". Shared business logic lives in Postgres.
- [ADR-0005](0005-single-edge-function-api.md): only the scope of "server logic". The single `api` function stays, for AI and external services.

## Consequences

- iOS, Android and any later client follow the same rules, permissions and error codes.
- Cooking with deductions is a Postgres function, not an API workflow.
- The existing trigger functions move from `public` to `private`, with the same behaviour and rights. A pgTAP test guards this.
- More logic is written in SQL, so every rule and permission is tested with pgTAP as a signed-in user, including attempts to bypass a function with a direct write.
- A definer function without its own household check is a security hole; reviews look for it.

## Alternatives considered

- Rules in the `api` function, or a separate .NET or Java API: Supabase already provides the REST API and auth in front of Postgres. With plain Postgres, a separate API would be the better choice.
- One Postgres schema or database per boundary: more structure than one database needs.
- Events between boundaries, and microservices: over-engineering now.
