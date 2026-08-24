"""Fortress art family: keep, gatehouse, tileable walls, corner tower.

Produces (art manifest 2a):
  fort_keep.png    128x136   great stone keep w/ battlements, banded gate, banner
  fort_gate.png     96x80    gatehouse: twin turrets + portcullis passage
  fort_wall_h.png   32x48    horizontally tileable wall segment
  fort_wall_v.png   32x64    vertically tileable wall (walkway top + side face)
  fort_tower.png    48x88    round corner tower w/ conical slate cap
plus a *_burnt.png charred variant of each, same sizes.

Style: STONE family with STONE_BLUE_DARK accents so forts read sterner than
the timber/thatch houses. 3/4 top-down, hard pixels, 1px black outline.
"""

from __future__ import annotations

import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import common as C  # noqa: E402


# ---------------------------------------------------------------------------
# Local building blocks (fortress-flavoured)
# ---------------------------------------------------------------------------

def masonry(img, x, y, w, h, seed=2, base=C.STONE, light=C.STONE_LIGHT,
            dark=C.STONE_DARK, seam=C.STONE_DARK, accent=C.STONE_BLUE_DARK,
            brick_w=8, brick_h=4, fleck=0.06, accent_share=0.3):
    """Coursed ashlar wall. brick_w should divide the tile width when the
    region must tile horizontally (seams repeat every brick_w px)."""
    C.rect(img, x, y, w, h, base)
    row = 0
    for yy in range(int(y), int(y + h), brick_h):
        C.hline(img, x, x + w - 1, yy, seam)
        off = brick_w // 2 if row % 2 else 0
        for xx in range(int(x) + off, int(x + w), brick_w):
            C.vline(img, xx, yy + 1, min(yy + brick_h - 1, y + h - 1), seam)
        row += 1
    rng = random.Random(seed)
    for _ in range(int(w * h * fleck)):
        fx, fy = x + rng.randrange(int(w)), y + rng.randrange(int(h))
        r = rng.random()
        if r < 0.45:
            c = light
        elif r < 0.45 + accent_share:
            c = accent
        else:
            c = dark
        C.px(img, fx, fy, c)


def flagstones(img, x, y, w, h, seed=3, slab_w=8, slab_h=5):
    """Top-down stone floor (roof platforms / walkways): each slab gets a lit
    top edge so the surface clearly reads as seen-from-above, not facade."""
    C.rect(img, x, y, w, h, C.STONE)
    i = 0
    for yy in range(int(y), int(y + h), slab_h):
        hh = min(slab_h, int(y + h) - yy)
        j = 0
        for xx in range(int(x), int(x + w), slab_w):
            if (i + j) % 2 == 0:
                ww = min(slab_w, int(x + w) - xx)
                C.rect(img, xx, yy, ww, hh, C.STONE_LIGHT)
            j += 1
        C.hline(img, x, x + w - 1, yy, C.STONE_DARK)
        for xx in range(int(x), int(x + w), slab_w):
            C.vline(img, xx, yy, yy + hh - 1, C.STONE_DARK)
        i += 1
    rng = random.Random(seed)
    for _ in range(int(w * h * 0.02)):
        C.px(img, x + rng.randrange(int(w)), y + rng.randrange(int(h)),
             C.STONE_BLUE_DARK)


def merlon_row(img, sx, y, n, mw=4, gap=3, h=7, light=C.STONE_LIGHT,
               base=C.STONE, dark=C.STONE_DARK):
    """Row of battlement merlons; the gaps stay transparent so the sprite's
    silhouette reads crenellated (outline pass wraps each merlon)."""
    for i in range(n):
        x = sx + i * (mw + gap)
        C.rect(img, x, y, mw, h, base)
        C.hline(img, x, x + mw - 1, y, light)
        C.vline(img, x + mw - 1, y + 1, y + h - 1, dark)


