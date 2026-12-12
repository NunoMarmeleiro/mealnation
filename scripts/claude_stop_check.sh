#!/usr/bin/env bash
# Claude Code Stop hook (.claude/settings.json): before an agent finishes a turn, run
# scripts/check.sh on the areas its uncommitted changes touch. On failure it exits 2, which feeds
# the failures back to the agent so it keeps working.
#
# Loop guard: the result is cached per working-tree hash. An unchanged tree is never re-checked:
# a cached failure lets the turn end with a warning (the agent made no progress, so blocking again
# would loop), and a cached pass ends it silently.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 0
cat >/dev/null # hook input JSON on stdin is not needed

changed=$(git status --porcelain -uall | cut -c4- | sed 's/.* -> //')
[ -z "$changed" ] && exit 0

areas=""
add() { case " $areas " in *" $1 "*) ;; *) areas="$areas $1" ;; esac; }
while IFS= read -r path; do
  case $path in
    .github/* | .claude/* | scripts/check.sh | scripts/claude_stop_check.sh)
      add docs && add backend && add db && add ios
      ;;
    supabase/functions/* | contracts/*) add backend ;;
    supabase/migrations/* | supabase/tests/* | supabase/seed.sql | supabase/config.jsonc) add db ;;
    apps/ios/*) add ios ;;
  esac
  case $path in *.md | scripts/*) add docs ;; esac
done <<<"$changed"
[ -z "$areas" ] && exit 0

tree_hash=$(
  {
    git diff HEAD
    git ls-files --others --exclude-standard -z | xargs -0 shasum 2>/dev/null
  } | shasum | cut -d' ' -f1
)
state=$(git rev-parse --git-path claude-check-last)
if [ -f "$state" ] && [ "$(cut -d' ' -f1 "$state")" = "$tree_hash" ]; then
  if [ "$(cut -d' ' -f2 "$state")" = fail ]; then
    printf '{"systemMessage":"scripts/check.sh%s is still failing (no changes since the last run)."}\n' \
      "$areas"
  fi
  exit 0
fi

# One area at a time, so only the output of failing areas goes back to the agent.
failures=""
for area in $areas; do
  if ! output=$(scripts/check.sh "$area" 2>&1); then
    failures="$failures
=== scripts/check.sh $area ===
$(echo "$output" | sed 's/\x1b\[[0-9;]*m//g' | tail -80)"
  fi
done

if [ -z "$failures" ]; then
  echo "$tree_hash pass" >"$state"
  exit 0
fi
echo "$tree_hash fail" >"$state"
echo "Checks failed for your uncommitted changes. Fix them before finishing, or report them.$failures" >&2
exit 2
