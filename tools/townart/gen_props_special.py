"""Special props: fishing gear, Venice boats, forge/dwarf props, royal set.

Generates (manifest section 2b, no burnt variants):
  prop_fishrack.png 32x32, prop_net.png 32x24, prop_mooring_pole.png 8x32,
  prop_gondola.png 48x24, boat_row.png 40x24, boat_sail.png 64x88,
  prop_forge_anvil.png 24x24, prop_brazier.png 16x28,
  prop_dwarf_statue.png 32x56, prop_fountain.png 48x48, prop_throne.png 32x48

Run: python3 tools/townart/gen_props_special.py [--preview <out.png>]
"""

from __future__ import annotations

import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from common import (BLACK, SHADOW, WOOD, WOOD_LIGHT, WOOD_DARK, WOOD_PLANK,
                    STONE, STONE_LIGHT, STONE_DARK, GOLD, GOLD_LIGHT,
                    GOLD_DARK, MARBLE, MARBLE_LIGHT, MARBLE_DARK, WATER,
                    WATER_LIGHT, WATER_DARK, FIRE_ORANGE, FIRE_YELLOW,
                    EMBER_RED, CHAR_BLACK, CHAR_GREY, THATCH, THATCH_DARK,
                    STEEL, STEEL_LIGHT, STEEL_DARK, CLOTH_BLUE,
                    CLOTH_BLUE_DARK, CLOTH_WHITE, CLOTH_RED, CLOTH_RED_DARK,
                    ROOF_RED, ROOF_RED_LIGHT, HAIR_DARK,
                    canvas, px, rect, hline, vline, drop_shadow, outline)


# ---------------------------------------------------------------------------
# Private helpers
# ---------------------------------------------------------------------------

def _shadow_row(img, x0, x1, y):
    """SHADOW pixels on transparent cells only (safe to draw first)."""
    for x in range(int(x0), int(x1) + 1):
        if 0 <= x < img.width and 0 <= y < img.height:
            if img.getpixel((x, y))[3] == 0:
                img.putpixel((x, y), SHADOW)


def _efill(img, cx, cy, rx, ry, color):
    """Filled hard-pixel ellipse."""
    for dy in range(-ry, ry + 1):
        t = 1.0 - (dy * dy) / float(ry * ry)
        if t < 0:
            continue
        dx = int(round(rx * math.sqrt(t)))
        for x in range(cx - dx, cx + dx + 1):
            px(img, x, cy + dy, color)


def _eshadow(img, cx, cy, rx, ry):
    """Elliptical SHADOW on transparent pixels only."""
    for dy in range(-ry, ry + 1):
        t = 1.0 - (dy * dy) / float(ry * ry)
        if t < 0:
            continue
        dx = int(round(rx * math.sqrt(t)))
        _shadow_row(img, cx - dx, cx + dx, cy + dy)


def _paint_over(img, x, y, color, only):
    """Recolor pixel only if its current color is in `only`."""
    if 0 <= x < img.width and 0 <= y < img.height:
        if img.getpixel((x, y)) in only:
            img.putpixel((x, y), color)


def _interp(keys):
    """Piecewise-linear interpolation of (pos, value) keypoints -> dict."""
    out = {}
    for (p0, v0), (p1, v1) in zip(keys, keys[1:]):
        for p in range(p0, p1 + 1):
            t = (p - p0) / max(1, (p1 - p0))
            out[p] = int(round(v0 + (v1 - v0) * t))
    return out


# ---------------------------------------------------------------------------
# Fishing props
# ---------------------------------------------------------------------------

