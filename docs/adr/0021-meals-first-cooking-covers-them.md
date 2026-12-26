# ADR-0021: Plan meals first, and let cooking cover them

- Status: Accepted
- Date: 2026-12-26

## Context

[ADR-0015](0015-meal-prep-core-batches.md) made the calendar the core, but a planned meal needed a recipe or a batch, and a recipe needed the foods catalogue. Foods, diet profile and recipes therefore came before the first calendar, and prep sessions only in the milestone after it.

The problem to solve is time: decide the week's meals, then cook ahead for them. People think of the meals first ("dinner on Tuesday, Wednesday and Thursday") and then of how to cover them. They eat at any time, not in four fixed slots, and part of a meal is often not cooked by them at all.

## Decision

- **A meal needs only a name and a time.** It is a block on a calendar with real times. Recipes, foods, stock and the diet profile are later additions, never required.
- **A meal has one or more dishes, and each dish has one source**: cooked for the meal, a prep session, a ready portion, or no cooking. A dish without a source needs cooking. Dishes don't contain dishes: foods cooked together are ingredients of one dish, and dishes eaten together are one meal.
- **Cooking for a meal is part of that meal**: same day, before eating, with a gap allowed. Food meant for another day or for several meals is a prep session. The intention decides, and unplanned leftovers don't change it.
- **Getting an ingredient ready is neither cooking nor a prep session.** Soaking or thawing is an advance step of a dish: timed back from its cooking, possibly days before, and shown as a marker because the time is mostly waiting. Its result is an ingredient, so if kept it belongs in stock.
- **Each meal has a fixed point** (start, eating or finish) that stays in place when durations change.
- **The plan is assumed to happen.** The user acts only when it didn't, by moving or skipping.
- **The app allows and shows, it doesn't forbid**: blocks may overlap. Deleting a prep session leaves its dishes needing cooking; moving it too late keeps the link and shows that it needs fixing.
- The optional meal type (breakfast, lunch, dinner, snack) is a label and never restricts the time.
- Still true from ADR-0015: the calendar is the first tab, planner features never require stock, and batches are not stock items.

## Consequences

- The calendar ships first (M1), as simple as a paper diary; prep sessions and advance steps come second (M2). Foods and recipes move to M4, the diet profile to M10, and a new user lands on the calendar without onboarding.
- A dish is only text until M4, so nutrition, coverage and shopping can say nothing about dishes without a recipe, and must show that instead of guessing.
- A meal and its dishes are saved together, so saving is a Postgres function (ADR-0017), not a direct write.
- What was planned must stay distinguishable from what happened, for a later "planned vs happened" report.

## Alternatives considered

- Keep recipes as a prerequisite: structured data from day one, but the calendar waits for a catalogue and an editor.
- Fixed meal slots without times: simpler screens, but no room for cooking time, which is what is being planned.
- One source per meal: simpler, but it can't express a cooked dish beside one that needed no cooking.
- Prep sessions first, then place portions: still possible, but as the only way it hides which meals are uncovered.
