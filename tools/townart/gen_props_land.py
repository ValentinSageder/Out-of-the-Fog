#!/usr/bin/env python3
"""Land-town props (contract section 2b subset, no burnt variants).

Writes into art/Towns/generated/ via common.save():
  prop_hay.png 24x24            haystack
  prop_scarecrow.png 24x40      scarecrow with crow
  prop_cart.png 40x32           wooden hand cart with produce
  prop_orecart.png 32x28        mine cart with ore on small rails
  prop_lantern_post.png 16x40   glowing lantern post
  prop_crates.png 24x24         stacked crates
  prop_barrel.png 16x24         barrel
  prop_sign.png 16x32           wooden signpost
  prop_town_board.png 32x40     notice board with pinned papers
  prop_rubble.png 32x24         stone/beam rubble pile

Run: python3 tools/townart/gen_props_land.py [--preview DIR]
--preview additionally writes a 4x contact sheet (grey background) into DIR.
Deterministic: fixed seeds only.
"""

from __future__ import annotations

import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import common  # noqa: E402
from common import (  # noqa: E402
    ASH, BLACK, CHAR_BLACK, CHAR_GREY, CLOTH_BLUE, CLOTH_RED, CLOTH_RED_DARK,
    CLOTH_WHITE, EMBER_RED, FIRE_ORANGE, FIRE_YELLOW, GOLD, GOLD_DARK,
    GOLD_LIGHT, GRASS,
    GRASS_BRIGHT, GRASS_DARK, HAIR_DARK, MARBLE_LIGHT, STEEL, STEEL_DARK,
    STEEL_LIGHT, STONE, STONE_DARK, STONE_LIGHT, THATCH, THATCH_DARK,
    THATCH_LIGHT, WOOD, WOOD_DARK, WOOD_LIGHT, WOOD_PLANK,
    canvas, drop_shadow, hline, outline, px, rect, vline,
)


# ---------------------------------------------------------------------------
# Private helpers
# ---------------------------------------------------------------------------

def _disc(img, cx, cy, r, color):
    rr = (r + 0.4) ** 2
    for y in range(int(cy - r), int(cy + r) + 1):
        for x in range(int(cx - r), int(cx + r) + 1):
            if (x - cx) ** 2 + (y - cy) ** 2 <= rr:
                px(img, x, y, color)


def _ring(img, cx, cy, r, color, thick=1.6):
    lo = (r - thick + 0.4) ** 2
    hi = (r + 0.4) ** 2
    for y in range(int(cy - r), int(cy + r) + 1):
        for x in range(int(cx - r), int(cx + r) + 1):
            d = (x - cx) ** 2 + (y - cy) ** 2
            if lo <= d <= hi:
                px(img, x, y, color)


def _wheel_sprite(r):
    """Pre-outlined wooden wheel sprite ((2r+3)^2 canvas): dark face,
    light spokes, steel hub. Pasting it over the cart body gives a clean
    black seam between wheel and bed."""
    size = 2 * r + 3
    img = canvas(size, size)
    c = r + 1
    _disc(img, c, c, r, WOOD_DARK)
    _ring(img, c, c, r, WOOD, thick=1.8)
    _ring(img, c, c, r, WOOD_LIGHT, thick=0.9)
    for i in range(1, r - 1):
        px(img, c + i, c, WOOD_LIGHT)
        px(img, c - i, c, WOOD_LIGHT)
        px(img, c, c + i, WOOD_LIGHT)
        px(img, c, c - i, WOOD_LIGHT)
    rect(img, c - 1, c - 1, 2, 2, STEEL_DARK)
    px(img, c - 1, c - 1, STEEL_LIGHT)
    outline(img)
    return img


def _minewheel_sprite(r):
    """Pre-outlined small iron wheel."""
    size = 2 * r + 3
    img = canvas(size, size)
    c = r + 1
    _disc(img, c, c, r, STEEL_DARK)
    px(img, c, c, STEEL_LIGHT)
    px(img, c - 1, c - 1, STEEL)
    outline(img)
    return img


