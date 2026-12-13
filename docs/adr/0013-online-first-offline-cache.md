# ADR-0013: Be online-first, with a local cache for the week plan, stock and the shopping list

- Status: Accepted
- Date: 2026-12-12

## Context

Supermarkets often have poor signal, and the shopping list must work there. Full offline-first sync (conflict resolution, sync engines) is a large investment.

## Decision

- The server is the source of truth. The app caches the current week's calendar (prep sessions, planned meals, batches), the stock list and the active shopping list in SwiftData for reading.
- Shopping check-offs made offline are queued locally and replayed on reconnect (they are idempotent `purchase` movements with a client-generated ID).
- Every other write requires a connection and shows a clear error offline.

## Consequences

- Simple mental model; the in-store flow keeps working.
- Revisit with a sync engine (PowerSync, ElectricSQL) only if offline editing beyond shopping becomes a real need.

## Alternatives considered

- Full offline-first sync now: high cost for little early value.
- No cache: the shopping list fails exactly where it is needed.
