"""Props family "special" — harbor, forge and royal props for the town
expansion.

prop_fishrack, prop_net, prop_mooring_pole, prop_gondola, boat_row,
boat_sail, prop_forge_anvil, prop_brazier, prop_dwarf_statue,
prop_fountain, prop_throne.

All ysort props. Land props get C.drop_shadow; floating props (gondola,
boats, mooring pole) get a SHADOW "water shadow" hugging the waterline plus
WATER_LIGHT ripple pixels added after the outline pass. Deterministic.
Palette strictly from common.py.
"""

from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402


# ---------------------------------------------------------------------------
# Local helpers (module-local on purpose; common.py stays untouched)
# ---------------------------------------------------------------------------

def disc(img, cx, cy, r, color):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                C.px(img, x, y, color)


def ring(img, cx, cy, r, color):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            d = math.sqrt((x - cx) ** 2 + (y - cy) ** 2)
            if abs(d - r) <= 0.5:
                C.px(img, x, y, color)


def ell(img, cx, cy, rx, ry, color):
    """Filled axis-aligned ellipse."""
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                C.px(img, x, y, color)


def line(img, x0, y0, x1, y1, color, thick=1, vert_thick=False):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        x = round(x0 + (x1 - x0) * i / steps)
        y = round(y0 + (y1 - y0) * i / steps)
        for t in range(thick):
            if vert_thick:
                C.px(img, x, y + t, color)
            else:
                C.px(img, x + t, y, color)


def shade_px(img, x, y):
    """SHADOW on a transparent pixel only."""
    if 0 <= x < img.width and 0 <= y < img.height:
        if img.getpixel((x, y))[3] == 0:
            img.putpixel((x, y), C.SHADOW)


def water_shadow_wedge(img, cx, y0, y1, top_span, step):
    """Tapering below-hull water shadow: widest at y0, narrowing down."""
    for y in range(y0, y1 + 1):
        span = top_span - (y - y0) * step
        if span <= 0:
            break
        for x in range(cx - span, cx + span + 1):
            shade_px(img, x, y)


def ripple(img, x0, x1, y):
    """Post-outline waterline glint."""
    for x in range(int(x0), int(x1) + 1):
        C.px(img, x, y, C.WATER_LIGHT)


# ---------------------------------------------------------------------------
# Fishing village props
# ---------------------------------------------------------------------------

def _fish(img, cx, top, body=C.STEEL, fork=False):
    """A small fish hung head-up: pointed head, fat belly, tapered tail."""
    C.px(img, cx, top - 1, C.WOOD_DARK)              # hanging cord
    C.rect(img, cx - 1, top, 2, 1, body)             # snout
    C.rect(img, cx - 2, top + 1, 4, 2, body)         # belly
    C.rect(img, cx - 1, top + 3, 3, 1, body)         # taper
    C.rect(img, cx - 1, top + 4, 2, 1, C.STEEL_DARK)
    C.px(img, cx, top + 5, C.STEEL_DARK)             # peduncle
    C.hline(img, cx - 1, cx + 1, top + 6, body)      # tail fan
    if fork:
        C.px(img, cx - 1, top + 7, C.STEEL_DARK)
        C.px(img, cx + 1, top + 7, C.STEEL_DARK)
    C.px(img, cx, top + 1, C.HAIR_DARK)              # eye
    C.vline(img, cx - 2, top + 1, top + 2, C.STEEL_LIGHT)
    C.px(img, cx + 1, top + 2, C.STEEL_DARK)         # pectoral fin shade


def prop_fishrack():
    img = C.canvas(32, 32)
    C.drop_shadow(img, 16, 30, 13)
    # posts
    for px0 in (3, 27):
        C.rect(img, px0, 6, 2, 24, C.WOOD)
        C.vline(img, px0 + 1, 6, 29, C.WOOD_DARK)
    # crossbars
    C.rect(img, 1, 7, 30, 2, C.WOOD_PLANK)
    C.hline(img, 1, 30, 7, C.WOOD_LIGHT)
    C.rect(img, 2, 18, 28, 2, C.WOOD_PLANK)
    C.hline(img, 2, 29, 18, C.WOOD_LIGHT)
    # drying fish: three on the top bar, two on the lower
    _fish(img, 9, 10)
    _fish(img, 16, 10, body=C.STEEL_DARK)
    _fish(img, 23, 10)
    _fish(img, 12, 21, body=C.STEEL_DARK, fork=True)
    _fish(img, 20, 21, fork=True)
    C.outline(img)
    return img