def _crate_sprite(w, h, horiz=False, plank=WOOD_PLANK, rail=WOOD,
                  rail_light=WOOD_LIGHT):
    """One pre-outlined crate sprite (w+2 x h+2 canvas) for clean seams
    when crates are stacked/overlapped."""
    img = canvas(w + 2, h + 2)
    x = y = 1
    rect(img, x, y, w, h, plank)
    rect(img, x, y, w, 2, rail_light)
    rect(img, x, y + h - 2, w, 2, WOOD_DARK)
    rect(img, x, y, 2, h, rail)
    rect(img, x + w - 2, y, 2, h, rail)
    px(img, x, y, rail_light)
    if horiz:
        for yy in range(int(y) + 4, int(y + h) - 2, 3):
            hline(img, x + 2, x + w - 3, yy, WOOD_DARK)
    else:
        for xx in range(int(x) + 4, int(x + w) - 2, 3):
            vline(img, xx, y + 2, y + h - 3, WOOD_DARK)
    for nx, ny in ((x + 1, y + 1), (x + w - 2, y + 1),
                   (x + 1, y + h - 2), (x + w - 2, y + h - 2)):
        px(img, nx, ny, STEEL_LIGHT)
    outline(img)
    return img


def _paper(img, x, y, w, h, base, pin):
    """Pinned note with faint text lines."""
    rect(img, x, y, w, h, base)
    vline(img, x + w - 1, y + 1, y + h - 1, STONE_LIGHT)
    hline(img, x, x + w - 1, y + h - 1, STONE_LIGHT)
    for i, yy in enumerate(range(int(y) + 2, int(y + h) - 1, 2)):
        hline(img, x + 1, x + w - 2 - (i % 2), yy, STONE_DARK)
    px(img, x + w // 2, y, pin)


# ---------------------------------------------------------------------------
# Props
# ---------------------------------------------------------------------------

def prop_hay():
    img = canvas(24, 24)
    drop_shadow(img, 12, 20, 10)
    rows = [(4, 2), (5, 4), (6, 5), (7, 6), (8, 7), (9, 8), (10, 8), (11, 9),
            (12, 9), (13, 9), (14, 10), (15, 10), (16, 10), (17, 10),
            (18, 10), (19, 10), (20, 10)]
    for y, hw in rows:
        if y <= 7:
            base = THATCH_LIGHT
        elif y >= 17:
            base = THATCH_DARK
        else:
            base = THATCH
        hline(img, 12 - hw, 11 + hw, y, base)
        # right-side shading for volume
        px(img, 11 + hw, y, THATCH_DARK)
        px(img, 10 + hw, y, THATCH_DARK)
        if y <= 12:
            px(img, 12 - hw, y, THATCH_LIGHT)
    # straw strokes
    rng = random.Random(41)
    for _ in range(22):
        x = rng.randrange(4, 20)
        y = rng.randrange(6, 19)
        if img.getpixel((x, y))[3] == 255:
            c = THATCH_DARK if rng.random() < 0.6 else THATCH_LIGHT
            vline(img, x, y, min(y + rng.randrange(1, 3), 19), c)
    # top tuft
    px(img, 11, 3, THATCH)
    px(img, 12, 2, THATCH_LIGHT)
    px(img, 13, 3, THATCH)
    px(img, 14, 4, THATCH_DARK)
    outline(img)
    return img


def prop_scarecrow():
    img = canvas(24, 40)
    drop_shadow(img, 12, 36, 6)
    # pole
    rect(img, 11, 24, 2, 13, WOOD)
    vline(img, 12, 24, 36, WOOD_DARK)
    # crossbar sleeves + straw hands
    rect(img, 3, 15, 6, 3, CLOTH_RED)
    hline(img, 3, 8, 17, CLOTH_RED_DARK)
    rect(img, 15, 15, 6, 3, CLOTH_RED)
    hline(img, 15, 20, 17, CLOTH_RED_DARK)
    for hx in (1, 2, 21, 22):
        px(img, hx, 15 + (hx % 2), THATCH)
        px(img, hx, 16 + (hx % 2), THATCH_DARK)
    # torso
    rect(img, 8, 14, 8, 10, CLOTH_RED)
    vline(img, 15, 14, 23, CLOTH_RED_DARK)
    hline(img, 8, 15, 23, CLOTH_RED_DARK)
    rect(img, 9, 19, 2, 2, CLOTH_BLUE)  # patch
    # straw fringe under torso
    for i, fx in enumerate(range(9, 16, 2)):
        c = THATCH if i % 2 == 0 else THATCH_DARK
        vline(img, fx, 24, 24 + (i % 2), c)
    # head (burlap)
    rect(img, 8, 7, 8, 7, THATCH_LIGHT)
    vline(img, 15, 7, 13, THATCH)
    hline(img, 8, 15, 13, THATCH)
    px(img, 10, 9, WOOD_DARK)
    px(img, 13, 9, WOOD_DARK)
    px(img, 11, 11, THATCH_DARK)
    px(img, 12, 11, THATCH_DARK)
    # straw hat
    rect(img, 8, 2, 8, 3, THATCH)
    hline(img, 8, 15, 2, THATCH_LIGHT)
    hline(img, 8, 15, 5, CLOTH_RED)
    hline(img, 5, 18, 6, THATCH_DARK)
    # crow perched on the left arm (lifted clear of the sleeve so the
    # outline pass separates bird from arm)
    rect(img, 4, 10, 4, 3, HAIR_DARK)          # body
    rect(img, 2, 9, 3, 2, HAIR_DARK)           # head
    px(img, 1, 10, GOLD)                       # beak
    px(img, 3, 9, STEEL_LIGHT)                 # eye glint
    px(img, 8, 9, HAIR_DARK)                   # upturned tail
    px(img, 8, 10, HAIR_DARK)
    px(img, 6, 12, STONE_DARK)                 # wing sheen
    px(img, 5, 13, HAIR_DARK)                  # legs
    px(img, 7, 13, HAIR_DARK)
    outline(img)
    return img


def prop_cart():
    img = canvas(40, 32)
    drop_shadow(img, 19, 29, 15)
    # produce (sits above bed lip)
    rect(img, 15, 4, 8, 6, THATCH)             # grain sack
    vline(img, 22, 4, 9, THATCH_DARK)
    rect(img, 17, 2, 3, 2, THATCH)
    hline(img, 17, 19, 3, WOOD_DARK)
    px(img, 16, 6, THATCH_DARK)
    px(img, 20, 7, THATCH_DARK)
    _disc(img, 9, 6, 3, FIRE_ORANGE)           # pumpkin
    vline(img, 9, 4, 8, EMBER_RED)
    px(img, 7, 4, GOLD_LIGHT)
    px(img, 9, 2, GRASS_DARK)
    _disc(img, 27, 6, 3, GRASS)                # cabbage
    px(img, 26, 5, GRASS_DARK)
    px(img, 28, 6, GRASS_DARK)
    px(img, 27, 7, GRASS_DARK)
    px(img, 26, 4, GRASS_BRIGHT)
    px(img, 25, 7, GRASS_DARK)
    # bed top lip
    rect(img, 3, 8, 30, 2, WOOD_LIGHT)
    hline(img, 3, 32, 9, WOOD)
    # bed front face
    rect(img, 3, 10, 30, 10, WOOD_PLANK)
    for sx in (8, 13, 18, 23, 28):
        vline(img, sx, 11, 18, WOOD_DARK)
    hline(img, 3, 32, 10, WOOD_LIGHT)
    hline(img, 3, 32, 19, WOOD_DARK)
    rect(img, 3, 10, 2, 10, WOOD)
    rect(img, 31, 10, 2, 10, WOOD)
    # undercarriage axle
    rect(img, 5, 20, 26, 2, WOOD_DARK)
    # handles: two clear shafts sloping gently to the right
    for i in range(6):
        hx = 33 + i
        dy = (i + 1) // 3
        px(img, hx, 11 + dy, WOOD_LIGHT)
        px(img, hx, 12 + dy, WOOD_DARK)
        px(img, hx, 16 + dy, WOOD)
        px(img, hx, 17 + dy, WOOD_DARK)
    vline(img, 38, 13, 18, WOOD_DARK)          # grip bar joining the shafts
    px(img, 38, 13, WOOD)
    outline(img)
    # wheels in front (pre-outlined for clean seams against the bed)
    wheel = _wheel_sprite(6)
    common.paste(img, wheel, 10 - 7, 23 - 7)
    common.paste(img, wheel, 26 - 7, 23 - 7)
    return img


def prop_orecart():
    img = canvas(32, 28)
    drop_shadow(img, 16, 26, 13)
    # ties then rails (short track segment)
    for tx in (3, 12, 21, 28):
        rect(img, tx, 19, 2, 8, WOOD_DARK)
        px(img, tx, 19, WOOD)
    hline(img, 1, 30, 20, STEEL)               # far rail
    hline(img, 1, 30, 21, STEEL_DARK)
    hline(img, 1, 30, 24, STEEL_LIGHT)         # near rail
    hline(img, 1, 30, 25, STEEL_DARK)
    # ore heaped above the rim
    for i, (ox, oy, orr) in enumerate(((11, 6, 2), (16, 4, 2), (21, 6, 2),
                                       (14, 6, 2), (19, 5, 2), (8, 7, 1),
                                       (24, 7, 1))):
        _disc(img, ox, oy, orr, STONE if i % 2 == 0 else STONE_DARK)
        px(img, ox - 1, oy - 1, STONE_LIGHT)
        px(img, ox + 1, oy + 1, STONE_DARK)
    for gx, gy in ((12, 5), (17, 3), (21, 6), (14, 7)):
        px(img, gx, gy, GOLD)
        px(img, gx + 1, gy, GOLD_LIGHT)
        px(img, gx, gy + 1, GOLD_DARK)
    # bucket (trapezoid, iron-banded wood)
    for y in range(7, 20):
        t = (y - 7) / 12.0
        hw = int(round(11 - 3 * t))
        hline(img, 16 - hw, 15 + hw, y, WOOD_PLANK)
    for sx in (11, 16, 21):
        vline(img, sx, 9, 17, WOOD_DARK)
    for y in range(7, 20):
        t = (y - 7) / 12.0
        hw = int(round(11 - 3 * t))
        if y in (7, 8, 13, 18, 19):
            hline(img, 16 - hw, 15 + hw, y, STEEL_DARK)
        else:
            px(img, 16 - hw, y, WOOD_LIGHT)
            px(img, 15 + hw, y, WOOD_DARK)
    for rx, ry in ((6, 8), (25, 8), (8, 13), (23, 13), (9, 18), (22, 18)):
        px(img, rx, ry, STEEL_LIGHT)
    hline(img, 5, 26, 7, STEEL)                # top rim highlight
    outline(img)
    # iron wheels in front of the near rail (pre-outlined)
    wheel = _minewheel_sprite(3)
    common.paste(img, wheel, 10 - 4, 21 - 4)
    common.paste(img, wheel, 22 - 4, 21 - 4)
    return img


def prop_lantern_post():
    img = canvas(16, 40)
    drop_shadow(img, 8, 35, 5)
    # post
    rect(img, 6, 13, 4, 21, WOOD)
    vline(img, 6, 13, 33, WOOD_LIGHT)
    vline(img, 9, 13, 33, WOOD_DARK)
    rect(img, 5, 33, 6, 3, WOOD_DARK)          # foot
    hline(img, 5, 10, 13, WOOD_DARK)           # collar
    # lantern head
    px(img, 7, 1, STEEL_DARK)
    px(img, 8, 1, STEEL_DARK)
    rect(img, 5, 2, 6, 1, STEEL_DARK)          # cap
    vline(img, 4, 3, 10, STEEL_DARK)           # frame
    vline(img, 11, 3, 10, STEEL_DARK)
    rect(img, 5, 3, 6, 7, FIRE_YELLOW)         # glass glow
    hline(img, 5, 10, 10, FIRE_ORANGE)
    rect(img, 7, 6, 2, 3, CLOTH_WHITE)         # hot core
    rect(img, 4, 11, 8, 2, STEEL_DARK)         # base plate
    hline(img, 4, 11, 11, STEEL)
    outline(img)
    # light sparkles (post-outline, deliberate accents)
    px(img, 2, 5, FIRE_YELLOW)
    px(img, 13, 4, FIRE_YELLOW)
    px(img, 13, 9, FIRE_YELLOW)
    px(img, 2, 10, FIRE_ORANGE)
    return img


def prop_crates():
    img = canvas(24, 24)
    drop_shadow(img, 12, 21, 11)
    # each crate is pre-outlined, so overlaps get clean black seams
    common.paste(img, _crate_sprite(13, 13), 0, 8)
    common.paste(img, _crate_sprite(9, 10, horiz=True, plank=WOOD,
                                    rail=WOOD_DARK, rail_light=WOOD), 13, 11)
    common.paste(img, _crate_sprite(11, 10, plank=WOOD_LIGHT,
                                    rail_light=THATCH_LIGHT), 3, 0)
    return img


def prop_barrel():
    img = canvas(16, 24)
    drop_shadow(img, 8, 21, 7)
    # bulging staves
    for y in range(6, 22):
        if y < 8 or y > 17:
            x0, x1 = 2, 13
        else:
            x0, x1 = 1, 14
        hline(img, x0, x1, y, WOOD_PLANK)
    for sx in (5, 8, 11):
        vline(img, sx, 6, 21, WOOD_DARK)
    vline(img, 2, 8, 17, WOOD_LIGHT)
    vline(img, 13, 8, 17, WOOD_DARK)
    # hoops
    for hy in (8, 17):
        hline(img, 1, 14, hy, STEEL_DARK)
        px(img, 2, hy, STEEL_LIGHT)
        px(img, 3, hy, STEEL)
    # lid (3/4 top): dark rim ellipse, light face, recessed inner ring
    hline(img, 5, 10, 2, WOOD_DARK)
    hline(img, 3, 4, 3, WOOD_DARK)
    hline(img, 11, 12, 3, WOOD_DARK)
    hline(img, 5, 10, 3, WOOD_LIGHT)
    px(img, 2, 4, WOOD_DARK)
    px(img, 13, 4, WOOD_DARK)
    hline(img, 3, 12, 4, WOOD_LIGHT)
    px(img, 5, 4, WOOD)
    px(img, 10, 4, WOOD)
    hline(img, 2, 13, 5, WOOD)
    hline(img, 6, 9, 5, WOOD_LIGHT)
    outline(img)
    return img


def prop_sign():
    img = canvas(16, 32)
    drop_shadow(img, 8, 28, 5)
    # post
    rect(img, 7, 13, 2, 16, WOOD)
    vline(img, 8, 13, 28, WOOD_DARK)
    # board
    rect(img, 1, 4, 14, 10, WOOD_PLANK)
    hline(img, 1, 14, 4, WOOD_LIGHT)
    hline(img, 1, 14, 13, WOOD_DARK)
    vline(img, 1, 4, 13, WOOD)
    vline(img, 14, 4, 13, WOOD)
    # carved text dashes
    hline(img, 3, 4, 7, WOOD_DARK)
    hline(img, 6, 8, 7, WOOD_DARK)
    hline(img, 10, 12, 7, WOOD_DARK)
    hline(img, 3, 5, 10, WOOD_DARK)
    hline(img, 8, 11, 10, WOOD_DARK)
    # nails
    px(img, 2, 5, STEEL_LIGHT)
    px(img, 13, 5, STEEL_LIGHT)
    outline(img)
    return img


def prop_town_board():
    img = canvas(32, 40)
    drop_shadow(img, 16, 36, 13)
    # legs
    for lx in (4, 25):
        rect(img, lx, 8, 3, 28, WOOD)
        vline(img, lx + 2, 8, 35, WOOD_DARK)
        vline(img, lx, 8, 35, WOOD_LIGHT)
    # board frame + backing
    rect(img, 1, 8, 30, 22, WOOD)
    rect(img, 3, 10, 26, 18, WOOD_DARK)
    hline(img, 1, 30, 8, WOOD_LIGHT)
    hline(img, 1, 30, 29, WOOD_DARK)
    vline(img, 1, 8, 29, WOOD_LIGHT)
    vline(img, 30, 8, 29, WOOD_DARK)
    for cx_, cy_ in ((2, 9), (29, 9), (2, 28), (29, 28)):
        px(img, cx_, cy_, STEEL_LIGHT)
    # pinned papers
    _paper(img, 5, 12, 6, 8, CLOTH_WHITE, CLOTH_RED)
    _paper(img, 13, 11, 7, 6, MARBLE_LIGHT, GOLD)
    hline(img, 14, 18, 13, GOLD)               # gilded header on the decree
    _paper(img, 22, 12, 5, 7, CLOTH_WHITE, CLOTH_BLUE)
    _paper(img, 7, 21, 8, 6, MARBLE_LIGHT, CLOTH_RED)
    rect(img, 12, 24, 2, 2, GOLD)              # wax seal
    px(img, 12, 24, GOLD_LIGHT)
    _paper(img, 17, 20, 6, 6, CLOTH_WHITE, CLOTH_BLUE)
    px(img, 25, 22, GOLD)                      # stray tack
    # thatch awning (drawn last, overhangs the frame)
    rect(img, 0, 3, 32, 4, THATCH)
    hline(img, 0, 31, 3, THATCH_LIGHT)
    hline(img, 0, 31, 6, THATCH_DARK)
    for ax in range(1, 31, 3):
        px(img, ax, 5, THATCH_DARK)
        px(img, ax + 1, 4, THATCH_LIGHT)
    hline(img, 1, 30, 2, THATCH_LIGHT)
    hline(img, 0, 31, 7, WOOD_DARK)            # shade under the eave
    # welcoming rosette pinned under the eave, centered
    px(img, 14, 8, CLOTH_RED)
    px(img, 16, 8, CLOTH_RED)
    px(img, 15, 8, GOLD)
    px(img, 15, 9, CLOTH_RED_DARK)
    outline(img)
    return img


def prop_rubble():
    img = canvas(32, 24)
    drop_shadow(img, 16, 20, 14)
    rng = random.Random(13)
    blocks = [
        # bottom course
        (2, 16, 6, 5), (7, 15, 7, 6), (13, 16, 6, 5), (18, 15, 6, 6),
        (24, 16, 6, 5),
        # middle course
        (5, 11, 6, 5), (11, 10, 7, 6), (17, 11, 6, 5), (22, 12, 5, 4),
        # top
        (13, 7, 5, 4), (9, 8, 4, 3),
    ]
    for bx, by, bw, bh in blocks:
        base = STONE if rng.random() < 0.7 else STONE_DARK
        rect(img, bx, by, bw, bh, base)
        hline(img, bx, bx + bw - 1, by, STONE_LIGHT)
        hline(img, bx, bx + bw - 1, by + bh - 1, STONE_DARK)
        vline(img, bx + bw - 1, by, by + bh - 1, STONE_DARK)
        if rng.random() < 0.5:
            px(img, bx + bw // 2, by + bh // 2, STONE_DARK)  # crack
    # fallen plank fragments among the stones
    rect(img, 19, 12, 5, 2, WOOD_PLANK)
    hline(img, 19, 23, 13, WOOD_DARK)
    rect(img, 4, 13, 4, 2, WOOD_DARK)
    # silhouette jitter so the pile reads less blocky
    px(img, 12, 6, STONE_LIGHT)
    px(img, 16, 6, STONE)
    px(img, 8, 9, STONE_LIGHT)
    px(img, 21, 10, STONE)
    px(img, 27, 14, STONE_LIGHT)
    # broken beam poking out top-left
    for i in range(7):
        px(img, 3 + i, 8 + i, WOOD)
        px(img, 4 + i, 8 + i, WOOD_DARK)
    px(img, 3, 7, WOOD_DARK)                   # splintered end
    px(img, 2, 8, WOOD_DARK)
    # charred beam on the right
    for i in range(6):
        px(img, 27 - i, 6 + i, CHAR_GREY)
        px(img, 28 - i, 6 + i, CHAR_BLACK)
    px(img, 28, 5, CHAR_BLACK)
    # ash + scattered pebbles
    for axy in ((6, 20, ASH), (21, 20, ASH), (15, 19, ASH), (26, 19, ASH)):
        px(img, axy[0], axy[1], axy[2])
    px(img, 1, 19, STONE)
    px(img, 1, 20, STONE_DARK)
    px(img, 30, 19, STONE)
    px(img, 30, 20, STONE_DARK)
    outline(img)
    return img


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

MANIFEST = [
    ("prop_hay.png", prop_hay, (24, 24)),
    ("prop_scarecrow.png", prop_scarecrow, (24, 40)),
    ("prop_cart.png", prop_cart, (40, 32)),
    ("prop_orecart.png", prop_orecart, (32, 28)),
    ("prop_lantern_post.png", prop_lantern_post, (16, 40)),
    ("prop_crates.png", prop_crates, (24, 24)),
    ("prop_barrel.png", prop_barrel, (16, 24)),
    ("prop_sign.png", prop_sign, (16, 32)),
    ("prop_town_board.png", prop_town_board, (32, 40)),
    ("prop_rubble.png", prop_rubble, (32, 24)),
]


def _write_preview(images, out_dir):
    from PIL import Image, ImageDraw
    scale = 4
    pad = 14
    cell_w = max(im.width for _, im in images) * scale + pad
    cell_h = max(im.height for _, im in images) * scale + pad + 14
    cols = 5
    rows = (len(images) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell_w + pad, rows * cell_h + pad),
                      (106, 106, 106, 255))
    draw = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(images):
        cx = pad + (i % cols) * cell_w
        cy = pad + (i // cols) * cell_h
        big = common.preview_scale(im, scale)
        sheet.alpha_composite(big, (cx, cy))
        draw.text((cx, cy + big.height + 2), name.replace(".png", ""),
                  fill=(235, 235, 235, 255))
    out = os.path.join(out_dir, "props_land_contact_sheet.png")
    sheet.save(out)
    print(f"wrote {out} ({sheet.width}x{sheet.height})")


def main() -> int:
    images = []
    for filename, fn, size in MANIFEST:
        img = fn()
        common.save(img, filename, expect_size=size)
        images.append((filename, img))
    if "--preview" in sys.argv:
        out_dir = sys.argv[sys.argv.index("--preview") + 1]
        os.makedirs(out_dir, exist_ok=True)
        _write_preview(images, out_dir)
    _ = BLACK  # palette import kept for reference
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
