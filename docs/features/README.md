# Features

One spec per feature. A spec is the contract an agent builds against: refine its acceptance criteria before writing code, and tick them when they are verified.

**Status:** `Draft` (idea, criteria incomplete) → `Ready` (criteria testable) → `In progress` → `Done` (all criteria ticked and verified).

Ordered by priority: the meal calendar is the core, cooking ahead covers its meals, and the rest builds on both ([ADR-0021](../adr/0021-meals-first-cooking-covers-them.md)).

| ID | Feature | Milestone | Status |
|---|---|---|---|
| [F05](F05-weekly-meal-prep-calendar.md) | Meal calendar | M1, M11 | Ready (M1) |
| [F06](F06-prep-sessions.md) | Prep sessions & ready portions | M2, M3, M11 | Draft |
| [F04](F04-recipes.md) | Recipes | M4, M5, M11 | Draft |
| [F02](F02-stock-manager.md) | Stock manager | M6 | Ready |
| [F03](F03-camera-stock-capture.md) | Camera stock capture | M6, M9 | Draft |
| [F11](F11-what-can-i-make.md) | "What can I make?" & coverage | M7 | Draft |
| [F07](F07-cook-and-deduct.md) | Cook & deduct | M7 | Draft |
| [F08](F08-shopping-list.md) | Shopping list | M8 | Draft |
| [F01](F01-onboarding-diet-profile.md) | Onboarding & diet profile | M1 (sign-in), M10 | Draft |
| [F09](F09-nutrition-tracking.md) | Nutrition tracking & targets | M10 | Draft |
| [F10](F10-households-sharing.md) | Households & sharing | M12 | Draft |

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
