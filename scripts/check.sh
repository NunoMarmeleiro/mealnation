#!/usr/bin/env bash
# Every check in one command. CI and the Claude Code Stop hook run this same script, so a green
# local run is a green CI run.
#
# Usage: scripts/check.sh [docs|backend|db|ios ...]   (no arguments: all areas)
# Env:   IOS_SIMULATOR   simulator name for the iOS tests (default "iPhone 16 Pro")
#
# A missing prerequisite (Xcode not selected, Docker down, simulator absent) is a failure, never a
# skip. The db area runs `supabase db reset`, which wipes the local database. In a linked git worktree
# it runs on a Supabase stack of its own instead, removed afterwards, so the main checkout's stack
# is untouched and several worktrees can be checked at once.
set -uo pipefail # no -e: run every step so one run reports every failure

cd "$(dirname "$0")/.." || exit 2
# shellcheck source=scripts/worktree_stack.sh
source scripts/worktree_stack.sh || exit 2
IOS_SIMULATOR=${IOS_SIMULATOR:-iPhone 16 Pro}
results=()
failed=0

# step <label> <command...>: runs the command and records PASS/FAIL with its duration.
step() {
  local label=$1 start=$SECONDS
  shift
  printf '\n\033[1m▶ %s\033[0m\n' "$label"
  if "$@"; then
    results+=("PASS  $label ($((SECONDS - start))s)")
  else
    results+=("FAIL  $label ($((SECONDS - start))s)")
    failed=1
  fi
}

# prereq <label> <hint> <command...>: like step, but prints the hint on failure and returns 1.
prereq() {
  local label=$1 hint=$2
  shift 2
  if "$@" >/dev/null 2>&1; then return 0; fi
  printf '\n\033[1;31m✖ %s\033[0m\n  fix: %s\n' "$label" "$hint" >&2
  results+=("FAIL  $label")
  failed=1
  return 1
}

has() { command -v "$1"; }
# ci.yml is the one place that sets the Supabase CLI version.
supabase_pinned() { sed -n '/supabase\/setup-cli/,/version:/s/.*version: *//p' .github/workflows/ci.yml; }
supabase_matches() { [ "$(supabase --version 2>/dev/null)" = "$(supabase_pinned)" ]; }
xcode_selected() { xcode-select -p | grep -q 'Xcode.*\.app'; }
simulator_exists() { xcrun simctl list devices available | grep -qF "    $IOS_SIMULATOR ("; }

check_docs() {
  prereq "docs: deno installed" "brew install deno" has deno || return
  step "docs: markdown links" deno run --allow-read scripts/check_links.ts
  step "docs: scripts/ fmt, lint, types, tests" \
    bash -c 'deno fmt --check scripts/ && deno lint scripts/ && deno check scripts/ &&
      deno test --allow-run=scripts/check_comments.sh,git,bash --allow-read --allow-write scripts/'
  step "docs: shell scripts parse" \
    bash -c 'for f in scripts/*.sh .githooks/*; do bash -n "$f" || exit 1; done'
  step "docs: comment length" scripts/check_comments.sh scripts .githooks .github
  step "docs: names the glossary avoids" deno run --allow-read --allow-run=git scripts/check_glossary.ts
}

check_backend() {
  step "backend: comment length" scripts/check_comments.sh supabase/functions
  prereq "backend: deno installed" "brew install deno" has deno || return
  step "backend: fmt, lint, types, tests, contract" \
    bash -c 'cd supabase/functions/api && deno task check'
}

check_db() {
  step "db: comment length" scripts/check_comments.sh supabase/schemas supabase/migrations supabase/tests supabase/seed.sql
  prereq "db: supabase CLI installed" "brew install supabase/tap/supabase" has supabase || return
  prereq "db: supabase CLI is $(supabase_pinned), as in CI" \
    "brew upgrade supabase; if yours is newer, change the version in .github/workflows/ci.yml" \
    supabase_matches || return
  prereq "db: Docker running" "start Docker Desktop" docker info || return
  if [ -f .git ]; then # a file, not a directory, in a linked worktree
    step "db: a stack for this worktree" own_stack
    [ -n "$stack_dir" ] || return
  fi
  if ! sb status >/dev/null 2>&1; then
    step "db: supabase start" sb start
  fi
  step "db: reset (migrations + seed)" sb db reset
  step "db: migrations match supabase/schemas" \
    sb db schema declarative sync --exit-code --strict-coverage
  # Only our schemas: Supabase's own can fail the lint after a CLI update.
  step "db: schema lint" sb db lint --schema public,private --fail-on error
  step "db: pgTAP tests" sb test db
  if [ -n "$stack_dir" ]; then step "db: remove this worktree's stack" remove_own_stack; fi
}

check_ios() {
  prereq "ios: Xcode selected" "sudo xcode-select -s /Applications/Xcode.app/Contents/Developer" \
    xcode_selected || return
  prereq "ios: xcodegen installed" "brew install xcodegen" has xcodegen || return
  prereq "ios: simulator '$IOS_SIMULATOR' exists" \
    "create it in Xcode > Window > Devices and Simulators, or set IOS_SIMULATOR to one of: $(
      xcrun simctl list devices available 2>/dev/null | grep -o 'iPhone[^(]*' | sed 's/ *$//' |
        sort -u | paste -sd, -
    )" simulator_exists || return
  step "ios: comment length" scripts/check_comments.sh apps/ios
  step "ios: repositories throw their feature's error" \
    scripts/check_feature_errors.pl apps/ios/Packages/MealNationKit/Sources
  step "ios: swift format" swift format lint --strict -r apps/ios/MealNation apps/ios/Packages
  step "ios: xcodegen" bash -c 'cd apps/ios && xcodegen generate --quiet'
  # The plugin is swift-openapi-generator, which builds APIClient from contracts/openapi.json.
  step "ios: build app + tests on $IOS_SIMULATOR" \
    xcodebuild -quiet test -project apps/ios/MealNation.xcodeproj -scheme MealNation \
    -destination "platform=iOS Simulator,name=$IOS_SIMULATOR" CODE_SIGNING_ALLOWED=NO \
    -skipPackagePluginValidation
}

areas=("$@")
[ ${#areas[@]} -eq 0 ] && areas=(docs backend db ios)
for area in "${areas[@]}"; do
  case $area in
    docs | backend | db | ios) "check_$area" ;;
    *)
      echo "unknown area '$area' (expected: docs backend db ios)" >&2
      exit 2
      ;;
  esac
done

printf '\n\033[1mSummary\033[0m\n'
printf '  %s\n' "${results[@]}"
exit $failed