def _hang_fish(img, cx, y0, body, dark, length=9):
    """One drying fish hanging tail-up from a rack bar."""
    body_rows = length - 4
    rect(img, cx - 1, y0, 2, 2, dark)                    # tied tail
    rect(img, cx - 2, y0 + 2, 4, body_rows, body)        # body
    vline(img, cx + 1, y0 + 2, y0 + 1 + body_rows, dark)  # shaded edge
    px(img, cx - 3, y0 + 3, dark)                        # pectoral fin
    px(img, cx + 2, y0 + 4, dark)
    rect(img, cx - 1, y0 + 2 + body_rows, 2, 2, body)    # head (down)
    px(img, cx - 1, y0 + 2 + body_rows, HAIR_DARK)       # eye
    px(img, cx, y0 + 3 + body_rows, dark)                # snout shade


def build_fishrack():
    img = canvas(32, 32)
    drop_shadow(img, 16, 30, 13)
    # posts
    for x0 in (3, 27):
        rect(img, x0, 6, 2, 24, WOOD)
        vline(img, x0 + 1, 7, 29, WOOD_DARK)
    # bars
    rect(img, 1, 6, 30, 2, WOOD)
    hline(img, 1, 30, 6, WOOD_LIGHT)
    rect(img, 2, 17, 28, 2, WOOD)
    hline(img, 2, 29, 17, WOOD_LIGHT)
    # top row of fish
    _hang_fish(img, 9, 8, STEEL_LIGHT, STEEL)
    _hang_fish(img, 16, 8, ROOF_RED_LIGHT, ROOF_RED)
    _hang_fish(img, 23, 8, STEEL_LIGHT, STEEL)
    # lower row of fish (smaller)
    _hang_fish(img, 12, 19, STEEL_LIGHT, STEEL, length=8)
    _hang_fish(img, 20, 19, ROOF_RED_LIGHT, ROOF_RED, length=8)
    outline(img)
    return img


def build_net():
    img = canvas(32, 24)
    drop_shadow(img, 16, 21, 14)
    # posts
    for x0 in (2, 27):
        rect(img, x0, 5, 2, 17, WOOD)
        vline(img, x0 + 1, 6, 21, WOOD_DARK)
    # top bar
    rect(img, 1, 4, 30, 2, WOOD)
    hline(img, 1, 30, 4, WOOD_LIGHT)
    # draped net panel with sagging bottom edge
    for x in range(5, 27):
        t = (x - 5) / 21.0
        bottom = 12 + int(round(6 * math.sin(math.pi * t)))
        for y in range(6, bottom + 1):
            if (x + y) % 4 == 0 or (x - y) % 4 == 0:
                px(img, x, y, WOOD_DARK)       # knotted cords
            else:
                px(img, x, y, THATCH_DARK)     # weave
    # a few sun-bleached strands
    for x, y in ((8, 8), (14, 11), (20, 9), (24, 12), (11, 14), (17, 15)):
        px(img, x, y, THATCH)
    # cork floats along the head rope
    for x0 in (8, 16, 23):
        rect(img, x0, 6, 2, 2, EMBER_RED)
        px(img, x0, 6, ROOF_RED_LIGHT)
    outline(img)
    return img


