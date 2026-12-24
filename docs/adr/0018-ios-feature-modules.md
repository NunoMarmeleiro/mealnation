# ADR-0018: Build the iOS app from feature modules with ViewModels and repository protocols

- Status: Accepted
- Date: 2026-12-18
- Changed by: [ADR-0020](0020-boundaries-own-their-domain.md), which replaces the shared `Domain` module and lets a feature import another's domain types

Builds on [ADR-0003](0003-xcodegen-and-spm-modules.md), which put the code in one Swift package with a module per feature.

## Context

Sign-in is the only feature module so far. Nothing says what a screen's logic class is called, who owns the repository protocols, how features reach each other or where Supabase types stop. The recipe, week plan and diet profile features come next and would each invent their own structure.

## Decision

```
View → ViewModel → repository protocol ← SupabaseBackend → Postgres
       (inside a feature module)         (one module, a folder per feature)
```

- **Modules**: one per feature, sliced by domain boundary ([ADR-0017](0017-business-rules-in-postgres.md)), not by technical layer. Types shared by features live in `Domain`, which depends on nothing.
- **Between features**: features never import each other. The app shell connects them, for example by passing a recipe picker into the week view.
- **Data access**: each feature owns small repository protocols. One `SupabaseBackend` module implements them. Its row types are private and are mapped to `Domain` types, so Supabase and generated types never reach a View or ViewModel. A repository that calls the `api` Edge Function also lives in `SupabaseBackend`: it uses the `APIClient` module, which holds the client generated from `contracts/openapi.json` plus a middleware that adds the bearer token. `SupabaseBackend` supplies that token from its session, so `APIClient` knows nothing of Supabase (decided in #5).
- **Connection**: the shell creates the only Supabase connection and passes it to every repository, so all of them act as the same signed-in user.
- **State**: `…ViewModel` holds one screen's state; `…Store` holds app-wide state, such as the session and current household.
- **Use cases**: no use-case layer by default. Add one only when the app itself coordinates several steps, or two ViewModels need the same logic.
- **Validation and errors**: Swift validates input for quick feedback only; the database has the final say. `SupabaseBackend` turns known error codes into the feature's Swift errors, and anything else into a `RequestFailure`. Every throwing method of a feature's protocol uses typed throws of that error, which `scripts/check_feature_errors.pl` enforces (added in #41). The ViewModel chooses the words the user sees.
- **Failed requests**: a feature's error wraps `RequestFailure` from `Common` (offline, server unreachable or failed) in one case and adds only its own refusals. `SupabaseBackend` builds it from any client's error, and it builds the usual sentences from the action that failed, which a ViewModel may replace. Direct reads turn off supabase-swift's retries, so being offline shows at once (added in #49).
- **A session that ends**: only `Session` handles it. `SessionStore` follows the session for as long as the app runs, and when the server ends it the shell replaces the tabs with sign-in, losing anything half-typed. No feature's error has a signed-out case; a leftover 401 is a general failure. Another device may notice a revoked session only when it next refreshes its token, up to an hour later (added in #45).
- **Fresh data**: screens reload when they appear.
- **Retries**: the app generates the IDs of what it creates, so a retry cannot create a second row. A Postgres function that creates rows itself needs its own guard against a retry.
- **Offline**: the cache ([ADR-0013](0013-online-first-offline-cache.md)) sits behind the repository protocol in its own module. ViewModels learn only that data may be out of date.

## Consequences

- A ViewModel is tested with a fake repository, without network or simulator. `SupabaseBackend` gets a few opt-in integration tests against local Supabase, for mapping and error translation.
- All wiring can be read in the shell.
- `SignInModel` becomes `SignInViewModel`, and the session client stops creating and exposing the Supabase connection.
- Each feature needs mapping code between rows and `Domain` types.

## Alternatives considered

- Modules by technical layer (all screens, all ViewModels, all repositories): one feature's change would touch every module.
- A repository module per feature: more modules than one app needs.
