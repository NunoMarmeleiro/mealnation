# ADR-0015: Make the meal-prep calendar the core, and model prepared portions as batches

- Status: Superseded by [ADR-0021](0021-meals-first-cooking-covers-them.md)
- Date: 2026-12-13

## Context

The first docs put the stock manager at the core and built planning on top of it. The product is the other way round: MealNation is a weekly meal-prep calendar, where people plan when they cook (prep sessions) and when they eat (meals), and cook once to eat several times. Stock management is the second pillar: it tells the plan which ingredients are at home.

Stock went first because it has no dependencies and other features read it. But a calendar with recipes and prep sessions is useful without any stock, while a stock list without a plan is the tedious part people abandon. The real shared root is `foods`, which recipes and stock both use.

The earlier model also stored cooked portions as stock items, so the planner could not track portions before stock existed.

## Decision

- The meal-prep calendar is the core and is built first (M1–M3). Stock follows (M4), then the features that combine both (coverage, cook & deduct, shopping).
- Planner features never require stock. Stock enriches the plan when the household tracks it.
- Calendar events are of two kinds: `prep_sessions` (cook) and `planned_meals` (eat).
- A prep session produces `batches`: the portions of one recipe, with a location (`stock_location`: fridge or freezer) and an eat-by date. A planned meal takes its portions from a batch (`batch_id`) or is cooked fresh from a recipe (`recipe_id`).
- Batches are not stock items. Stock holds ingredients only, through the ledger (ADR-0009), and the stock screen lists batches read-only as "Prepared meals".
- The app's first tab is the week plan.

## Consequences

- The planner ships and is useful before stock, barcode or AI exist.
- Stock integrations (coverage, deductions, shopping net of stock) are additive and optional per household.
- Portion maths (portions left, freezer suggestions) lives in SQL next to stock maths, so iOS and Android share it.
- ADR-0009 is unchanged: the ledger stays the only way stock changes.
- ADR-0013's offline cache now includes the current week plan, because it is the home screen.

## Alternatives considered

- Keep stock as the core: it is the dependency root for coverage and shopping, but not for planning, and it does not match the product.
- Prepared portions as stock items: one inventory model, but it ties the planner to stock and mixes ingredients (grams) with portions.