def prop_net():
    img = C.canvas(32, 24)
    C.drop_shadow(img, 16, 22, 13)
    # posts
    for px0 in (1, 28):
        C.rect(img, px0, 4, 3, 18, C.WOOD)
        C.vline(img, px0 + 2, 4, 21, C.WOOD_DARK)
        C.hline(img, px0, px0 + 2, 4, C.WOOD_LIGHT)
    # rail
    C.rect(img, 3, 6, 26, 2, C.WOOD_PLANK)
    C.hline(img, 3, 28, 6, C.WOOD_LIGHT)
    # draped net: two sagging scallops with diagonal mesh texture
    for x in range(4, 28):
        t = ((x - 4) if x < 16 else (x - 16)) / 11.0
        bottom = 13 + int(round(6 * math.sin(math.pi * min(t, 1.0))))
        for y in range(8, bottom + 1):
            dark = (x + y) % 4 == 0 or (x - y) % 4 == 0
            C.px(img, x, y, C.WOOD_DARK if dark else C.PATH_BROWN)
    # torn holes (become black knots via the outline pass)
    for hx, hy in ((7, 12), (13, 14), (19, 10), (24, 13)):
        C.px(img, hx, hy, (0, 0, 0, 0))
    # cork floats strung along the headrope
    for fx in (7, 13, 19, 25):
        C.px(img, fx, 8, C.GOLD_DARK)
        C.px(img, fx + 1, 8, C.GOLD)
    # lead weights at the scallop tips + frayed strands
    C.px(img, 9, 20, C.STEEL_DARK)
    C.px(img, 21, 20, C.STEEL_DARK)
    for sx, sy in ((6, 15), (14, 19), (25, 15)):
        C.px(img, sx, sy, C.PATH_BROWN)
    C.outline(img)
    return img


