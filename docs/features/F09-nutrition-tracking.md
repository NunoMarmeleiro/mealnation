# F09: Nutrition tracking & targets

- Status: Draft
- Milestone: M10
- Depends on: F01, F04, F05, F07

## Problem
Gym-goers need kcal and protein without weighing everything, and vegans/vegetarians want to know they are not missing B12, iron, zinc, calcium, iodine, omega-3 or vitamin D. Logging must mostly happen automatically from cooking.

## User stories
- As a user, a meal I ate (F05) logs its nutrients without any action from me.
- As a user, I log a quick extra (a banana, a protein shake) by search or barcode.
- As a gym-goer, I see today's kcal and protein against my targets, and a weekly average.
- As a vegan, I see a 7-day micronutrient view highlighting gaps, with food suggestions from my recipes and stock.
- As a planner, I see each day's planned nutrition on the calendar before I cook it.

## Acceptance criteria
- [ ] Logging a cooked portion uses the cook event's actual ingredients (F07) divided by portions.
- [ ] Daily totals and 7-day averages computed in SQL; values match a hand-calculated fixture (test).
- [ ] Micronutrient gaps flag nutrients under 70% of target on the 7-day average; B12 is always flagged for vegans without a logged supplement.
- [ ] Planned-day nutrition shows before cooking, from recipes × portions; dishes without a recipe are shown as unknown.
- [ ] Estimated nutrient values are marked as estimates in the UI.
- [ ] Apple Health export of dietary energy and protein (optional, later).

## Data
`intake_logs` (`profile_id`, `eaten_at`, `cook_event_id?`, `food_id?`, `quantity`, `unit`, nutrients snapshot); view `daily_nutrition`.

## API
A Postgres function adds to `intake_logs`, because the nutrients snapshot is calculated from the food or cook event (ADR-0017); RPC `nutrition_summary(profile_id, from, to)`.

## AI usage
None required. Later: meal photo → estimated log, flagged as estimate.

## Out of scope
Medical advice; supplements tracking beyond a simple "supplement" food.

## Open questions
- A meal with 2 people is one block: whose intake log does it fill?
- Reference values source for micronutrient targets (EFSA vs. US DRI)? Proposal: default chosen by the user's region, configurable. (Owner: user.)
