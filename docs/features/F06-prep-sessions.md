# F06: Prep sessions

- Status: Draft
- Milestone: M8
- Depends on: F05, F07

## Problem
Cooking every day takes 1–2 hours. Batch cooking twice a week can cover most meals in a fraction of that, but planning the order of steps across recipes is hard.

## User stories
- As a user, I group several planned meals into a prep session (e.g. Sunday, 90 minutes).
- As a user, I get one merged timeline: what to start first, what runs in parallel (oven + stove), shared chopping.
- As a user, I see which portions go to the fridge and which to the freezer, based on when they will be eaten.
- As a user, when I finish, I mark the session cooked and it feeds F07 for all its recipes at once.

## Acceptance criteria
- [ ] A prep session links planned meals and has a target duration.
- [ ] The merged timeline is a proposal from `prep-session`, editable before starting.
- [ ] Portions eaten more than N days later (default 3) are suggested for the freezer.
- [ ] Finishing a session creates one cook event covering all its recipes.
- [ ] Cooked portions enter stock as prepared meals in the chosen location with an expiry.

## Data
`prep_sessions`, link from `planned_meals`; prepared meals as stock items referencing a recipe.

## API
`POST /api/prep-sessions/{id}/timeline`; `POST /api/prep-sessions/{id}/cook`.

## AI usage
`prep-session`: input recipes with steps and equipment; output ordered steps with start offsets and parallel lanes.

## Out of scope
Timers and notifications while cooking (later idea).

## Open questions
- Model kitchen equipment (oven count, hobs) in the profile?
