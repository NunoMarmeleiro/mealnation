# ADR-0009: Model stock as an append-only movement ledger

- Status: Accepted
- Date: 2026-12-12

## Context

The stock manager is the second pillar of the product, after the meal-prep calendar (ADR-0015). Stock changes from many sources (purchases, cooking with user corrections, scans, waste, manual edits, moves between fridge and freezer). Users need to trust the numbers, undo mistakes and see where food went.

## Decision

- `stock_movements` is append-only: `stock_item_id`, signed `quantity_delta` (canonical unit), `reason` (`purchase`, `cook`, `adjust`, `waste`, `scan`, `move`), optional `cook_event_id` / `shopping_list_item_id`, `created_by`, `created_at`.
- `stock_items.quantity` is maintained by a trigger on insert; clients write movements only, through `record_stock_movement(...)`.
- Undo = a compensating movement. Movements are never updated or deleted.
- A move between locations is two movements (out of one item, into another) in one transaction.

## Consequences

- Full history, undo, waste statistics and "you usually buy X every 10 days" insights come for free.
- Slightly more complex writes; covered by SQL tests.

## Alternatives considered

- Mutable quantity column only: simple, but no history, no undo, and silent drift.