def build_mooring_pole():
    img = canvas(8, 32)
    drop_shadow(img, 4, 30, 3)
    # barber-striped shaft (diagonal Venice stripes)
    for y in range(5, 30):
        for x in range(2, 6):
            c = CLOTH_BLUE if ((x + y) // 3) % 2 == 0 else CLOTH_WHITE
            px(img, x, y, c)
    for y in range(5, 30):  # shaded right edge
        cur = img.getpixel((5, y))
        px(img, 5, y, CLOTH_BLUE_DARK if cur == CLOTH_BLUE else MARBLE_DARK)
    hline(img, 2, 5, 29, CLOTH_BLUE_DARK)  # waterline ring
    # gold ball finial
    rect(img, 3, 1, 2, 1, GOLD)
    rect(img, 2, 2, 4, 2, GOLD)
    rect(img, 3, 4, 2, 1, GOLD_DARK)
    px(img, 3, 2, GOLD_LIGHT)
    outline(img)
    return img


# ---------------------------------------------------------------------------
# Boats
# ---------------------------------------------------------------------------

def build_gondola():
    img = canvas(48, 24)
    # water shadow (reflection) first
    _shadow_row(img, 6, 41, 18)
    _shadow_row(img, 8, 39, 19)
    _shadow_row(img, 12, 35, 20)
    _shadow_row(img, 18, 29, 21)
    # hull profile: swept-up stern (left) and bow (right)
    top = {x: 11 for x in range(4, 44)}
    top.update({4: 8, 5: 9, 6: 10, 41: 10, 42: 9, 43: 8})
    bot = {x: 17 for x in range(4, 44)}
    bot.update({4: 12, 5: 14, 6: 15, 7: 16, 40: 16, 41: 15, 42: 13, 43: 12})
    for x in range(4, 44):
        vline(img, x, top[x], bot[x], CHAR_BLACK)
    hline(img, 10, 37, 13, CHAR_GREY)              # lacquer sheen
    for x in range(6, 42):                          # gold gunwale trim
        px(img, x, top[x], GOLD)
    px(img, 4, 8, CHAR_GREY)
    px(img, 43, 8, CHAR_GREY)
    # stern curl
    px(img, 3, 7, CHAR_BLACK)
    px(img, 3, 6, CHAR_BLACK)
    px(img, 3, 5, GOLD)
    # bow ferro (gold comb)
    vline(img, 44, 4, 8, GOLD)
    px(img, 44, 3, GOLD_LIGHT)
    px(img, 45, 5, GOLD_LIGHT)
    px(img, 45, 7, GOLD_LIGHT)
    # red passenger seat
    rect(img, 20, 8, 8, 3, CLOTH_RED)
    hline(img, 20, 27, 10, CLOTH_RED_DARK)
    px(img, 20, 8, ROOF_RED_LIGHT)
    outline(img)
    return img


def build_boat_row():
    img = canvas(40, 24)
    _shadow_row(img, 6, 33, 17)
    _shadow_row(img, 4, 34, 18)
    _shadow_row(img, 7, 31, 19)
    _shadow_row(img, 12, 26, 20)
    halves = _interp([(3, 4), (5, 7), (20, 7), (26, 6), (31, 4), (36, 2),
                      (37, 1)])
    cy = 11
    # hull sides (mid wood) + near face below
    for x, h in halves.items():
        top = cy - int(round(h * 0.8))
        bot = cy + int(round(h * 0.55))
        face = bot + (2 if h >= 4 else 1)
        vline(img, x, top, bot, WOOD)
        vline(img, x, bot + 1, face, WOOD_DARK)  # shaded near hull side
        px(img, x, top, WOOD_LIGHT)              # gunwale cap
    # interior: black cockpit ring + bright plank floor
    interior = set()
    for x, h in halves.items():
        hi = h - 2
        if hi < 1:
            continue
        ti = cy - int(round(hi * 0.8)) + 1
        bi = cy + int(round(hi * 0.55)) - 1
        for y in range(ti, bi + 1):
            interior.add((x, y))
    ring = set()
    for (x, y) in interior:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                p = (x + dx, y + dy)
                if p not in interior:
                    ring.add(p)
    for (x, y) in ring:
        px(img, x, y, BLACK)
    for (x, y) in interior:
        px(img, x, y, WOOD_LIGHT)
    for x, y in interior:                         # center seam
        if y == cy:
            px(img, x, y, WOOD_PLANK)
    for x0 in (13, 23):                           # thwart benches
        for x in (x0, x0 + 1):
            for y in range(4, 18):
                if (x, y) in interior:
                    px(img, x, y, THATCH)
        for y in range(4, 18):                    # bench shading edge
            if (x0 + 2, y) in interior:
                px(img, x0 + 2, y, WOOD_DARK)
    outline(img)
    return img


def build_boat_sail():
    img = canvas(64, 88)
    cx = 32
    halves = _interp([(24, 1), (30, 5), (36, 10), (44, 16), (54, 21),
                      (64, 23), (74, 22), (80, 18), (82, 15)])
    # water shadow: hull silhouette pushed down + out
    for y, h in halves.items():
        _shadow_row(img, cx - h - 2, cx + h + 2, y + 3)
    for i, w in enumerate((16, 13, 9)):
        _shadow_row(img, cx - w, cx + w, 85 + i)
    # hull rows: light cap rail, dark bulwark ring, plank deck
    for y, h in halves.items():
        for x in range(cx - h, cx + h + 1):
            px(img, x, y, WOOD_DARK)
        px(img, cx - h, y, WOOD_LIGHT)
        px(img, cx + h, y, WOOD_LIGHT)
        if h > 4:
            rect(img, cx - h + 3, y, 2 * h - 5, 1, WOOD_PLANK)
    # stern face (near hull side, seen from the front)
    for i, w in enumerate((14, 13, 11, 8)):
        rect(img, cx - w, 83 + i, 2 * w + 1, 1, WOOD)
    for x in range(cx - 12, cx + 13, 4):
        vline(img, x, 83, 85, WOOD_DARK)
    hline(img, cx - 8, cx + 8, 86, WOOD_DARK)
    # deck plank seams
    for x in range(cx - 20, cx + 21, 4):
        for y in range(26, 83):
            _paint_over(img, x, y, WOOD_DARK, (WOOD_PLANK,))
    # deck breaks (fore + quarter deck steps)
    for y in (40, 41, 66, 67):
        for x in range(cx - 23, cx + 24):
            _paint_over(img, x, y, WOOD_DARK if y in (40, 66) else WOOD_LIGHT,
                        (WOOD_PLANK, WOOD_DARK) if y in (41, 67)
                        else (WOOD_PLANK,))
    # cargo hatch (black-bordered so it pops against the deck)
    rect(img, 16, 44, 13, 8, BLACK)
    rect(img, 17, 45, 11, 6, WOOD)
    hline(img, 17, 27, 45, WOOD_LIGHT)
    hline(img, 17, 27, 48, WOOD_DARK)
    vline(img, 22, 45, 50, WOOD_DARK)
    # coiled rope opposite the hatch
    rect(img, 38, 45, 6, 5, THATCH_DARK)
    rect(img, 39, 46, 4, 3, THATCH)
    rect(img, 40, 47, 2, 1, THATCH_DARK)
    # crates + barrel on the quarterdeck
    rect(img, 18, 69, 10, 9, BLACK)
    rect(img, 19, 70, 8, 7, WOOD_LIGHT)
    hline(img, 19, 26, 73, WOOD_DARK)
    vline(img, 22, 70, 76, WOOD_DARK)
    rect(img, 37, 69, 9, 9, BLACK)
    rect(img, 38, 70, 7, 7, WOOD)
    hline(img, 38, 44, 70, WOOD_LIGHT)
    hline(img, 38, 44, 72, WOOD_DARK)
    hline(img, 38, 44, 75, WOOD_DARK)
    # partially unfurled sail hanging from the yard
    for y in range(20, 32):
        spread = 7 - max(0, (y - 28))
        rect(img, cx - spread, y, 2 * spread + 1, 1, CLOTH_WHITE)
    for x in range(cx - 7, cx + 8, 3):   # wavy hem
        px(img, x, 31, MARBLE_DARK)
        px(img, x, 30, MARBLE_DARK)
    vline(img, cx + 5, 21, 28, MARBLE_DARK)
    hline(img, cx - 7, cx + 7, 19, BLACK)  # separation from the bundle
    # furled sail bundle on the yard
    for y, (x0, x1) in {14: (12, 52), 15: (11, 53), 16: (12, 52),
                        17: (14, 50), 18: (18, 46)}.items():
        rect(img, x0, y, x1 - x0 + 1, 1, CLOTH_WHITE)
    hline(img, 14, 50, 17, MARBLE_DARK)
    hline(img, 18, 46, 18, MARBLE_DARK)
    for x in (18, 25, 39, 46):           # rope ties
        vline(img, x, 14, 17, WOOD_DARK)
    # yard + mast (black-edged so they read over deck and sail)
    rect(img, 8, 12, 49, 2, WOOD_DARK)
    hline(img, 8, 56, 12, WOOD)
    vline(img, 30, 14, 57, BLACK)
    vline(img, 34, 14, 57, BLACK)
    rect(img, 31, 8, 3, 50, WOOD)
    vline(img, 31, 8, 57, WOOD_LIGHT)
    vline(img, 33, 8, 57, WOOD_DARK)
    rect(img, 28, 56, 9, 3, WOOD_DARK)   # mast base collar
    hline(img, 28, 36, 55, BLACK)
    # crow's nest
    rect(img, 28, 8, 9, 4, WOOD)
    hline(img, 28, 36, 8, WOOD_LIGHT)
    hline(img, 28, 36, 11, WOOD_DARK)
    # pennant
    vline(img, 32, 3, 7, WOOD_DARK)
    rect(img, 33, 3, 8, 1, CLOTH_RED)
    rect(img, 33, 4, 6, 1, CLOTH_RED)
    rect(img, 33, 5, 3, 1, CLOTH_RED_DARK)
    outline(img)
    return img


# ---------------------------------------------------------------------------
# Forge / dwarf props
# ---------------------------------------------------------------------------

def build_forge_anvil():
    img = canvas(24, 24)
    drop_shadow(img, 12, 22, 9)
    # oak stump base
    rect(img, 7, 16, 10, 6, WOOD)
    hline(img, 7, 16, 16, WOOD_LIGHT)
    vline(img, 10, 17, 21, WOOD_DARK)
    vline(img, 13, 17, 21, WOOD_DARK)
    # waist
    rect(img, 10, 13, 4, 3, STEEL_DARK)
    # body + top face
    rect(img, 5, 8, 15, 2, STEEL_LIGHT)
    rect(img, 5, 10, 15, 3, STEEL)
    hline(img, 5, 19, 12, STEEL_DARK)
    vline(img, 19, 9, 12, STEEL_DARK)
    # horn
    hline(img, 1, 4, 9, STEEL_LIGHT)
    hline(img, 3, 4, 10, STEEL)
    # hardy hole
    px(img, 16, 8, STEEL_DARK)
    outline(img)
    return img


def build_brazier():
    img = canvas(16, 28)
    drop_shadow(img, 8, 26, 6)
    # flared foot
    rect(img, 6, 24, 4, 1, STEEL_DARK)
    rect(img, 5, 25, 6, 1, STEEL_DARK)
    rect(img, 4, 26, 8, 1, STEEL_DARK)
    hline(img, 4, 11, 26, STEEL)
    # column
    rect(img, 7, 18, 2, 6, STEEL_DARK)
    hline(img, 6, 9, 21, STEEL)
    # bowl
    hline(img, 2, 13, 13, STEEL_LIGHT)
    rect(img, 2, 14, 12, 1, STEEL)
    rect(img, 3, 15, 10, 1, STEEL_DARK)
    rect(img, 4, 16, 8, 1, STEEL_DARK)
    rect(img, 6, 17, 4, 1, STEEL_DARK)
    # coals
    for x in range(4, 12):
        px(img, x, 12, EMBER_RED if x % 2 == 0 else FIRE_ORANGE)
    # flames
    for y, (x0, x1) in {11: (4, 11), 10: (4, 10), 9: (5, 10), 8: (5, 9),
                        7: (6, 9), 6: (6, 8), 5: (7, 8)}.items():
        rect(img, x0, y, x1 - x0 + 1, 1, FIRE_ORANGE)
    for y, (x0, x1) in {11: (6, 9), 10: (5, 8), 9: (6, 8),
                        8: (6, 7), 7: (7, 7)}.items():
        rect(img, x0, y, x1 - x0 + 1, 1, FIRE_YELLOW)
    px(img, 7, 4, FIRE_ORANGE)
    px(img, 7, 3, FIRE_ORANGE)
    px(img, 10, 8, FIRE_ORANGE)  # side lick
    outline(img)
    return img


def build_dwarf_statue():
    img = canvas(32, 56)
    drop_shadow(img, 16, 53, 13)
    # pedestal
    common.wall_stone(img, 2, 48, 28, 6, brick_w=7, brick_h=3, seed=5)
    hline(img, 2, 29, 48, STONE_LIGHT)
    rect(img, 5, 43, 22, 5, STONE)
    hline(img, 5, 26, 43, STONE_LIGHT)
    hline(img, 5, 26, 47, STONE_DARK)
    vline(img, 26, 44, 47, STONE_DARK)
    # legs + boots
    rect(img, 9, 35, 6, 8, STONE)
    rect(img, 17, 35, 6, 8, STONE)
    rect(img, 8, 40, 7, 3, STONE_DARK)
    rect(img, 17, 40, 7, 3, STONE_DARK)
    # torso + gold belt
    rect(img, 6, 22, 20, 13, STONE)
    rect(img, 6, 32, 20, 2, GOLD_DARK)
    rect(img, 14, 32, 4, 2, GOLD)
    px(img, 15, 32, GOLD_LIGHT)
    # pauldrons
    for x0 in (4, 22):
        rect(img, x0, 21, 6, 5, STONE_LIGHT)
        hline(img, x0, x0 + 5, 25, STONE_DARK)
    # right arm + fist
    rect(img, 23, 26, 3, 7, STONE)
    rect(img, 23, 31, 3, 3, STONE_DARK)
    # braided beard over the chest
    rect(img, 11, 16, 10, 8, STONE)
    rect(img, 12, 24, 8, 3, STONE)
    rect(img, 13, 27, 6, 2, STONE)
    rect(img, 14, 29, 4, 1, STONE)
    vline(img, 13, 18, 27, STONE_DARK)
    vline(img, 16, 18, 28, STONE_DARK)
    vline(img, 19, 18, 26, STONE_DARK)
    px(img, 13, 24, GOLD)   # gold bead inlays
    px(img, 16, 27, GOLD)
    px(img, 19, 23, GOLD)
    # warhammer planted at his side (black seam so it reads off the body)
    rect(img, 1, 15, 10, 7, STONE_LIGHT)
    hline(img, 1, 10, 15, STONE_LIGHT)
    hline(img, 1, 10, 21, STONE_DARK)
    hline(img, 2, 9, 18, GOLD)          # gold inlay band
    px(img, 3, 18, GOLD_LIGHT)
    vline(img, 10, 15, 22, BLACK)
    rect(img, 5, 22, 2, 21, STONE_DARK)
    vline(img, 5, 22, 42, STONE)
    rect(img, 4, 26, 4, 3, STONE)       # gripping hand
    # face + gold eyes
    rect(img, 11, 10, 10, 6, STONE_LIGHT)
    px(img, 13, 12, GOLD)
    px(img, 18, 12, GOLD)
    px(img, 15, 13, STONE)
    px(img, 16, 13, STONE)
    # helmet
    rect(img, 13, 5, 6, 1, STONE)
    rect(img, 11, 6, 10, 1, STONE)
    rect(img, 10, 7, 12, 3, STONE)
    hline(img, 10, 21, 9, STONE_DARK)
    hline(img, 10, 21, 8, GOLD_DARK)
    px(img, 15, 8, GOLD)
    px(img, 16, 8, GOLD)
    px(img, 13, 6, STONE_LIGHT)
    # helmet wings (small triangles)
    rect(img, 7, 6, 3, 2, STONE_LIGHT)
    px(img, 7, 5, STONE_LIGHT)
    px(img, 6, 6, STONE)
    rect(img, 22, 6, 3, 2, STONE_LIGHT)
    px(img, 24, 5, STONE_LIGHT)
    px(img, 25, 6, STONE)
    outline(img)
    return img


# ---------------------------------------------------------------------------
# Royal props
# ---------------------------------------------------------------------------

def build_fountain():
    img = canvas(48, 48)
    _eshadow(img, 24, 38, 22, 8)
    # basin wall (marble, dropped for the 3/4 front face)
    for off in range(6, 0, -1):
        _efill(img, 24, 27 + off, 21, 11, MARBLE_DARK if off >= 4 else MARBLE)
    # rim + inner slope + water
    _efill(img, 24, 27, 21, 11, MARBLE_LIGHT)
    _efill(img, 24, 27, 17, 8, MARBLE)
    _efill(img, 24, 28, 15, 7, WATER)
    # gold studs on the front face
    for x0, y0 in ((13, 39), (23, 41), (33, 39)):
        rect(img, x0, y0, 2, 2, GOLD)
        px(img, x0, y0, GOLD_LIGHT)
    # ripples
    hline(img, 11, 15, 30, WATER_LIGHT)
    hline(img, 29, 34, 26, WATER_LIGHT)
    hline(img, 17, 22, 33, WATER_LIGHT)
    hline(img, 30, 33, 32, WATER_DARK)
    # center pedestal
    rect(img, 21, 16, 6, 10, MARBLE)
    vline(img, 26, 16, 25, MARBLE_DARK)
    rect(img, 19, 24, 10, 2, MARBLE)
    hline(img, 19, 28, 25, MARBLE_DARK)
    hline(img, 21, 26, 19, GOLD)         # gold ring
    px(img, 18, 26, WATER_LIGHT)         # lapping ripples at the base
    px(img, 29, 26, WATER_LIGHT)
    # upper bowl
    _efill(img, 24, 18, 9, 4, MARBLE_DARK)
    _efill(img, 24, 15, 9, 4, MARBLE_LIGHT)
    _efill(img, 24, 15, 7, 3, WATER)
    hline(img, 20, 24, 14, WATER_LIGHT)
    # water falling from the upper bowl into the basin
    for x0 in (17, 31):
        vline(img, x0, 17, 21, WATER_LIGHT)
        px(img, x0, 21, CLOTH_WHITE)
        px(img, x0 - 1 if x0 < 24 else x0 + 1, 22, WATER_LIGHT)
    # gold finial + jet
    rect(img, 23, 9, 3, 3, GOLD)
    px(img, 23, 9, GOLD_LIGHT)
    vline(img, 24, 5, 8, WATER_LIGHT)
    px(img, 24, 4, CLOTH_WHITE)
    for dx, dy in ((1, 1), (2, 3), (2, 5)):   # jet spray arcs
        px(img, 24 + dx + 1, 5 + dy, WATER_LIGHT)
        px(img, 24 - dx - 1, 5 + dy, WATER_LIGHT)
    outline(img)
    return img


def build_throne():
    img = canvas(32, 48)
    drop_shadow(img, 16, 45, 14)
    # marble steps
    rect(img, 2, 43, 28, 3, MARBLE)
    hline(img, 2, 29, 43, MARBLE_LIGHT)
    hline(img, 2, 29, 45, MARBLE_DARK)
    rect(img, 4, 40, 24, 3, MARBLE)
    hline(img, 4, 27, 40, MARBLE_LIGHT)
    hline(img, 4, 27, 42, MARBLE_DARK)
    # gold base plinth
    rect(img, 6, 34, 20, 6, GOLD_DARK)
    hline(img, 6, 25, 34, GOLD)
    for x0 in (9, 15, 21):
        px(img, x0, 37, GOLD_LIGHT)
    # tall back with gold frame
    rect(img, 6, 3, 20, 28, GOLD)
    vline(img, 6, 3, 30, GOLD_LIGHT)
    vline(img, 25, 3, 30, GOLD_DARK)
    hline(img, 7, 24, 3, GOLD_LIGHT)
    # crest + finials
    rect(img, 14, 0, 4, 3, GOLD)
    hline(img, 14, 17, 0, GOLD_LIGHT)
    rect(img, 6, 1, 3, 2, GOLD)
    px(img, 6, 1, GOLD_LIGHT)
    rect(img, 23, 1, 3, 2, GOLD)
    px(img, 23, 1, GOLD_LIGHT)
    # crimson upholstered panel
    rect(img, 9, 6, 14, 22, CLOTH_RED)
    vline(img, 22, 6, 27, CLOTH_RED_DARK)
    hline(img, 9, 22, 27, CLOTH_RED_DARK)
    for x0, y0 in ((12, 10), (16, 10), (20, 10), (14, 14), (18, 14),
                   (12, 18), (16, 18), (20, 18), (14, 22), (18, 22)):
        px(img, x0, y0, CLOTH_RED_DARK)   # tufting
    # gold emblem
    px(img, 15, 11, GOLD_LIGHT)
    px(img, 16, 11, GOLD_LIGHT)
    px(img, 14, 12, GOLD)
    px(img, 17, 12, GOLD)
    px(img, 15, 13, GOLD_LIGHT)
    px(img, 16, 13, GOLD_LIGHT)
    # armrests
    for x0 in (2, 24):
        rect(img, x0, 25, 6, 6, GOLD)
        hline(img, x0, x0 + 5, 25, GOLD_LIGHT)
        rect(img, x0, 31, 6, 3, GOLD_DARK)
        px(img, x0 + 1, 26, GOLD_LIGHT)
    # seat cushion
    rect(img, 8, 28, 16, 4, CLOTH_RED)
    hline(img, 8, 23, 31, CLOTH_RED_DARK)
    rect(img, 8, 32, 16, 2, CLOTH_RED_DARK)
    outline(img)
    return img


# ---------------------------------------------------------------------------
# Build / save / preview
# ---------------------------------------------------------------------------

MANIFEST = [
    ("prop_fishrack.png", (32, 32), build_fishrack),
    ("prop_net.png", (32, 24), build_net),
    ("prop_mooring_pole.png", (8, 32), build_mooring_pole),
    ("prop_gondola.png", (48, 24), build_gondola),
    ("boat_row.png", (40, 24), build_boat_row),
    ("boat_sail.png", (64, 88), build_boat_sail),
    ("prop_forge_anvil.png", (24, 24), build_forge_anvil),
    ("prop_brazier.png", (16, 28), build_brazier),
    ("prop_dwarf_statue.png", (32, 56), build_dwarf_statue),
    ("prop_fountain.png", (48, 48), build_fountain),
    ("prop_throne.png", (32, 48), build_throne),
]


def _contact_sheet(sprites, path, scale=4, pad=16, max_w=1200):
    bg = (0x6A, 0x6A, 0x6A, 255)
    scaled = [common.preview_scale(im, scale) for _, _, im in sprites]
    rows, cur, cur_w = [], [], pad
    for im in scaled:
        if cur and cur_w + im.width + pad > max_w:
            rows.append(cur)
            cur, cur_w = [], pad
        cur.append(im)
        cur_w += im.width + pad
    if cur:
        rows.append(cur)
    width = max(pad + sum(im.width + pad for im in r) for r in rows)
    height = pad + sum(max(im.height for im in r) + pad for r in rows)
    sheet = Image.new("RGBA", (width, height), bg)
    y = pad
    for r in rows:
        x = pad
        rh = max(im.height for im in r)
        for im in r:
            sheet.alpha_composite(im, (x, y + rh - im.height))
            x += im.width + pad
        y += rh + pad
    sheet.save(path)
    print(f"wrote preview {path}")


def main(argv):
    built = [(name, size, fn()) for name, size, fn in MANIFEST]
    for name, size, img in built:
        common.save(img, name, expect_size=size)
    if "--preview" in argv:
        _contact_sheet(built, argv[argv.index("--preview") + 1])
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
