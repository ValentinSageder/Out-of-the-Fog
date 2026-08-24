"""Generator for prop family B (manifest 2b): harbor/fisher props, boats,
faction banners, forge/dwarf props, royal fountain + throne.

Run: python3 gen_props_b.py   (from tools/townart)
Deterministic; all colors from common.py's palette.
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C


# ---------------------------------------------------------------------------
# small local helpers
# ---------------------------------------------------------------------------

def _ell_hh(dx: float, rx: float, ry: float) -> float:
    """Half-height of an ellipse column at horizontal offset dx."""
    t = 1.0 - (dx / rx) ** 2
    return ry * math.sqrt(t) if t > 0 else -1.0


def _fish(img, x, y):
    """Hanging fish (tail up, head down), 4x7 px, silvery."""
    C.px(img, x + 1, y, C.STEEL)
    C.px(img, x + 2, y, C.STEEL)
    C.rect(img, x + 1, y + 1, 2, 1, C.STEEL)
    C.rect(img, x, y + 2, 4, 3, C.STEEL_LIGHT)
    C.vline(img, x + 3, y + 2, y + 4, C.STEEL)
    C.rect(img, x, y + 5, 4, 1, C.STEEL_LIGHT)
    C.rect(img, x + 1, y + 6, 2, 1, C.STEEL)
    C.px(img, x + 1, y + 5, C.BLACK)          # eye (interior black, not outline)


def _crate(img, x, y, s):
    """Top-down crate with cross braces (pale pine, pops on dark decks)."""
    C.rect(img, x, y, s, s, C.THATCH)
    C.hline(img, x, x + s - 1, y, C.WOOD_DARK)
    C.hline(img, x, x + s - 1, y + s - 1, C.WOOD_DARK)
    C.vline(img, x, y, y + s - 1, C.WOOD_DARK)
    C.vline(img, x + s - 1, y, y + s - 1, C.WOOD_DARK)
    for i in range(1, s - 1):
        C.px(img, x + i, y + i, C.WOOD)
        C.px(img, x + s - 1 - i, y + i, C.WOOD)


# ---------------------------------------------------------------------------
# fisher props
# ---------------------------------------------------------------------------

def gen_fishrack():
    img = C.canvas(32, 32)
    C.drop_shadow(img, 16, 29, 13)
    # posts
    for px0 in (3, 27):
        C.rect(img, px0, 6, 2, 23, C.WOOD)          # y 6..28
        C.vline(img, px0 + 1, 6, 28, C.WOOD_DARK)
    # two crossbars
    C.rect(img, 1, 6, 30, 2, C.WOOD_LIGHT)
    C.hline(img, 1, 30, 7, C.WOOD)
    C.rect(img, 3, 18, 26, 2, C.WOOD_LIGHT)
    C.hline(img, 3, 28, 19, C.WOOD)
    # fish on top bar
    for fx in (8, 14, 20):
        C.vline(img, fx + 2, 8, 9, C.WOOD_DARK)     # string
        _fish(img, fx, 10)
    # fish on lower bar
    for fx in (11, 17):
        C.vline(img, fx + 2, 20, 21, C.WOOD_DARK)
        _fish(img, fx, 22)
    C.outline(img)
    C.save(img, "prop_fishrack.png", expect_size=(32, 32))


def gen_net():
    img = C.canvas(32, 24)
    C.drop_shadow(img, 16, 22, 14)
    # end posts
    for px0 in (1, 29):
        C.rect(img, px0, 3, 2, 19, C.WOOD)          # y 3..21
        C.vline(img, px0 + 1, 3, 21, C.WOOD_DARK)
    # top bar
    C.rect(img, 0, 2, 32, 2, C.WOOD_LIGHT)
    C.hline(img, 0, 31, 3, C.WOOD)
    # draped net with scalloped bottom
    for x in range(3, 29):
        b = 20 - ((x - 16) ** 2) // 20
        C.vline(img, x, 4, b, C.CLOTH_BROWN)
        C.px(img, x, b, C.WOOD_DARK)
    for x in range(3, 29):
        b = 20 - ((x - 16) ** 2) // 20
        for y in range(4, b):
            if (x + y) % 4 == 0 or (x - y) % 4 == 0:
                C.px(img, x, y, C.WOOD_DARK)
    # cork floats along drape edge
    for cx in (5, 10, 15, 20, 25):
        b = 20 - ((cx - 16) ** 2) // 20
        C.rect(img, cx, b - 1, 2, 2, C.THATCH_LIGHT)
        C.px(img, cx + 1, b, C.THATCH_DARK)
    C.outline(img)
    C.save(img, "prop_net.png", expect_size=(32, 24))


def gen_mooring_pole():
    img = C.canvas(8, 32)
    C.drop_shadow(img, 2, 29, 3)
    for y in range(3, 30):
        cx = 2 + round(2 * (28 - y) / 25)            # slight right lean at top
        band = ((y - 3) // 4) % 2
        base = C.CLOTH_BLUE if band == 0 else C.CLOTH_WHITE
        dark = C.CLOTH_BLUE_DARK if band == 0 else C.MARBLE_DARK
        C.rect(img, cx - 1, y, 3, 1, base)
        C.px(img, cx + 1, y, dark)
    C.px(img, 2, 29, C.CLOTH_BLUE_DARK)              # waterline foot
    # gold tip ball
    C.rect(img, 3, 1, 3, 2, C.GOLD)
    C.px(img, 3, 1, C.GOLD_LIGHT)
    C.outline(img)
    C.save(img, "prop_mooring_pole.png", expect_size=(8, 32))


def gen_gondola():
    img = C.canvas(48, 24)
    C.drop_shadow(img, 24, 21, 18)
    for x in range(3, 45):
        if x <= 9:                                    # stern sweep (left)
            top = max(7, 11 - (9 - x))
            bot = 16 - (9 - x)
        elif x >= 38:                                 # bow + slim ferro (right)
            top = max(5, 11 - (x - 38))
            bot = 16 - 2 * (x - 40) if x > 40 else 16
        else:
            top, bot = 11, 16
        gold = x >= 42
        body = C.GOLD if gold else C.CHAR_BLACK
        rim = C.GOLD_LIGHT if gold else C.CHAR_GREY
        C.vline(img, x, top, bot, body)
        C.px(img, x, top, rim)
    # ferro comb teeth
    for ty in (5, 7):
        C.px(img, 45, ty, C.GOLD)
    # hull sheen
    C.hline(img, 12, 34, 15, C.CHAR_GREY)
    # red seat cushion
    C.rect(img, 20, 9, 8, 2, C.CLOTH_RED)
    C.vline(img, 27, 9, 10, C.CLOTH_RED_DARK)
    # water ripple line under hull
    for x in range(5, 43):
        yy = 18 + ((x // 4) % 2)
        C.px(img, x, yy, C.WATER_LIGHT)
        C.px(img, x, yy + 1, C.WATER)
    C.outline(img)
    C.save(img, "prop_gondola.png", expect_size=(48, 24))


# ---------------------------------------------------------------------------
# boats
# ---------------------------------------------------------------------------

def gen_boat_row():
    img = C.canvas(40, 24)
    C.drop_shadow(img, 20, 20, 15)
    cx, cy, a, b = 20, 11, 16.0, 6.2
    spans = {}
    for x in range(4, 37):
        hh = _ell_hh(x - cx, a, b)
        if hh < 0:
            continue
        y0, y1 = round(cy - hh), round(cy + hh)
        spans[x] = (y0, y1)
        C.vline(img, x, y0, y1, C.WOOD)
        if y1 - y0 >= 5:
            C.px(img, x, y0 + 1, C.WOOD_DARK)         # inner gunwale ring
            C.px(img, x, y1 - 1, C.WOOD_DARK)
            C.vline(img, x, y0 + 2, y1 - 2, C.WOOD_PLANK)
    # lengthwise floor planks
    for py in (9, 11, 13):
        for x in range(8, 33):
            y0, y1 = spans[x]
            if y0 + 2 <= py <= y1 - 2:
                C.px(img, x, py, C.WOOD_DARK)
    # bench (thwart) + small stern seat
    for x in (16, 17, 18):
        y0, y1 = spans[x]
        C.vline(img, x, y0 + 2, y1 - 2,
                C.WOOD_LIGHT if x < 18 else C.WOOD_DARK)
    for x in (7, 8):
        y0, y1 = spans[x]
        C.vline(img, x, y0 + 2, y1 - 2, C.WOOD_LIGHT)
    # bow cap
    for x in (34, 35):
        y0, y1 = spans[x]
        C.vline(img, x, y0, y1, C.WOOD_LIGHT)
    # oars stowed inside the hull (pale wood, laid in a shallow V)
    for oy_sign in (-1, 1):
        y_at = lambda x: 11 + oy_sign * (2 + (x - 10) // 6)  # noqa: E731
        for x in range(10, 27):
            C.px(img, x, y_at(x), C.THATCH_DARK)       # shaft
        by = y_at(27) - (1 if oy_sign < 0 else 0)
        C.rect(img, 27, by, 5, 2, C.THATCH)            # blade near the bow
        C.px(img, 31, by + (1 if oy_sign < 0 else 0), C.THATCH)
        C.px(img, 28, by + (0 if oy_sign < 0 else 1), C.THATCH_LIGHT)
        C.px(img, 10, y_at(10), C.THATCH)              # grip end
    C.outline(img)
    C.save(img, "boat_row.png", expect_size=(40, 24))


def _sail_hw(y: int) -> int:
    if y < 6 or y > 83:
        return 0
    if y <= 30:                                       # clipper bow curve
        t = (30 - y) / 24.0
        return max(2, round(24 * (1 - t ** 1.7) ** 0.75))
    if y <= 64:
        return 24
    hw = round(24 - (y - 64) * 10 / 19)
    if y >= 82:
        hw -= 2 * (y - 81)                            # rounded stern corners
    return hw


def gen_boat_sail():
    img = C.canvas(64, 88)
    C.drop_shadow(img, 31, 84, 20)
    cx = 31
    # bowsprit
    C.vline(img, cx, 2, 7, C.WOOD_DARK)
    C.px(img, cx, 2, C.WOOD)
    interior = {}
    for y in range(6, 84):
        hw = _sail_hw(y)
        if hw <= 0:
            continue
        x0, x1 = cx - hw, cx + hw
        C.hline(img, x0, x1, y, C.WOOD)
        if x1 - x0 > 8:
            C.px(img, x0 + 1, y, C.WOOD_LIGHT)        # sunlit left gunwale
            C.px(img, x0 + 2, y, C.WOOD_DARK)         # inner seam
            C.px(img, x1, y, C.WOOD_DARK)             # shaded right hull edge
            C.px(img, x1 - 2, y, C.WOOD_DARK)
            C.rect(img, x0 + 3, y, (x1 - 2) - (x0 + 3), 1, C.WOOD_PLANK)
            interior[y] = (x0 + 3, x1 - 3)
    # lengthwise deck plank seams
    for y, (ix0, ix1) in interior.items():
        for x in range(ix0, ix1 + 1):
            if (x - cx) % 4 == 0:
                C.px(img, x, y, C.WOOD)
    # scattered butt joints
    rng = random.Random(42)
    for _ in range(60):
        y = rng.randrange(6, 82)
        if y not in interior:
            continue
        ix0, ix1 = interior[y]
        x = rng.randrange(ix0, ix1 + 1)
        if (x - cx) % 4 != 0:
            C.px(img, x, y, C.WOOD_DARK)
    # deck breaks: forecastle + quarterdeck steps
    for by in (20, 70):
        if by in interior:
            ix0, ix1 = interior[by]
            C.hline(img, ix0, ix1, by, C.WOOD_DARK)
            if by + 1 in interior:
                jx0, jx1 = interior[by + 1]
                C.hline(img, jx0, jx1, by + 1, C.WOOD_LIGHT)
    # cargo hatch amidships (below mast)
    C.rect(img, 25, 47, 13, 8, C.WOOD_DARK)
    C.rect(img, 26, 48, 11, 6, C.WOOD)
    for gx in range(28, 37, 3):
        C.vline(img, gx, 48, 53, C.WOOD_DARK)
    # yard + thick furled white sail bundle
    C.hline(img, 7, 55, 33, C.WOOD_DARK)              # yard, ends past sail
    C.px(img, 7, 34, C.WOOD_DARK)
    C.px(img, 55, 34, C.WOOD_DARK)
    for x in range(11, 52):
        C.vline(img, x, 34, 39, C.CLOTH_WHITE)
        C.px(img, x, 39, C.MARBLE_DARK)
        if ((x - 11) // 5) % 2 == 0:
            C.px(img, x, 40, C.CLOTH_WHITE)           # drooping scallops
            C.px(img, x, 38, C.MARBLE_DARK)
    for tx in (15, 23, 39, 47):                       # rope ties
        C.vline(img, tx, 34, 40, C.WOOD_DARK)
    C.hline(img, 11, 51, 34, C.MARBLE_LIGHT)          # lit top of the bundle
    # mast (top-down disc) over the bundle
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            d2 = dx * dx + dy * dy
            if d2 <= 9:
                C.px(img, cx + dx, 37 + dy,
                     C.WOOD_DARK if d2 >= 5 else C.WOOD)
    C.px(img, cx, 37, C.WOOD_LIGHT)
    # rope coil on the bow deck
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            d2 = dx * dx + dy * dy
            if d2 <= 9:
                C.px(img, 31 + dx, 15 + dy,
                     C.PATH_DARK if d2 >= 4 else C.PATH_BROWN)
    C.px(img, 31, 15, C.WOOD_DARK)                    # coil hole
    # crates + barrel on the aft deck
    _crate(img, 15, 56, 8)
    _crate(img, 24, 59, 7)
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            d2 = dx * dx + dy * dy
            if d2 <= 16:
                C.px(img, 44 + dx, 58 + dy,
                     C.WOOD_DARK if d2 >= 12 else C.WOOD_LIGHT)
    C.px(img, 43, 56, C.CLOTH_WHITE)
    C.rect(img, 43, 57, 3, 3, C.WOOD_DARK)            # barrel bung/center
    # tiller on the quarterdeck
    C.vline(img, cx, 74, 79, C.WOOD_DARK)
    C.px(img, cx, 73, C.WOOD_LIGHT)
    C.outline(img)
    C.save(img, "boat_sail.png", expect_size=(64, 88))


# ---------------------------------------------------------------------------
# faction banners (hanging; no ground shadow — they don't touch the ground)
# ---------------------------------------------------------------------------

def _banner_bottom(x: int) -> int:
    """Swallow-tailed bottom edge for a 16-wide banner (cloth x=2..13)."""
    if x in (6, 9):
        return 34
    if x in (7, 8):
        return 31
    return 36


def _banner_base(img, cloth, cloth_dark, trim):
    # top rod
    C.rect(img, 0, 1, 16, 2, C.WOOD)
    C.hline(img, 0, 15, 2, C.WOOD_DARK)
    for ex in (0, 15):
        C.px(img, ex, 1, C.GOLD)
        C.px(img, ex, 2, C.GOLD_DARK)
    # cloth with swallowtail
    for x in range(2, 14):
        b = _banner_bottom(x)
        C.vline(img, x, 3, b, cloth)
        C.px(img, x, b, trim)                          # bottom fringe
    # side trim + shading folds
    C.vline(img, 2, 3, _banner_bottom(2), trim)
    C.vline(img, 13, 3, _banner_bottom(13), trim)
    C.vline(img, 12, 4, _banner_bottom(12) - 1, cloth_dark)
    C.vline(img, 5, 22, 33, cloth_dark)
    C.vline(img, 9, 23, 31, cloth_dark)


def gen_banner_falkenrath():
    img = C.canvas(16, 40)
    _banner_base(img, C.CLOTH_RED, C.CLOTH_RED_DARK, C.GOLD)
    # falcon: double gold wing chevron
    wing = [(4, 15), (5, 14), (6, 13), (7, 14), (8, 14), (9, 13), (10, 14),
            (11, 15)]
    for (x, y) in wing:
        C.px(img, x, y, C.GOLD_LIGHT)
        C.px(img, x, y + 1, C.GOLD)
    for (x, y) in [(5, 20), (6, 19), (7, 20), (8, 20), (9, 19), (10, 20)]:
        C.px(img, x, y, C.GOLD_DARK)
    C.outline(img)
    C.save(img, "prop_banner_falkenrath.png", expect_size=(16, 40))


def gen_banner_drachenstein():
    img = C.canvas(16, 40)
    _banner_base(img, C.ROOF_BLUE, C.ROOF_BLUE_DARK, C.STEEL)
    # dragon: silver S-curve with small head
    s_rows = [(12, 6, 10), (13, 5, 6), (14, 5, 6), (15, 6, 9), (16, 9, 10),
              (17, 9, 10), (18, 5, 9)]
    for (y, x0, x1) in s_rows:
        C.hline(img, x0, x1, y, C.STEEL_LIGHT)
    C.px(img, 10, 13, C.STEEL_LIGHT)                   # head
    C.px(img, 11, 13, C.STEEL_LIGHT)
    C.px(img, 11, 12, C.EMBER_RED)                     # eye
    C.px(img, 4, 18, C.STEEL)                          # tail tip
    C.hline(img, 6, 9, 19, C.STEEL)                    # under-shade
    C.outline(img)
    C.save(img, "prop_banner_drachenstein.png", expect_size=(16, 40))


# ---------------------------------------------------------------------------
# forge / dwarf props
# ---------------------------------------------------------------------------

def gen_forge_anvil():
    img = C.canvas(24, 24)
    C.drop_shadow(img, 12, 22, 10)
    # wooden stump
    C.rect(img, 7, 17, 10, 5, C.WOOD)                  # y 17..21
    C.hline(img, 7, 16, 17, C.WOOD_LIGHT)
    C.hline(img, 7, 16, 21, C.WOOD_DARK)
    for gx in (9, 12, 15):
        C.vline(img, gx, 18, 20, C.WOOD_DARK)
    # anvil base + waist
    C.rect(img, 8, 15, 8, 2, C.STEEL)
    C.hline(img, 8, 15, 16, C.STEEL_DARK)
    C.rect(img, 10, 13, 4, 2, C.STEEL_DARK)
    # anvil body + horn
    C.rect(img, 4, 9, 16, 4, C.STEEL)
    C.hline(img, 4, 19, 9, C.STEEL_LIGHT)
    C.hline(img, 4, 19, 12, C.STEEL_DARK)
    C.rect(img, 3, 10, 1, 2, C.STEEL)
    C.px(img, 2, 10, C.STEEL)
    C.px(img, 3, 10, C.STEEL_LIGHT)
    # glowing worked iron bar on the face
    C.rect(img, 12, 7, 5, 2, C.FIRE_ORANGE)
    C.px(img, 13, 7, C.FIRE_YELLOW)
    C.px(img, 14, 7, C.FIRE_YELLOW)
    C.px(img, 16, 8, C.EMBER_RED)
    C.outline(img)
    C.save(img, "prop_forge_anvil.png", expect_size=(24, 24))


def gen_brazier():
    img = C.canvas(16, 28)
    C.drop_shadow(img, 7, 25, 6)
    # flame envelope (orange) with yellow core
    flame = [(3, 7, 8), (4, 6, 9), (5, 6, 9), (6, 5, 10), (7, 5, 10),
             (8, 4, 11), (9, 4, 11), (10, 5, 10), (11, 5, 10), (12, 6, 9)]
    for (y, x0, x1) in flame:
        C.hline(img, x0, x1, y, C.FIRE_ORANGE)
    core = [(6, 7, 8), (7, 6, 9), (8, 6, 9), (9, 6, 9), (10, 6, 9),
            (11, 7, 8), (12, 7, 8)]
    for (y, x0, x1) in core:
        C.hline(img, x0, x1, y, C.FIRE_YELLOW)
    # coals + bowl
    for x in range(4, 12):
        C.px(img, x, 13, C.EMBER_RED if x % 2 == 0 else C.FIRE_ORANGE)
    C.hline(img, 2, 13, 13, C.STEEL)
    C.px(img, 4, 13, C.FIRE_YELLOW)                    # firelight on the rim
    C.px(img, 11, 13, C.FIRE_YELLOW)
    C.rect(img, 3, 14, 10, 2, C.STEEL_DARK)
    C.rect(img, 4, 16, 8, 1, C.STEEL_DARK)
    C.rect(img, 5, 17, 6, 1, C.STEEL_DARK)
    C.vline(img, 3, 14, 15, C.STEEL)
    # stem + base
    C.rect(img, 6, 18, 4, 4, C.STEEL_DARK)
    C.vline(img, 6, 18, 21, C.STEEL)
    C.rect(img, 5, 22, 6, 1, C.STEEL)
    C.rect(img, 4, 23, 8, 1, C.STEEL_DARK)
    C.rect(img, 3, 24, 10, 1, C.STEEL_DARK)
    C.outline(img)
    C.save(img, "prop_brazier.png", expect_size=(16, 28))


def gen_dwarf_statue():
    img = C.canvas(32, 56)
    C.drop_shadow(img, 15, 54, 14)
    # plinth
    C.rect(img, 2, 44, 28, 2, C.STONE_LIGHT)
    C.hline(img, 2, 29, 45, C.STONE)
    C.rect(img, 3, 46, 26, 8, C.STONE)                 # y 46..53
    C.hline(img, 3, 28, 49, C.STONE_DARK)
    C.hline(img, 3, 28, 53, C.STONE_DARK)
    C.vline(img, 28, 46, 53, C.STONE_DARK)
    for xx in range(6, 28, 6):
        C.vline(img, xx, 46, 48, C.STONE_DARK)
    for xx in range(9, 28, 6):
        C.vline(img, xx, 50, 52, C.STONE_DARK)
    # gold rune marks on the plinth face
    for (rx, ry) in [(12, 51), (15, 50), (15, 51), (18, 51)]:
        C.px(img, rx, ry, C.GOLD)
    # warhammer standing head-down at his side (haft first, body over it)
    C.rect(img, 24, 17, 2, 22, C.STONE)                # haft y 17..38
    C.vline(img, 25, 17, 38, C.STONE_DARK)
    C.rect(img, 23, 16, 4, 1, C.STONE_LIGHT)           # pommel
    C.rect(img, 22, 39, 9, 5, C.STONE)                 # head y 39..43, x 22..30
    C.hline(img, 22, 30, 39, C.STONE_LIGHT)
    C.hline(img, 22, 30, 43, C.STONE_DARK)
    C.vline(img, 30, 39, 43, C.STONE_DARK)
    C.rect(img, 25, 40, 2, 3, C.GOLD)                  # gold inlay band
    C.px(img, 25, 40, C.GOLD_LIGHT)
    # legs (gap between them outlines to black = clear separation)
    C.rect(img, 8, 37, 5, 7, C.STONE)                  # y 37..43
    C.rect(img, 15, 37, 5, 7, C.STONE)
    C.hline(img, 8, 12, 42, C.STONE_LIGHT)             # boot cuffs
    C.hline(img, 15, 19, 42, C.STONE_LIGHT)
    C.vline(img, 12, 37, 43, C.STONE_DARK)
    C.vline(img, 19, 37, 43, C.STONE_DARK)
    # stocky torso
    C.rect(img, 6, 21, 16, 17, C.STONE)                # x 6..21, y 21..37
    C.vline(img, 21, 21, 37, C.STONE_DARK)
    C.hline(img, 6, 21, 37, C.STONE_DARK)
    # belt with gold buckle
    C.rect(img, 6, 33, 16, 2, C.STONE_DARK)
    C.rect(img, 12, 33, 4, 2, C.GOLD)
    C.px(img, 13, 33, C.GOLD_LIGHT)
    # pauldrons + arms
    C.rect(img, 3, 21, 4, 3, C.STONE_LIGHT)            # left pauldron
    C.rect(img, 20, 21, 4, 3, C.STONE_LIGHT)
    C.hline(img, 3, 6, 23, C.STONE_DARK)
    C.hline(img, 20, 23, 23, C.STONE_DARK)
    C.rect(img, 3, 24, 3, 8, C.STONE)                  # left arm x 3..5
    C.vline(img, 5, 24, 31, C.STONE_DARK)
    C.rect(img, 21, 25, 3, 4, C.STONE)                 # right arm to the haft
    C.rect(img, 23, 27, 4, 3, C.STONE)                 # hand gripping
    C.hline(img, 23, 26, 29, C.STONE_DARK)
    # head: helmet with gold circlet, face, huge braided beard
    C.rect(img, 8, 10, 12, 4, C.STONE_LIGHT)           # helm dome y 10..13
    C.hline(img, 8, 19, 13, C.STONE_DARK)              # rim shadow
    C.hline(img, 9, 18, 11, C.GOLD)                    # gold circlet inlay
    C.px(img, 10, 11, C.GOLD_LIGHT)
    C.vline(img, 8, 13, 16, C.STONE_LIGHT)             # cheek guards
    C.vline(img, 19, 13, 16, C.STONE_LIGHT)
    C.rect(img, 9, 14, 10, 4, C.STONE)                 # face y 14..17
    C.px(img, 11, 15, C.GOLD)                          # inlaid eyes
    C.px(img, 16, 15, C.GOLD)
    C.rect(img, 13, 15, 2, 2, C.STONE_LIGHT)           # nose
    # beard: broad, braided, over the chest
    C.rect(img, 8, 18, 12, 4, C.STONE_LIGHT)           # y 18..21
    C.rect(img, 9, 22, 10, 4, C.STONE_LIGHT)
    C.rect(img, 10, 26, 8, 3, C.STONE_LIGHT)
    C.rect(img, 11, 29, 6, 2, C.STONE_LIGHT)
    C.hline(img, 8, 19, 18, C.STONE_DARK)              # separation from face
    C.vline(img, 11, 19, 29, C.STONE)                  # braid grooves
    C.vline(img, 16, 19, 29, C.STONE)
    C.vline(img, 13, 20, 30, C.STONE_DARK)             # center braid shadow
    C.rect(img, 10, 25, 2, 1, C.GOLD)                  # braid rings
    C.rect(img, 16, 25, 2, 1, C.GOLD)
    C.outline(img)
    C.save(img, "prop_dwarf_statue.png", expect_size=(32, 56))


# ---------------------------------------------------------------------------
# royal props
# ---------------------------------------------------------------------------

def gen_fountain():
    img = C.canvas(48, 48)
    C.drop_shadow(img, 24, 44, 22)
    cx, cy = 24, 28
    rx_out, ry_out = 22.0, 10.0
    rx_in, ry_in = 17.0, 7.0
    # basin wall (front extrusion) — drawn first, rim/water go on top
    for x in range(cx - int(rx_out), cx + int(rx_out) + 1):
        e = _ell_hh(x - cx, rx_out, ry_out)
        if e < 0:
            continue
        C.vline(img, x, cy, cy + round(e) + 6, C.MARBLE)
    # rim ring + water surface
    for x in range(cx - int(rx_out), cx + int(rx_out) + 1):
        eo = _ell_hh(x - cx, rx_out, ry_out)
        if eo < 0:
            continue
        y0, y1 = cy - round(eo), cy + round(eo)
        C.vline(img, x, y0, y1, C.MARBLE)
        ei = _ell_hh(x - cx, rx_in, ry_in)
        if ei >= 0:
            w0, w1 = cy - round(ei), cy + round(ei)
            C.vline(img, x, w0, w1, C.WATER)
            C.px(img, x, w0, C.WATER_DARK)             # rim reflection (back)
            C.px(img, x, w1 + 1, C.MARBLE_DARK)        # inner front lip shade
            for yy in range(y0, w0):
                C.px(img, x, yy, C.MARBLE_LIGHT)       # sunlit back rim
        else:
            for yy in range(y0, min(y1, cy) + 1):
                C.px(img, x, yy, C.MARBLE_LIGHT)
    # wall shading below the rim
    for x in range(cx - int(rx_out), cx + int(rx_out) + 1):
        e = _ell_hh(x - cx, rx_out, ry_out)
        if e < 0:
            continue
        base = cy + round(e)
        C.px(img, x, base + 5, C.MARBLE_DARK)
        C.px(img, x, base + 6, C.MARBLE_DARK)
        if x % 7 == 3:
            C.vline(img, x, base + 1, base + 4, C.MARBLE_DARK)  # block joints
    # water ripples + sparkle
    for x in range(cx - 10, cx + 11):
        e = _ell_hh(x - cx, 10.5, 4.5)
        if e >= 0:
            C.px(img, x, cy + round(e) + 1, C.WATER_LIGHT)
    rng = random.Random(11)
    for _ in range(14):
        sx = cx + rng.randrange(-14, 15)
        sy = cy + rng.randrange(-5, 6)
        ei = _ell_hh(sx - cx, rx_in - 1, ry_in - 1)
        if ei >= 0 and abs(sy - cy) <= ei:
            C.px(img, sx, sy, C.WATER_LIGHT)
    # central pedestal
    C.rect(img, 21, 20, 6, 8, C.MARBLE)
    C.vline(img, 26, 20, 27, C.MARBLE_DARK)
    C.rect(img, 20, 27, 8, 2, C.MARBLE)
    C.hline(img, 20, 27, 28, C.MARBLE_DARK)
    # upper bowl
    for x in range(cx - 10, cx + 11):
        e = _ell_hh(x - cx, 10.0, 3.4)
        if e < 0:
            continue
        C.vline(img, x, 18 - round(e), 18 + round(e), C.MARBLE)
        C.px(img, x, 18 + round(e), C.MARBLE_DARK)
        ew = _ell_hh(x - cx, 7.5, 2.2)
        if ew >= 0:
            C.vline(img, x, 17 - round(ew), 17 + round(ew), C.WATER)
            C.px(img, x, 17 - round(ew), C.WATER_LIGHT)
    # spray jet + droplets
    C.vline(img, 24, 10, 14, C.WATER_LIGHT)
    C.px(img, 24, 9, C.CLOTH_WHITE)
    for (dx, dy) in ((-4, 11), (4, 11), (-2, 9), (2, 9)):
        C.px(img, 24 + dx, dy, C.WATER_LIGHT)
        C.px(img, 24 + dx, dy + 1, C.WATER_LIGHT)
    C.px(img, 21, 10, C.CLOTH_WHITE)
    C.px(img, 27, 10, C.CLOTH_WHITE)
    # overflow streams from the upper bowl into the basin
    for sx in (16, 32):
        C.vline(img, sx, 20, 24, C.WATER_LIGHT)
        C.px(img, sx, 25, C.CLOTH_WHITE)
    C.outline(img)
    C.save(img, "prop_fountain.png", expect_size=(48, 48))


def gen_throne():
    img = C.canvas(32, 48)
    C.drop_shadow(img, 15, 44, 13)
    # tall gold back
    C.rect(img, 6, 4, 20, 27, C.GOLD)                  # y 4..30
    C.vline(img, 6, 4, 30, C.GOLD_LIGHT)
    C.hline(img, 6, 25, 4, C.GOLD_LIGHT)
    C.vline(img, 25, 4, 30, C.GOLD_DARK)
    # crest + finials
    C.rect(img, 13, 2, 6, 2, C.GOLD)
    C.px(img, 15, 2, C.GOLD_LIGHT)
    C.px(img, 16, 2, C.GOLD_LIGHT)
    C.px(img, 15, 1, C.EMBER_RED)                      # crest gem
    C.px(img, 16, 1, C.EMBER_RED)
    C.px(img, 6, 3, C.GOLD_LIGHT)
    C.px(img, 25, 3, C.GOLD_LIGHT)
    # crimson upholstery with tufting
    C.rect(img, 9, 7, 14, 20, C.CLOTH_RED)             # y 7..26
    C.vline(img, 22, 7, 26, C.CLOTH_RED_DARK)
    C.hline(img, 9, 22, 26, C.CLOTH_RED_DARK)
    for j, ty in enumerate(range(10, 25, 4)):
        for tx in range(11 + (j % 2) * 3, 22, 6):
            C.px(img, tx, ty, C.CLOTH_RED_DARK)
    # seat cushion + gold base
    C.rect(img, 6, 30, 20, 4, C.CLOTH_RED)             # y 30..33
    C.hline(img, 6, 25, 30, C.CLOTH_RED_DARK)
    C.hline(img, 6, 25, 33, C.CLOTH_RED_DARK)
    C.rect(img, 5, 34, 22, 5, C.GOLD)                  # y 34..38
    C.hline(img, 5, 26, 34, C.GOLD_LIGHT)
    C.hline(img, 5, 26, 38, C.GOLD_DARK)
    for gx in (10, 15, 20):
        C.px(img, gx, 36, C.CLOTH_RED)                 # inset gems
    # armrests with ball finials
    for ax in (2, 26):
        C.rect(img, ax + 1, 22, 2, 2, C.GOLD_LIGHT)    # ball
        C.rect(img, ax, 24, 4, 12, C.GOLD)             # post y 24..35
        C.vline(img, ax + 3, 24, 35, C.GOLD_DARK)
        C.hline(img, ax, ax + 3, 35, C.GOLD_DARK)
    # legs
    for lx in (6, 22):
        C.rect(img, lx, 39, 4, 4, C.GOLD_DARK)
        C.vline(img, lx, 39, 42, C.GOLD)
        C.rect(img, lx - 1, 43, 6, 1, C.GOLD_DARK)
    C.outline(img)
    C.save(img, "prop_throne.png", expect_size=(32, 48))


# ---------------------------------------------------------------------------

def main() -> None:
    gen_fishrack()
    gen_net()
    gen_mooring_pole()
    gen_gondola()
    gen_boat_row()
    gen_boat_sail()
    gen_banner_falkenrath()
    gen_banner_drachenstein()
    gen_forge_anvil()
    gen_brazier()
    gen_dwarf_statue()
    gen_fountain()
    gen_throne()


if __name__ == "__main__":
    main()
