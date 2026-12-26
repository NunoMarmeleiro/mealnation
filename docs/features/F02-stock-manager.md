# F02: Stock manager

- Status: Ready
- Milestone: M6
- Depends on: F01 (household exists), F04 (foods)

## Problem
The stock manager makes the plan honest about ingredients. People waste time and money because they do not know what they have, what is about to expire, or what is running low. Coverage, cook & deduct and shopping read and write stock; the calendar works without it.

## User stories
- As a user, I see everything I have, grouped by pantry, fridge and freezer, with quantity and expiry.
- As a user, I add an item by searching a food, choosing quantity, unit, location and an optional expiry date.
- As a user, I adjust a quantity, move an item (fridge → freezer), or mark it as wasted, with one gesture.
- As a user, I see "use soon" items (expiring within N days) at the top.
- As a user, I set a low-stock threshold on staples (rice, oats, eggs) and see which are low.
- As a user, I see an item's history (bought, cooked, wasted) and can undo the last change.
- As a user, I see my ready portions (batches from F06) in a read-only section, with portions left and eat-by date.

## Acceptance criteria
- [ ] Stock list groups items by location and sorts by expiry (soonest first), then name.
- [ ] Adding an item creates the stock item (if new) and a `purchase` or `adjust` movement atomically via `record_stock_movement`.
- [ ] Quantity is never written directly; it equals the sum of movements (SQL test).
- [ ] Moving an item writes two `move` movements in one transaction; the total household quantity is unchanged (SQL test).
- [ ] Marking as wasted writes a `waste` movement; wasted quantity per month is queryable.
- [ ] Undo writes a compensating movement; history shows both.
- [ ] Items at or below their low-stock threshold appear in a "Running low" section.
- [ ] Items expiring within 3 days (configurable) appear in "Use soon".
- [ ] Opening an item (setting `opened_on`) can shorten its expiry using the food's opened shelf life, if known.
- [ ] Quantities display in friendly units (1.2 kg, 3 eggs) but are stored canonically (g, ml, unit).
- [ ] RLS: users only see and change stock of households they belong to (SQL test with two users).
- [ ] A read-only "Ready portions" section lists batches with portions left, grouped by fridge and freezer (batches are not stock items, ADR-0021).
- [ ] Stock list is cached for offline reading (ADR-0013).

## Data
`foods` (seed with a small common-foods set), `stock_items` (`household_id`, `food_id`, `product_id?`, `location stock_location`, `quantity numeric`, `unit measure_unit`, `expires_on date?`, `opened_on date?`, `low_stock_threshold numeric?`), `stock_movements` (ADR-0009).

## API
RPC `record_stock_movement(stock_item_id | new item fields, quantity_delta, reason, client_id)`; RPC `move_stock(stock_item_id, to_location, quantity)`. Reads directly from `stock_items` (view `stock_overview` with food name, nutrients, status flags).

## AI usage
None (capture by camera is F03).

## Out of scope
Barcode and photo capture (F03), deductions from cooking (F07), editing batches (F06).

## Open questions
- How is an ingredient kept after an advance step stored, such as soaked soy in the freezer? Its weight and nutrients per 100 g differ from the dry food.
- Should identical foods with different expiry dates be separate stock items (batches)? Proposal: yes, one stock item per food + location + expiry date.
