# F07: Cook & deduct

- Status: Draft
- Milestone: M7
- Depends on: F02, F04, F06

## Problem
Stock only stays accurate if cooking updates it, and real cooking rarely matches the recipe: people use more garlic, substitute kale for spinach, skip an ingredient. Updating stock must take seconds and must reflect what was really used.

## User stories
- As a user, after a prep session or a meal I cooked for, I see the proposed deductions (recipes × portions).
- As a user, I change any amount, remove ingredients I skipped, add extras, and substitute another stock item for an ingredient.
- As a user, I choose which stock item to deduct from when I have several (e.g. the one expiring first is preselected).
- As a user, I say how many portions are left over from cooking for a meal and where they go (fridge/freezer); they become a batch.
- As a user, I undo a cook event if I made a mistake.

## Acceptance criteria
- [ ] Proposed deductions draw from stock items with the earliest expiry first (FEFO).
- [ ] The user can edit, remove, add and substitute lines before confirming; nothing changes before confirmation.
- [ ] Confirming writes one cook event and its `cook` movements atomically (`confirm_cook_event` RPC).
- [ ] Deducting more than is in stock is allowed but clamps to zero and flags the item for a stock check.
- [ ] Leftover portions become a batch (F06) with an eat-by date, not a stock item (ADR-0021).
- [ ] Households that do not track stock never see deductions; the calendar works the same (F05, F06).
- [ ] The cook event stores actual ingredients used; intake logging (F09) uses these, not the recipe defaults.
- [ ] Undo writes compensating movements for the whole event.
- [ ] Optional: "always use this substitution" remembers a substitution for future proposals.

## Data
`cook_events` (`household_id`, `prep_session_id?`, `meal_id?`, `portions_cooked`), `cook_event_lines` (food, quantity used, stock_item_id), movements with `cook_event_id`.

## API
All in Postgres, because no step needs AI or an external service (ADR-0017): a function that returns the proposed deductions (it gets its name when built); RPC `confirm_cook_event(payload)`; RPC `undo_cook_event(id)`.

## AI usage
None required. Optional later: voice ("I used half the onion and no cream") parsed into line edits.

## Out of scope
Recipe versioning from substitutions (could suggest saving a variant later).

## Open questions
- The calendar assumes cooking happened (ADR-0021), but deductions need a confirmation. When is the user asked?
- Should a meal's coverage reserve specific stock items, or only quantities?