def front_merlon_nubs(img, sx, y, n, mw=4, gap=3, h=7):
    """Merlons on the FRONT parapet edge — drawn over the roof platform, so
    they are opaque blocks (platform stays visible in the gaps)."""
    for i in range(n):
        x = sx + i * (mw + gap)
        C.rect(img, x, y, mw, h, C.STONE)
        C.hline(img, x, x + mw - 1, y, C.STONE_LIGHT)
        C.vline(img, x, y + 1, y + h - 1, C.STONE_LIGHT)
        C.vline(img, x + mw - 1, y + 1, y + h - 1, C.STONE_BLUE_DARK)
        C.hline(img, x, x + mw - 1, y + h - 1, C.STONE_BLUE_DARK)


def arrow_slit(img, cx, y, h):
    C.rect(img, cx - 1, y, 3, h, C.STONE_BLUE_DARK)
    C.vline(img, cx, y + 1, y + h - 2, C.BLACK)
    C.hline(img, cx - 1, cx + 1, y + h - 1, C.STONE_LIGHT)


def corbels(img, x0, x1, y, step=4):
    """Small machicolation teeth under a roof lip."""
    for x in range(int(x0), int(x1) - 1, step):
        C.rect(img, x, y, 2, 2, C.STONE_BLUE_DARK)


