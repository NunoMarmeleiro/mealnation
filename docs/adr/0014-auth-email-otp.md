# ADR-0014: Use Supabase email OTP auth now, and add Sign in with Apple later

- Status: Accepted
- Date: 2026-12-12

## Context

Sign in with Apple needs a paid Apple Developer Program membership ($99/yr). Development is on the free personal team.

## Decision

- Supabase Auth with an email one-time code (6 digits) typed into the app. A code avoids universal-link setup for magic links.
- Add Sign in with Apple, as required by App Store guideline 4.8, when the paid membership is purchased and before any App Store release.
- On first sign-in, a database trigger creates the profile and a household of one.

## Consequences

- Works on the free tier and in the simulator.
- Supabase's built-in email sender is rate-limited; configure custom SMTP before inviting testers.

## Alternatives considered

- Magic links: need universal links or a custom URL scheme set up first.
- Anonymous sign-in: easy start, but upgrading accounts adds edge cases early.
