#!/usr/bin/env bash
# Starts everything the app needs locally: the Supabase stack, unless it is already running, and the
# `api` function server. Function output goes to the terminal and to .logs/api.log (gitignored),
# which each run overwrites.
#
# Usage: scripts/local_backend.sh   (Ctrl-C or SIGTERM stops the function server)
#
# The stack keeps running afterwards: this script never stops or resets it.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

if ! supabase status >/dev/null 2>&1 && ! supabase start; then
  echo "supabase start failed, so the api function is not served. Is Docker running?" >&2
  exit 1
fi

mkdir -p .logs || exit 1

server=""
stopping=""
stop() {
  stopping=1
  [ -z "$server" ] || kill -TERM "$server" 2>/dev/null
}
trap stop INT TERM HUP

# Job control gives the server its own process group, so Ctrl-C reaches it once, through stop().
# tee ignores the signals to log the server's last lines.
set -m
supabase functions serve api </dev/null > >(
  trap '' INT TERM HUP
  exec tee .logs/api.log
) 2>&1 &
server=$!
[ -z "$stopping" ] || stop

# A signal interrupts `wait`, so wait again until the server has removed its container. Never
# `kill -9` it: that leaves the container behind.
wait "$server"
code=$?
while kill -0 "$server" 2>/dev/null; do
  wait "$server"
  code=$?
done

[ -z "$stopping" ] || exit 0
exit "$code"
