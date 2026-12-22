#!/usr/bin/env bash
# Usage: healthcheck.sh [URL]
# Exits 0 only if the URL returns HTTP 200.
set -euo pipefail

url="${1:-http://localhost:8080}"

if ! code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 5 "$url")"; then
    printf 'FAIL: could not connect to %s\n' "$url" >&2
    exit 2
fi

if [ "$code" != "200" ]; then
    printf 'FAIL: %s returned HTTP %s, expected 200\n' "$url" "$code" >&2
    exit 1
fi

printf 'OK: %s returned HTTP 200\n' "$url"
