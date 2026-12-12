# F04: Recipes

- Status: Draft
- Milestone: M3 (import), M8 (generate and discover)
- Depends on: F02 (foods)

## Problem
Users find recipes everywhere and lose them. Recipes must be in a structured form (foods + quantities) for coverage, deductions, shopping and nutrition to work.

## User stories
- As a user, I share a recipe page from Safari or another app to MealNation and it is imported.
- As a user, I paste a URL to import.
- As a user, I edit an imported recipe (ingredients, servings, steps, times).
- As a user, I ask for a recipe that uses what I have and fits my diet and time.
- As a user, I filter my recipes by diet, time, protein per serving, and stock coverage.

## Acceptance criteria
- [ ] Import uses JSON-LD when present (no LLM call) and falls back to `recipe-extract` otherwise (ADR-0012).
- [ ] Each ingredient is normalised to quantity + canonical unit + matched food; unmatched ones are flagged in the review.
- [ ] The imported recipe is a proposal; saving requires confirmation.
- [ ] Per-serving nutrition is computed in SQL from ingredients.
- [ ] Recipes conflicting with the diet profile are labelled (and hidden from plan generation).
- [ ] Share Extension target exists in `project.yml` and hands the URL to the app.

## Data
`recipes`, `recipe_ingredients`, `recipe_steps`; view `recipe_nutrition`.

## API
`POST /api/recipes/import` → proposal; `POST /api/recipes` (confirm); `POST /api/recipes/generate` (M8).

## AI usage
`recipe-extract` (fallback import), `recipe-generate` (M8).

## Out of scope
Public recipe sharing between households; video recipe import.

## Open questions
- Which JSON-LD parsing library for Deno? (retrieve options at implementation time)
