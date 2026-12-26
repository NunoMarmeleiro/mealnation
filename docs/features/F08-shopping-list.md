# F08: Shopping list

- Status: Draft
- Milestone: M8
- Depends on: F05, F06, F02

## Problem
Shopping trips take long when people wander and forget things, and waste happens when they buy what they already have. The list should be quick to build, ordered for the store, and update stock when ticked.

## User stories
- As a user, I get suggestions: ingredients for the week's prep sessions and cooking for meals, for dishes with a recipe (minus stock when tracked, rounded to pack sizes) and staples below their threshold. I pick which to add.
- As a user, I add any item manually.
- As a user, items are grouped by store aisle category.
- As a user, ticking an item in the store adds it to stock (with location and default expiry), even offline.

## Acceptance criteria
- [ ] Suggestions never include quantities already covered by stock (SQL test).
- [ ] Quantities round up to the product pack size when known (e.g. need 300 g, pack 500 g → 1 pack).
- [ ] The user explicitly accepts suggestions; nothing is auto-added.
- [ ] Ticking an item writes a `purchase` movement with a client ID; offline ticks queue and replay idempotently (ADR-0013).
- [ ] Items are grouped by category with a stable store order the user can rearrange.
- [ ] Shopping list is shared within the household in real time (M12).

## Data
`shopping_list_items` (`household_id`, `food_id?`, `product_id?`, `free_text?`, `quantity`, `unit`, `category`, `source: plan|staple|manual`, `checked_at`, `client_id`).

## API
RPC `shopping_suggestions(household_id, from, to)`; direct CRUD, except the columns that `check_off_item` controls (ADR-0017); RPC `check_off_item(id, client_id, location, expires_on?)`.

## AI usage
None in M8. Later idea: cheapest-store price comparison.

## Out of scope
Online grocery ordering integrations.

## Open questions
- Category list: fixed seed or learned from the user's reordering?
