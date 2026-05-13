#!/usr/bin/env bash
# Render Claude Code rate-limit usage for polybar.
#
# Reads the cache populated by claude-usage-tap.sh (the Claude Code
# statusLine hook) and prints a single line of output.
#
# Env vars (all optional):
#   CCUSAGE_CACHE         Path to cache file. Default: ${XDG_CACHE_HOME:-~/.cache}/claude-usage.json
#   CCUSAGE_STYLE         Render style: cpu-bar (default) | progress | numbers
#   CCUSAGE_SHOW_7D       Set to 1 to append "· 7d N%" alongside the 5h window
#   CCUSAGE_STALE_AFTER   Seconds after which to mark output stale with "~". Default: 900
#   CCUSAGE_BAR_WIDTH     Number of cells in the bar. Default: 10

CACHE="${CCUSAGE_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/claude-usage.json}"
STYLE="${CCUSAGE_STYLE:-cpu-bar}"
SHOW_7D="${CCUSAGE_SHOW_7D:-0}"
STALE_AFTER="${CCUSAGE_STALE_AFTER:-900}"
BAR_WIDTH="${CCUSAGE_BAR_WIDTH:-10}"

if [ ! -f "$CACHE" ] || ! command -v jq >/dev/null 2>&1; then
    echo "claude --"
    exit 0
fi

read -r five seven captured < <(jq -r '
    "\(.rate_limits.five_hour.used_percentage // 0) \(.rate_limits.seven_day.used_percentage // 0) \(.captured_at // 0)"
' "$CACHE" 2>/dev/null)

if [ -z "$five" ] || [ "${captured:-0}" = "0" ]; then
    echo "claude --"
    exit 0
fi

five_int=$(printf "%.0f" "$five")
seven_int=$(printf "%.0f" "$seven")

clamp() {
    local v=$1 lo=$2 hi=$3
    [ "$v" -lt "$lo" ] && echo "$lo" && return
    [ "$v" -gt "$hi" ] && echo "$hi" && return
    echo "$v"
}

case "$STYLE" in
    numbers)
        body="5h ${five_int}%"
        ;;
    progress)
        clamped=$(clamp "$five_int" 0 100)
        filled=$(( clamped * BAR_WIDTH / 100 ))
        empty=$(( BAR_WIDTH - filled ))
        bar=""
        for ((i=0; i<filled; i++)); do bar="${bar}█"; done
        for ((i=0; i<empty;  i++)); do bar="${bar}░"; done
        body="${bar} ${five_int}%"
        ;;
    cpu-bar|*)
        # Replicates polybar `internal/cpu` bar-load look: same Nerd Font
        # track glyph N times with a moving indicator at the percentage
        # position. Needs a Nerd Font in your bar's font fallback chain.
        glyph=$'\xef\x99\xb8'   # U+F678
        ind=$'\xe2\x8f\xbd'      # U+23FD
        clamped=$(clamp "$five_int" 0 100)
        pos=$(( clamped * (BAR_WIDTH - 1) / 100 ))
        bar=""
        for ((i=0; i<BAR_WIDTH; i++)); do
            if [ "$i" -eq "$pos" ]; then bar="${bar}${ind}"
            else                          bar="${bar}${glyph}"
            fi
        done
        body="${bar} ${five_int}%"
        ;;
esac

if [ "$SHOW_7D" = "1" ]; then
    body="${body} · 7d ${seven_int}%"
fi

age=$(( $(date +%s) - captured ))
[ "$age" -gt "$STALE_AFTER" ] && body="${body} ~"

printf "%s" "$body"
