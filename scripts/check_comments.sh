#!/usr/bin/env bash
# Fails when a comment block is longer than 2 lines (CODING_STANDARDS.md: Comments). A file's opening
# header, before any code, is exempt.
#
# Usage: scripts/check_comments.sh <pathspec...>   (checks the tracked and new files under them)
set -uo pipefail

max=2
status=0
while IFS= read -r file; do
  case $file in
    *.sql) prefix='--' ;;
    *.swift | *.ts | *.js | *.xcconfig) prefix='//' ;;
    *.sh | *.yml | *.yaml | .githooks/*) prefix='#' ;;
    *) continue ;;
  esac
  [ -f "$file" ] || continue
  awk -v prefix="$prefix" -v max="$max" -v file="$file" '
    function flush() {
      if (n > max && !header) { printf "%s:%d: comment block of %d lines (max %d)\n", file, start, n, max; bad = 1 }
      if (n > 0) header = 0
      n = 0
    }
    BEGIN { header = 1 }
    NR == 1 && /^#!/ { next }
    {
      line = $0; sub(/^[ \t]+/, "", line)
      if (index(line, prefix) == 1) { if (n == 0) start = NR; n++; next }
      flush()
      if (line != "") header = 0
    }
    END { flush(); exit bad }
  ' "$file" || status=1
done < <(git ls-files --cached --others --exclude-standard -- "$@")

[ $status -eq 0 ] || echo "Put longer reasoning in docs/ or an ADR and point to it in one line." >&2
exit $status
