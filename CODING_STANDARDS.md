# Coding standards

The reviewer checks a diff against this file and the standards it points to. Mechanical rules are enforced by `scripts/check.sh`; this file holds the judgement calls.

## Sources

- [AGENTS.md](AGENTS.md): conventions, module boundaries, definition of done.
- [GLOSSARY.md](GLOSSARY.md): domain names; never a word from an _Avoid_ list.
- [docs/architecture.md](docs/architecture.md), [docs/adr/](docs/adr/README.md) and `docs/domain/*-lifecycle.md`.
- `apps/ios/.swift-format` and `deno fmt`/`deno lint`, enforced by `scripts/check.sh`.

## Comments

- A comment says _why_: a constraint, a gotcha, or a pointer to the decision behind the code. The code says _what_.
- Keep comments to 2 lines; `scripts/check_comments.sh` enforces it, exempting a file's opening header. Longer reasoning goes in `docs/` or an ADR, and the comment points to it.
- Values documented upstream stay uncommented: Supabase keys and ports, Xcode build settings, framework defaults.
