#!/usr/bin/env bash
# Claude Code statusLine tap.
# Receives a JSON payload on stdin each turn, persists the rate_limits + a
# wall-clock timestamp to a cache file polybar reads. Prints nothing (the
# statusLine renders empty).
#
# Override the cache path with CCUSAGE_CACHE. Default follows XDG Base Dir.

CACHE="${CCUSAGE_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/claude-usage.json}"
mkdir -p "$(dirname "$CACHE")"

payload=$(cat)

if command -v jq >/dev/null 2>&1; then
    echo "$payload" | jq --arg ts "$(date +%s)" \
        '{rate_limits: .rate_limits, captured_at: ($ts | tonumber)}' \
        > "$CACHE.tmp" 2>/dev/null && mv "$CACHE.tmp" "$CACHE"
fi

exit 0
