# F07: Cook & deduct

- Status: Draft
- Milestone: M5
- Depends on: F02, F04, F06

## Problem
Stock only stays accurate if cooking updates it, and real cooking rarely matches the recipe: people use more garlic, swap spinach for kale, skip an ingredient. Updating stock must take seconds and must reflect what was really used.

## User stories
- As a user, I mark a prep session or a fresh-cooked planned meal as cooked, and see the proposed deductions (recipes × servings).
- As a user, I change any amount, remove ingredients I skipped, add extras, and swap an ingredient for another stock item.
- As a user, I choose which stock item to deduct from when I have several (e.g. the one expiring first is preselected).
- As a user, I say how many portions are left over from a fresh cook and where they go (fridge/freezer); they become a batch.
- As a user, I undo a cook event if I made a mistake.

## Acceptance criteria
- [ ] Proposed deductions draw from stock items with the earliest expiry first (FEFO).
- [ ] The user can edit, remove, add and swap lines before confirming; nothing changes before confirmation.
- [ ] Confirming writes one cook event and its `cook` movements atomically (`confirm_cook_event` RPC).
- [ ] Deducting more than is in stock is allowed but clamps to zero and flags the item for a stock check.
- [ ] Leftover portions become a batch (F06) with an eat-by date, not a stock item (ADR-0015).
- [ ] Households that do not track stock skip deductions; marking cooked still works (F05, F06).
- [ ] The cook event stores actual ingredients used; intake logging (F09) uses these, not the recipe defaults.
- [ ] Undo writes compensating movements for the whole event.
- [ ] Optional: "always use this swap" remembers a substitution for future proposals.

## Data
`cook_events` (`household_id`, `prep_session_id?`, `planned_meal_id?`, `servings_cooked`), `cook_event_lines` (food, quantity used, stock_item_id), movements with `cook_event_id`.

## API
All in Postgres, because no step needs AI or an external service (ADR-0017): a function that returns the proposed deductions (it gets its name when built); RPC `confirm_cook_event(payload)`; RPC `undo_cook_event(id)`.

## AI usage
None required. Optional later: voice ("I used half the onion and no cream") parsed into line edits.

## Out of scope
Recipe versioning from swaps (could suggest saving a variant later).

## Open questions
- Should a planned meal's coverage reserve specific stock items, or only quantities?
