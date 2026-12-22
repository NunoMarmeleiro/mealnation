#!/usr/bin/env bash
# Sourced by scripts/check.sh: a Supabase stack of its own for the db area in a linked worktree.
# own_stack describes it and remove_own_stack stops it; sb runs the CLI on it, or on the checkout's
# own stack when there is none. Must work in macOS's bash 3.2.

stack_dir="" # set in a linked worktree: the directory whose supabase/ describes its own stack
sb() { supabase ${stack_dir:+--workdir "$stack_dir"} "$@"; }

# lock_slot <lock file>: fails if another run holds it. The lock belongs to fd 9, not to perl, so it
# lasts until this script and the commands it started have closed fd 9 or ended, even if killed.
lock_slot() {
  exec 9>"$1" || return 1
  perl -MFcntl=:flock -e 'open(F, ">&=", 9) && flock(F, LOCK_EX | LOCK_NB) or exit 1' && return 0
  exec 9>&-
  return 1
}

# Takes a free slot, which decides the project id and ports, and writes a config with them. The copy
# lives in the shared .git directory, so no tracked file changes.
own_stack() {
  local slots slot dir
  # These override the config file and --workdir.
  # shellcheck disable=SC2086 # one variable name per word
  unset ${!SUPABASE_@}
  slots=$(git rev-parse --path-format=absolute --git-common-dir)/check-db
  mkdir -p "$slots" || return 1
  # A slot that is free but still has its directory belongs to a killed run: remove its stack.
  for slot in {1..20}; do
    [ -d "$slots/$slot" ] && lock_slot "$slots/$slot.lock" || continue
    stack_dir=$slots/$slot stack_project=wt$slot-mealnation
    remove_own_stack || echo "could not remove the leftover stack $stack_project" >&2
    stack_dir=""
    exec 9>&-
  done
  for slot in {1..20}; do
    [ ! -d "$slots/$slot" ] && lock_slot "$slots/$slot.lock" && break
    [ "$slot" -lt 20 ] || { echo "all 20 slots in $slots are in use" >&2 && return 1; }
  done

  dir=$slots/$slot
  stack_project=wt$slot-mealnation
  mkdir "$dir" && cp -R supabase "$dir/" || return 1
  # Linked-project state and .env files could point the CLI at another project.
  rm -rf "$dir/supabase/.temp" "$dir/supabase/.branches"
  find "$dir" -name '.env*' -type f -delete
  awk -v project="$stack_project" -v port=$((20000 + slot * 100)) '
    /^ *\/\// { print; next }
    /^  "project_id": / { sub(/: ".*"/, ": \"" project "\""); found = 1 }
    /port": [0-9]+/ { sub(/port": [0-9]+/, "port\": " port++) }
    { print }
    END { exit !found }
  ' supabase/config.jsonc >"$dir/supabase/config.jsonc" ||
    { echo "no project_id to replace in supabase/config.jsonc" >&2 && rm -rf "$dir" && return 1; }

  stack_dir=$dir
  # Without a trap of its own, a signal runs the EXIT trap at once, while `supabase start` goes on.
  # With one, bash first waits for the running command, so the stop finds every container.
  trap 'exit 129' HUP
  trap 'exit 130' INT
  trap 'exit 143' TERM
  trap remove_own_stack EXIT
}

# If the stop fails or is interrupted, the directory stays, so that the next run tries again.
remove_own_stack() {
  local stopped=0
  trap - EXIT
  sb stop --project-id "$stack_project" --no-backup || stopped=1
  trap - HUP INT TERM
  [ "$stopped" = 0 ] || return 1
  rm -rf "$stack_dir"
  stack_dir=""
  exec 9>&-
}
