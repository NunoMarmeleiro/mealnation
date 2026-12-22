# Coding standards

The reviewer checks a diff against this file and the standards it points to. Mechanical rules are enforced by `scripts/check.sh`; this file holds the judgement calls.

## Sources

- [AGENTS.md](AGENTS.md): conventions, module boundaries, definition of done.
- [GLOSSARY.md](GLOSSARY.md): domain names; never a word from an _Avoid_ list. `scripts/check_glossary.ts` checks identifiers; its header says what it leaves to the reviewer.
- [docs/architecture.md](docs/architecture.md), [docs/adr/](docs/adr/README.md) and `docs/domain/*-lifecycle.md`.
- `apps/ios/.swift-format` and `deno fmt`/`deno lint`, enforced by `scripts/check.sh`.

## Architecture

The rules are in [architecture.md](docs/architecture.md); these are the breaks a reviewer looks for.

- **A rule in the wrong place**: a business decision in Swift or the `api` function, or a trigger or function where an earlier tool in [the list](docs/architecture.md#where-a-rule-goes) would do.
- **A way around a function**: clients can still write a column that a function controls.
- **An unsafe definer function in `public`**: no fixed `search_path`, no check of its own that the caller may act on the household, or executable by more than signed-in users.
- **A leaking backend**: a Supabase, row or generated type in a View or ViewModel, or database text shown to the user.
- **Coupled features**: one feature module importing another.
- **A misleading name**: `…ViewModel` is one screen's state, `…Store` is app-wide state. Database names follow [ADR-0017](docs/adr/0017-business-rules-in-postgres.md).

## Tests

Test behaviour through a public surface, not internal calls or private functions:

- **Rules and permissions**: pgTAP as a signed-in user, including attempts to bypass a function with a direct write.
- **ViewModels and stores**: Swift Testing with a fake repository.
- **`SupabaseBackend`**: mapping and error translation, with stubbed responses that always run, or with a few opt-in integration tests against local Supabase where the real server matters.

## Comments

- A comment says _why_: a constraint, a gotcha, or a pointer to the decision behind the code. The code says _what_.
- Keep comments to 2 lines; `scripts/check_comments.sh` enforces it, exempting a file's opening header. Longer reasoning goes in `docs/` or an ADR, and the comment points to it.
- Values documented upstream stay uncommented: Supabase keys and ports, Xcode build settings, framework defaults.

## Copied code

A file with code copied from a third party says so in its header: the source as a link pinned to a commit, the license, and what we changed. Check first that the license allows the copy, and include the copyright and license text if it requires them.
