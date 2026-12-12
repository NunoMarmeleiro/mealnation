# ADR-0001: Record architecture decisions as ADRs

- Status: Accepted
- Date: 2026-12-12

## Context

MealNation is built mostly by AI coding agents across many sessions. An agent without the reasoning behind past choices will undo them or reinvent them.

## Decision

Record every costly-to-reverse decision (platform, library, data model pattern, security model) as a numbered ADR in `docs/adr/`, using `0000-template.md`. ADRs are immutable once accepted: to change a decision, write a new ADR that supersedes the old one and update the old one's status line only.

## Consequences

- `docs/architecture.md` describes the current state; ADRs explain how it got there.
- Agents check the ADR index before replacing a library or pattern (rule in `AGENTS.md`).

## Alternatives considered

- Decisions only in architecture.md: loses the "why" and the alternatives once the doc is edited.
