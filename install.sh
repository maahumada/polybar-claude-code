#!/usr/bin/env bash
# polybar-claude-code installer.
# Idempotent: safe to re-run for updates.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PREFIX="${PREFIX:-$HOME/.local/share/polybar-claude-code}"
FONT_DIR="${FONT_DIR:-$HOME/.local/share/fonts}"
CLAUDE_SETTINGS="${CLAUDE_SETTINGS:-$HOME/.claude/settings.json}"

log()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; }


# ---- 1. prerequisites ------------------------------------------------------
log "Checking prerequisites"
missing=()
for tool in jq polybar; do
    command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
done
if [ "${#missing[@]}" -gt 0 ]; then
    err "Missing required tools: ${missing[*]}"
    err "Install them with your package manager and re-run this script."
    exit 1
fi

if command -v claude >/dev/null 2>&1; then
    cc_version=$(claude --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || echo "")
    if [ -n "$cc_version" ]; then
        log "Detected claude-code $cc_version"
        # rate_limits in statusLine was added in 2.1.80
        major=$(echo "$cc_version" | cut -d. -f1)
        minor=$(echo "$cc_version" | cut -d. -f2)
        patch=$(echo "$cc_version" | cut -d. -f3)
        if [ "$major" -lt 2 ] || { [ "$major" -eq 2 ] && [ "$minor" -lt 1 ]; } || \
           { [ "$major" -eq 2 ] && [ "$minor" -eq 1 ] && [ "$patch" -lt 80 ]; }; then
            warn "claude-code $cc_version is older than 2.1.80; rate_limits won't be available in statusLine."
            warn "The block will display 'claude --' until you upgrade."
        fi
    fi
else
    warn "claude-code not on PATH. The tap won't be invoked until you install/run it."
fi


# ---- 2. install scripts ----------------------------------------------------
log "Installing scripts to $PREFIX"
mkdir -p "$PREFIX/scripts"
cp "$REPO_DIR/scripts/claude-usage.sh"     "$PREFIX/scripts/"
cp "$REPO_DIR/scripts/claude-usage-tap.sh" "$PREFIX/scripts/"
chmod +x "$PREFIX/scripts/"*.sh


# ---- 3. install font -------------------------------------------------------
log "Installing ClaudeMark font to $FONT_DIR"
mkdir -p "$FONT_DIR"
cp "$REPO_DIR/fonts/ClaudeMark-Regular.ttf" "$FONT_DIR/"
if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$FONT_DIR" >/dev/null
fi


# ---- 4. wire Claude Code statusLine ----------------------------------------
log "Wiring Claude Code statusLine in $CLAUDE_SETTINGS"
mkdir -p "$(dirname "$CLAUDE_SETTINGS")"

# `command` in the merged statusLine uses an absolute path because Claude Code
# does not consistently expand ~ in `command` fields.
tap_cmd="$PREFIX/scripts/claude-usage-tap.sh"
desired_json='{"type":"command","command":"'"$tap_cmd"'"}'

if [ -s "$CLAUDE_SETTINGS" ]; then
    existing_status=$(jq -c '.statusLine // empty' "$CLAUDE_SETTINGS" 2>/dev/null || echo "")
    if [ "$existing_status" = "$desired_json" ]; then
        log "statusLine already configured — skipping"
    else
        ts=$(date +%s)
        backup="${CLAUDE_SETTINGS}.bak.${ts}"
        cp "$CLAUDE_SETTINGS" "$backup"
        warn "Backed up existing settings to $backup"
        if [ -n "$existing_status" ] && [ "$existing_status" != "null" ]; then
            warn "Overwriting existing statusLine: $existing_status"
        fi
        jq --argjson sl "$desired_json" '.statusLine = $sl' "$CLAUDE_SETTINGS" > "${CLAUDE_SETTINGS}.tmp"
        mv "${CLAUDE_SETTINGS}.tmp" "$CLAUDE_SETTINGS"
    fi
else
    log "Creating $CLAUDE_SETTINGS"
    echo "{\"statusLine\":$desired_json}" | jq . > "$CLAUDE_SETTINGS"
fi


# ---- 5. print polybar snippet ----------------------------------------------
cat <<EOF

\033[1;32mDone.\033[0m

Last step — paste this module into your polybar config (typically
\`~/.config/polybar/<theme>/user_modules.ini\` or \`modules.ini\`):

----------------------------------------------------------------------
[module/claude_usage]
type = custom/script
exec = $PREFIX/scripts/claude-usage.sh
interval = 30
format = <label>
format-prefix = ""
format-prefix-font = 3
format-padding = 2
label = %output%
click-left = xdg-open https://claude.ai/settings/usage &
----------------------------------------------------------------------

Then add \`claude_usage\` to one of your bar's \`modules-{left,center,right}\`,
and declare ClaudeMark as one of your bar's fonts:

  font-2 = "ClaudeMark:pixelsize=16;3"

(Adjust the \`format-prefix-font\` index above to match the font-N slot you used.)

Finally:
  - Reload polybar:    polybar-msg cmd restart
  - Restart Claude Code so it picks up the new statusLine setting.

See README for render styles (CCUSAGE_STYLE), 7d window toggle, and customizing Clawd.
EOF
