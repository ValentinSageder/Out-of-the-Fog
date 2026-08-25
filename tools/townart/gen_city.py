"""City-tier structures for Out of the Fog — civic halls, trades, fortress.

Same art idiom as gen_village.py (which owns the shared primitives): the
Forge fish-scale roof motif, timber-framed upper storeys, dressed-stone civic
masonry, pale footing ledges. City buildings are bigger and read richer:
columns and pediments for civic work, banners and signs for the trades,
crenellations and ashlar for the fortress ring.

Run: python3 tools/townart/gen_city.py
"""

from __future__ import annotations

import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import townstyle as T  # noqa: E402
import gen_village as V  # noqa: E402

px, rect, hline, vline = T.px, T.rect, T.hline, T.vline
house = V.house
BOARD, POST, POST_LIT, BEAM_DK = V.BOARD, V.POST, V.POST_LIT, V.BEAM_DK
LEDGE, MORTAR = V.LEDGE, V.MORTAR

HERE = os.path.dirname(os.path.abspath(__file__))


# ---------------------------------------------------------------------------
# City-only primitives
# ---------------------------------------------------------------------------

def column(img, x, y, w, h, ramp=T.MARBLE):
    """Fluted column with a plinth and a flared capital."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y + 2, w, h - 4, ramp[2])
    for i in range(w):
        c = ramp[4] if i == 1 else (ramp[3] if i < w // 2 else
                                    (ramp[1] if i == w - 2 else ramp[2]))
        vline(img, x + i, y + 2, y + h - 3, c)
    for i in range(1, w, 3):                       # flutes
        vline(img, x + i, y + 3, y + h - 4, ramp[1])
    rect(img, x - 1, y, w + 2, 2, ramp[3])         # capital
    hline(img, x - 1, x + w, y, ramp[4])
    rect(img, x - 1, y + h - 2, w + 2, 2, ramp[3])  # base
    hline(img, x - 1, x + w, y + h - 1, ramp[1])


def pediment(img, cx, y, half, h, ramp=T.MARBLE, tympanum=None):
    """Classical gable: raking cornice over a plain tympanum field."""
    spans = V.spans_profile(y, h, cx, [(0.0, 2.0), (1.0, float(half))])
    V.fill_spans(img, spans, ramp[2])
    rng = random.Random(7)
    for yy, x0, x1 in spans:
        px(img, x0, yy, ramp[1])
        px(img, x1, yy, ramp[1])
        if x1 - x0 > 3:
            px(img, x0 + 1, yy, ramp[4])
            px(img, x1 - 1, yy, ramp[3])
        for _ in range(max(0, (x1 - x0) // 12)):
            px(img, rng.randint(x0 + 2, max(x0 + 2, x1 - 2)), yy, ramp[1])
    y1 = y + h - 1
    hline(img, cx - half, cx + half, y1, ramp[1])
    hline(img, cx - half - 1, cx + half + 1, y1 + 1, ramp[4])
    hline(img, cx - half - 1, cx + half + 1, y1 + 2, ramp[3])
    hline(img, cx - half - 1, cx + half + 1, y1 + 3, ramp[1])
    if tympanum:
        rect(img, cx - 3, y + h - 9, 7, 5, tympanum)
        px(img, cx, y + h - 11, tympanum)
        px(img, cx - 1, y + h - 10, tympanum)
        px(img, cx + 1, y + h - 10, tympanum)


def crenellation(img, x, y, w, h, ramp=T.STONE_GREY, phase=2, period=8,
                 solid=5, seed=0):
    """Merlons + crenels. `phase` shifts the pattern so a merlon can straddle
    a tile seam, which is what keeps the wall pieces tiling."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    for i in range(w):
        k = (i + phase) % period
        if k >= solid:
            continue
        for j in range(h):
            if j == 0:
                c = ramp[4]
            elif j == 1:
                c = ramp[3]
            elif j >= h - 2:
                c = ramp[1]
            elif j == h // 2:
                c = ramp[1]
            elif j == h // 2 + 1:
                c = ramp[3]
            else:
                c = ramp[2]
            px(img, x + i, y + j, c)
    # parapet walk showing through the crenels
    hline(img, x, x + w - 1, y + h, ramp[4])
    hline(img, x, x + w - 1, y + h + 1, ramp[2])
    for i in range(w):
        if (i + phase) % period < solid:
            px(img, x + i, y + h, ramp[1])


