#!/usr/bin/env bash
set -euo pipefail
# Only retry a transient repository rate limit; fail fast on code errors.
for attempt in 1 2 3; do
  log="$(mktemp)"
  set +e
  flutter build apk "$@" 2>&1 | tee "$log"
  status="${PIPESTATUS[0]}"
  set -e
  if [[ "$status" -eq 0 ]]; then rm -f "$log"; exit 0; fi
  if [[ "$attempt" -eq 3 ]] || ! grep -Eiq '429.*Too Many Requests|HTTP[^[:digit:]]*429|status code 429' "$log"; then
    rm -f "$log"; exit "$status"
  fi
  rm -f "$log"
  echo "Repository rate limit; bounded retry $attempt/2."
  sleep "$((attempt * 30))"
done
