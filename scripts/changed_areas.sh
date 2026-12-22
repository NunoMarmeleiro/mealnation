#!/usr/bin/env bash
# Maps changed file paths (one per line on stdin) to the scripts/check.sh areas they affect, and
# prints those areas space-separated. Prints nothing when no area is affected.
# Used by the pre-commit hook (.githooks/pre-commit) and the Claude Code Stop hook.
set -uo pipefail

areas=""
add() { case " $areas " in *" $1 "*) ;; *) areas="$areas $1" ;; esac; }
while IFS= read -r path; do
  [ -z "$path" ] && continue
  case $path in
    .github/* | .githooks/* | .claude/* | scripts/check.sh | scripts/changed_areas.sh)
      add docs && add backend && add db && add ios
      ;;
    supabase/functions/* | contracts/*) add backend ;;
    supabase/schemas/* | supabase/migrations/* | supabase/tests/* | supabase/seed.sql | supabase/config.jsonc | scripts/worktree_stack.sh) add db ;;
    apps/ios/* | scripts/check_feature_errors.pl) add ios ;;
  esac
  # The docs area checks the names in source files against the glossary.
  case $path in *.md | scripts/* | *.swift | *.ts | *.sql) add docs ;; esac
done
echo "${areas# }"
