# polybar-claude-code

A polybar module that shows your **Claude Code 5-hour rate-limit usage** in real time, with the official Clawd mascot as the prefix glyph.

![screenshot](docs/screenshot.png)

Data comes from the **official Anthropic API rate-limit headers** that Claude Code surfaces into its statusLine hook — same numbers you see at `claude.ai/settings/usage`. No scraping, no auth, no network calls from the module itself. 100% local.

---

## Why this exists

Claude Code (v2.1.80+) pipes a JSON payload to your `statusLine` command on every turn. It looks like this:

```json
{
  "rate_limits": {
    "five_hour":  { "used_percentage": 36, "resets_at": 1742651200 },
    "seven_day":  { "used_percentage": 18, "resets_at": 1743120000 }
  }
}
```

Polybar runs independently and isn't invoked by Claude Code. This project bridges the two:

```
Claude Code (each turn)        Polybar (every 30s)
        │                              │
        ▼                              ▼
   claude-usage-tap.sh  ──►  ~/.cache/claude-usage.json  ──►  claude-usage.sh
   (statusLine hook)              (atomic cache)              (renders block)
```

The tap is silent in Claude Code (prints nothing). All the rendering happens in polybar.

---

## Requirements

| Tool | Version | Why |
|---|---|---|
| `polybar` | any recent | the bar |
| `claude-code` | **2.1.80+** | needs `rate_limits` in the statusLine payload |
| `jq` | any | JSON parsing in the bash scripts |
| Nerd Font *(optional)* | any patched font | for the `cpu-bar` render style |

---

## Install

```bash
git clone https://github.com/maahumada/polybar-claude-code.git
cd polybar-claude-code
./install.sh
```

The installer:

1. Copies scripts to `~/.local/share/polybar-claude-code/`
2. Installs `ClaudeMark-Regular.ttf` (with Clawd at `U+E000`) to `~/.local/share/fonts/`
3. Refreshes the font cache
4. Patches `~/.claude/settings.json` to wire the statusLine tap (with backup)
5. Prints the polybar snippet you need to paste into your `user_modules.ini`

It's idempotent — run it again to update.

### Manual install

If you'd rather not run the installer, see [`examples/`](examples/) for ready-to-paste snippets.

---

## Configure polybar

Add the module to one of your bars in `config.ini`:

```ini
modules-center = claude_usage
```

And paste this block into your modules file (the installer prints the exact paths):

```ini
[module/claude_usage]
type = custom/script
exec = ~/.local/share/polybar-claude-code/scripts/claude-usage.sh
interval = 30
format = <label>
format-prefix = ""
format-prefix-font = 3     ; index into your `font-N` declarations
format-padding = 2
label = %output%
click-left = exo-open https://claude.ai/settings/usage &
```

And declare the font in your bar:

```ini
[bar/main]
font-0 = "YourMainFont:pixelsize=10;4"
font-1 = "YourMainFont:pixelsize=13;4"
font-2 = "ClaudeMark:pixelsize=16;3"     ; ← Clawd lives here
```

Reload polybar (`polybar-msg cmd restart`) and you should see the mascot + bar.

---

## Render styles

The renderer supports three styles via the `CCUSAGE_STYLE` env var (set it in the polybar module's `env` or directly at the top of the script):

| `CCUSAGE_STYLE` | Output | Needs Nerd Font? |
|---|---|---|
| `cpu-bar` *(default)* | `<track glyphs with indicator> 36%` — matches the look of internal cpu/memory modules in many themes | yes (uses `U+F678` and `U+23FD`) |
| `progress` | `████░░░░░░ 36%` | no, pure Unicode blocks |
| `numbers` | `5h 36%` | no |

Set with `CCUSAGE_STYLE=progress ~/.../claude-usage.sh` to preview.

---

## Customizing Clawd

The TTF in `fonts/ClaudeMark-Regular.ttf` is built from `fonts/build_claude_mark.py` using `fontTools`. Tweak the constants at the top of that script (petal counts/sizes don't apply here — this is the pixel-art crab from the [Clawd sprite source](https://github.com/marciogranzotto/clawd-tank), reproduced via rectangles):

```python
PX_TO_TTF = 56     # design pixel → TTF units (controls aliasing)
Y_TOP     = 830    # vertical position of the glyph in the em box
```

Rebuild:

```bash
pip install fonttools
python3 fonts/build_claude_mark.py
fc-cache -f ~/.local/share/fonts/
polybar-msg cmd restart
```

The eyes are intentionally rendered as **counter-clockwise holes** so the polybar background color shows through. If you want filled eyes (same color as body), delete the two `hole_rect(...)` calls in `draw_clawd()`.

Other Clawd poses are available as SVGs at [marciogranzotto/clawd-tank/assets/svg-animations](https://github.com/marciogranzotto/clawd-tank/tree/master/assets/svg-animations) — if you want a happy / typing / thinking variant, port the rects into `draw_clawd()`.

---

## Known limitations

- **Stale data when Claude Code is idle**: the cache only updates when Claude Code runs a turn. The module appends a `~` marker after the percentage if the cache is older than 15 min. Threshold configurable via `CCUSAGE_STALE_AFTER=` seconds.
- **Only Claude Code is tracked**: rate-limit headers are scoped to your Claude Code sessions. Usage from the claude.ai web chat counts toward the same plan quota but won't update this cache.
- **No 7d window by default**: the renderer shows only the 5h block. Set `CCUSAGE_SHOW_7D=1` to append `· 7d N%`.

---

## Uninstall

```bash
./uninstall.sh
```

Removes scripts, font, and reverts `~/.claude/settings.json` from the backup the installer made.

---

## Credits

- **Clawd** sprite: [marciogranzotto/clawd-tank](https://github.com/marciogranzotto/clawd-tank), originally appearing in [Claude Code's onboarding](https://github.com/anthropics/claude-code/issues/8536)
- **statusLine rate_limits**: Anthropic shipped this in [Claude Code v2.1.80](https://github.com/anthropics/claude-code/) (March 2026)
- **Inspiration**: [ohugonnot/claude-code-statusline](https://github.com/ohugonnot/claude-code-statusline), [leeguooooo/claude-code-usage-bar](https://github.com/leeguooooo/claude-code-usage-bar), [ccusage](https://github.com/ryoppippi/ccusage)

## License

MIT — see [LICENSE](LICENSE).