def wall_banner(img, x, y, w, body_h, tail=4, red=C.CLOTH_RED,
                dark=C.CLOTH_RED_DARK, emblem=True):
    """Swallow-tail banner hung on a wall. Never punches holes: the notch
    simply is not painted, so the wall behind shows through."""
    # mounting pole
    C.hline(img, x - 1, x + w, y - 1, C.WOOD_DARK)
    C.px(img, x - 1, y - 2, C.GOLD)
    C.px(img, x + w, y - 2, C.GOLD)
    # body
    C.rect(img, x, y, w, body_h, red)
    C.vline(img, x + w - 1, y, y + body_h - 1, dark)
    C.hline(img, x + 1, x + w - 2, y, dark)
    # tails (outer thirds hang lower; centre notch shows the wall)
    tw = max(2, w // 3)
    C.rect(img, x, y + body_h, tw, tail, red)
    C.rect(img, x + w - tw, y + body_h, tw, tail, red)
    C.px(img, x + tw - 1, y + body_h + tail - 1, dark)
    C.vline(img, x + w - 1, y + body_h, y + body_h + tail - 1, dark)
    if emblem and w >= 8:
        cx = x + w // 2
        cy = y + body_h // 2
        C.px(img, cx - 1, cy - 2, C.GOLD_LIGHT)
        C.px(img, cx, cy - 2, C.GOLD_LIGHT)
        C.rect(img, cx - 2, cy - 1, 4, 2, C.GOLD)
        C.rect(img, cx - 1, cy + 1, 2, 2, C.GOLD)
        C.px(img, cx - 1, cy + 3, C.GOLD_DARK)
        C.px(img, cx, cy + 3, C.GOLD_DARK)
    elif emblem:
        cy = y + body_h // 2
        C.px(img, x + w // 2 - 1, cy, C.GOLD)
        C.px(img, x + w // 2, cy, C.GOLD)


# ---------------------------------------------------------------------------
# fort_keep 128x136
# ---------------------------------------------------------------------------

def draw_keep():
    W, H = 128, 136
    img = C.canvas(W, H)
    C.drop_shadow(img, 64, 133, 58)
    GROUND = 132  # last solid row

    # ---- central block (x 31..96) --------------------------------------
    merlon_row(img, 34, 20, 9)                       # back battlements 34..93
    C.rect(img, 31, 27, 66, 49, C.STONE)             # roof platform 27..75
    flagstones(img, 31, 29, 66, 45, seed=11)
    C.rect(img, 31, 27, 66, 2, C.STONE_BLUE_DARK)    # parapet shadow
    # wooden roof trapdoor
    C.rect(img, 58, 44, 12, 8, C.WOOD_DARK)
    C.rect(img, 59, 45, 10, 6, C.WOOD)
    for vx in (61, 64, 67):
        C.vline(img, vx, 45, 50, C.WOOD_DARK)
    C.px(img, 63, 48, C.GOLD)
    C.px(img, 64, 48, C.GOLD)
    front_merlon_nubs(img, 34, 69, 9)                # front battlements
    C.hline(img, 31, 96, 75, C.STONE_LIGHT)          # front lip
    # facade
    masonry(img, 31, 76, 66, GROUND - 76 + 1, seed=12)
    corbels(img, 34, 94, 77, step=4)
    # arrow slits flanking the banner / gate
    arrow_slit(img, 40, 84, 10)
    arrow_slit(img, 87, 84, 10)
    arrow_slit(img, 40, 108, 10)
    arrow_slit(img, 87, 108, 10)

    # ---- gate: voussoir ring, black reveal, banded double door ----------
    # voussoir ring (2px) around the arched opening
    C.rect(img, 50, 106, 28, GROUND - 106, C.STONE_BLUE_DARK)
    C.rect(img, 51, 104, 26, 2, C.STONE_BLUE_DARK)
    C.rect(img, 53, 102, 22, 2, C.STONE_BLUE_DARK)
    C.rect(img, 56, 100, 16, 2, C.STONE_BLUE_DARK)
    C.rect(img, 61, 99, 6, 2, C.STONE_LIGHT)         # keystone
    # black arched reveal
    C.rect(img, 52, 107, 24, GROUND - 107, C.BLACK)
    C.rect(img, 53, 106, 22, 1, C.BLACK)
    C.rect(img, 55, 104, 18, 2, C.BLACK)
    C.rect(img, 58, 102, 12, 2, C.BLACK)
    # banded double door, recessed 1px inside the reveal
    C.rect(img, 53, 109, 22, 22, C.WOOD_DARK)
    for vx in range(55, 74, 3):
        C.vline(img, vx, 109, 130, C.WOOD)
    for by in (114, 123):
        C.rect(img, 53, by, 22, 2, C.STEEL_DARK)
        for rx in range(54, 75, 5):
            C.px(img, rx, by, C.STEEL)
    C.vline(img, 63, 109, 130, C.BLACK)              # double-door split
    C.px(img, 60, 119, C.GOLD)                       # ring handles
    C.px(img, 67, 119, C.GOLD)
    C.rect(img, 50, 131, 28, 2, C.STONE_BLUE_DARK)   # threshold step

    # ---- banner above the gate -----------------------------------------
    wall_banner(img, 58, 80, 12, 16, tail=4)

    # ---- flanking towers (x 6..30 and 97..121) -------------------------
    for tx in (6, 97):
        merlon_row(img, tx, 6, 4)
        C.rect(img, tx, 13, 25, 15, C.STONE)         # platform 13..27
        flagstones(img, tx, 15, 25, 12, seed=13 + tx)
        C.rect(img, tx, 13, 25, 2, C.STONE_BLUE_DARK)
        C.hline(img, tx, tx + 24, 27, C.STONE_LIGHT)
        masonry(img, tx, 28, 25, GROUND - 28 + 1, seed=14 + tx, brick_w=6)
        corbels(img, tx + 2, tx + 23, 29, step=4)
        cx = tx + 12
        for sy in (44, 74, 104):
            arrow_slit(img, cx, sy, 10)
        # base course
        C.rect(img, tx, GROUND - 2, 25, 3, C.STONE_BLUE_DARK)
        C.hline(img, tx, tx + 24, GROUND - 3, C.STONE_DARK)
    # inner-edge shading where towers meet the central block
    C.vline(img, 30, 13, GROUND, C.STONE_BLUE_DARK)
    C.vline(img, 97, 13, GROUND, C.STONE_BLUE_DARK)
    # central base course
    C.rect(img, 31, GROUND - 1, 66, 2, C.STONE_BLUE_DARK)

    C.outline(img)
    return img


# ---------------------------------------------------------------------------
# fort_gate 96x80
# ---------------------------------------------------------------------------

def draw_gate():
    W, H = 96, 80
    img = C.canvas(W, H)
    C.drop_shadow(img, 48, 77, 44)
    GROUND = 76

    # ---- central section (x 27..68) ------------------------------------
    merlon_row(img, 28, 12, 6)                       # back battlements 28..66
    C.rect(img, 27, 19, 42, 21, C.STONE)             # roof strip 19..39
    flagstones(img, 27, 21, 42, 18, seed=21)
    C.rect(img, 27, 19, 42, 2, C.STONE_BLUE_DARK)
    C.hline(img, 27, 68, 39, C.STONE_LIGHT)          # front lip
    masonry(img, 27, 40, 42, GROUND - 40 + 1, seed=22)
    corbels(img, 29, 67, 41, step=4)
    arrow_slit(img, 32, 46, 9)
    arrow_slit(img, 63, 46, 9)

    # ---- arched passage + portcullis -----------------------------------
    # voussoir ring
    C.rect(img, 36, 51, 24, GROUND - 51 + 1, C.STONE_BLUE_DARK)
    C.rect(img, 37, 49, 22, 2, C.STONE_BLUE_DARK)
    C.rect(img, 40, 47, 16, 2, C.STONE_BLUE_DARK)
    C.rect(img, 46, 45, 4, 3, C.STONE_LIGHT)         # keystone
    # black passage (open to the bottom edge -> walkable)
    C.rect(img, 38, 53, 20, GROUND - 53 + 1, C.BLACK)
    C.rect(img, 39, 52, 18, 1, C.BLACK)
    C.rect(img, 41, 50, 14, 2, C.BLACK)
    C.rect(img, 44, 49, 8, 1, C.BLACK)
    # portcullis grid (slightly raised: dark gap below the tips)
    for by in (57, 63, 69):
        C.hline(img, 39, 56, by, C.STEEL_DARK)
    for bx in (40, 44, 48, 52, 56):
        C.vline(img, bx, 52, 71, C.STEEL)
        C.px(img, bx, 72, C.STEEL_DARK)              # pointed tip
        for by in (57, 63, 69):
            C.px(img, bx, by, C.STEEL_LIGHT)         # lattice joints

    # ---- twin turrets (x 2..26 and 69..93) -----------------------------
    for tx in (2, 69):
        merlon_row(img, tx, 3, 4)
        C.rect(img, tx, 10, 25, 12, C.STONE)         # platform 10..21
        flagstones(img, tx, 12, 25, 9, seed=23 + tx)
        C.rect(img, tx, 10, 25, 2, C.STONE_BLUE_DARK)
        C.hline(img, tx, tx + 24, 21, C.STONE_LIGHT)
        masonry(img, tx, 22, 25, GROUND - 22 + 1, seed=24 + tx, brick_w=6)
        corbels(img, tx + 2, tx + 23, 23, step=4)
        arrow_slit(img, tx + 12, 52, 9)
        wall_banner(img, tx + 9, 28, 7, 12, tail=3)
        C.rect(img, tx, GROUND - 2, 25, 3, C.STONE_BLUE_DARK)
        C.hline(img, tx, tx + 24, GROUND - 3, C.STONE_DARK)
    C.vline(img, 26, 10, GROUND, C.STONE_BLUE_DARK)
    C.vline(img, 69, 10, GROUND, C.STONE_BLUE_DARK)
    # central base course (not across the passage)
    C.rect(img, 27, GROUND - 1, 9, 2, C.STONE_BLUE_DARK)
    C.rect(img, 60, GROUND - 1, 9, 2, C.STONE_BLUE_DARK)

    C.outline(img)
    return img


# ---------------------------------------------------------------------------
# fort_wall_h 32x48 — horizontally tileable
# ---------------------------------------------------------------------------
# All features are constant in x or repeat with period 8 (divides 32), and a
# merlon straddles the tile seam so pasted copies join invisibly. Content
# spans x 0..31 (opaque at both side edges: no outline there) and y 1..46
# (rows 0 and 47 receive the black outline). No drop shadow: shadows would
# not tile; the dark base course grounds the wall instead.

def draw_wall_h():
    img = C.canvas(32, 48)
    # back battlements: merlon where (x+3) % 8 < 5 -> one straddles the seam
    for x in range(32):
        if (x + 3) % 8 < 5:
            for y in range(1, 7):
                C.px(img, x, y, C.STONE_LIGHT if y == 1 else C.STONE)
            if (x + 3) % 8 == 4:                     # merlon right edge
                C.vline(img, x, 2, 6, C.STONE_DARK)
    # lit parapet top visible in the gaps
    for x in range(32):
        C.px(img, x, 7, C.STONE if (x + 3) % 8 < 5 else C.STONE_LIGHT)
    C.hline(img, 0, 31, 8, C.STONE_BLUE_DARK)        # shadow on walkway
    # walkway seen from above: checkered slabs, period 16 (divides 32)
    C.rect(img, 0, 9, 32, 10, C.STONE)
    for row, yy in enumerate((9, 14)):
        for sx in range(0, 32, 8):
            if ((sx // 8) + row) % 2 == 0:
                C.rect(img, sx, yy, 8, 5, C.STONE_LIGHT)
        C.hline(img, 0, 31, yy + 4, C.STONE_DARK)
        for sx in range(0, 32, 8):
            C.vline(img, sx, yy, yy + 4, C.STONE_DARK)
    rng = random.Random(31)
    for _ in range(8):
        C.px(img, rng.randrange(32), 10 + rng.randrange(8),
             C.STONE_BLUE_DARK)
    C.hline(img, 0, 31, 19, C.STONE_LIGHT)           # front lip
    # front face
    masonry(img, 0, 20, 32, 25, seed=32, brick_w=8, brick_h=4)
    rng = random.Random(33)                          # weather the base rows
    for _ in range(22):
        C.px(img, rng.randrange(32), 39 + rng.randrange(6), C.STONE_DARK)
    C.hline(img, 0, 31, 45, C.STONE_DARK)
    C.hline(img, 0, 31, 46, C.STONE_BLUE_DARK)       # base course
    C.outline(img)
    return img


# ---------------------------------------------------------------------------
# fort_wall_v 32x64 — vertically tileable
# ---------------------------------------------------------------------------
# Wall running toward the viewer: crenellated parapet on the outer (left)
# edge, walkway top in the middle, shaded side face on the right. Features
# are constant in y or repeat with period 4/8 (divides 64). Content spans
# y 0..63 (opaque at top/bottom: no outline seam) and x 1..30 (columns 0 and
# 31 receive the black outline). No drop shadow (would not tile).

def draw_wall_v():
    img = C.canvas(32, 64)
    # left parapet with merlons (merlon rows: (y+3) % 8 < 5)
    for y in range(64):
        if (y + 3) % 8 < 5:
            C.px(img, 1, y, C.STONE_LIGHT)
            for x in range(2, 6):
                C.px(img, x, y, C.STONE)
            C.px(img, 6, y, C.STONE_DARK)
            if (y + 3) % 8 == 0:                     # lit top of each merlon
                C.hline(img, 1, 6, y, C.STONE_LIGHT)
        else:                                        # crenel gap: lower wall
            for x in range(1, 6):
                C.px(img, x, y, C.STONE_DARK)
            C.px(img, 6, y, C.STONE_BLUE_DARK)
    C.vline(img, 7, 0, 63, C.STONE_BLUE_DARK)        # parapet shadow
    # walkway top: checkered slabs, period 16 (divides 64)
    C.rect(img, 8, 0, 11, 64, C.STONE)
    for col, (cx0, cw) in enumerate(((8, 5), (14, 5))):
        for sy in range(0, 64, 8):
            if ((sy // 8) + col) % 2 == 0:
                C.rect(img, cx0, sy, cw, 8, C.STONE_LIGHT)
            C.hline(img, cx0, cx0 + cw - 1, sy, C.STONE_DARK)
    C.vline(img, 13, 0, 63, C.STONE_DARK)
    rng = random.Random(64)
    for _ in range(10):
        C.px(img, 8 + rng.randrange(11), rng.randrange(64),
             C.STONE_BLUE_DARK)
    C.vline(img, 19, 0, 63, C.STONE_LIGHT)           # lit outer edge
    C.vline(img, 20, 0, 63, C.STONE_DARK)            # crease
    # right side face (mid stone, courses period 4, joints period 8)
    C.rect(img, 21, 0, 9, 64, C.STONE)
    for y in range(0, 64, 4):
        C.hline(img, 21, 29, y, C.STONE_DARK)
        jx = 24 if (y // 4) % 2 == 0 else 27
        C.vline(img, jx, y + 1, y + 3, C.STONE_DARK)
    for y in range(64):                               # shade toward the edge
        for x in (27, 28, 29):
            if (x + y) % 4 == 0:
                C.px(img, x, y, C.STONE_DARK)
    C.vline(img, 30, 0, 63, C.STONE_BLUE_DARK)       # darkest outer edge
    C.outline(img)
    return img


# ---------------------------------------------------------------------------
# fort_tower 48x88 — round corner tower, conical slate cap
# ---------------------------------------------------------------------------

def draw_tower():
    W, H = 48, 88
    img = C.canvas(W, H)
    C.drop_shadow(img, 24, 86, 21)
    GROUND = 85

    # conical roof: apex y4, eaves y40..42
    for yy in range(4, 41):
        t = (yy - 4) / 36.0
        hw = 1 + int(round(t * 20))
        x0, x1 = 24 - hw, 23 + hw
        for x in range(x0, x1 + 1):
            rel = (x - x0) / max(1, (x1 - x0))
            if yy % 5 == 2 and yy > 8:               # shingle course line
                c = C.ROOF_SLATE_LIGHT if rel < 0.22 else C.ROOF_SLATE_DARK
            elif rel < 0.30:
                c = C.ROOF_SLATE_LIGHT
            elif rel > 0.82:
                c = C.ROOF_SLATE_DARK
            else:
                c = C.ROOF_SLATE
            C.px(img, x, yy, c)
    C.hline(img, 2, 45, 41, C.ROOF_SLATE_DARK)       # eave overhang
    C.hline(img, 3, 44, 42, C.ROOF_SLATE_DARK)
    # gold finial + tiny red pennant
    C.rect(img, 23, 1, 2, 3, C.GOLD)
    C.px(img, 23, 1, C.GOLD_LIGHT)
    C.hline(img, 25, 29, 1, C.CLOTH_RED)
    C.hline(img, 25, 28, 2, C.CLOTH_RED)
    C.px(img, 25, 3, C.CLOTH_RED_DARK)

    # cylindrical body (shaded bands, aligned courses)
    masonry(img, 12, 43, 8, GROUND - 45, seed=41, base=C.STONE_LIGHT,
            light=C.STONE_LIGHT, dark=C.STONE, seam=C.STONE_DARK,
            brick_w=6, brick_h=4, fleck=0.03)
    masonry(img, 20, 43, 11, GROUND - 45, seed=42, brick_w=6, brick_h=4)
    masonry(img, 31, 43, 6, GROUND - 45, seed=43, base=C.STONE_DARK,
            light=C.STONE, dark=C.STONE_BLUE_DARK, seam=C.STONE_BLUE_DARK,
            brick_w=6, brick_h=4, fleck=0.04)
    C.vline(img, 10, 43, GROUND - 3, C.STONE_DARK)   # left rim
    C.vline(img, 11, 43, GROUND - 3, C.STONE)
    C.vline(img, 37, 43, GROUND - 3, C.STONE_BLUE_DARK)  # right rim
    C.hline(img, 10, 37, 43, C.STONE_DARK)           # shadow under eaves
    # arrow slits
    arrow_slit(img, 23, 48, 9)
    arrow_slit(img, 23, 64, 9)
    # flared base
    C.hline(img, 8, 39, GROUND - 5, C.STONE_LIGHT)   # lip
    masonry(img, 8, GROUND - 4, 32, 5, seed=44, base=C.STONE_DARK,
            light=C.STONE, dark=C.STONE_BLUE_DARK, seam=C.STONE_BLUE_DARK,
            brick_w=8, brick_h=3, fleck=0.05)

    C.outline(img)
    return img


# ---------------------------------------------------------------------------

def main():
    jobs = [
        ("fort_keep.png", draw_keep, (128, 136), 71),
        ("fort_gate.png", draw_gate, (96, 80), 72),
        ("fort_wall_h.png", draw_wall_h, (32, 48), 73),
        ("fort_wall_v.png", draw_wall_v, (32, 64), 74),
        ("fort_tower.png", draw_tower, (48, 88), 75),
    ]
    out = {}
    for name, fn, size, burn_seed in jobs:
        img = fn()
        C.save(img, name, expect_size=size)
        burnt = C.burnt_variant(img, seed=burn_seed)
        C.save(burnt, name.replace(".png", "_burnt.png"), expect_size=size)
        out[name] = (img, burnt)
    return out


if __name__ == "__main__":
    main()
