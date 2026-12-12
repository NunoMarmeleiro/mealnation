# ADR-0007: Generate the API contract from Zod and the clients from the contract

- Status: Accepted
- Date: 2026-12-12

## Context

Two native clients in two languages will call the same API. Hand-written DTOs drift.

## Decision

- Routes are declared with `@hono/zod-openapi`. Zod schemas validate requests and responses and generate the OpenAPI 3.1 document.
- `deno task openapi` writes `contracts/openapi.json`, which is committed. CI fails if it is stale.
- iOS: an `APIClient` target in `MealNationKit` uses Apple's `swift-openapi-generator` build plugin on that file (set up with the first real endpoint in M1). Android: OpenAPI Generator (Kotlin) in M10.

## Consequences

- Changing an endpoint means changing a Zod schema, regenerating the contract, and fixing compile errors in the clients.
- The generated code is never edited by hand.

## Alternatives considered

- Hand-written Swift models: drift and duplication.
- GraphQL: more machinery than a small API needs.
