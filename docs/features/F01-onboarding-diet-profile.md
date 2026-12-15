# F01: Onboarding & diet profile

- Status: Draft
- Milestone: M1
- Depends on: none

## Problem
The week plan, prep sessions, recipe filtering and nutrition targets all depend on who is eating and what they avoid. Onboarding must collect this in under two minutes.

## User stories
- As a new user, I sign in with my email and a 6-digit code, without a password.
- As a vegan, I set my diet once so I never see recipes with animal products.
- As a gym-goer, I pick a goal (cut, maintain, bulk) and get kcal and protein targets I can edit.
- As a meal prepper, I set how many prep sessions per week I do, on which days, and how many minutes per day I am willing to cook.

## Acceptance criteria
- [ ] Email OTP sign-in works against local Supabase and in the simulator. (#4: the Swift client signs in with the code read from Mailpit; the simulator app opens on sign-in. Typing the code into the simulator by hand is still unverified; tick this once it is.)
- [x] First sign-in creates a profile and a household of one (database trigger), when the email is confirmed; requesting a code creates nothing.
- [ ] Diet profile stores `diet_type`, allergies, excluded foods, cooking minutes per day, prep sessions per week.
- [ ] Nutrition targets are prefilled from a goal preset and body data (weight, height, age, sex, activity) and are editable.
- [ ] Vegan and vegetarian profiles get the watched micronutrients enabled by default.
- [ ] RLS: a user can read and write only their own profile, diet profile and targets.

## Data
`profiles`, `diet_profiles`, `nutrition_targets`, `households`, `household_members`; enum `diet_type`. M1 also seeds `foods` (a small common-foods set) for recipes.

## API
Direct table access (ADR-0008). Target presets calculated in SQL function `suggest_nutrition_targets(...)`.

## AI usage
None.

## Out of scope
Sign in with Apple (ADR-0014), multiple members (F10).

## Open questions
- Which BMR formula for presets? (proposal: Mifflin-St Jeor)
