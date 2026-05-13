"""Build ClaudeMark-Regular.ttf — a minimal TTF whose only glyph is Clawd,
the Claude Code pixel-art mascot, exposed at U+E000.

Source for the sprite: marciogranzotto/clawd-tank, file
`assets/svg-animations/clawd-static-base.svg` (15x16 px, rect-based).

Body parts are drawn as clockwise contours (filled), eyes as counter-clockwise
contours (holes) so the renderer's background color shows through the eye
pixels. The result on polybar with a colored block background is a friendly
two-tone Clawd without needing a COLR/CPAL color font.

Requires: pip install fonttools
Build:    python3 build_claude_mark.py
"""

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen


# Glyph metrics ---------------------------------------------------------------
UPM = 1000
ASCENT = 850
DESCENT = -150

# Scale 1 SVG pixel to N TTF units. Higher = bigger Clawd; 56 gives a
# comfortable ~900 unit tall glyph centered in a 1000 em.
PX_TO_TTF = 56
SVG_W, SVG_H = 15, 16
X_OFFSET = (UPM - SVG_W * PX_TO_TTF) // 2
Y_TOP = ASCENT - 20      # 20 TTF units of breathing room from the ascent


# Drawing helpers -------------------------------------------------------------
def _coords(x_px, y_px, w_px, h_px):
    """SVG (y-down) pixel rect -> TTF (y-up) corners."""
    x_l = X_OFFSET + x_px * PX_TO_TTF
    x_r = X_OFFSET + (x_px + w_px) * PX_TO_TTF
    y_t = Y_TOP - y_px * PX_TO_TTF
    y_b = Y_TOP - (y_px + h_px) * PX_TO_TTF
    return x_l, y_t, x_r, y_b


def fill_rect(pen, x, y, w, h):
    """Filled rect (clockwise in TTF y-up coords)."""
    x_l, y_t, x_r, y_b = _coords(x, y, w, h)
    pen.moveTo((x_l, y_t))
    pen.lineTo((x_r, y_t))
    pen.lineTo((x_r, y_b))
    pen.lineTo((x_l, y_b))
    pen.closePath()


def hole_rect(pen, x, y, w, h):
    """Hole rect (counter-clockwise -> punches through the fill)."""
    x_l, y_t, x_r, y_b = _coords(x, y, w, h)
    pen.moveTo((x_l, y_t))
    pen.lineTo((x_l, y_b))
    pen.lineTo((x_r, y_b))
    pen.lineTo((x_r, y_t))
    pen.closePath()


def draw_clawd(pen):
    # Body (filled)
    fill_rect(pen, 2, 6, 11, 7)    # torso
    fill_rect(pen, 0, 9, 2, 2)     # left arm
    fill_rect(pen, 13, 9, 2, 2)    # right arm
    fill_rect(pen, 3, 13, 1, 2)    # outer left leg
    fill_rect(pen, 5, 13, 1, 2)    # inner left leg
    fill_rect(pen, 9, 13, 1, 2)    # inner right leg
    fill_rect(pen, 11, 13, 1, 2)   # outer right leg
    # Eyes (holes)
    hole_rect(pen, 4, 8, 1, 2)
    hole_rect(pen, 10, 8, 1, 2)


def main():
    glyph_order = [".notdef", "clawd"]

    notdef = TTGlyphPen(None).glyph()
    clawd_pen = TTGlyphPen(None)
    draw_clawd(clawd_pen)
    clawd = clawd_pen.glyph()

    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(glyph_order)
    fb.setupCharacterMap({0xE000: "clawd"})
    fb.setupGlyf({".notdef": notdef, "clawd": clawd})
    fb.setupHorizontalMetrics({".notdef": (UPM, 0), "clawd": (UPM, 0)})
    fb.setupHorizontalHeader(ascent=ASCENT, descent=DESCENT)
    fb.setupNameTable({"familyName": "ClaudeMark", "styleName": "Regular"})
    fb.setupOS2(
        sTypoAscender=ASCENT, sTypoDescender=DESCENT,
        usWinAscent=ASCENT, usWinDescent=-DESCENT,
    )
    fb.setupPost()

    import os
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "ClaudeMark-Regular.ttf")
    fb.save(out)
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
