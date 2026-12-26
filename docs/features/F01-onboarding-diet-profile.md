# F01: Onboarding & diet profile

- Status: Draft
- Milestone: M1 (sign-in and household, built), M10 (diet profile and targets)
- Depends on: none

## Problem
Recipe filtering, nutrition targets and AI plans depend on who is eating and what they avoid. The calendar doesn't, so a new user lands on it straight after sign-in, and the diet profile is asked for once something uses it (M10), in under two minutes.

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
`profiles`, `diet_profiles`, `nutrition_targets`, `households`, `household_members`; enum `diet_type`. `foods` is seeded with recipes (F04).

## API
Direct table access (ADR-0017). Target presets calculated in SQL function `suggest_nutrition_targets(...)`.

## AI usage
None.

## Out of scope
Sign in with Apple (ADR-0014), multiple members (F10).

## Open questions
- When is the diet profile asked for, now that it no longer follows sign-in? (user, before M10)
- Which BMR formula for presets? (proposal: Mifflin-St Jeor)
