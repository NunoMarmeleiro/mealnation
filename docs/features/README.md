# Features

One spec per feature. A spec is the contract an agent builds against: refine its acceptance criteria before writing code, and tick them when they are verified.

**Status:** `Draft` (idea, criteria incomplete) → `Ready` (criteria testable) → `In progress` → `Done` (all criteria ticked and verified).

Ordered by priority: the meal-prep calendar is the core, stock is the second pillar, and the rest builds on both ([ADR-0015](../adr/0015-meal-prep-core-batches.md)).

| ID | Feature | Milestone | Status |
|---|---|---|---|
| [F05](F05-weekly-meal-prep-calendar.md) | Weekly meal-prep calendar | M1, M9 | Draft |
| [F06](F06-prep-sessions.md) | Prep sessions & batches | M2, M9 | Draft |
| [F04](F04-recipes.md) | Recipes | M1, M3, M9 | Draft |
| [F01](F01-onboarding-diet-profile.md) | Onboarding & diet profile | M1 | Draft |
| [F02](F02-stock-manager.md) | Stock manager | M4 | Ready |
| [F03](F03-camera-stock-capture.md) | Camera stock capture | M4, M7 | Draft |
| [F11](F11-what-can-i-make.md) | "What can I make?" & coverage | M5 | Draft |
| [F07](F07-cook-and-deduct.md) | Cook & deduct | M5 | Draft |
| [F08](F08-shopping-list.md) | Shopping list | M6 | Draft |
| [F09](F09-nutrition-tracking.md) | Nutrition tracking & targets | M8 | Draft |
| [F10](F10-households-sharing.md) | Households & sharing | M10 | Draft |

IDs are stable and do not imply order.

## Spec template

```markdown
# FNN: Name

- Status: Draft
- Milestone: Mn
- Depends on: Fxx

## Problem
Who is blocked or slowed, and how this saves them time.

## User stories
- As a <user>, I want <capability> so that <outcome>.

## Acceptance criteria
- [ ] Observable, testable statement (one behaviour each).

## Data
Tables, columns, enums, RLS notes (terms from GLOSSARY.md at the repo root).

## API
Direct writes, views, Postgres functions (with their error codes) and `api` endpoints, with request and response shape. Business rules go in Postgres (ADR-0017).

## AI usage
Task name(s) from ai/models.ts, input, output schema, review step. "None" is a valid answer.

## Out of scope
What this feature deliberately leaves out.

## Open questions
Decisions still needed (owner: user or agent).
```
