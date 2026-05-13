#!/usr/bin/env bash
# polybar-claude-code uninstaller.

set -euo pipefail

PREFIX="${PREFIX:-$HOME/.local/share/polybar-claude-code}"
FONT_DIR="${FONT_DIR:-$HOME/.local/share/fonts}"
CLAUDE_SETTINGS="${CLAUDE_SETTINGS:-$HOME/.claude/settings.json}"
CACHE="${CCUSAGE_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/claude-usage.json}"

log()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*"; }

log "Removing scripts at $PREFIX"
rm -rf "$PREFIX"

log "Removing ClaudeMark font"
rm -f "$FONT_DIR/ClaudeMark-Regular.ttf"
command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$FONT_DIR" >/dev/null

log "Removing cache file"
rm -f "$CACHE"

log "Reverting $CLAUDE_SETTINGS"
if [ -f "$CLAUDE_SETTINGS" ] && command -v jq >/dev/null 2>&1; then
    if jq -e '.statusLine.command | test("polybar-claude-code")' "$CLAUDE_SETTINGS" >/dev/null 2>&1; then
        # Look for the most recent backup our installer made
        backup=$(ls -1t "${CLAUDE_SETTINGS}".bak.* 2>/dev/null | head -1 || true)
        if [ -n "$backup" ]; then
            warn "Restoring from $backup"
            cp "$backup" "$CLAUDE_SETTINGS"
        else
            warn "No installer backup found — just deleting the statusLine field"
            jq 'del(.statusLine)' "$CLAUDE_SETTINGS" > "${CLAUDE_SETTINGS}.tmp"
            mv "${CLAUDE_SETTINGS}.tmp" "$CLAUDE_SETTINGS"
        fi
    else
        log "statusLine doesn't reference polybar-claude-code; leaving settings.json alone"
    fi
fi

cat <<EOF

\033[1;32mDone.\033[0m

You still need to:
  - Remove the [module/claude_usage] block from your polybar config
  - Remove the font-N = ClaudeMark line from your polybar bar
  - Reload polybar:  polybar-msg cmd restart
  - Restart Claude Code

EOF