def slab_deck(img, x, y, w, h, ramp=T.STONE_GREY, seed=0, s=8):
    """Flagstone walkway seen from above — checkered, seams every s px."""
    rng = random.Random(seed)
    rect(img, x, y, w, h, ramp[2])
    for row, yy in enumerate(range(y, y + h, s // 2)):
        for col, sx in enumerate(range(x, x + w, s)):
            tone = ramp[3] if (row + col) % 2 == 0 else ramp[2]
            for yyy in range(yy, min(yy + s // 2, y + h)):
                hline(img, sx, min(sx + s - 1, x + w - 1), yyy, tone)
            hline(img, sx, min(sx + s - 1, x + w - 1), yy, ramp[4])
        hline(img, x, x + w - 1, min(yy + s // 2 - 1, y + h - 1), ramp[1])
    for sx in range(x, x + w, s):
        vline(img, sx, y, y + h - 1, ramp[1])
    for _ in range(w * h // 40):
        px(img, rng.randrange(x, x + w), rng.randrange(y, y + h), ramp[1])


def arch_opening(img, x, y, w, h, ramp=T.STONE_GREY, fill=None):
    """Round-headed archway with voussoir ring; returns the inner rect."""
    fill = fill or T.CHARRED[0]
    r = w / 2.0
    cx = x + (w - 1) / 2.0
    for j in range(h):
        if j < r:
            dy = r - 1 - j
            half = max(0.0, r * r - dy * dy) ** 0.5
            x0, x1 = int(round(cx - half)), int(round(cx + half))
        else:
            x0, x1 = x, x + w - 1
        hline(img, x0, x1, y + j, fill)
        px(img, x0, y + j, ramp[1])
        px(img, x1, y + j, ramp[1])
    for j in range(h):
        if j < r:
            dy = r - 1 - j
            half = max(0.0, (r + 2) * (r + 2) - dy * dy) ** 0.5
            x0, x1 = int(round(cx - half)), int(round(cx + half))
            for k in range(2):
                px(img, x0 + k, y + j - 1, ramp[3] if (j + k) % 3 else ramp[4])
                px(img, x1 - k, y + j - 1, ramp[2] if (j + k) % 3 else ramp[4])


def portcullis(img, x, y, w, h):
    for i in range(0, w, 4):
        vline(img, x + i, y, y + h - 1, T.IRON[3])
        vline(img, x + i + 1, y, y + h - 1, T.IRON[1])
    for j in range(0, h, 5):
        hline(img, x, x + w - 1, y + j, T.IRON[2])
    for i in range(0, w, 4):
        px(img, x + i, y + h - 1, T.IRON[4])


def banner_pole(img, x, y, h, ramp, emblem=T.GOLD[3]):
    vline(img, x, y, y + h - 1, T.WOOD[1])
    px(img, x, y, T.GOLD[3])
    T.banner(img, x + 1, y + 2, 8, min(24, h - 4), ramp, emblem)


def dome(img, cx, y, r, ramp=T.ROOF_BLUE):
    """Hemispherical dome with a lantern finial."""
    for j in range(r + 1):
        dy = r - j
        half = max(0.0, r * r - dy * dy) ** 0.5
        x0, x1 = int(round(cx - half)), int(round(cx + half))
        if x1 < x0:
            continue
        row = V.SHINGLE_TILE[(y + j) % 4]
        lv = V.shingle_levels(ramp)
        cxi = (x0 + x1) // 2
        for x in range(x0, x1 + 1):
            u = x if x > cxi else 2 * cxi - x
            px(img, x, y + j, lv[row[u % 5]])
        px(img, x0, y + j, ramp[0])
        px(img, x1, y + j, ramp[0])
    hline(img, cx - r, cx + r, y + r, ramp[0])
    rect(img, cx - 1, y - 4, 3, 4, T.GOLD[2])
    px(img, cx, y - 5, T.GOLD[4])


def steps(img, x, y, w, n=3, ramp=T.MARBLE):
    for i in range(n):
        hline(img, x - i, x + w + i - 1, y + i, ramp[4])
        hline(img, x - i, x + w + i - 1, y + i + 1, ramp[2])


# ---------------------------------------------------------------------------
# Civic buildings
# ---------------------------------------------------------------------------

def _town_hall_extra(img, g):
    w, base = g["w"], g["base_y"]
    # portico: four columns under an entablature, door recessed behind
    py = g["low_y"] + 1
    dw, dh = 18, min(24, base - py - 2)
    V.double_door(img, w // 2 - dw // 2, base - dh + 1, dw, dh)
    T.shade_band(img, w // 2 - dw // 2 - 12, py + 2, dw + 24, 4, strength=2)
    for cx in (w // 2 - 30, w // 2 - 15, w // 2 + 11, w // 2 + 26):
        column(img, cx, py, 5, base - py + 1)
    rect(img, w // 2 - 33, py - 5, 66, 5, T.MARBLE[2])
    hline(img, w // 2 - 33, w // 2 + 32, py - 5, T.MARBLE[4])
    hline(img, w // 2 - 33, w // 2 + 32, py - 2, T.MARBLE[1])
    hline(img, w // 2 - 33, w // 2 + 32, py - 1, T.MARBLE[3])
    steps(img, w // 2 - 16, base + 1, 32, 3)
    # clock face in the gable
    cy = int(g["roof_h"] * 0.40)
    cxx = w // 2
    for j in range(15):
        dy = 7 - j
        half = max(0.0, 49 - dy * dy) ** 0.5
        x0, x1 = int(round(cxx - half)), int(round(cxx + half))
        hline(img, x0, x1, cy + j, T.MARBLE[4])
        px(img, x0, cy + j, T.GOLD[2])
        px(img, x1, cy + j, T.GOLD[2])
    for a in ((0, -4), (4, 0), (0, 4), (-4, 0)):
        px(img, cxx + a[0], cy + 7 + a[1], T.GOLD[1])
    vline(img, cxx, cy + 3, cxx and cy + 7, T.CHARRED[1])
    hline(img, cxx, cxx + 3, cy + 7, T.CHARRED[1])
    px(img, cxx, cy + 7, T.GOLD[1])
    banner_pole(img, g["body_x"] + 4, g["wall_top"] + 3, 32, T.ROOF_BLUE)
    banner_pole(img, g["body_x"] + g["body_w"] - 5, g["wall_top"] + 3, 32,
                T.ROOF_RED)


def town_hall():
    return house(96, 104, roof=T.ROOF_RED, roof_frac=0.70, overhang=8,
                 seed=301, upper="board", lower="stone", lower_frac=0.44,
                 win_upper=4, win_lower=0, lit=(1, 2), door="none",
                 chimneys=2, chimney_at=0.88, dormer=True, dormer_w=30,
                 extra=_town_hall_extra, flare=0.60, ridge_half=9)


def _guild_hall_extra(img, g):
    w, base = g["w"], g["base_y"]
    dw, dh = 22, min(24, g["lower_h"] - 1)
    V.double_door(img, w // 2 - dw // 2, base - dh + 1, dw, dh)
    steps(img, w // 2 - dw // 2 - 1, base + 1, dw + 2, 3)
    banner_pole(img, g["body_x"] + 3, g["wall_top"] + 2, 34, T.ROOF_GREEN)
    banner_pole(img, g["body_x"] + g["body_w"] - 4, g["wall_top"] + 2, 34,
                T.GOLD)
    V.hang_sign(img, w // 2 - 6, g["low_y"] - 18, T.GOLD[3], 13, 13)


def guild_hall():
    return house(96, 96, roof=T.ROOF_GREEN, roof_frac=0.72, overhang=7,
                 seed=302, upper="board", lower="stone", lower_frac=0.40,
                 win_upper=4, win_lower=0, lit=(0, 3), door="none",
                 chimneys=2, chimney_at=0.86, upper_rows=2,
                 extra=_guild_hall_extra, flare=0.62)


def temple():
    w, h = 96, 112
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 42)
    base_y = h - 6
    cx = w // 2
    # cella
    body_x, body_w = 14, 68
    body_top = 46
    V.ashlar(img, body_x, body_top, body_w, base_y - body_top + 1,
             T.STONE_GREY, seed=311, bw=11, bh=6)
    # portico columns
    for i in range(5):
        column(img, 12 + i * 18, 54, 6, base_y - 53)
    rect(img, 8, 44, 80, 8, T.MARBLE[2])                    # entablature
    hline(img, 8, 87, 44, T.MARBLE[4])
    hline(img, 8, 87, 47, T.MARBLE[1])
    hline(img, 8, 87, 48, T.MARBLE[3])
    hline(img, 8, 87, 51, T.MARBLE[1])
    for sx in range(10, 88, 6):                             # triglyphs
        vline(img, sx, 48, 50, T.MARBLE[1])
    pediment(img, cx, 20, 42, 24, T.MARBLE, tympanum=T.GOLD[3])
    for i, ax in enumerate((cx - 43, cx, cx + 43)):          # acroteria
        rect(img, ax - 1, 40 - (4 if i == 1 else 0) - 4, 3, 4, T.GOLD[2])
        px(img, ax, 40 - (4 if i == 1 else 0) - 5, T.GOLD[4])
    # dark interior behind the columns
    T.shade_band(img, body_x + 2, body_top, body_w - 4, 4, strength=2)
    V.arch_win(img, cx - 24, 58, 10, 20, glass=T.GLASS)
    V.arch_win(img, cx + 15, 58, 10, 20, glass=T.GLASS)
    V.plank_door(img, cx - 8, base_y - 26, 17, 27)
    px(img, cx, base_y - 14, T.GOLD[3])
    steps(img, 20, base_y + 1, 56, 5)
    V.ledge_band(img, body_x - 2, base_y + 1, body_w + 4, 2)
    # braziers flanking the stair
    for bx in (10, w - 16):
        rect(img, bx, base_y - 10, 6, 3, T.IRON[2])
        vline(img, bx + 2, base_y - 7, base_y - 1, T.IRON[1])
        vline(img, bx + 3, base_y - 7, base_y - 1, T.IRON[3])
        rect(img, bx + 1, base_y - 13, 4, 3, T.FIRE[2])
        px(img, bx + 2, base_y - 15, T.FIRE[3])
        px(img, bx + 3, base_y - 14, T.FIRE[4])
    T.outline(img)
    return img


def courthouse():
    w, h = 96, 96
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 42)
    base_y = h - 6
    cx = w // 2
    body_x, body_w = 10, 76
    body_top = 40
    V.ashlar(img, body_x, body_top, body_w, base_y - body_top + 1,
             T.STONE_GREY, seed=321, bw=12, bh=7)
    V.ledge_band(img, body_x - 2, base_y + 1, body_w + 4, 3)
    V.ledge_band(img, body_x - 1, body_top - 3, body_w + 2, 3)
    # portico
    for i in range(4):
        column(img, 24 + i * 16, 50, 6, base_y - 49, T.MARBLE)
    rect(img, 14, 40, 68, 8, T.MARBLE[2])
    hline(img, 14, 81, 40, T.MARBLE[4])
    hline(img, 14, 81, 43, T.MARBLE[1])
    hline(img, 14, 81, 47, T.MARBLE[1])
    pediment(img, cx, 18, 36, 22, T.MARBLE)
    rect(img, cx - 2, 14, 5, 4, T.MARBLE[3])                 # apex ornament
    hline(img, cx - 2, cx + 2, 14, T.MARBLE[4])
    px(img, cx, 12, T.GOLD[3])
    px(img, cx, 13, T.GOLD[2])
    # scales emblem in the tympanum
    vline(img, cx, 30, 37, T.GOLD[2])
    hline(img, cx - 7, cx + 7, 32, T.GOLD[3])
    for sx in (cx - 7, cx + 7):
        vline(img, sx, 32, 34, T.GOLD[2])
        hline(img, sx - 2, sx + 2, 35, T.GOLD[3])
    # roof behind the pediment

    V.arch_win(img, 12, 54, 8, 20, glass=T.GLASS)
    V.arch_win(img, w - 20, 54, 8, 20, glass=T.GLASS)
    V.double_door(img, cx - 11, base_y - 25, 22, 26)
    steps(img, 24, base_y + 1, 48, 5)
    T.outline(img)
    return img


def bathhouse():
    w, h = 88, 80
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 38)
    base_y = h - 6
    cx = w // 2
    body_x, body_w = 6, 76
    body_top = 34
    V.ashlar(img, body_x, body_top, body_w, base_y - body_top + 1, T.MARBLE,
             seed=331, bw=10, bh=6)
    V.ledge_band(img, body_x - 1, base_y + 1, body_w + 2, 3)
    V.ledge_band(img, body_x - 1, body_top - 3, body_w + 2, 3)
    # arcade of arched openings with water glinting inside
    for i in range(4):
        ax = body_x + 6 + i * 17
        arch_opening(img, ax, base_y - 24, 12, 25, T.MARBLE,
                     fill=T.WATER[1])
        for j in range(6):
            yy = base_y - 6 + (j % 3)
            hline(img, ax + 1, ax + 10, yy - j, T.WATER[2] if j % 2 else
                  T.WATER[3])
        hline(img, ax + 2, ax + 9, base_y - 3, T.WATER[4])
    # low tiled roof + central dome
    V.shingle_roof(img, V.spans_trapezoid(14, 22, (w - 1) / 2.0, 20,
                                          (w - 1) / 2.0, flare=0.55),
                   T.ROOF_BLUE, seed=332, hip=True)
    dome(img, cx, 6, 16, T.ROOF_BLUE)
    T.shade_band(img, body_x, body_top, body_w, 3, strength=2)
    # steam wisps
    for i, sx in enumerate((cx - 22, cx + 4, cx + 20)):
        for j in range(4):
            px(img, sx + (j % 2), body_top - 6 - j - i, T.MARBLE[4])
    T.outline(img)
    return img


# ---------------------------------------------------------------------------
# Residences
# ---------------------------------------------------------------------------

def _manor_a_extra(img, g):
    w, base = g["w"], g["base_y"]
    dw, dh = 16, min(22, g["lower_h"] - 1)
    V.plank_door(img, w // 2 - dw // 2, base - dh + 1, dw, dh)
    steps(img, w // 2 - dw // 2 - 2, base + 1, dw + 4, 3)
    for cx in (w // 2 - dw // 2 - 6, w // 2 + dw // 2 + 1):
        column(img, cx, base - dh - 1, 5, dh + 2, T.MARBLE)
    rect(img, w // 2 - dw // 2 - 8, base - dh - 5, dw + 18, 4, T.MARBLE[2])
    hline(img, w // 2 - dw // 2 - 8, w // 2 + dw // 2 + 9, base - dh - 5,
          T.MARBLE[4])


def manor_a():
    return house(88, 104, roof=T.ROOF_SLATE, roof_frac=0.66, overhang=7,
                 seed=341, upper="board", lower="stone", lower_frac=0.40,
                 win_upper=4, win_lower=0, lit=(1,), door="none",
                 chimneys=2, chimney_at=0.87, dormer=True, dormer_w=26,
                 upper_rows=2, extra=_manor_a_extra, flare=0.60)


def _manor_b_extra(img, g):
    w, base = g["w"], g["base_y"]
    # corner turret on the right
    tx, tw = w - 20, 17
    V.fieldstone(img, tx, 20, tw, base - 19, T.COBBLE, seed=71)
    V.ledge_band(img, tx - 1, base + 1, tw + 2, 3)
    V.shingle_roof(img, V.spans_profile(2, 20, tx + (tw - 1) / 2.0,
                                        [(0.0, 1.5), (0.9, 11.0), (1.0, 11.0)]),
                   T.ROOF_GREEN, seed=72, hip=True)
    V.win4(img, tx + 4, 30, 8, 9, lit=True)
    V.win4(img, tx + 4, 48, 8, 9)
    V.win4(img, tx + 4, 66, 8, 9)
    dw, dh = 15, min(21, g["lower_h"] - 1)
    V.plank_door(img, g["body_x"] + 10, base - dh + 1, dw, dh)
    steps(img, g["body_x"] + 9, base + 1, dw + 2, 3)


def manor_b():
    return house(88, 104, roof=T.ROOF_GREEN, roof_frac=0.66, overhang=7,
                 seed=342, upper="plaster", lower="field", lower_frac=0.40,
                 win_upper=3, win_lower=0, lit=(0,), door="none",
                 chimneys=1, chimney_at=0.18, upper_rows=2,
                 extra=_manor_b_extra, flare=0.62, shutters=True)


def _inn_extra(img, g):
    w, base = g["w"], g["base_y"]
    V.hang_sign(img, 3, g["low_y"] - 24, T.GOLD[3], 13, 14)
    dw, dh = 15, min(21, g["lower_h"] - 1)
    V.plank_door(img, w // 2 - dw // 2, base - dh + 1, dw, dh)
    V.barrel(img, w - 14, base - 9)
    V.barrel(img, w - 22, base - 9)
    # lantern by the door
    vline(img, w // 2 + 12, base - 22, base - 18, T.IRON[2])
    rect(img, w // 2 + 11, base - 18, 4, 5, T.IRON[1])
    rect(img, w // 2 + 12, base - 17, 2, 3, T.GLASS_LIT)


def inn():
    return house(88, 96, roof=T.ROOF_RED, roof_frac=0.62, overhang=7,
                 seed=351, upper="board", lower="field", lower_frac=0.34,
                 win_upper=4, win_lower=2, lit=(0, 2), door="none",
                 chimneys=2, chimney_at=0.86, upper_rows=2,
                 extra=_inn_extra, flare=0.62)


def _tavern_extra(img, g):
    w, base = g["w"], g["base_y"]
    V.hang_sign(img, 2, g["low_y"] - 22, T.ROOF_RED[3], 12, 13)
    V.barrel(img, g["body_x"] + 2, base - 9)
    V.barrel(img, g["body_x"] + 10, base - 9)
    V.crate(img, w - 16, base - 8, 8)
    # bench under the window
    rect(img, w - 30, base - 6, 12, 2, T.WOOD[2])
    hline(img, w - 30, w - 19, base - 6, T.WOOD[4])
    vline(img, w - 29, base - 4, base - 1, T.WOOD[1])
    vline(img, w - 20, base - 4, base - 1, T.WOOD[1])


def tavern():
    return house(80, 88, roof=T.ROOF_RED, roof_frac=0.70, overhang=6,
                 seed=352, upper="plaster", lower="field", lower_frac=0.42,
                 win_upper=3, win_lower=1, lit=(0, 1), door="center",
                 door_w=13, chimneys=1, chimney_at=0.84,
                 extra=_tavern_extra, flare=0.62)


# ---------------------------------------------------------------------------
# Trades
# ---------------------------------------------------------------------------

def _shopfront(img, g, goods, interior=T.CHARRED[1], counter=True):
    """Shared shop counter: dark interior, wood counter, goods on top."""
    x = g["body_x"] + 3
    cw = g["body_w"] - 6
    cy = g["base_y"] - 13
    top = g["low_y"] + 3 if g["upper_h"] else g["wall_top"] + 14
    rect(img, x - 1, top, cw + 2, cy - top, interior)
    if counter:
        rect(img, x - 1, cy, cw + 2, 4, T.WOOD[2])
        hline(img, x - 1, x + cw, cy, T.WOOD[4])
        hline(img, x - 1, x + cw, cy + 3, T.WOOD[0])
        V.boards_v(img, x, cy + 4, cw, g["base_y"] - cy - 3, T.WOOD,
                   seed=88, pw=5)
    goods(img, x, cy, cw, top)


def _bakery_goods(img, x, cy, cw, top):
    for i in range(4):                              # loaves
        gx = x + 2 + i * 8
        rect(img, gx, cy - 4, 6, 4, T.DIRT[3])
        hline(img, gx + 1, gx + 4, cy - 4, T.DIRT[4])
        px(img, gx + 2, cy - 3, T.DIRT[2])
        px(img, gx, cy - 4, (0, 0, 0, 0))
        px(img, gx + 5, cy - 4, (0, 0, 0, 0))
    for i in range(3):                              # racks inside
        hline(img, x + 2, x + cw - 3, top + 4 + i * 5, T.WOOD[1])
        for j in range(4):
            px(img, x + 5 + j * 7, top + 3 + i * 5, T.DIRT[3])


def _bakery_extra(img, g):
    _shopfront(img, g, _bakery_goods)
    V.hang_sign(img, 2, g["low_y"] - 20, T.GOLD[3], 12, 13)


def bakery():
    return house(72, 80, roof=T.ROOF_RED, roof_frac=0.66, overhang=6,
                 seed=361, upper="plaster", lower="field", lower_frac=0.44,
                 win_upper=2, win_lower=0, lit=(0,), door="none",
                 chimneys=2, chimney_at=0.86, awning=False,
                 extra=_bakery_extra, flare=0.62)


def _butcher_goods(img, x, cy, cw, top):
    for i in range(4):
        hx = x + 4 + i * 8
        vline(img, hx, top + 2, top + 4, T.IRON[3])
        rect(img, hx - 2, top + 5, 5, 8, (128, 46, 50, 255))
        hline(img, hx - 2, hx + 2, top + 5, (166, 70, 68, 255))
        px(img, hx, top + 8, (206, 150, 140, 255))
    rect(img, x + 3, cy - 4, 9, 4, (166, 70, 68, 255))
    hline(img, x + 4, x + 10, cy - 4, (206, 150, 140, 255))
    rect(img, x + cw - 14, cy - 3, 8, 3, (128, 46, 50, 255))


def _butcher_extra(img, g):
    _shopfront(img, g, _butcher_goods)
    V.hang_sign(img, 2, g["low_y"] - 20, (166, 70, 68, 255), 12, 13)


def butcher():
    return house(72, 80, roof=T.ROOF_SLATE, roof_frac=0.66, overhang=6,
                 seed=362, upper="board", lower="field", lower_frac=0.44,
                 win_upper=2, win_lower=0, lit=(1,), door="none",
                 chimneys=1, chimney_at=0.20, extra=_butcher_extra,
                 flare=0.62)


def _apothecary_extra(img, g):
    w, base = g["w"], g["base_y"]
    # bay window of coloured bottles
    bx, bw_ = g["body_x"] + 4, g["body_w"] - 8
    by = base - 22
    rect(img, bx - 1, by - 1, bw_ + 2, 20, BEAM_DK)
    rect(img, bx, by, bw_, 18, T.CHARRED[1])
    for i in range(3):
        hline(img, bx, bx + bw_ - 1, by + 5 + i * 6, T.WOOD[1])
        for j in range(5):
            cxx = bx + 3 + j * 8
            c = (T.ROOF_GREEN[3], T.ROOF_BLUE[3], T.GOLD[3], T.ROOF_RED[3],
                 T.WATER[3])[(i + j) % 5]
            rect(img, cxx, by + 2 + i * 6, 3, 3, c)
            px(img, cxx + 1, by + 1 + i * 6, T.STONE_GREY[4])
    for sx in range(bx, bx + bw_, 9):
        vline(img, sx, by, by + 17, BEAM_DK)
    V.plank_door(img, w // 2 - 6, base - 12, 12, 13, arched=False)
    V.hang_sign(img, 2, g["low_y"] - 20, T.ROOF_GREEN[3], 12, 13)


def apothecary():
    return house(72, 88, roof=T.ROOF_GREEN, roof_frac=0.70, overhang=6,
                 seed=363, upper="plaster", lower="field", lower_frac=0.40,
                 win_upper=2, win_lower=0, lit=(0,), door="none",
                 chimneys=1, chimney_at=0.82, upper_rows=2,
                 extra=_apothecary_extra, flare=0.64)


def _tailor_goods(img, x, cy, cw, top):
    for i, c in enumerate((T.ROOF_BLUE, T.ROOF_RED, T.ROOF_GREEN, T.GOLD)):
        bx = x + 2 + i * 8
        rect(img, bx, top + 3, 6, 12, c[2])
        hline(img, bx, bx + 5, top + 3, c[4])
        vline(img, bx + 5, top + 4, top + 14, c[1])
        px(img, bx + 2, top + 8, c[4])
    rect(img, x + 3, cy - 5, 12, 5, T.MARBLE[3])       # bolt on the counter
    hline(img, x + 3, x + 14, cy - 5, T.MARBLE[4])
    rect(img, x + cw - 12, cy - 4, 9, 4, T.ROOF_BLUE[3])


def _tailor_extra(img, g):
    _shopfront(img, g, _tailor_goods)
    V.hang_sign(img, 2, g["low_y"] - 20, T.ROOF_BLUE[3], 12, 13)


def tailor():
    return house(72, 80, roof=T.ROOF_BLUE, roof_frac=0.66, overhang=6,
                 seed=364, upper="board", lower="plank", lower_frac=0.44,
                 win_upper=2, win_lower=0, lit=(0,), door="none",
                 chimneys=1, chimney_at=0.84, extra=_tailor_extra, flare=0.62)


def _brewery_extra(img, g):
    w, base = g["w"], g["base_y"]
    # copper mash tun in an open bay on the right
    bx = g["body_x"] + g["body_w"] - 30
    by = g["low_y"] + 2
    rect(img, bx, by, 28, base - by + 1, T.CHARRED[1])
    for sx in (bx - 1, bx + 27):
        vline(img, sx, by - 2, base, T.WOOD[1])
        vline(img, sx + 1, by - 2, base, T.WOOD[3])
    vx, vy, vw, vh = bx + 6, base - 19, 15, 18
    for j in range(vh):
        bulge = 1 if 3 < j < vh - 3 else 0
        x0, x1 = vx - bulge, vx + vw - 1 + bulge
        for x in range(x0, x1 + 1):
            u = (x - x0) / float(max(1, x1 - x0))
            c = T.GOLD[0] if u < 0.12 or u > 0.86 else (
                T.GOLD[3] if 0.22 < u < 0.36 else
                (T.GOLD[2] if u < 0.62 else T.GOLD[1]))
            px(img, x, vy + j, c)
        if j in (2, vh - 4):
            hline(img, x0, x1, vy + j, T.IRON[2])
            hline(img, x0, x1, vy + j + 1, T.IRON[1])
    hline(img, vx - 1, vx + vw, vy, T.GOLD[3])
    hline(img, vx, vx + vw - 1, vy - 1, T.GOLD[4])
    hline(img, vx, vx + vw - 1, vy + vh - 1, T.GOLD[0])
    rect(img, vx + 7, vy - 5, 5, 4, T.IRON[2])           # flue off the tun
    hline(img, vx + 7, vx + 11, vy - 5, T.IRON[4])
    for j in range(4):
        px(img, vx + 8 + (j % 2), vy - 7 - j, T.MARBLE[3])
    rect(img, vx + 2, base - 4, 4, 3, T.IRON[2])         # tap and pail
    px(img, vx + 6, base - 3, T.GOLD[3])
    V.barrel(img, g["body_x"] + 2, base - 9)
    V.barrel(img, g["body_x"] + 10, base - 9)
    V.barrel(img, g["body_x"] + 6, base - 18)


def brewery():
    return house(80, 88, roof=T.ROOF_SLATE, roof_frac=0.70, overhang=6,
                 seed=365, upper="board", lower="field", lower_frac=0.46,
                 win_upper=3, win_lower=0, lit=(0,), door="left", door_w=11,
                 chimneys=2, chimney_at=0.88, extra=_brewery_extra,
                 flare=0.62)


# ---------------------------------------------------------------------------
# Utility buildings
# ---------------------------------------------------------------------------

def _barracks_extra(img, g):
    w, base = g["w"], g["base_y"]
    dw, dh = 18, min(22, g["lower_h"] - 1)
    V.double_door(img, w // 2 - dw // 2, base - dh + 1, dw, dh)
    banner_pole(img, g["body_x"] + 2, g["wall_top"] + 2, 30, T.ROOF_RED)
    # weapon rack
    rx = w - 26
    hline(img, rx, rx + 16, base - 14, T.WOOD[1])
    hline(img, rx, rx + 16, base - 1, T.WOOD[1])
    for i in range(5):
        vline(img, rx + 2 + i * 3, base - 15, base - 2, T.WOOD[2])
        px(img, rx + 2 + i * 3, base - 17, T.IRON[3])
        px(img, rx + 2 + i * 3, base - 16, T.IRON[4])
    # shields by the door
    for sx in (w // 2 - dw // 2 - 12, w // 2 + dw // 2 + 5):
        rect(img, sx, base - 20, 7, 6, T.ROOF_RED[2])
        hline(img, sx, sx + 6, base - 20, T.ROOF_RED[3])
        hline(img, sx + 1, sx + 5, base - 14, T.ROOF_RED[1])
        px(img, sx + 3, base - 13, T.ROOF_RED[1])
        px(img, sx + 3, base - 18, T.GOLD[3])


def barracks():
    return house(96, 80, roof=T.ROOF_SLATE, roof_frac=0.64, overhang=7,
                 seed=371, upper="board", lower="stone", lower_frac=0.50,
                 win_upper=4, win_lower=0, lit=(1, 2), door="none",
                 chimneys=2, chimney_at=0.88, extra=_barracks_extra,
                 flare=0.60)


def stable():
    w, h = 88, 72
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 38)
    base_y = h - 4
    body_x, body_w = 6, 76
    roof_h = 26
    wall_top = roof_h - 2
    V.boards_h(img, body_x, wall_top, body_w, base_y - wall_top + 1, BOARD,
               seed=381, ph=5)
    for sx in (body_x, body_x + body_w - 2):
        vline(img, sx, wall_top, base_y, POST)
        vline(img, sx + 1, wall_top, base_y, POST_LIT)
    V.ledge_band(img, body_x - 1, base_y + 1, body_w + 2, 3)
    # three stall bays with half-doors
    for i in range(3):
        bx = body_x + 5 + i * 23
        bw_ = 18
        rect(img, bx - 2, base_y - 29, bw_ + 4, 30, T.WOOD[1])
        hline(img, bx - 2, bx + bw_ + 1, base_y - 29, T.WOOD[3])
        rect(img, bx, base_y - 27, bw_, 28, T.CHARRED[1])
        T.shade_band(img, bx, base_y - 27, bw_, 3, strength=2)
        V.boards_v(img, bx, base_y - 14, bw_, 15, V.BOARD_LIGHT,
                   seed=382 + i, pw=4)
        hline(img, bx, bx + bw_ - 1, base_y - 15, T.WOOD[0])
        hline(img, bx, bx + bw_ - 1, base_y - 14, V.BOARD_LIGHT[4])
        hline(img, bx, bx + bw_ - 1, base_y - 4, T.IRON[2])
        hline(img, bx, bx + bw_ - 1, base_y - 3, T.IRON[1])
        vline(img, bx, base_y - 14, base_y, T.WOOD[0])
        vline(img, bx + bw_ - 1, base_y - 14, base_y, T.WOOD[0])
        for j in range(3):                       # hay poking out
            px(img, bx + 3 + j * 5, base_y - 15, T.THATCH[3])
            px(img, bx + 4 + j * 5, base_y - 14, T.THATCH[2])
    V.shingle_roof(img, V.spans_trapezoid(0, roof_h, (w - 1) / 2.0, 12,
                                          (w - 1) / 2.0, flare=0.58),
                   T.ROOF_RED, seed=383, hip=True)
    V.eave_shadow(img, body_x, wall_top, body_w, 3)
    # hay loft opening + hay pile
    rect(img, w // 2 - 8, 6, 17, 13, BEAM_DK)
    rect(img, w // 2 - 7, 7, 15, 11, T.CHARRED[1])
    for i in range(9):
        px(img, w // 2 - 6 + i, 15 + (i % 3), T.THATCH[3])
        px(img, w // 2 - 6 + i, 16 + (i % 3), T.THATCH[1])
    T.outline(img)
    return img


def _warehouse_extra(img, g):
    w, base = g["w"], g["base_y"]
    dw, dh = 34, min(30, g["lower_h"] - 1)
    rect(img, w // 2 - dw // 2 - 1, base - dh, dw + 2, dh + 1, BEAM_DK)
    V.double_door(img, w // 2 - dw // 2, base - dh + 1, dw, dh)
    T.shade_band(img, w // 2 - dw // 2, base - dh + 1, dw, 3, strength=2)
    hy = g["roof_h"] - 14
    rect(img, w // 2 - 3, hy, 7, 5, T.WOOD[2])
    hline(img, w // 2 - 3, w // 2 + 3, hy, T.WOOD[4])
    vline(img, w // 2, hy + 5, hy + 12, T.IRON[2])
    rect(img, w // 2 - 3, hy + 12, 7, 4, T.WOOD[1])
    for i in range(3):
        V.crate(img, g["body_x"] + 2 + (i % 2) * 9, base - 8 - (i // 2) * 8, 8)
    V.barrel(img, w - 14, base - 9)
    V.barrel(img, w - 22, base - 9)


def warehouse():
    return house(96, 80, roof=T.ROOF_SLATE, roof_frac=0.66, overhang=7,
                 seed=391, upper="board", lower="plank", lower_frac=0.52,
                 win_upper=3, win_lower=0, lit=(), door="none", chimneys=0,
                 extra=_warehouse_extra, flare=0.60)


def granary():
    w, h = 72, 96
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 28)
    base_y = h - 3
    body_x, body_w = 8, 56
    roof_h = 34
    wall_top = roof_h - 2
    stilt_top = base_y - 13
    # staddle stones lifting the store off the ground
    for sx in (body_x + 3, w // 2 - 4, body_x + body_w - 11):
        V.fieldstone(img, sx, stilt_top + 5, 9, 9, T.COBBLE, seed=401)
        rect(img, sx - 2, stilt_top + 1, 13, 4, T.STONE_GREY[3])
        hline(img, sx - 2, sx + 10, stilt_top + 1, T.STONE_GREY[4])
        hline(img, sx - 2, sx + 10, stilt_top + 4, T.STONE_GREY[1])
    V.boards_v(img, body_x, wall_top, body_w, stilt_top - wall_top + 1, BOARD,
               seed=402, pw=5)
    for sx in (body_x, body_x + body_w - 2, body_x + body_w // 2 - 1):
        vline(img, sx, wall_top, stilt_top, POST)
        vline(img, sx + 1, wall_top, stilt_top, POST_LIT)
    hline(img, body_x - 1, body_x + body_w, stilt_top, BEAM_DK)
    hline(img, body_x - 1, body_x + body_w, stilt_top - 1, POST_LIT)
    # vent slots
    for r in range(3):
        for c in range(4):
            vx = body_x + 6 + c * 12
            vy = wall_top + 8 + r * 12
            rect(img, vx, vy, 6, 3, T.CHARRED[0])
            hline(img, vx, vx + 5, vy - 1, T.WOOD[4])
            hline(img, vx, vx + 5, vy + 3, T.WOOD[0])
    V.shingle_roof(img, V.spans_trapezoid(0, roof_h, (w - 1) / 2.0, 8,
                                          (w - 1) / 2.0, flare=0.60),
                   T.ROOF_RED, seed=403, hip=True)
    V.eave_shadow(img, body_x, wall_top, body_w, 3)
    # loading door + ladder
    V.plank_door(img, w // 2 - 7, stilt_top - 20, 15, 21)
    for j in range(7):
        hline(img, w // 2 - 5, w // 2 + 5, stilt_top + 2 + j * 2, T.WOOD[2])
    vline(img, w // 2 - 6, stilt_top, base_y, T.WOOD[1])
    vline(img, w // 2 + 6, stilt_top, base_y, T.WOOD[1])
    T.outline(img)
    return img


def watchtower():
    w, h = 48, 96
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 20)
    base_y = h - 4
    cx = (w - 1) / 2.0
    top = 26
    spans = V.spans_profile(top, base_y - top + 1, cx, [(0.0, 14), (1.0, 19)])
    V.fill_spans(img, spans, MORTAR)
    V.ashlar(img, 4, top, 40, base_y - top + 1, T.STONE_GREY, seed=411,
             bw=9, bh=5)
    sd = V.spans_dict(spans)
    for y in range(top, base_y + 1):
        a, b = sd[y]
        for x in range(w):
            if x < a or x > b:
                px(img, x, y, (0, 0, 0, 0))
    V.cylinder_shade(img, spans)
    V.ledge_band(img, 3, base_y + 1, 42, 3)
    # corbelled parapet
    rect(img, 5, top - 4, 38, 4, T.STONE_GREY[2])
    hline(img, 5, 42, top - 4, T.STONE_GREY[4])
    hline(img, 5, 42, top - 1, T.STONE_GREY[0])
    crenellation(img, 6, top - 14, 36, 10, T.STONE_GREY, phase=2)
    # small roofed lookout inside the parapet
    V.shingle_roof(img, V.spans_profile(2, 13, cx, [(0.0, 2), (1.0, 13)]),
                   T.ROOF_SLATE, seed=412, hip=True, dim=-1)
    for sx in (13, 33):
        vline(img, sx, 14, top - 14, T.WOOD[1])
        vline(img, sx + 1, 14, top - 14, T.WOOD[3])
    # brazier on the parapet
    rect(img, 20, top - 20, 7, 4, T.IRON[2])
    rect(img, 21, top - 23, 5, 3, T.FIRE[2])
    px(img, 23, top - 25, T.FIRE[3])
    px(img, 22, top - 24, T.FIRE[4])
    V.win4(img, int(cx) - 4, top + 14, 8, 9, lit=True)
    V.win4(img, int(cx) - 4, top + 34, 8, 9)
    V.plank_door(img, int(cx) - 6, base_y - 19, 12, 20)
    T.outline(img)
    return img


# ---------------------------------------------------------------------------
# Fortress
# ---------------------------------------------------------------------------

def fort_wall_h():
    """32x48, seamless when repeated horizontally: merlons straddle the seam,
    every course spans the full canvas width so outline() adds no side edge."""
    w, h = 32, 48
    img = T.canvas(w, h)
    crenellation(img, 0, 0, w, 11, T.STONE_GREY, phase=2)
    slab_deck(img, 0, 13, w, 8, T.STONE_GREY, seed=421, s=8)
    hline(img, 0, w - 1, 21, T.STONE_GREY[4])            # front lip
    hline(img, 0, w - 1, 22, T.STONE_GREY[0])
    V.ashlar(img, 0, 23, w, 21, T.STONE_GREY, seed=422, bw=8, bh=5)
    T.shade_band(img, 0, 23, w, 3, strength=2)           # AO under the lip
    hline(img, 0, w - 1, 44, T.STONE_GREY[1])
    V.ashlar(img, 0, 45, w, 2, T.STONE_DARK, seed=423, bw=8, bh=3)
    hline(img, 0, w - 1, 47, T.STONE_DARK[1])
    T.outline(img)
    return img


def fort_wall_v():
    """32x64, seamless when repeated vertically: the run is seen from above
    with parapets down both flanks, all patterns on an 8px vertical period."""
    w, h = 32, 64
    img = T.canvas(w, h)
    slab_deck(img, 7, 0, 18, h, T.STONE_GREY, seed=431, s=8)
    R = T.STONE_GREY
    for y in range(h):
        merlon = (y + 2) % 8 < 5
        depth = 7 if merlon else 3            # crenels are notches, not gaps
        for i in range(depth):                # left parapet, outer edge x=0
            x = 6 - i
            c = R[3] if i >= depth - 2 else (R[4] if i == 0 and merlon else R[2])
            px(img, x, y, c)
        for i in range(depth):                # right parapet, outer edge x=31
            x = 25 + i
            c = R[3] if i >= depth - 2 else (R[1] if i == 0 and merlon else R[2])
            px(img, x, y, c)
        if (y + 2) % 8 == 0:                  # lit top edge of each merlon
            hline(img, 0, 6, y, R[4])
            hline(img, 25, 31, y, R[4])
        if (y + 2) % 8 == 4:                  # shaded bottom edge
            hline(img, 0, 6, y, R[1])
            hline(img, 25, 31, y, R[1])
        px(img, 6, y, R[1])                   # inner faces of the parapets
        px(img, 25, y, R[1])
    T.outline(img)
    return img


def fort_tower():
    w, h = 48, 88
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 21)
    base_y = h - 4
    cx = (w - 1) / 2.0
    top = 24
    spans = V.spans_profile(top, base_y - top + 1, cx, [(0.0, 16), (1.0, 21)])
    V.fill_spans(img, spans, MORTAR)
    V.ashlar(img, 2, top, 44, base_y - top + 1, T.STONE_GREY, seed=441,
             bw=9, bh=5)
    sd = V.spans_dict(spans)
    for y in range(top, base_y + 1):
        a, b = sd[y]
        for x in range(w):
            if x < a or x > b:
                px(img, x, y, (0, 0, 0, 0))
    V.cylinder_shade(img, spans)
    V.ledge_band(img, 1, base_y + 1, 46, 3)
    # machicolated head
    rect(img, 2, top - 5, 44, 5, T.STONE_GREY[2])
    hline(img, 2, 45, top - 5, T.STONE_GREY[4])
    hline(img, 2, 45, top - 1, T.STONE_GREY[0])
    for sx in range(4, 45, 5):                          # corbels
        px(img, sx, top, T.STONE_GREY[0])
        px(img, sx + 1, top, T.STONE_GREY[3])
    crenellation(img, 3, top - 15, 42, 10, T.STONE_GREY, phase=1)
    # conical cap
    V.shingle_roof(img, V.spans_profile(2, 15, cx, [(0.0, 2), (1.0, 16)]),
                   T.ROOF_SLATE, seed=442, hip=True, dim=-1)
    V.win4(img, int(cx) - 4, top + 12, 8, 9, lit=True)
    for sy in (top + 28, top + 42):                     # arrow slits
        for sx in (int(cx) - 12, int(cx) + 9):
            rect(img, sx, sy, 3, 9, T.CHARRED[0])
            hline(img, sx, sx + 2, sy - 1, T.STONE_GREY[4])
            hline(img, sx, sx + 2, sy + 9, T.STONE_GREY[1])
    V.plank_door(img, int(cx) - 6, base_y - 19, 12, 20)
    T.outline(img)
    return img


def fort_gate():
    w, h = 96, 80
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 44)
    base_y = h - 4
    cx = w // 2
    # curtain between the towers
    V.ashlar(img, 24, 22, 48, base_y - 21, T.STONE_GREY, seed=451, bw=9, bh=5)
    crenellation(img, 24, 10, 48, 10, T.STONE_GREY, phase=4)
    hline(img, 24, 71, 21, T.STONE_GREY[0])
    # flanking towers
    for tx in (2, 70):
        V.ashlar(img, tx, 14, 24, base_y - 13, T.STONE_DARK, seed=452 + tx,
                 bw=8, bh=5)
        crenellation(img, tx, 2, 24, 10, T.STONE_DARK, phase=2)
        hline(img, tx, tx + 23, 13, T.STONE_DARK[0])
        V.ledge_band(img, tx - 1, base_y + 1, 26, 3)
        for sy in (26, 42):
            rect(img, tx + 10, sy, 3, 10, T.CHARRED[0])
            hline(img, tx + 10, tx + 12, sy - 1, T.STONE_DARK[4])
    V.ledge_band(img, 23, base_y + 1, 50, 3)
    # gateway
    gw, gh = 30, 40
    arch_opening(img, cx - gw // 2, base_y - gh + 1, gw, gh, T.STONE_GREY)
    portcullis(img, cx - gw // 2 + 2, base_y - gh + 8, gw - 4, gh - 9)
    # murder holes / machicolation over the arch
    rect(img, cx - 20, base_y - gh - 6, 40, 5, T.STONE_GREY[2])
    hline(img, cx - 20, cx + 19, base_y - gh - 6, T.STONE_GREY[4])
    hline(img, cx - 20, cx + 19, base_y - gh - 2, T.STONE_GREY[0])
    for sx in range(cx - 17, cx + 18, 6):
        rect(img, sx, base_y - gh - 5, 3, 3, T.CHARRED[0])
    banner_pole(img, 20, 24, 28, T.ROOF_RED)
    banner_pole(img, w - 21, 24, 28, T.ROOF_RED)
    T.outline(img)
    return img


def fort_keep():
    w, h = 128, 136
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 56)
    base_y = h - 5
    cx = w // 2
    # main block
    bx, bw_ = 20, 88
    btop = 30
    V.ashlar(img, bx, btop, bw_, base_y - btop + 1, T.STONE_GREY, seed=461,
             bw=11, bh=6)
    V.ledge_band(img, bx - 2, base_y + 1, bw_ + 4, 4)
    V.ledge_band(img, bx - 1, btop + 30, bw_ + 2, 3)
    crenellation(img, bx, btop - 12, bw_, 10, T.STONE_GREY, phase=3)
    hline(img, bx, bx + bw_ - 1, btop - 1, T.STONE_GREY[0])
    # corner turrets
    for tx in (4, w - 32):
        V.ashlar(img, tx, 20, 28, base_y - 19, T.STONE_DARK, seed=462 + tx,
                 bw=9, bh=5)
        V.ledge_band(img, tx - 1, base_y + 1, 30, 4)
        crenellation(img, tx, 8, 28, 10, T.STONE_DARK, phase=2)
        hline(img, tx, tx + 27, 19, T.STONE_DARK[0])
        V.shingle_roof(img, V.spans_profile(0, 12, tx + 13.5,
                                            [(0.0, 2), (1.0, 15)]),
                       T.ROOF_SLATE, seed=463, hip=True, dim=-1)
        for sy in (34, 52, 70):
            rect(img, tx + 12, sy, 4, 11, T.CHARRED[0])
            hline(img, tx + 12, tx + 15, sy - 1, T.STONE_DARK[4])
            hline(img, tx + 12, tx + 15, sy + 11, T.STONE_DARK[1])
    # great hall windows
    for sx in (cx - 30, cx - 6, cx + 18):
        V.arch_win(img, sx, btop + 8, 12, 20, lit=(sx == cx - 6))
    for sx in (cx - 26, cx + 14):
        V.win4(img, sx, btop + 40, 10, 11, lit=True)
    # gate
    gw, gh = 26, 34
    arch_opening(img, cx - gw // 2, base_y - gh + 1, gw, gh, T.STONE_GREY)
    V.double_door(img, cx - gw // 2 + 3, base_y - gh + 9, gw - 6, gh - 10)
    steps(img, cx - 16, base_y + 1, 32, 4)
    banner_pole(img, bx + 6, btop + 2, 34, T.ROOF_RED)
    banner_pole(img, bx + bw_ - 7, btop + 2, 34, T.ROOF_BLUE)
    T.outline(img)
    return img


# ---------------------------------------------------------------------------
# Registry
# ---------------------------------------------------------------------------

CITY = [
    ("town_hall", town_hall, (96, 104), 501, "civic hall with clock gable and porch"),
    ("guild_hall", guild_hall, (96, 96), 502, "guild hall with paired banners"),
    ("temple", temple, (96, 112), 503, "columned temple with pediment"),
    ("courthouse", courthouse, (96, 96), 504, "courthouse portico with scales"),
    ("bathhouse", bathhouse, (88, 80), 505, "domed bathhouse arcade"),
    ("manor_a", manor_a, (88, 104), 506, "stone manor with columned entry"),
    ("manor_b", manor_b, (88, 104), 507, "half-timbered manor with turret"),
    ("inn", inn, (88, 96), 508, "three-storey inn with hanging sign"),
    ("tavern", tavern, (80, 88), 509, "tavern with barrels and bench"),
    ("bakery", bakery, (72, 80), 510, "bakery shopfront with oven stacks"),
    ("butcher", butcher, (72, 80), 511, "butcher shop with hanging meat"),
    ("apothecary", apothecary, (72, 88), 512, "apothecary bay of bottles"),
    ("tailor", tailor, (72, 80), 513, "tailor shop with cloth bolts"),
    ("brewery", brewery, (80, 88), 514, "brewery with copper mash tun"),
    ("barracks", barracks, (96, 80), 515, "barracks with weapon rack"),
    ("stable", stable, (88, 72), 516, "stable with three stall bays"),
    ("warehouse", warehouse, (96, 80), 517, "warehouse with cargo doors"),
    ("granary", granary, (72, 96), 518, "granary raised on staddle stones"),
    ("watchtower", watchtower, (48, 96), 519, "crenellated watchtower"),
    ("fort_keep", fort_keep, (128, 136), 520, "fortress keep with corner turrets"),
    ("fort_gate", fort_gate, (96, 80), 521, "fortified gatehouse with portcullis"),
    ("fort_tower", fort_tower, (48, 88), 522, "fortress corner tower"),
    ("fort_wall_h", fort_wall_h, (32, 48), 523, "curtain wall, tiles horizontally"),
    ("fort_wall_v", fort_wall_v, (32, 64), 524, "curtain wall run, tiles vertically"),
]


def write_manifest():
    entries = []
    for name, _fn, size, _bs, kind in V.VILLAGE:
        entries.append({"file": f"{name}.png", "w": size[0], "h": size[1],
                        "tier": "village", "kind": kind})
        entries.append({"file": f"{name}_burnt.png", "w": size[0],
                        "h": size[1], "tier": "village",
                        "kind": f"burnt ruin of {name}"})
    entries.append({"file": "windmill_blades.png", "w": 64, "h": 64,
                    "tier": "village",
                    "kind": "windmill sails, centred for runtime rotation"})
    entries.append({"file": "windmill_blades_burnt.png", "w": 64, "h": 64,
                    "tier": "village", "kind": "burnt windmill sails"})
    for name, _fn, size, _bs, kind in CITY:
        entries.append({"file": f"{name}.png", "w": size[0], "h": size[1],
                        "tier": "city", "kind": kind})
        entries.append({"file": f"{name}_burnt.png", "w": size[0],
                        "h": size[1], "tier": "city",
                        "kind": f"burnt ruin of {name}"})
    path = os.path.join(HERE, "manifest_village_city.json")
    with open(path, "w") as fh:
        json.dump(entries, fh, indent=2)
        fh.write("\n")
    print(f"wrote manifest_village_city.json ({len(entries)} entries)")


def main() -> int:
    for name, fn, size, burn_seed, _kind in CITY:
        img = fn()
        T.save(img, f"{name}.png", expect_size=size)
        T.save(T.burnt_variant(img, seed=burn_seed), f"{name}_burnt.png",
               expect_size=size)
    write_manifest()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
