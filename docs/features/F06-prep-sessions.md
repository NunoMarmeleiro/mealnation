# F06: Prep sessions

- Status: Draft
- Milestone: M2 (sessions and batches), M9 (AI merged timeline)
- Depends on: F04, F05

## Problem
Cooking every day takes 1–2 hours. Batch cooking once or twice a week covers most meals in a fraction of that, but people lose track of what they cooked, how many portions are left and what to eat first. Prep sessions are the "cook" events of the calendar, and batches are what they produce.

## User stories
- As a user, I put a prep session on the calendar (e.g. Sunday 17:00, 90 minutes) and choose the recipes and portions to cook.
- As a user, I see the batches it will produce and assign their portions to the week's planned meals.
- As a user, I see which portions go to the fridge and which to the freezer, based on when they will be eaten.
- As a user, I mark the session cooked; its batches become available, with an eat-by date per location.
- As a user, I see for each batch how many portions are left and which to eat first.
- As a user, I get one merged timeline: what to start first, what runs in parallel (oven + stove), shared chopping (M9).

## Acceptance criteria
- [ ] A prep session is a calendar event with date, start time and target duration, and appears in the week view (F05).
- [ ] Adding a recipe × portions to a session creates a batch; batch portions can be assigned to planned meals (F05).
- [ ] Portions eaten more than N days after cooking (default 3) are suggested for the freezer, the rest for the fridge.
- [ ] Marking a session cooked sets `cooked_at` and each batch's eat-by date from its location and the recipe's fridge/freezer shelf life (default 3 days fridge, 90 days freezer).
- [ ] Marking a session cooked works for households that do not track stock; when stock is tracked it opens cook & deduct (F07) for all its recipes at once.
- [ ] Portions left = portions cooked − portions of planned meals marked eaten, computed in SQL (SQL test).
- [ ] The merged timeline (M9) is a proposal from `prep-session`, editable before starting.
- [ ] RLS: prep sessions and batches are scoped to the household (SQL test).

## Data
`prep_sessions` (`household_id`, `date`, `starts_at`, `target_minutes`, `cooked_at?`), `batches` (`household_id`, `prep_session_id?`, `recipe_id`, `portions`, `location stock_location`, `eat_by date?`); view `batch_overview` with portions left. ADR-0015.

## API
Direct CRUD on `prep_sessions` and `batches`, except the columns that `mark_prep_session_cooked` controls (ADR-0017); RPC `mark_prep_session_cooked(id)`; `POST /api/prep-sessions/{id}/timeline` → proposal (M9).

## AI usage
`prep-session` (M9): input recipes with steps and equipment; output ordered steps with start offsets and parallel lanes.

## Out of scope
Timers and notifications while cooking (later idea).

## Open questions
- Model kitchen equipment (oven count, hobs) in the profile?
- Can one planned meal take portions from two batches? Proposal: no, one batch per planned meal.