def prop_mooring_pole():
    img = C.canvas(8, 32)
    # water shadow ring at the base
    for x, y in ((0, 29), (1, 29), (6, 29), (7, 29), (0, 30), (1, 30),
                 (6, 30), (7, 30), (2, 30), (5, 30), (3, 31), (4, 31)):
        shade_px(img, x, y)
    # gold finial cap
    C.px(img, 3, 1, C.GOLD_LIGHT)
    C.px(img, 4, 1, C.GOLD_LIGHT)
    C.rect(img, 2, 2, 4, 2, C.GOLD)
    C.px(img, 5, 3, C.GOLD_DARK)
    # barber-striped pole (Venetian blue/white)
    for y in range(4, 30):
        for x in range(2, 6):
            blue = ((x + y) // 3) % 2 == 0
            C.px(img, x, y, C.CLOTH_BLUE if blue else C.CLOTH_WHITE)
    for y in range(4, 30):  # right-edge shading
        cur = img.getpixel((5, y))
        img.putpixel((5, y),
                     C.CLOTH_BLUE_DARK if cur == C.CLOTH_BLUE
                     else C.MARBLE_DARK)
    C.outline(img)
    # waterline ripples
    for x, y in ((0, 28), (7, 28), (1, 31), (6, 31)):
        C.px(img, x, y, C.WATER_LIGHT)
    return img


def prop_gondola():
    img = C.canvas(48, 24)
    # water shadow wedge under the hull
    water_shadow_wedge(img, 24, 15, 20, 22, 3)
    # hull: black lacquer, upswept prow/stern
    tops = {}
    for x in range(3, 46):
        d = abs(x - 24)
        rise = max(0, d - 12) * 6 // 9        # gunwale sweeps up at the ends
        top = 11 - rise
        lift = max(0, d - 17) * 2             # keel lifts out of the water
        bottom = max(17 - lift, top + 1)
        for y in range(top, bottom + 1):
            C.px(img, x, y, C.CHAR_BLACK)
        C.px(img, x, top + 1, C.CHAR_GREY)
        tops[x] = top
        # gold trim along the gunwale midsection
        if d <= 16:
            C.px(img, x, top, C.GOLD)
        else:
            C.px(img, x, top, C.CHAR_GREY)
    # lacquer sheen dashes
    for x0 in (10, 24, 36):
        C.hline(img, x0, x0 + 2, 14, C.CHAR_GREY)
    # crimson passenger cushion amidships
    C.rect(img, 20, 8, 8, 3, C.CLOTH_RED)
    C.hline(img, 20, 27, 10, C.CLOTH_RED_DARK)
    C.px(img, 20, 8, C.GOLD)
    C.px(img, 27, 8, C.GOLD)
    # stern curl (left)
    C.px(img, 3, 4, C.CHAR_GREY)
    # ferro comb at the bow (right)
    C.vline(img, 46, 4, 9, C.STEEL)
    C.px(img, 46, 3, C.STEEL_LIGHT)
    C.px(img, 45, 4, C.STEEL_LIGHT)
    C.px(img, 45, 6, C.STEEL_LIGHT)
    C.px(img, 45, 8, C.STEEL_LIGHT)
    C.outline(img)
    # waterline ripples
    ripple(img, 0, 3, 19)
    ripple(img, 44, 47, 19)
    ripple(img, 6, 10, 21)
    ripple(img, 36, 41, 21)
    ripple(img, 18, 22, 22)
    return img


def boat_row():
    img = C.canvas(40, 24)
    # soft water shadow around the hull
    for y in range(4, 22):
        for x in range(0, 40):
            if ((x - 19) / 19.5) ** 2 + ((y - 12) / 8.5) ** 2 <= 1.0:
                shade_px(img, x, y)
    cx, cy = 19, 9
    rx, ry, drop = 17.5, 5.5, 4

    def lens(x, rr, hh):
        """Half-height of a pointed-ends lens hull at column x."""
        t = abs(x - cx) / rr
        if t > 1.0:
            return None
        return hh * (1.0 - t ** 1.7)

    # hull silhouette (rim extruded down by `drop`)
    for x in range(2, 37):
        d = lens(x, rx, ry)
        if d is None:
            continue
        C.vline(img, x, int(round(cy - d)), int(round(cy + drop + d)), C.WOOD)
    # stem and stern posts at the points
    C.vline(img, 1, 7, 13, C.WOOD_PLANK)
    C.vline(img, 37, 7, 13, C.WOOD_PLANK)
    C.px(img, 1, 7, C.WOOD_LIGHT)
    C.px(img, 37, 7, C.WOOD_LIGHT)
    # gunwale rim ring
    for x in range(2, 37):
        d = lens(x, rx, ry)
        if d is None:
            continue
        C.vline(img, x, int(round(cy - d)), int(round(cy + d)), C.WOOD_PLANK)
    # shaded interior + floor
    for x in range(5, 34):
        d = lens(x, rx - 3.0, ry - 1.8)
        if d is None or d <= 0:
            continue
        C.vline(img, x, int(round(cy - d)), int(round(cy + d)), C.WOOD_DARK)
    for x in range(8, 31):
        d = lens(x, rx - 6.0, ry - 3.0)
        if d is None or d <= 0:
            continue
        C.vline(img, x, int(round(cy + 1 - d)), int(round(cy + 1 + d)),
                C.WOOD)
    C.hline(img, 11, 27, 10, C.WOOD_DARK)  # floor plank seam
    # bench thwarts
    for bx in (12, 24):
        d = lens(bx, rx - 2.0, ry - 1.2)
        C.rect(img, bx, int(round(cy - d)), 3,
               int(round(2 * d)) + 1, C.WOOD_PLANK)
        C.vline(img, bx, int(round(cy - d)), int(round(cy + d)),
                C.WOOD_LIGHT)
        C.vline(img, bx + 2, int(round(cy - d)), int(round(cy + d)),
                C.WOOD_DARK)
    # oar laid across the benches
    line(img, 9, 7, 28, 12, C.WOOD_LIGHT)
    C.rect(img, 28, 11, 4, 3, C.WOOD_LIGHT)
    C.vline(img, 31, 11, 13, C.WOOD)
    # rim/keel shading
    for x in range(2, 37):
        d = lens(x, rx, ry)
        if d is None:
            continue
        C.px(img, x, int(round(cy - d)), C.WOOD_LIGHT)          # top arc
        C.px(img, x, int(round(cy + drop + d)), C.WOOD_DARK)    # keel arc
    for yy in (15, 17):  # strakes on the front face
        for x in range(4, 35):
            d = lens(x, rx, ry)
            if d is None:
                continue
            if cy + d < yy < cy + drop + d:
                C.px(img, x, yy, C.WOOD_DARK)
    C.outline(img)
    # ripples
    ripple(img, 0, 2, 17)
    ripple(img, 35, 38, 16)
    ripple(img, 8, 12, 21)
    ripple(img, 24, 28, 21)
    return img


def _sail_hw(y):
    """Half-width of the trade ship deck at row y (bow at top)."""
    if y <= 40:
        t = (y - 6) / 34.0
        return int(round(2 + 20 * math.sin(t * math.pi / 2)))
    if y <= 62:
        return 22
    t = (y - 62) / 16.0
    return int(round(22 - 6 * (t ** 1.5)))


def boat_sail():
    img = C.canvas(64, 88)
    cx = 32
    # water shadow following the hull
    for y in range(3, 87):
        yy = min(max(y, 6), 78)
        base = _sail_hw(yy)
        if y > 78:
            base = 16 - (y - 78) // 2
        for x in range(cx - base - 3, cx + base + 4):
            shade_px(img, x, y)
    # deck
    for y in range(6, 79):
        hw = _sail_hw(y)
        C.hline(img, cx - hw, cx + hw, y, C.WOOD_PLANK)
    # lengthwise plank seams
    for dx in (-20, -15, -10, -5, 5, 10, 15, 20):
        for y in range(6, 79):
            if abs(dx) <= _sail_hw(y) - 3:
                C.px(img, cx + dx, y, C.WOOD)
    # gunwale
    for y in range(6, 79):
        hw = _sail_hw(y)
        for k in (0, 1):
            C.px(img, cx - hw + k, y, C.WOOD_DARK)
            C.px(img, cx + hw - k, y, C.WOOD_DARK)
        if hw >= 5:
            C.px(img, cx - hw + 2, y, C.WOOD_LIGHT)
            C.px(img, cx + hw - 2, y, C.WOOD_LIGHT)
    # quarterdeck step
    C.hline(img, cx - 22, cx + 22, 62, C.WOOD_DARK)
    C.hline(img, cx - 19, cx + 19, 63, C.WOOD_LIGHT)
    C.vline(img, 30, 60, 62, C.WOOD_DARK)   # ladder
    C.vline(img, 34, 60, 62, C.WOOD_DARK)
    # ship's wheel on the quarterdeck
    ring(img, 32, 70, 2.3, C.WOOD_DARK)
    C.px(img, 32, 70, C.WOOD_LIGHT)
    # rope coil
    ring(img, 44, 68, 2.2, C.THATCH_DARK)
    C.px(img, 44, 68, C.THATCH)
    # deck cargo: barrels + crate
    for bx, by in ((17, 56), (22, 58)):
        disc(img, bx, by, 2.6, C.WOOD)
        C.hline(img, bx - 2, bx + 2, by, C.STEEL_DARK)
        C.px(img, bx - 1, by - 1, C.WOOD_LIGHT)
    C.rect(img, 40, 52, 7, 7, C.WOOD_PLANK)
    C.rect(img, 40, 52, 7, 1, C.WOOD_LIGHT)
    C.vline(img, 40, 52, 58, C.WOOD_DARK)
    C.vline(img, 46, 52, 58, C.WOOD_DARK)
    C.hline(img, 40, 46, 58, C.WOOD_DARK)
    C.px(img, 41, 53, C.GOLD_DARK)
    C.px(img, 45, 57, C.GOLD_DARK)
    # stern hull face (3/4 front) + gold-lit cabin windows
    for y in range(79, 85):
        hwf = 16 - (y - 78) // 2
        C.hline(img, cx - hwf, cx + hwf, y, C.WOOD)
        if y in (80, 82, 84):
            C.hline(img, cx - hwf, cx + hwf, y, C.WOOD_DARK)
    for wx in (26, 36):
        C.rect(img, wx, 80, 2, 2, C.GOLD)
        C.px(img, wx, 80, C.GOLD_LIGHT)
    # bowsprit
    C.rect(img, 31, 1, 2, 6, C.WOOD_LIGHT)
    C.vline(img, 32, 1, 6, C.WOOD)
    # mast base, mast, crow's nest, pennant
    disc(img, 32, 50, 2.4, C.STONE_DARK)
    C.rect(img, 31, 20, 3, 31, C.WOOD)
    C.vline(img, 31, 20, 50, C.WOOD_LIGHT)
    C.vline(img, 33, 20, 50, C.WOOD_DARK)
    C.rect(img, 28, 15, 9, 4, C.WOOD_DARK)
    C.hline(img, 28, 36, 15, C.WOOD_LIGHT)
    C.rect(img, 31, 8, 2, 7, C.WOOD)
    for fy, x1 in ((9, 37), (10, 36), (11, 34)):
        C.hline(img, 33, x1, fy, C.CLOTH_RED)
    # yard + furled sail bundle
    C.rect(img, 10, 24, 45, 2, C.WOOD)
    C.hline(img, 10, 54, 25, C.WOOD_DARK)
    for x in range(12, 53):
        bottom = 29 + (1 if (x // 6) % 2 == 0 else 0)
        C.vline(img, x, 26, bottom, C.CLOTH_WHITE)
        C.px(img, x, 26, C.MARBLE_LIGHT)
    for tx in (16, 24, 32, 40, 48):     # sail ties
        C.vline(img, tx, 26, 30, C.MARBLE_DARK)
    # partially unfurled canvas with a gold trade emblem
    for y in range(30, 47):
        half = 8 + (y - 30) * 8 // 16
        C.hline(img, cx - half, cx + half, y, C.CLOTH_WHITE)
        C.px(img, cx - half, y, C.MARBLE_DARK)
        C.px(img, cx + half, y, C.MARBLE_DARK)
    C.hline(img, cx - 16, cx + 16, 46, C.MARBLE_DARK)
    for by in (36, 42):                  # billow creases
        half = 8 + (by - 30) * 8 // 16
        C.hline(img, cx - half + 3, cx + half - 3, by, C.MARBLE_DARK)
    disc(img, 32, 38, 3.2, C.GOLD)
    ring(img, 32, 38, 3.2, C.GOLD_DARK)
    C.px(img, 31, 37, C.GOLD_LIGHT)
    C.px(img, 32, 38, C.GOLD_DARK)
    C.outline(img)
    # ripples
    ripple(img, 4, 9, 30)
    ripple(img, 54, 59, 38)
    ripple(img, 2, 6, 56)
    ripple(img, 57, 61, 64)
    ripple(img, 12, 17, 86)
    ripple(img, 44, 50, 86)
    ripple(img, 27, 32, 3)
    return img


# ---------------------------------------------------------------------------
# Forge / dwarven props
# ---------------------------------------------------------------------------

def prop_forge_anvil():
    img = C.canvas(24, 24)
    C.drop_shadow(img, 12, 22, 10)
    # wood stump base
    C.rect(img, 6, 15, 13, 8, C.WOOD)
    C.hline(img, 6, 18, 15, C.WOOD_LIGHT)
    for sx in (9, 13, 16):
        C.vline(img, sx, 16, 22, C.WOOD_DARK)
    C.hline(img, 6, 18, 22, C.WOOD_DARK)
    # anvil foot + waist
    C.rect(img, 7, 13, 11, 2, C.STEEL_DARK)
    C.hline(img, 7, 17, 13, C.STEEL)
    C.rect(img, 9, 10, 7, 3, C.STEEL_DARK)
    C.vline(img, 9, 10, 12, C.STEEL)
    # face + body
    C.rect(img, 4, 6, 17, 4, C.STEEL)
    C.hline(img, 4, 20, 6, C.STEEL_LIGHT)
    C.hline(img, 4, 20, 9, C.STEEL_DARK)
    C.px(img, 20, 7, C.STEEL_DARK)
    # horn (left taper)
    C.hline(img, 1, 3, 7, C.STEEL)
    C.px(img, 1, 7, C.STEEL_LIGHT)
    C.hline(img, 2, 3, 8, C.STEEL_DARK)
    # hardy hole
    C.px(img, 18, 7, C.CHAR_BLACK)
    # glowing work-piece resting on the face
    C.hline(img, 8, 13, 5, C.FIRE_ORANGE)
    C.px(img, 9, 5, C.FIRE_YELLOW)
    C.px(img, 12, 5, C.FIRE_YELLOW)
    C.px(img, 8, 5, C.EMBER_RED)
    C.outline(img)
    return img


def prop_brazier():
    img = C.canvas(16, 28)
    C.drop_shadow(img, 8, 26, 6)
    # legs: two splayed + one center
    line(img, 5, 19, 3, 24, C.CHAR_GREY)
    line(img, 10, 19, 12, 24, C.CHAR_GREY)
    C.vline(img, 7, 19, 24, C.CHAR_BLACK)
    for fx in (3, 12, 7):
        C.px(img, fx, 25, C.STEEL_DARK)
    # stem + bowl
    C.rect(img, 6, 17, 4, 2, C.STEEL_DARK)
    rows = {10: (1, 14), 11: (1, 14), 12: (2, 13), 13: (3, 12),
            14: (4, 11), 15: (5, 10), 16: (5, 10)}
    for y, (x0, x1) in rows.items():
        C.hline(img, x0, x1, y, C.STEEL_DARK if y < 14 else C.CHAR_GREY)
    C.hline(img, 1, 14, 10, C.STEEL)
    C.px(img, 2, 11, C.STEEL_LIGHT)
    C.px(img, 3, 11, C.STEEL)
    # coals
    C.hline(img, 3, 12, 9, C.EMBER_RED)
    for cxx in (5, 8, 11):
        C.px(img, cxx, 9, C.FIRE_ORANGE)
    # flames: three tongues
    C.hline(img, 3, 12, 8, C.FIRE_ORANGE)
    C.hline(img, 4, 11, 7, C.FIRE_ORANGE)
    C.hline(img, 4, 10, 6, C.FIRE_ORANGE)
    C.hline(img, 5, 10, 5, C.FIRE_ORANGE)
    C.rect(img, 6, 5, 4, 3, C.FIRE_YELLOW)
    C.rect(img, 6, 8, 3, 1, C.FIRE_YELLOW)
    C.px(img, 5, 4, C.FIRE_ORANGE)
    C.px(img, 5, 3, C.FIRE_ORANGE)
    C.px(img, 9, 4, C.FIRE_ORANGE)
    C.px(img, 10, 4, C.FIRE_ORANGE)
    C.px(img, 7, 4, C.FIRE_YELLOW)
    C.px(img, 7, 3, C.FIRE_YELLOW)
    C.px(img, 7, 2, C.FIRE_ORANGE)
    C.px(img, 10, 3, C.FIRE_ORANGE)
    C.outline(img)
    # drifting sparks (post-outline)
    C.px(img, 2, 5, C.FIRE_YELLOW)
    C.px(img, 13, 6, C.FIRE_YELLOW)
    C.px(img, 12, 1, C.FIRE_ORANGE)
    return img


def prop_dwarf_statue():
    img = C.canvas(32, 56)
    C.drop_shadow(img, 16, 54, 14)
    # plinth: two steps, gold runes on the lower face
    C.rect(img, 3, 48, 26, 6, C.STONE)
    C.hline(img, 3, 28, 48, C.STONE_LIGHT)
    C.hline(img, 3, 28, 53, C.STONE_DARK)
    C.vline(img, 28, 48, 53, C.STONE_DARK)
    for rx0 in (7, 11, 15, 19, 23):
        C.px(img, rx0, 50, C.GOLD)
        C.px(img, rx0, 51, C.GOLD_DARK)
        C.px(img, rx0 + 1, 51, C.GOLD_DARK)
    C.rect(img, 6, 44, 20, 4, C.STONE)
    C.hline(img, 6, 25, 44, C.STONE_LIGHT)
    C.hline(img, 6, 25, 47, C.STONE_DARK)
    # legs
    for lx in (10, 17):
        C.rect(img, lx, 38, 5, 6, C.STONE)
        C.vline(img, lx + 4, 38, 43, C.STONE_DARK)
        C.hline(img, lx, lx + 4, 43, C.STONE_DARK)
    # tunic skirt + belt with gold buckle
    C.rect(img, 8, 34, 16, 4, C.STONE)
    C.hline(img, 8, 23, 37, C.STONE_DARK)
    for pl in (12, 16, 20):
        C.vline(img, pl, 34, 36, C.STONE_DARK)
    C.rect(img, 8, 32, 16, 2, C.STONE_DARK)
    C.rect(img, 14, 32, 3, 2, C.GOLD)
    C.px(img, 15, 32, C.GOLD_LIGHT)
    # torso with a dark breastplate for the beard to pop against
    C.rect(img, 7, 22, 18, 10, C.STONE)
    C.rect(img, 9, 22, 14, 8, C.STONE_DARK)
    C.vline(img, 7, 22, 31, C.STONE_LIGHT)
    C.vline(img, 24, 22, 31, C.STONE_DARK)
    # pauldrons + arms
    C.rect(img, 4, 22, 4, 5, C.STONE_LIGHT)
    C.rect(img, 24, 22, 4, 5, C.STONE_LIGHT)
    C.hline(img, 4, 7, 26, C.STONE_DARK)
    C.hline(img, 24, 27, 26, C.STONE_DARK)
    C.rect(img, 4, 27, 3, 7, C.STONE)
    C.rect(img, 25, 27, 3, 7, C.STONE)
    C.rect(img, 4, 33, 3, 2, C.STONE_LIGHT)   # left fist
    # head + helmet with gold circlet and small stone wings
    C.rect(img, 10, 13, 12, 9, C.STONE)
    C.rect(img, 9, 11, 14, 5, C.STONE_DARK)
    C.hline(img, 9, 22, 11, C.STONE)
    C.vline(img, 9, 11, 18, C.STONE_DARK)
    C.vline(img, 22, 11, 18, C.STONE_DARK)
    for wx in (8, 23):
        C.px(img, wx, 11, C.STONE_LIGHT)
        C.px(img, wx, 10, C.STONE_LIGHT)
    for gx in (11, 14, 17, 20):
        C.px(img, gx, 14, C.GOLD)
    # gold-inlaid glowing eyes under a brow shadow + stone nose
    C.hline(img, 10, 21, 16, C.STONE_DARK)
    C.rect(img, 11, 17, 2, 1, C.GOLD)
    C.rect(img, 19, 17, 2, 1, C.GOLD)
    C.rect(img, 15, 17, 2, 3, C.STONE_LIGHT)
    # great braided beard over the breastplate
    beard = {21: (11, 20), 22: (10, 21), 23: (10, 21), 24: (10, 21),
             25: (10, 21), 26: (11, 20), 27: (12, 19), 28: (13, 18),
             29: (14, 17), 30: (15, 16), 31: (15, 16)}
    for y, (x0, x1) in beard.items():
        C.hline(img, x0, x1, y, C.STONE_LIGHT)
    for bx in (13, 16, 19):
        C.vline(img, bx, 22, 27, C.STONE_DARK)
    C.px(img, 15, 28, C.GOLD)       # beard ring
    C.px(img, 16, 28, C.GOLD_DARK)
    # warhammer resting head-down beside the statue (right)
    C.rect(img, 26, 28, 2, 13, C.STONE)       # shaft down to the head
    C.vline(img, 27, 28, 40, C.STONE_DARK)
    C.rect(img, 23, 41, 8, 7, C.STONE)        # hammer head on the plinth
    C.hline(img, 23, 30, 41, C.STONE_LIGHT)
    C.vline(img, 30, 41, 47, C.STONE_DARK)
    C.hline(img, 23, 30, 47, C.STONE_DARK)
    C.px(img, 26, 43, C.GOLD)                 # gold rune diamond
    C.px(img, 25, 44, C.GOLD)
    C.px(img, 27, 44, C.GOLD)
    C.px(img, 26, 45, C.GOLD)
    C.px(img, 26, 44, C.GOLD_LIGHT)
    # right fist gripping the shaft
    C.rect(img, 24, 31, 4, 3, C.STONE_LIGHT)
    C.outline(img)
    return img


# ---------------------------------------------------------------------------
# Royal props
# ---------------------------------------------------------------------------

def prop_fountain():
    img = C.canvas(48, 48)
    cx = 24
    rx, ry = 22.0, 11.0
    cy_top, cy_bot = 23, 29
    # marble basin silhouette (top ellipse extruded down 6px) + shadow skirt
    for x in range(2, 47):
        dx = (x - cx) / rx
        if abs(dx) > 1.0:
            continue
        dy = ry * math.sqrt(1.0 - dx * dx)
        top = int(round(cy_top - dy))
        bot = int(round(cy_bot + dy))
        C.vline(img, x, top, bot, C.MARBLE)
        shade_px(img, x, bot + 1)
        shade_px(img, x, bot + 2)
    # rim + pool
    ell(img, cx, cy_top, rx, ry, C.MARBLE_LIGHT)
    ell(img, cx, cy_top, rx - 4, ry - 3, C.WATER)
    # gilded band along the front rim edge + fluted front wall
    for x in range(3, 46):
        dx = (x - cx) / rx
        if abs(dx) > 1.0:
            continue
        dy = ry * math.sqrt(1.0 - dx * dx)
        edge = int(round(cy_top + dy))
        C.px(img, x, edge, C.GOLD if x % 4 < 2 else C.GOLD_DARK)
        C.px(img, x, int(round(cy_bot + dy)), C.MARBLE_DARK)
        if x in (6, 12, 18, 24, 30, 36, 42):
            C.vline(img, x, edge + 1, int(round(cy_bot + dy)) - 1,
                    C.MARBLE_DARK)
    # pool ripple arcs (front half)
    for rr in (10, 14):
        for x in range(cx - rr, cx + rr + 1):
            if x % 2 == 0:
                continue
            dx = (x - cx) / rr
            dyy = rr * 0.44 * math.sqrt(max(0.0, 1.0 - dx * dx))
            C.px(img, x, int(round(cy_top + dyy)), C.WATER_LIGHT)
    # central pedestal + upper bowl
    C.rect(img, 19, 21, 10, 3, C.MARBLE_DARK)
    C.rect(img, 21, 14, 6, 8, C.MARBLE)
    C.vline(img, 26, 14, 21, C.MARBLE_DARK)
    C.vline(img, 21, 14, 21, C.MARBLE_LIGHT)
    ell(img, cx, 13, 8, 3, C.MARBLE_LIGHT)
    C.hline(img, 20, 28, 16, C.MARBLE_DARK)
    ell(img, cx, 13, 6, 2, C.WATER)
    for sx in (20, 23, 26):
        C.px(img, sx, 13, C.WATER_LIGHT)
    # gold finial spout
    C.rect(img, 23, 6, 2, 4, C.GOLD)
    C.px(img, 23, 5, C.GOLD_LIGHT)
    C.px(img, 24, 5, C.GOLD_LIGHT)
    C.hline(img, 22, 25, 9, C.GOLD_DARK)
    C.outline(img)
    # falling water + splashes + sparkles (post-outline)
    C.vline(img, 16, 15, 21, C.WATER_LIGHT)
    C.vline(img, 31, 15, 21, C.WATER_LIGHT)
    for x, y in ((15, 22), (17, 22), (30, 22), (32, 22)):
        C.px(img, x, y, C.WATER_LIGHT)
    for x, y in ((21, 6), (20, 8), (26, 6), (27, 8)):  # finial jets
        C.px(img, x, y, C.WATER_LIGHT)
    for x, y in ((12, 26), (35, 25), (20, 30), (29, 28)):
        C.px(img, x, y, C.CLOTH_WHITE)
    return img


def prop_throne():
    img = C.canvas(32, 48)
    C.drop_shadow(img, 16, 46, 13)
    # marble dais
    C.rect(img, 3, 41, 26, 5, C.MARBLE)
    C.hline(img, 3, 28, 41, C.MARBLE_LIGHT)
    C.hline(img, 3, 28, 45, C.MARBLE_DARK)
    C.vline(img, 28, 41, 45, C.MARBLE_DARK)
    # tall gold back frame
    C.rect(img, 7, 5, 18, 24, C.GOLD)
    C.vline(img, 7, 5, 28, C.GOLD_LIGHT)
    C.vline(img, 24, 5, 28, C.GOLD_DARK)
    C.hline(img, 7, 24, 5, C.GOLD_LIGHT)
    # crimson upholstered panel with gold studs
    C.rect(img, 10, 8, 12, 18, C.CLOTH_RED)
    C.vline(img, 21, 8, 25, C.CLOTH_RED_DARK)
    C.hline(img, 10, 21, 25, C.CLOTH_RED_DARK)
    for bx, by in ((13, 12), (18, 12), (13, 17), (18, 17), (15, 22)):
        C.px(img, bx, by, C.GOLD)
    # crest with ruby + corner finials
    C.rect(img, 13, 2, 6, 3, C.GOLD)
    C.px(img, 15, 1, C.GOLD_LIGHT)
    C.px(img, 16, 1, C.GOLD_LIGHT)
    C.px(img, 15, 3, C.CLOTH_RED)
    C.px(img, 16, 3, C.CLOTH_RED)
    C.rect(img, 6, 3, 2, 2, C.GOLD_LIGHT)
    C.rect(img, 24, 3, 2, 2, C.GOLD_LIGHT)
    # armrests + front posts down to the dais
    C.rect(img, 3, 22, 5, 3, C.GOLD)
    C.rect(img, 24, 22, 5, 3, C.GOLD)
    C.hline(img, 3, 7, 22, C.GOLD_LIGHT)
    C.hline(img, 24, 28, 22, C.GOLD_LIGHT)
    C.rect(img, 4, 25, 3, 16, C.GOLD_DARK)
    C.rect(img, 25, 25, 3, 16, C.GOLD_DARK)
    C.vline(img, 4, 25, 40, C.GOLD)
    C.vline(img, 25, 25, 40, C.GOLD)
    # seat cushion + carved gold base
    C.rect(img, 8, 26, 16, 5, C.CLOTH_RED)
    C.hline(img, 8, 23, 30, C.CLOTH_RED_DARK)
    C.px(img, 9, 27, C.CLOTH_RED_DARK)
    C.px(img, 22, 27, C.CLOTH_RED_DARK)
    C.rect(img, 8, 31, 16, 10, C.GOLD_DARK)
    C.hline(img, 8, 23, 32, C.GOLD)
    for vx in (11, 15, 19):
        C.vline(img, vx, 34, 39, C.GOLD)
    C.hline(img, 8, 23, 40, C.GOLD_DARK)
    C.outline(img)
    return img


# ---------------------------------------------------------------------------

MANIFEST = [
    (prop_fishrack, "prop_fishrack.png", (32, 32)),
    (prop_net, "prop_net.png", (32, 24)),
    (prop_mooring_pole, "prop_mooring_pole.png", (8, 32)),
    (prop_gondola, "prop_gondola.png", (48, 24)),
    (boat_row, "boat_row.png", (40, 24)),
    (boat_sail, "boat_sail.png", (64, 88)),
    (prop_forge_anvil, "prop_forge_anvil.png", (24, 24)),
    (prop_brazier, "prop_brazier.png", (16, 28)),
    (prop_dwarf_statue, "prop_dwarf_statue.png", (32, 56)),
    (prop_fountain, "prop_fountain.png", (48, 48)),
    (prop_throne, "prop_throne.png", (32, 48)),
]


def main():
    for fn, name, size in MANIFEST:
        C.save(fn(), name, expect_size=size)


if __name__ == "__main__":
    main()
