# Features

One spec per feature. A spec is the contract an agent builds against: refine its acceptance criteria before writing code, and tick them when they are verified.

**Status:** `Draft` (idea, criteria incomplete) → `Ready` (criteria testable) → `In progress` → `Done` (all criteria ticked and verified).

| ID | Feature | Milestone | Status |
|---|---|---|---|
| [F01](F01-onboarding-diet-profile.md) | Onboarding & diet profile | M1 | Draft |
| [F02](F02-stock-manager.md) | Stock manager | M1 | Ready |
| [F03](F03-camera-stock-capture.md) | Camera stock capture | M2, M6 | Draft |
| [F04](F04-recipes.md) | Recipes | M3 | Draft |
| [F05](F05-what-can-i-make-and-meal-plan.md) | "What can I make?" & meal plan | M4, M5, M8 | Draft |
| [F06](F06-prep-sessions.md) | Prep sessions | M8 | Draft |
| [F07](F07-cook-and-deduct.md) | Cook & deduct | M4 | Draft |
| [F08](F08-shopping-list.md) | Shopping list | M5 | Draft |
| [F09](F09-nutrition-tracking.md) | Nutrition tracking & targets | M7 | Draft |
| [F10](F10-households-sharing.md) | Households & sharing | M9 | Draft |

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
Tables, columns, enums, RLS notes (terms from docs/architecture.md glossary).

## API
Endpoints / RPCs with request and response shape.

## AI usage
Task name(s) from ai/models.ts, input, output schema, review step. "None" is a valid answer.

## Out of scope
What this feature deliberately leaves out.

## Open questions
Decisions still needed (owner: user or agent).
```
