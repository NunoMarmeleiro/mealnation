# F05: Meal calendar

- Status: Ready for M1, Draft for M11
- Milestone: M1 (calendar), M11 (AI plan generation)
- Depends on: nothing beyond sign-in and a household

## Problem
This is the core of MealNation. Deciding every day what to cook and eat takes time and leads to takeaways and waste. The calendar treats meals like meetings: blocks of time you create, move and delete, so the week's eating and cooking are decided once and visible all week. It must be useful with nothing but typed names ([ADR-0021](../adr/0021-meals-first-cooking-covers-them.md)).

M1 is a paper diary: write a meal down, move it, cross it out. If a paper diary couldn't do it, question whether it belongs in M1.

## User stories
- As a user, the app opens on my calendar, and I add a meal by typing a name and choosing a day and time.
- As a user, I see which meals still need cooking.
- As a user, I cook a dish right before its meal and see cooking and eating as one block in two colours.
- As a user, I say what stays fixed: when I start, when I eat or when I finish.
- As a user, I combine dishes in one meal, including food I don't cook (takeaway, food someone else made, a can of chickpeas).
- As a user, I move, edit, skip or delete a meal.
- As a user, I look at a whole week and copy last week's plan as a starting point.
- As a user, I ask the AI for a week plan that respects my diet, targets, cooking-time budget and, when tracked, my stock, and I edit it before accepting (M11).

## Examples

| Situation | In the calendar |
|---|---|
| Fixed point "start at 13:00", cook 30 min, eat 30 min | Cooking 13:00–13:30, eating 13:30–14:00 |
| Fixed point "eat at 14:00", cook 30 min | Cooking 13:30–14:00, eating from 14:00 |
| The same meal, with cooking moved earlier | Cooking 13:00–13:30, a gap, eating from 14:00 |
| "Start at 13:00" with nothing to cook | Eating from 13:00 |
| Fried tofu and peas, with rice someone else made | One meal, two dishes: one cooked for the meal, one with no cooking |
| Takeaway | One meal with one dish that needs no cooking |

## Layout
Chosen on 2026-12-26 from three prototypes (#52): an hour grid in the style of Apple's Calendar.

- **Grid**: days are columns and every hour has the same height, so heights show real time. Overlapping blocks share the column side by side. A block shorter than 15 minutes is drawn as 15, and counts as 15 for overlaps. The hour labels and the day titles stay in place while scrolling, and a red line marks now.
- **Views**: day, 3 days (the default, starting today) and week (from its first day). Day and 3 days are swiped one day at a time, the week one week at a time. The calendar, and so the day picker, reaches one year back and two years ahead.
- **Changing view**: a button at the top right names the current view and lists the others. Pinching does the same, one view at a time, and zooms in on the day under the fingers. Both exist because nothing on screen shows that pinching works. The time of day on screen stays the same.
- **Sideways**: turning the phone from day or 3 days shows the week with wider columns; turning it back returns to the view before.
- **Blocks**: cooking is orange and eating is green, in one block; a gap between them is pale green. A dish that needs cooking gives the block a dashed orange border and a pan. A skipped meal is grey and struck through, a past one is faded.
- **Taps**: a block opens its details; an empty slot adds a meal at that time.
- **M2**: a prep session is a purple block that lists the meals it covers; an advance step is a small blue marker at its time.

Rejected: folding empty hours (the whole day fits on one screen, but an hour changes place from page to page), and a small map of the week above a single day (only one day is readable). Month and year views were tried and wait until after M1: they are for looking further ahead, not for planning the week.

## Acceptance criteria
M1:

- [x] A prototype decides the layout, starting from the style of Apple's Calendar (#52, see Layout).
- [x] The calendar opens on three days starting today, on an hour grid (#11).
- [ ] Day, 3 days and week can be chosen with a button or by pinching, and turning the phone sideways shows the week (#56).
- [x] A meal can be created from a name, a day and a time; eating lasts 30 minutes by default (#11).
- [x] A meal always has at least one named dish, saved with it in one transaction (SQL test, #11).
- [x] Meals may overlap and may be added in the past (#11).
- [x] RLS: members see and change only their household's meals (SQL test with two users, #11).
- [ ] A dish without a source shows as "needs cooking" (#53).
- [ ] A meal has cooking exactly when one of its dishes is cooked for it; cooking is on the same day and ends no later than eating starts (SQL test, #53).
- [ ] The fixed point stays in place when a duration changes or the cooking is removed (#53).
- [ ] A meal can have several dishes, each with its own source; "no cooking" takes an optional note (#54).
- [ ] A meal has a number of people (1 by default) and an optional meal type that never restricts its time (#54).
- [ ] Meals can be edited, moved with their cooking, soft-deleted and skipped (#12).
- [ ] A meal counts as eaten once its time has passed, unless skipped; the user confirms nothing (#12).
- [ ] Copying a week duplicates its meals and dishes into the target week, not marked skipped (SQL test, #13).
- [ ] Copying a week always asks for confirmation. When the target week already has meals, the user chooses: add the copies beside them, replace them, or cancel. Replaced meals are soft-deleted, and a retry never copies twice (SQL test, #13).
- [ ] The current week is cached for offline reading (ADR-0013, #14).

M11:

- [ ] The AI plan respects diet exclusions (zero violations in tests), daily time budget and targets within a tolerance, prefers stock when tracked, and is a proposal until accepted.

## Data
- `meals`: `household_id`, `date`, `eats_at time`, `eat_minutes` (default 30), `cooks_at time?`, `cook_minutes?`, `fixed_point` (`start`, `eat`, `finish`), `people` (default 1), `meal_type?`, `skipped_at?`, deletion marker (ADR-0016).
- `meal_dishes`: `household_id`, `meal_id`, `position`, `name`, `source dish_source?` (null means needs cooking), `note?`. M2 adds the link to a batch, M4 the link to a recipe.
- Enums `fixed_point`, `meal_type` (`breakfast`, `lunch`, `dinner`, `snack`) and `dish_source` (`cooked`, `no_cooking`; M2 and M3 add theirs).
- Day and time are wall-clock values, not `timestamptz`: a meal at 14:00 stays at 14:00 when the phone changes time zone.
- States: [meal-lifecycle.md](../domain/meal-lifecycle.md).

## API
Reads are direct, under RLS. A meal and its dishes are written only by RPC `save_meal(payload)`, so they always agree. The payload is `{id, household_id, date, eats_at, eat_minutes?, dishes: [{name}]}`; the app generates `id`, the order of `dishes` is their position, and saving a known `id` replaces that meal, so a retry is harmless. It refuses with `meal_without_dish`, `dish_without_name`, `not_a_household_member` or `meal_in_another_household`. RPC `copy_week(household_id, from_week, to_week)`. M11: `POST /api/plans/generate` → proposal; a Postgres function saves the confirmed plan.

## AI usage
`week-plan` (M11). Input: diet profile, targets, recipe candidates, stock summary when tracked; output: prep sessions and meals with reasons.

## Out of scope
Prep sessions, batches and advance steps such as soaking (F06; in M1 the user makes the cooking longer); recipes behind a dish (F04); coverage (F11). Later ideas, with no milestone: month and year views, undoing the last change (such as a copied week), repeating meals, sync with Apple or Google Calendar, a "planned vs happened" report, the user's own tags.

## Open questions
- Week starts on Monday, or by locale? Proposal: locale, Monday by default.
