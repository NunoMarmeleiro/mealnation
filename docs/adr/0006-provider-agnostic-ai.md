# ADR-0006: Use the Vercel AI SDK with per-task model configuration

- Status: Accepted
- Date: 2026-12-12

## Context

The AI work (vision on photos and receipts, recipe extraction, plan generation) needs structured output. Prices, free tiers and model quality change monthly. The developer wants to stay provider-agnostic.

## Decision

- Use the Vercel AI SDK (`ai` v7) with the `@ai-sdk/google`, `@ai-sdk/anthropic` and `@ai-sdk/openai` providers, through `createProviderRegistry`.
- Structured output: `generateText({ model, output: Output.object({ schema }) })` with Zod schemas. (`generateObject` is deprecated in v7.)
- Feature code asks `modelFor(task)` (`supabase/functions/api/ai/models.ts`). The model is configuration: `AI_MODEL_<TASK>` → `AI_MODEL_DEFAULT` → `google:gemini-flash-latest`.
- Development defaults to Gemini's free tier.

## Consequences

- Swapping a provider or model for one task is an environment change.
- Each new AI use case adds a task name to `AI_TASKS`.
- `ai` imports `@vercel/oidc`, which reads the hostname at load time, so tests run with `--allow-sys=hostname`.

## Alternatives considered

- One provider SDK directly: simplest today, but every switch becomes a rewrite.
- LangChain: much larger surface than we need.
