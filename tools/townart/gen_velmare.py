"""Velmare, the Serene City — Venice-inspired capital built on the water.

Departs from the village idiom in MATERIAL only: marble, pale stucco in warm
creams / ochres / terracotta / faded rose / sea-green, gold accents, arched and
colonnaded ground floors rising straight out of the lagoon, tall narrow
windows, roof terraces.  Rendering conventions are unchanged: same warm-brown
outline, same 5-step ramps, same fish-scale roof technique, same detail scale.

Run: python3 tools/townart/gen_velmare.py
"""

from __future__ import annotations

import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import townstyle as T
from townstyle import (
    OUTLINE, MARBLE, GOLD, IRON, WATER, WOOD, WOOD_PALE, STONE_GREY,
    STONE_DARK, COBBLE, ROOF_RED, ROOF_GREEN, ROOF_SLATE, GLASS, GLASS_DARK,
    GLASS_LIT, canvas, px, rect, hline, vline, outline, drop_shadow,
    shade_band, scallop_roof, save,
)

# ---------------------------------------------------------------------------
# Velmare palette — warm lagoon stucco, all 5-step darkest -> lightest
# ---------------------------------------------------------------------------

CREAM = [(146, 128, 104, 255), (176, 158, 130, 255), (206, 188, 158, 255),
         (226, 212, 186, 255), (240, 230, 210, 255)]
OCHRE = [(120, 84, 44, 255), (154, 112, 60, 255), (190, 146, 80, 255),
         (212, 174, 110, 255), (232, 204, 148, 255)]
ROSE = [(118, 72, 72, 255), (150, 98, 96, 255), (186, 130, 124, 255),
        (210, 160, 152, 255), (230, 192, 182, 255)]
TERRA = [(112, 60, 44, 255), (146, 84, 58, 255), (182, 112, 76, 255),
         (206, 144, 104, 255), (228, 180, 142, 255)]
SEAGREEN = [(56, 92, 86, 255), (80, 120, 110, 255), (112, 152, 140, 255),
            (148, 182, 166, 255), (186, 210, 194, 255)]
SAND = [(128, 106, 70, 255), (158, 136, 94, 255), (192, 170, 124, 255),
        (216, 198, 156, 255), (236, 224, 190, 255)]
APRICOT = [(134, 80, 48, 255), (170, 110, 64, 255), (206, 146, 92, 255),
           (226, 178, 126, 255), (242, 208, 166, 255)]
PEACH = [(140, 88, 66, 255), (174, 118, 88, 255), (208, 152, 118, 255),
         (228, 184, 152, 255), (244, 214, 190, 255)]

ROOF_TERRA = [(92, 42, 30, 255), (120, 58, 38, 255), (154, 80, 50, 255),
              (186, 108, 68, 255), (210, 140, 92, 255)]
ROOF_CLAY = [(102, 50, 40, 255), (134, 70, 50, 255), (168, 96, 66, 255),
             (196, 126, 88, 255), (218, 158, 116, 255)]
ROOF_BLUE_V = [(30, 46, 84, 255), (42, 66, 116, 255), (60, 94, 156, 255),
               (92, 128, 190, 255), (128, 164, 214, 255)]
VERDIGRIS = [(24, 70, 64, 255), (38, 100, 88, 255), (58, 132, 114, 255),
             (92, 164, 142, 255), (134, 196, 172, 255)]
BRICK_V = [(84, 40, 34, 255), (112, 54, 42, 255), (146, 74, 54, 255),
           (172, 96, 70, 255), (196, 124, 94, 255)]

ALGAE = [(30, 46, 38, 255), (44, 66, 50, 255), (60, 88, 64, 255)]
WET = (62, 66, 66, 255)
VOID = [(30, 22, 22, 255), (43, 32, 30, 255), (58, 44, 40, 255),
        (76, 58, 50, 255)]
LAMP = [(120, 74, 34, 255), (168, 108, 44, 255), (214, 154, 66, 255),
        (240, 198, 118, 255)]

STUCCOS = [CREAM, OCHRE, ROSE, TERRA, SEAGREEN, SAND, APRICOT, PEACH]


def _sh(c, f):
    return (max(0, min(255, int(c[0] * f))), max(0, min(255, int(c[1] * f))),
            max(0, min(255, int(c[2] * f))), 255)


# ---------------------------------------------------------------------------
# Masks / arch geometry
# ---------------------------------------------------------------------------

def _arch_half(k, rise, R, kind):
    """Half-width of an arch head `k` rows below its apex."""
    t = (k + 1) / float(max(1, rise))
    if kind == "round":
        return R * math.sqrt(max(0.0, 1.0 - (1.0 - t) ** 2))
    if kind == "point":
        return R * (t ** 0.62)
    if kind == "ogee":
        return R * 0.5 * (1.0 - math.cos(math.pi * t))
    return R                                                    # "flat"


def _opening_mask(x, y, w, h, kind="round", rise=None):
    """Pixel set for an opening of odd width `w`, total height `h`."""
    if w % 2 == 0:
        w -= 1
    R = (w - 1) // 2
    cx = x + w // 2
    if kind == "flat":
        rise = 0
    elif rise is None:
        rise = R if kind == "round" else int(round(R * 1.55))
    rise = max(0, min(rise, h - 1))
    pts = set()
    for k in range(h):
        hw = int(round(_arch_half(k, rise, R, kind))) if k < rise else R
        for xx in range(cx - hw, cx + hw + 1):
            pts.add((xx, y + k))
    return pts, cx, rise


def _dilate(mask, t=1):
    cur = set(mask)
    for _ in range(t):
        nxt = set(cur)
        for (x, y) in cur:
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    nxt.add((x + dx, y + dy))
        cur = nxt
    return cur


def _fill_void(img, mask, y0, h, *, water=False, glow=False, seed=0,
               threshold=True):
    """Interior of an arch: warm dark, darkest under the head, a lit back
    wall lower down, and a pale threshold or water at the bottom."""
    rng = random.Random(seed)
    if not mask:
        return
    ys = [p[1] for p in mask]
    xs = [p[0] for p in mask]
    bot, cxm = max(ys), (min(xs) + max(xs)) // 2
    half = (max(xs) - min(xs)) / 2.0
    for (x, y) in sorted(mask):
        t = (y - y0) / float(max(1, h - 1))
        idx = 0 if t < 0.42 else (1 if t < 0.72 else 2)
        if abs(x - cxm) > half * 0.72 and t > 0.45:
            idx = max(0, idx - 1)                       # side walls in shade
        px(img, x, y, VOID[idx])
    if glow:
        gw = max(2.0, min(half * 0.92, 8.5))
        span = min(10.0, h * 0.45)
        for (x, y) in mask:
            vv = (bot - 2 - y) / span
            if not (0.0 <= vv <= 1.25):
                continue
            d = abs(x - cxm) / gw
            e = d * d * 1.25 + vv * vv * 0.9
            if e < 0.16:
                px(img, x, y, LAMP[3])
            elif e < 0.44:
                px(img, x, y, LAMP[2])
            elif e < 0.78:
                px(img, x, y, LAMP[1])
            elif e < 1.05:
                px(img, x, y, LAMP[0])
        for (x, y) in mask:                             # figure in the doorway
            if bot - 6 <= y <= bot - 2 and abs(x - cxm - int(gw * 0.45)) <= 1:
                px(img, x, y, VOID[0])
    if water:
        for (x, y) in mask:
            if y >= bot - 4:
                px(img, x, y, WATER[0] if y < bot - 2 else WATER[1])
        for (x, y) in mask:
            if y == bot - 3 and rng.random() < 0.45:
                px(img, x, y, WATER[3])
            if y == bot and rng.random() < 0.3:
                px(img, x, y, WATER[2])
    elif threshold:
        for (x, y) in mask:                             # pale stone step
            if y == bot:
                px(img, x, y, MARBLE[1])
            elif y == bot - 1:
                px(img, x, y, MARBLE[3])
            elif y == bot - 2:
                px(img, x, y, MARBLE[4])


def _arch_opening(img, x, y, w, h, *, kind="round", ring=MARBLE, ring_t=2,
                  water=False, glow=False, keystone=True, seed=0, rise=None,
                  threshold=True):
    """Arched void punched through an already-painted wall, with voussoirs."""
    mask, cx, rise = _opening_mask(x, y, w, h, kind, rise)
    if ring_t > 0:
        band = _dilate(mask, ring_t) - mask
        for (bx, by) in sorted(band):
            if by >= y + h:
                continue
            up = by < y + rise + 2
            if bx < cx - 1 and up:
                c = ring[4]
            elif bx > cx + 1 and up:
                c = ring[2]
            else:
                c = ring[3] if bx < cx else ring[2]
            if (bx + by) % 5 == 0 and up:
                c = ring[1]
            px(img, bx, by, c)
    _fill_void(img, mask, y, h, water=water, glow=glow, seed=seed,
               threshold=threshold)
    # inner shadow along the head's underside
    for (mx, my) in mask:
        if my <= y + max(1, rise // 3):
            px(img, mx, my, VOID[0])
    if keystone and rise > 2:
        for k in range(4):
            for i in (-1, 0, 1):
                px(img, cx + i, y - ring_t - k + 1, ring[4] if k else ring[3])
        px(img, cx - 2, y - ring_t, ring[1])
        px(img, cx + 2, y - ring_t, ring[1])
    return cx, rise


# ---------------------------------------------------------------------------
# Wall surfaces
# ---------------------------------------------------------------------------

def _stucco(img, x, y, w, h, ramp, seed=0, *, quoins=False, worn=True,
            edges=True):
    rng = random.Random(seed)
    rect(img, x, y, w, h, ramp[2])
    if worn:
        for _ in range(int(w * h * 0.05)):
            px(img, rng.randrange(int(x), int(x + w)),
               rng.randrange(int(y), int(y + h)),
               ramp[1] if rng.random() < 0.6 else ramp[3])
        for _ in range(max(1, int(w) // 11)):
            xx = rng.randrange(int(x) + 1, int(x + w) - 1)
            y0 = rng.randrange(int(y), max(int(y) + 1, int(y + h) - 5))
            for k in range(rng.randrange(3, max(4, int(h) // 3))):
                px(img, xx, y0 + k, ramp[1])
    if edges:
        vline(img, x, y, y + h - 1, ramp[3])
        vline(img, x + w - 1, y, y + h - 1, ramp[1])
        vline(img, x + w - 2, y, y + h - 1, ramp[1])
    if quoins:
        for i, yy in enumerate(range(int(y), int(y + h), 6)):
            hgt = min(6, int(y + h) - yy)
            if hgt < 2:
                break
            wdt = 5 if i % 2 == 0 else 3
            for bx in (int(x), int(x + w) - wdt):
                rect(img, bx, yy, wdt, hgt, MARBLE[3])
                hline(img, bx, bx + wdt - 1, yy, MARBLE[4])
                hline(img, bx, bx + wdt - 1, yy + hgt - 1, MARBLE[1])


def _ashlar(img, x, y, w, h, ramp=MARBLE, seed=0, bw=11, bh=5):
    """Dressed marble courses: lit block top, fine dark joints."""
    rng = random.Random(seed)
    rect(img, x, y, w, h, ramp[2])
    for row, yy in enumerate(range(int(y), int(y + h), bh)):
        off = (bw // 2) if row % 2 else 0
        for yyy in range(yy, min(yy + bh, int(y + h))):
            hline(img, x, x + w - 1, yyy,
                  ramp[rng.choice([2, 2, 3, 3, 4])] if yyy == yy + 1 else ramp[2])
        hline(img, x, x + w - 1, yy, ramp[4])
        low = min(yy + bh - 1, int(y + h) - 1)
        hline(img, x, x + w - 1, low, ramp[1])
        for bx in range(int(x) - off, int(x + w), bw):
            if int(x) <= bx < int(x + w):
                vline(img, bx, yy, low, ramp[1])
    vline(img, x + w - 1, y, y + h - 1, ramp[1])


def _diaper(img, x, y, w, h, c1, c2, size=5):
    """Diagonal lozenge pattern — the Doge's palace / campanile attic wall."""
    for yy in range(int(y), int(y + h)):
        for xx in range(int(x), int(x + w)):
            u = (xx - x + yy - y) // size
            v = (xx - x - (yy - y)) // size
            c = c1 if (u + v) % 2 == 0 else c2
            if (xx - x + yy - y) % size == 0 or (xx - x - (yy - y)) % size == 0:
                c = _sh(c, 0.86)
            px(img, xx, yy, c)


# ---------------------------------------------------------------------------
# Horizontal mouldings
# ---------------------------------------------------------------------------

def _string_course(img, x, y, w, ramp=MARBLE, proj=1):
    hline(img, x - proj, x + w - 1 + proj, y, ramp[4])
    hline(img, x - proj, x + w - 1 + proj, y + 1, ramp[2])
    hline(img, x, x + w - 1, y + 2, ramp[0])
    for sx in range(int(x) + 4, int(x + w) - 1, 9):
        px(img, sx, y, ramp[1])


def _cornice(img, x, y, w, ramp=MARBLE, dentil=True, proj=2):
    hline(img, x - proj, x + w - 1 + proj, y, ramp[4])
    hline(img, x - proj, x + w - 1 + proj, y + 1, ramp[3])
    hline(img, x - proj + 1, x + w - 2 + proj, y + 2, ramp[2])
    if dentil:
        for sx in range(int(x) - proj + 1, int(x + w) + proj, 3):
            px(img, sx, y + 3, ramp[0])
            px(img, sx + 1, y + 3, ramp[3])
            px(img, sx + 2, y + 3, ramp[2])
    hline(img, x, x + w - 1, y + 4, ramp[0])


# ---------------------------------------------------------------------------
# Windows, balconies, terraces
# ---------------------------------------------------------------------------

def _glass(img, mask, lit=False, seed=0):
    rng = random.Random(seed)
    ys = [p[1] for p in mask]
    xs = [p[0] for p in mask]
    top, bot = min(ys), max(ys)
    left, right = min(xs), max(xs)
    cx = (left + right) // 2
    base = GLASS_LIT if lit else GLASS
    dark = (196, 150, 74, 255) if lit else GLASS_DARK
    for (x, y) in mask:
        c = base if (y - top) % 4 < 2 else dark
        px(img, x, y, c)
    for (x, y) in mask:                                       # leaded mullions
        if x == cx or (y - top) % 6 == 5:
            px(img, x, y, WOOD[0])
    for k in range(min(5, bot - top)):                        # glint
        px(img, left + 2 + k, top + 4 + k, (206, 218, 246, 255) if not lit
           else (250, 226, 160, 255))
    if not lit:
        for _ in range(max(1, len(mask) // 22)):
            x, y = rng.choice(sorted(mask))
            px(img, x, y, GLASS_DARK)


def _vwindow(img, x, y, w, h, *, kind="round", lit=False, seed=0,
             surround=True, sill=True, ramp=MARBLE, grille=False, rise=None):
    if w % 2 == 0:
        w -= 1
    mask, cx, rise = _opening_mask(x, y, w, h, kind, rise)
    if surround:
        for (bx, by) in sorted(_dilate(mask, 1) - mask):
            if by > y + h:
                continue
            px(img, bx, by, ramp[4] if bx <= cx else ramp[2])
    _glass(img, mask, lit=lit, seed=seed)
    for (mx, my) in mask:                                     # head shadow
        if my <= y + max(0, rise // 3):
            px(img, mx, my, VOID[1])
    if grille:
        for gx in range(x + 1, x + w - 1, 3):
            for (mx, my) in mask:
                if mx == gx:
                    px(img, mx, my, IRON[1])
        for gy in range(y + rise, y + h, 4):
            for (mx, my) in mask:
                if my == gy:
                    px(img, mx, my, IRON[2])
    if sill:
        hline(img, x - 2, x + w + 1, y + h, ramp[4])
        hline(img, x - 1, x + w, y + h + 1, ramp[1])
    return cx


def _balcony(img, x, y, w, *, ramp=MARBLE, cloth=None, rail=6, seed=0):
    """Corbelled slab + baluster rail.  `y` is the slab's top row."""
    for cxp in range(int(x) + 2, int(x + w) - 1, max(5, w // 3)):
        for k in range(3):
            hline(img, cxp - 1 + k, cxp + 1 - k, y + 2 + k, ramp[1])
    hline(img, x, x + w - 1, y, ramp[4])
    hline(img, x, x + w - 1, y + 1, ramp[2])
    hline(img, x + 1, x + w - 2, y + 2, ramp[0])
    top = y - rail
    for bx in range(int(x) + 1, int(x + w) - 1, 3):            # balusters
        vline(img, bx, top + 2, y - 1, ramp[3])
        vline(img, bx + 1, top + 2, y - 1, ramp[1])
        px(img, bx, top + 3, ramp[4])
    hline(img, x, x + w - 1, top, ramp[4])                     # hand rail
    hline(img, x, x + w - 1, top + 1, ramp[2])
    if cloth:
        rng = random.Random(seed)
        cw = max(6, w // 2)
        cxp = int(x) + (w - cw) // 2
        for i in range(cw):
            hh = rail + 3 + (1 if i % 3 == 1 else 0)
            for k in range(hh):
                px(img, cxp + i, top + 1 + k,
                   cloth[2] if (i // 3) % 2 == 0 else cloth[1])
            px(img, cxp + i, top + 1, cloth[4])
            px(img, cxp + i, top + hh, cloth[0])
            if rng.random() < 0.18:
                px(img, cxp + i, top + 3 + rng.randrange(2), cloth[3])


def _altana(img, x, y, w, h, seed=0, ramp=WOOD):
    """Venetian roof terrace: plank deck on posts with a turned rail."""
    rng = random.Random(seed)
    deck = y + h - 3
    rect(img, x, deck, w, 3, ramp[2])
    hline(img, x, x + w - 1, deck, ramp[4])
    hline(img, x, x + w - 1, deck + 2, ramp[0])
    for sx in range(int(x), int(x + w), 4):
        vline(img, sx, deck, deck + 2, ramp[1])
    for sx in range(int(x) + 1, int(x + w) - 1, 3):
        vline(img, sx, y + 2, deck - 1, ramp[1])
        px(img, sx, y + 3, ramp[3])
    hline(img, x, x + w - 1, y, ramp[3])
    hline(img, x, x + w - 1, y + 1, ramp[0])
    for _ in range(max(1, w // 14)):                           # potted plants
        pxx = rng.randrange(int(x) + 1, int(x + w) - 3)
        rect(img, pxx, deck - 3, 3, 3, TERRA[2])
        px(img, pxx + 1, deck - 4, (60, 124, 74, 255))
        px(img, pxx, deck - 5, (80, 155, 102, 255))
        px(img, pxx + 2, deck - 5, (41, 102, 64, 255))


def _venetian_chimney(img, x, y, h, ramp=BRICK_V, seed=0, shaft=5):
    """Flared bell-mouth chimney pot — the Venetian skyline signature."""
    rect(img, x, y + 6, shaft, h - 6, ramp[2])
    vline(img, x, y + 6, y + h - 1, ramp[1])
    vline(img, x + shaft - 1, y + 6, y + h - 1, ramp[1])
    for row in range(y + 7, y + h, 3):
        hline(img, x, x + shaft - 1, row, ramp[3])
    for k, wd in enumerate((shaft + 2, shaft + 4, shaft + 4)):
        xx = x + (shaft - wd) // 2
        hline(img, xx, xx + wd - 1, y + 5 - k, ramp[2])
    top_w = shaft + 4
    tx = x + (shaft - top_w) // 2
    hline(img, tx, tx + top_w - 1, y + 2, ramp[3])
    hline(img, tx - 1, tx + top_w, y + 1, ramp[4])
    hline(img, tx - 1, tx + top_w, y, ramp[1])
    rect(img, tx + 2, y + 2, top_w - 4, 1, VOID[0])


# ---------------------------------------------------------------------------
# Water contact
# ---------------------------------------------------------------------------

def _waterline(img, x, y, w, seed=0, algae=True):
    """Stain the last rows of a wall where it meets the lagoon.

    `y` is the first row of the band; the band is 4 rows tall.
    """
    rng = random.Random(seed)
    shade_band(img, x, y - 5, w, 5, strength=1)
    for xx in range(int(x), int(x + w)):
        px(img, xx, y, MARBLE[4] if rng.random() < 0.6 else MARBLE[3])
    if algae:
        for yy in (y + 1, y + 2):
            for xx in range(int(x), int(x + w)):
                px(img, xx, yy, ALGAE[rng.choice([0, 1, 1, 2])])
        for _ in range(max(2, w // 5)):
            xx = rng.randrange(int(x), int(x + w))
            px(img, xx, y, ALGAE[2])
    for xx in range(int(x), int(x + w)):
        px(img, xx, y + 3, WET if rng.random() < 0.7 else ALGAE[0])


def _ripples(img, x, base_y, w, seed=0):
    """Lapping water dashes.  Draw AFTER outline() so they stay crisp."""
    rng = random.Random(seed)
    xx = int(x)
    while xx < x + w:
        run = rng.randrange(2, 6)
        if rng.random() < 0.72:
            for k in range(run):
                px(img, xx + k, base_y, WATER[3])
                if rng.random() < 0.5:
                    px(img, xx + k, base_y - 1, WATER[4])
        xx += run + rng.randrange(1, 4)
    xx = int(x) + 2
    while xx < x + w:
        run = rng.randrange(2, 5)
        if rng.random() < 0.5:
            for k in range(run):
                px(img, xx + k, base_y + 1, WATER[2])
        xx += run + rng.randrange(2, 6)


def _water_steps(img, x, y, w, n=3, ramp=MARBLE):
    """Marble steps descending into the canal, inset as they go down."""
    for i in range(n):
        xx = int(x) + i
        ww = int(w) - i * 2
        if ww <= 2:
            break
        yy = int(y) + i * 2
        rect(img, xx, yy, ww, 2, ramp[2])
        hline(img, xx, xx + ww - 1, yy, ramp[4])
        hline(img, xx, xx + ww - 1, yy + 1, ramp[1])


def _mooring_pole(img, x, y_top, y_bot, c_a=(214, 218, 224, 255),
                  c_b=(150, 44, 48, 255), w=3):
    """Striped bricola: helical bands, ball finial, algae at the waterline."""
    for k, yy in enumerate(range(int(y_top) + 3, int(y_bot) + 1)):
        band = c_a if (k // 4) % 2 == 0 else c_b
        hline(img, x, x + w - 1, yy, band)
        px(img, x, yy, _sh(band, 0.78))
        px(img, x + w - 1, yy, _sh(band, 0.66))
    for i in range(w):                                         # ball finial
        px(img, x + i, y_top + 2, GOLD[3])
    px(img, x + w // 2, y_top, GOLD[4])
    hline(img, x, x + w - 1, y_top + 1, GOLD[2])
    for yy in range(int(y_bot) - 2, int(y_bot) + 1):
        hline(img, x, x + w - 1, yy, ALGAE[1])


def _lantern(img, x, y, lit=True):
    """Wrought-iron wall lantern on a scroll bracket."""
    hline(img, x, x + 3, y, IRON[1])
    px(img, x + 3, y + 1, IRON[2])
    vline(img, x + 3, y, y + 1, IRON[1])
    rect(img, x + 2, y + 2, 4, 5, IRON[1])
    rect(img, x + 3, y + 3, 2, 3, GLASS_LIT if lit else GLASS_DARK)
    px(img, x + 3, y + 3, (252, 232, 178, 255) if lit else GLASS_DARK)
    hline(img, x + 1, x + 6, y + 2, IRON[3])
    px(img, x + 3, y + 7, IRON[2])
    px(img, x + 4, y + 7, IRON[2])


def _grille(img, x, y, w, h):
    for gx in range(int(x), int(x + w), 3):
        vline(img, gx, y, y + h - 1, IRON[2])
    for gy in range(int(y), int(y + h), 4):
        hline(img, x, x + w - 1, gy, IRON[1])


# ---------------------------------------------------------------------------
# Ornament
# ---------------------------------------------------------------------------

def _quatrefoil(img, cx, cy, r=3, ramp=MARBLE):
    """Pierced marble roundel: a light disc with four dark lobes cut out."""
    R = r + 2
    if r < 3:                                    # too small for tracery
        for dy in range(-R, R + 1):
            for dx in range(-R, R + 1):
                d = dx * dx + dy * dy
                if d <= R * R:
                    px(img, cx + dx, cy + dy,
                       ramp[1] if d >= (R - 1) ** 2 and (dx > 0 or dy > 0)
                       else (ramp[4] if dx + dy < 0 else ramp[3]))
                if d <= 2:
                    px(img, cx + dx, cy + dy, VOID[0])
        return
    for dy in range(-R, R + 1):
        for dx in range(-R, R + 1):
            if dx * dx + dy * dy <= R * R:
                edge = dx * dx + dy * dy >= (R - 1) ** 2
                c = ramp[1] if edge and (dx > 0 or dy > 0) else (
                    ramp[4] if dx + dy < 0 else ramp[3])
                px(img, cx + dx, cy + dy, c)
    lr = max(1, r - 1)
    for (ox, oy) in ((0, -r + 1), (0, r - 1), (-r + 1, 0), (r - 1, 0)):
        for dy in range(-lr, lr + 1):
            for dx in range(-lr, lr + 1):
                if dx * dx + dy * dy <= lr * lr:
                    px(img, cx + ox + dx, cy + oy + dy, VOID[0])
    px(img, cx, cy, VOID[0])


def _merlons(img, x, y, w, ramp=MARBLE, unit=7, gap=3, kind="fishtail"):
    """Fishtail (dovetail) merlons — unmistakably Venetian."""
    h = 10
    for mx in range(int(x), int(x + w) - unit + 1, unit + gap):
        rect(img, mx, y, unit, h, ramp[2])
        vline(img, mx, y, y + h - 1, ramp[3])
        vline(img, mx + unit - 1, y, y + h - 1, ramp[1])
        hline(img, mx, mx + unit - 1, y + h - 1, ramp[1])
        if kind == "fishtail":
            c = unit // 2
            for row, half in enumerate((c - 1, c - 2, 0)):    # V notch
                if half < 0:
                    break
                for i in range(-half, half + 1):
                    px(img, mx + c + i, y + row, (0, 0, 0, 0))
                px(img, mx + c - half - 1, y + row, ramp[1])
                px(img, mx + c + half + 1, y + row, ramp[1])
            hline(img, mx, mx + c - (c - 1) - 1, y, ramp[4])
            hline(img, mx + c + (c - 1) + 1, mx + unit - 1, y, ramp[4])
        else:
            hline(img, mx, mx + unit - 1, y, ramp[4])


def _lion_panel(img, x, y, w, h, bg=(38, 56, 108, 255)):
    """Winged lion of St Mark on a blue field — Velmare's civic emblem."""
    rect(img, x, y, w, h, bg)
    hline(img, x, x + w - 1, y, _sh(bg, 0.7))
    hline(img, x, x + w - 1, y + h - 1, _sh(bg, 0.7))
    for i in range(0, w, 6):                                   # gold stars
        px(img, x + 2 + i, y + 2, GOLD[4])
    cx, cy = x + w // 2, y + h // 2
    body = [(-5, 1), (-4, 1), (-3, 1), (-2, 1), (-1, 1), (0, 1), (1, 1),
            (2, 1), (3, 1), (-5, 0), (-4, 0), (-3, 0), (-2, 0), (-1, 0),
            (0, 0), (1, 0), (2, 0), (3, 2), (-5, 2), (-2, 2), (1, 2)]
    for (dx, dy) in body:
        px(img, cx + dx, cy + dy, GOLD[3])
    for (dx, dy) in ((4, -1), (4, 0), (5, -1), (3, -2), (4, -2)):
        px(img, cx + dx, cy + dy, GOLD[4])                     # head
    px(img, cx + 5, cy - 2, GOLD[2])
    for (dx, dy) in ((-1, -2), (0, -3), (1, -2), (2, -3), (-2, -1), (0, -2),
                     (2, -2), (1, -3)):
        px(img, cx + dx, cy + dy, GOLD[4])                     # wing
    for (dx, dy) in ((-6, 0), (-6, -1), (-6, 1)):
        px(img, cx + dx, cy + dy, GOLD[2])                     # tail
    hline(img, cx - 6, cx - 3, cy + 3, MARBLE[4])              # the book


def _pediment(img, x, y, w, h, ramp=MARBLE, fill=None):
    cxp = x + w / 2.0
    for k in range(int(h)):
        t = k / float(max(1, h - 1))
        half = t * (w / 2.0)
        x0, x1 = int(round(cxp - half)), int(round(cxp + half))
        hline(img, x0, x1, y + k, (fill or ramp)[2])
        px(img, x0, y + k, ramp[4])
        px(img, x1, y + k, ramp[1])
        if k >= h - 2:
            hline(img, x0, x1, y + k, ramp[3])


def _column(img, x, y, w, h, ramp=MARBLE, cap=3):
    """Slim column: moulded base, fluted shaft, block capital."""
    rect(img, x, y + cap, w, h - cap * 2, ramp[2])
    vline(img, x, y + cap, y + h - cap - 1, ramp[4])
    vline(img, x + w - 1, y + cap, y + h - cap - 1, ramp[1])
    if w >= 4:
        vline(img, x + w // 2, y + cap, y + h - cap - 1, ramp[1])
    rect(img, x - 1, y, w + 2, cap, ramp[3])
    hline(img, x - 1, x + w, y, ramp[4])
    hline(img, x - 1, x + w, y + cap - 1, ramp[1])
    rect(img, x - 1, y + h - cap, w + 2, cap, ramp[3])
    hline(img, x - 1, x + w, y + h - cap, ramp[4])
    hline(img, x - 1, x + w, y + h - 1, ramp[1])


def _arcade(img, x, y, w, h, n, *, kind="round", ring=MARBLE, columns=False,
            pier=None, water=False, glow=False, seed=0, wall=None,
            wall_ramp=None, rise=None, threshold=True):
    """Run of `n` arches across [x, x+w) opening down to y+h."""
    if wall is not None:
        wall(img, x, y - 3, w, h + 3)
    if pier is None:
        pier = max(3, int(w // (n * 5)))
    aw = (w - pier * (n + 1)) // n
    if aw % 2 == 0:
        aw -= 1
    if aw < 5:
        aw = 5
    step = (w - pier) // n
    centres = []
    for i in range(n):
        ax = int(x) + pier + i * step + (step - pier - aw) // 2
        cx, _ = _arch_opening(img, ax, y, aw, h, kind=kind, ring=ring,
                              ring_t=1 if columns else 2, water=water,
                              glow=glow and (seed + i * 5) % 7 < 3, seed=seed + i,
                              rise=rise, threshold=threshold)
        centres.append(cx)
    if columns:
        for i in range(n + 1):
            colx = int(x) + i * step + (pier - 3) // 2
            _column(img, colx, y + (rise if rise else aw // 2), 3,
                    h - (rise if rise else aw // 2), ring)
    return centres, aw, step, pier


def _dome(img, cx, base_y, R, ramp=VERDIGRIS, seed=0, ribs=True, lantern=True,
          drum=6):
    H = int(R * 1.28)
    top = base_y - H
    for k in range(H):
        t = (k + 1) / float(H)
        half = R * math.sqrt(max(0.0, 1 - (1 - t) ** 2))
        half *= (1 + 0.10 * math.sin(math.pi * t))
        hw = int(round(min(half, R)))
        for x in range(cx - hw, cx + hw + 1):
            rel = (x - cx) / float(max(1, hw))
            if rel < -0.55:
                c = ramp[4]
            elif rel < 0.05:
                c = ramp[3]
            elif rel < 0.6:
                c = ramp[2]
            else:
                c = ramp[1]
            if k < 2:
                c = ramp[4]
            px(img, x, top + k, c)
        px(img, cx - hw, top + k, ramp[1])
        px(img, cx + hw, top + k, ramp[1])
    if ribs:
        for off in (-0.72, -0.3, 0.3, 0.72):
            for k in range(2, H):
                t = (k + 1) / float(H)
                half = R * math.sqrt(max(0.0, 1 - (1 - t) ** 2))
                x = int(round(cx + off * half))
                px(img, x, top + k, ramp[1])
                px(img, x + 1, top + k, ramp[3])
    if drum:
        rect(img, cx - R, base_y, 2 * R + 1, drum, MARBLE[2])
        hline(img, cx - R - 1, cx + R + 1, base_y, MARBLE[4])
        hline(img, cx - R, cx + R, base_y + drum - 1, MARBLE[1])
        for wx in range(cx - R + 3, cx + R - 2, 7):
            rect(img, wx, base_y + 2, 3, drum - 3, VOID[1])
            px(img, wx + 1, base_y + 1, MARBLE[4])
    if lantern:
        lw = max(5, R // 2 | 1)
        lx = cx - lw // 2
        rect(img, lx, top - 7, lw, 7, MARBLE[3])
        hline(img, lx, lx + lw - 1, top - 7, MARBLE[4])
        rect(img, lx + 1, top - 5, lw - 2, 4, VOID[1])
        hline(img, lx - 1, lx + lw, top - 1, MARBLE[4])
        px(img, cx, top - 9, GOLD[4])
        px(img, cx, top - 10, GOLD[3])
        px(img, cx - 1, top - 8, GOLD[2])
        px(img, cx + 1, top - 8, GOLD[2])
        px(img, cx, top - 12, GOLD[4])
        px(img, cx, top - 11, GOLD[2])
    return top


def _gondola(img, x, y, flip=False):
    """Small moored gondola, 22x8 — sits at a dock's waterline."""
    hull = [(0, 4), (1, 3), (2, 3), (3, 2), (4, 2), (5, 2), (6, 2), (7, 2),
            (8, 2), (9, 2), (10, 2), (11, 2), (12, 2), (13, 2), (14, 2),
            (15, 2), (16, 3), (17, 3), (18, 4)]
    for (dx, dy) in hull:
        for k in range(3):
            px(img, x + dx, y + dy + k, VOID[1] if k else VOID[2])
    hline(img, x + 2, x + 16, y + 2, (52, 50, 62, 255))
    hline(img, x + 3, x + 15, y + 3, (72, 70, 84, 255))
    for k in range(4):                                        # ferro prow
        px(img, x + 19 + (k // 2), y + 3 - k, MARBLE[3])
    px(img, x + 20, y - 1, MARBLE[4])
    px(img, x, y + 3, VOID[0])
    rect(img, x + 7, y, 5, 3, (122, 34, 46, 255))             # seat cushion
    hline(img, x + 7, x + 11, y, (168, 62, 70, 255))


# ---------------------------------------------------------------------------
# Roofs
# ---------------------------------------------------------------------------

def _velmare_roof(img, x, y, w, h, ramp, seed=0, ridge_frac=0.58, terrace=None):
    """Fish-scale pantile roof — reference course/scale size, wide overhang."""
    scallop_roof(img, x, y, w, h, ramp, ridge_frac=ridge_frac, course_h=5,
                 scale_w=7, seed=seed)
    rw = max(6, int(w * ridge_frac))
    rx = int(x + (w - rw) // 2)
    hline(img, rx - 1, rx + rw, y, ramp[0])               # ridge tiles
    hline(img, rx - 1, rx + rw, y + 1, ramp[4])
    hline(img, rx, rx + rw - 1, y + 2, ramp[2])
    for sx in range(rx + 2, rx + rw - 1, 5):
        px(img, sx, y + 1, ramp[2])
        px(img, sx, y + 2, ramp[0])
    hline(img, x, x + w - 1, y + h - 1, ramp[0])          # eave lip
    hline(img, x + 1, x + w - 2, y + h, ramp[1])          # fascia
    for sx in range(int(x) + 3, int(x + w) - 2, 7):       # rafter tails
        px(img, sx, y + h, ramp[0])


def _flat_roof(img, x, y, w, h, ramp=MARBLE, seed=0):
    """Low parapeted roof — used where an altana or terrace sits on top."""
    rect(img, x, y + 2, w, h - 2, ramp[2])
    hline(img, x, x + w - 1, y + 2, ramp[4])
    hline(img, x, x + w - 1, y + h - 1, ramp[0])
    for sx in range(int(x) + 2, int(x + w) - 1, 6):
        vline(img, sx, y + 3, y + h - 2, ramp[1])


# ---------------------------------------------------------------------------
# Composite: the Velmare house family
# ---------------------------------------------------------------------------

def _storey_split(total, n):
    """Ground floor tallest, upper floors slightly shorter going up."""
    if n == 1:
        return [total]
    weights = [1.30] + [1.0] * (n - 2) + [0.86]
    s = sum(weights)
    hs = [max(12, int(total * wgt / s)) for wgt in weights]
    hs[0] += total - sum(hs)
    return hs                                     # [ground, ..., top]


def canal_house(w, h, wall, roof=ROOF_TERRA, *, seed=0, head="ogee",
                storeys=3, win=2, balcony=(1,), terrace=False, chimneys=1,
                quoins=False, base="water", shop=False, poles=(),
                cloth=None, lanterns=(), roof_frac=0.185, ridge_frac=0.52,
                overhang=4, banner_ramp=None, flat_top=False, sign=False,
                grille_ground=True, arch_kind=None):
    """Narrow tall Velmare house rising straight out of the canal."""
    rng = random.Random(seed)
    img = canvas(w, h)
    head = 9 if chimneys else 0
    roof_h = max(12, int(h * roof_frac))
    bx = overhang
    bw = w - overhang * 2
    wall_top = head + roof_h - 1
    wall_bot = h - 4                              # last wall row (waterline)
    if base != "water":
        wall_bot = h - 3
    wall_h = wall_bot - wall_top + 1
    if base == "dry":
        drop_shadow(img, w // 2, h - 2, bw // 2 + 2)

    _stucco(img, bx, wall_top, bw, wall_h, wall, seed=seed, quoins=quoins)

    hs = _storey_split(wall_h - 4, storeys)       # 4px reserved for the base
    tops = []
    yy = wall_bot - 3
    for sh_ in hs:
        yy -= sh_
        tops.append(yy)                           # tops[0] = ground floor top
    ground_top, ground_h = tops[0], hs[0]

    # ---- ground floor ----------------------------------------------------
    ak = arch_kind or ("round" if head != "point" else "point")
    if shop:
        _arcade(img, bx + 1, ground_top + 3, bw - 2, ground_h - 3,
                2 if bw < 52 else 3, kind=ak, glow=True, seed=seed)
    else:
        aw = min(bw - 12, 15) | 1
        ax = bx + (bw - aw) // 2
        _arch_opening(img, ax, ground_top + 4, aw, ground_h - 4, kind=ak,
                      water=(base == "water"), glow=True, seed=seed)
        if base == "water":
            _water_steps(img, ax + 2, wall_bot - 6, aw - 4, 3)
        side = (bw - aw) // 2 - 5
        if side >= 7:
            sw = min(9, side) | 1
            for sx in (bx + 3, bx + bw - 3 - sw):
                _vwindow(img, sx, ground_top + 9, sw, ground_h - 15,
                         kind="round", lit=False, seed=seed + sx,
                         grille=grille_ground)
    if base == "water":
        _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    else:
        hline(img, bx - 1, bx + bw, wall_bot - 2, MARBLE[4])
        hline(img, bx - 1, bx + bw, wall_bot - 1, MARBLE[2])
        hline(img, bx, bx + bw - 1, wall_bot, MARBLE[0])

    # ---- upper storeys ---------------------------------------------------
    for si in range(1, storeys):
        top, sh_ = tops[si], hs[si]
        _string_course(img, bx, top - 2, bw, MARBLE)
        n = win if si == 1 else max(1, win)
        wwid = 9 if bw >= 40 else 7
        if si == storeys - 1 and storeys >= 3:
            wwid = 7
        gap = (bw - 8 - n * wwid) / float(max(1, n - 1)) if n > 1 else 0
        xs = ([bx + (bw - wwid) // 2] if n == 1 else
              [int(bx + 4 + i * (wwid + gap)) for i in range(n)])
        wh = sh_ - 8 if si == 1 else sh_ - 9
        wh = max(11, wh)
        kind = head if si == 1 else ("round" if head != "point" else "point")
        for i, wx in enumerate(xs):
            _vwindow(img, wx, top + 4, wwid, wh, kind=kind,
                     lit=(rng.random() < 0.4), seed=seed + si * 7 + i)
        if si in balcony:
            bal_x = xs[0] - 2
            bal_w = xs[-1] + wwid + 2 - bal_x
            _balcony(img, bal_x, top + 4 + wh + 2, bal_w, cloth=cloth,
                     seed=seed + si)

    # ---- crown -----------------------------------------------------------
    _cornice(img, bx, wall_top - 1, bw, MARBLE)
    if flat_top:
        _flat_roof(img, bx - 1, wall_top - 6, bw + 2, 6)
        if terrace:
            _altana(img, bx + 3, wall_top - 19, bw - 6, 13, seed=seed)
    else:
        _velmare_roof(img, 0, head, w, roof_h, roof, seed=seed + 2,
                      ridge_frac=ridge_frac)
        shade_band(img, bx, head + roof_h, bw, 3, strength=2)
        if terrace:
            _altana(img, bx + 4, head + 1, bw - 8, 12, seed=seed)
    for i in range(chimneys):
        cxp = int(w * (0.20 if i % 2 == 0 else 0.74))
        _venetian_chimney(img, cxp, 0, head + roof_h - 4 if not flat_top
                          else head + 16, seed=seed + i)
    if banner_ramp:
        T.banner(img, bx + 4, wall_top + 6, 7, 20, banner_ramp, GOLD[3])
    if sign:
        T.sign_board(img, bx + bw - 16, tops[0] - 12, 14, 9)
    for (lx, ly) in lanterns:
        _lantern(img, bx + lx, tops[0] + ly)

    outline(img)
    for (px_, y0, y1) in poles:
        _mooring_pole(img, px_, y0, y1,
                      c_b=rng.choice([(150, 44, 48, 255), (38, 70, 128, 255),
                                      (40, 96, 84, 255)]))
    if base == "water":
        _ripples(img, 1, h - 2, w - 2, seed=seed + 3)
    return img


def palazzo(w, h, wall, roof=ROOF_TERRA, *, seed=0, head="ogee", storeys=3,
            arches=3, loggia=4, terrace=False, chimneys=2, base="water",
            cloth=None, marble_face=False, banner_ramp=None, quoins=True,
            roof_frac=0.16, crest=None, poles=()):
    """Grander water-front house: arcaded water floor + colonnaded piano nobile."""
    rng = random.Random(seed)
    img = canvas(w, h)
    head = 9 if chimneys else 0
    roof_h = max(13, int(h * roof_frac))
    bx, bw = 4, w - 8
    wall_top = head + roof_h - 1
    wall_bot = h - 4 if base == "water" else h - 3
    wall_h = wall_bot - wall_top + 1
    if base == "dry":
        drop_shadow(img, w // 2, h - 2, bw // 2 + 2)

    if marble_face:
        _ashlar(img, bx, wall_top, bw, wall_h, MARBLE, seed=seed, bw=13, bh=6)
    else:
        _stucco(img, bx, wall_top, bw, wall_h, wall, seed=seed, quoins=quoins)

    hs = _storey_split(wall_h - 4, storeys)
    tops, yy = [], wall_bot - 3
    for sh_ in hs:
        yy -= sh_
        tops.append(yy)

    # ---- water-level arcade ---------------------------------------------
    g_top, g_h = tops[0], hs[0]
    _arcade(img, bx + 2, g_top + 5, bw - 4, g_h - 5, arches, kind="round",
            glow=True, water=(base == "water"), seed=seed)
    if base == "water":
        _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    else:
        _water_steps(img, bx + bw // 4, wall_bot - 4, bw // 2, 2)
        hline(img, bx - 1, bx + bw, wall_bot - 2, MARBLE[4])
        hline(img, bx, bx + bw - 1, wall_bot, MARBLE[0])

    # ---- piano nobile: a run of ogee lights behind a long balcony --------
    p_top, p_h = tops[1], hs[1]
    _string_course(img, bx, p_top - 2, bw, MARBLE)
    lw = 7
    span = bw - 10
    step = span // loggia
    xs = [bx + 5 + i * step + (step - lw) // 2 for i in range(loggia)]
    wh = max(13, p_h - 9)
    for i, wx in enumerate(xs):
        _vwindow(img, wx, p_top + 4, lw, wh, kind=head,
                 lit=(rng.random() < 0.45), seed=seed + i)
        if i < loggia - 1:
            _column(img, wx + lw + (step - lw) // 2 - 1, p_top + 4 + lw // 2,
                    3, wh - lw // 2 + 2, MARBLE)
    if step >= 15:
        for wx in xs[:-1]:
            _quatrefoil(img, wx + lw // 2 + step // 2, p_top + 5, 2, MARBLE)
    _balcony(img, xs[0] - 3, p_top + 4 + wh + 2, xs[-1] + lw + 3 - xs[0] + 3,
             cloth=cloth, rail=7, seed=seed)

    # ---- upper storeys ---------------------------------------------------
    for si in range(2, storeys):
        top, sh_ = tops[si], hs[si]
        _string_course(img, bx, top - 2, bw, MARBLE)
        n = max(2, loggia - 1)
        wwid = 7
        gap = (bw - 10 - n * wwid) / float(max(1, n - 1))
        wxs = [int(bx + 5 + i * (wwid + gap)) for i in range(n)]
        for i, wx in enumerate(wxs):
            _vwindow(img, wx, top + 4, wwid, max(11, sh_ - 9), kind="round",
                     lit=(rng.random() < 0.3), seed=seed + 30 + i)

    _cornice(img, bx, wall_top - 1, bw, MARBLE)
    _velmare_roof(img, 0, head, w, roof_h, roof, seed=seed + 2,
                  ridge_frac=0.55)
    shade_band(img, bx, head + roof_h, bw, 3, strength=2)
    if terrace:
        _altana(img, bx + 6, head + 1, bw - 12, 12, seed=seed)
    for i in range(chimneys):
        _venetian_chimney(img, int(w * (0.14 if i % 2 == 0 else 0.80)), 0,
                          head + roof_h - 4, seed=seed + i)
    if crest:
        _lion_panel(img, w // 2 - 11, tops[-1] + 3, 22, 11)
    if banner_ramp:
        T.banner(img, bx + 5, p_top + 3, 7, 22, banner_ramp, GOLD[3])
    outline(img)
    for (px_, y0, y1) in poles:
        _mooring_pole(img, px_, y0, y1)
    if base == "water":
        _ripples(img, 1, h - 2, w - 2, seed=seed + 5)
    return img


def civic_block(w, h, wall, roof=ROOF_TERRA, *, seed=0, arches=5,
                head="round", storeys=2, steps=True, pediment=False,
                merlons=False, marble_face=True, flag=None, clockface=False,
                base="dry", lion=False, roof_frac=0.15, cloth=None,
                lanterns=True, awn=None, terrace=False):
    """Plaza-facing public building: arcaded loggia over a stepped platform."""
    rng = random.Random(seed)
    img = canvas(w, h)
    roof_h = 15 if merlons else max(12, int(h * roof_frac))
    bx, bw = 4, w - 8
    wall_top = max(1, roof_h - 1)
    wall_bot = h - 4 if base == "water" else h - 5
    wall_h = wall_bot - wall_top + 1
    if base == "dry":
        drop_shadow(img, w // 2, h - 2, bw // 2 + 3)
    if marble_face:
        _ashlar(img, bx, wall_top, bw, wall_h, MARBLE, seed=seed, bw=13, bh=6)
    else:
        _stucco(img, bx, wall_top, bw, wall_h, wall, seed=seed, quoins=True)

    hs = _storey_split(wall_h - 3, storeys)
    tops, yy = [], wall_bot - 2
    for sh_ in hs:
        yy -= sh_
        tops.append(yy)

    g_top, g_h = tops[0], hs[0]
    _arcade(img, bx + 2, g_top + 5, bw - 4, g_h - 5, arches, kind=head,
            glow=True, water=(base == "water"), seed=seed)
    if awn:
        for i in range(arches):
            pass
    if base == "water":
        _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    else:
        if steps:
            for i in range(3):
                xx, ww = bx - 2 + i, bw + 4 - i * 2
                rect(img, xx, wall_bot - 1 + i, ww, 2, MARBLE[2])
                hline(img, xx, xx + ww - 1, wall_bot - 1 + i, MARBLE[4])
                hline(img, xx, xx + ww - 1, wall_bot + i, MARBLE[1])
        else:
            hline(img, bx - 1, bx + bw, wall_bot - 1, MARBLE[4])
            hline(img, bx, bx + bw - 1, wall_bot + 1, MARBLE[0])

    for si in range(1, storeys):
        top, sh_ = tops[si], hs[si]
        _string_course(img, bx, top - 2, bw, MARBLE)
        n = arches
        wwid = 7 if n > 4 else 9
        step = (bw - 8) // n
        wxs = [bx + 4 + i * step + (step - wwid) // 2 for i in range(n)]
        for i, wx in enumerate(wxs):
            _vwindow(img, wx, top + 5, wwid, max(11, sh_ - 10),
                     kind="ogee" if si == 1 else "round",
                     lit=(rng.random() < 0.35), seed=seed + si * 11 + i)
        if si == 1 and cloth is not None:
            _balcony(img, wxs[0] - 3, top + 5 + max(11, sh_ - 10) + 2,
                     wxs[-1] + wwid + 3 - wxs[0] + 3, cloth=cloth, seed=seed)

    if lion:
        _lion_panel(img, w // 2 - 13, tops[-1] + 3, 26, 12)
    if clockface:
        _clock(img, w // 2, tops[-1] + hs[-1] // 2, 11)

    _cornice(img, bx, wall_top - 1, bw, MARBLE)
    if merlons:
        _merlons(img, bx + 1, wall_top - 12, bw - 2, MARBLE)
    else:
        _velmare_roof(img, 0, 0, w, roof_h, roof, seed=seed + 2,
                      ridge_frac=0.62)
        shade_band(img, bx, roof_h, bw, 3, strength=2)
        if pediment:
            pw = (bw // 2) | 1
            _pediment(img, w // 2 - pw // 2, 0, pw, roof_h + 3, MARBLE)
            _quatrefoil(img, w // 2, roof_h - 3, 3, GOLD)
    if terrace:
        _altana(img, bx + 6, 1, bw - 12, 12, seed=seed)
    if flag:
        for fx in (bx + 9, bx + bw - 11):
            vline(img, fx, wall_top + 2, wall_top + 26, WOOD[1])
            vline(img, fx + 1, wall_top + 2, wall_top + 26, WOOD[3])
            px(img, fx, wall_top + 1, GOLD[4])
            T.banner(img, fx + 2, wall_top + 4, 8, 18, flag, GOLD[3])
    if lanterns:
        _lantern(img, bx + 2, g_top + 8)
        _lantern(img, bx + bw - 9, g_top + 8)
    outline(img)
    if base == "water":
        _ripples(img, 1, h - 2, w - 2, seed=seed + 5)
    return img


def _clock(img, cx, cy, r=11):
    """Blue-and-gold zodiac clock face."""
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d = dx * dx + dy * dy
            if d <= r * r:
                if d >= (r - 1) ** 2:
                    px(img, cx + dx, cy + dy, GOLD[2])
                elif d >= (r - 3) ** 2:
                    px(img, cx + dx, cy + dy, GOLD[3] if dx < 0 else GOLD[2])
                else:
                    px(img, cx + dx, cy + dy, (34, 48, 96, 255)
                       if (dx + dy) % 3 else (44, 62, 118, 255))
    for a in range(12):
        ang = a * math.pi / 6.0
        x = int(round(cx + math.sin(ang) * (r - 4)))
        y = int(round(cy - math.cos(ang) * (r - 4)))
        px(img, x, y, GOLD[4])
    for k in range(r - 5):                                     # hands
        px(img, cx, cy - k, GOLD[4])
    for k in range(r - 7):
        px(img, cx + k, cy + k // 2, GOLD[3])
    px(img, cx, cy, GOLD[4])


# ---------------------------------------------------------------------------
# Bridges
# ---------------------------------------------------------------------------

def bridge(w, h, *, seed=0, rise=0.62, parapet="baluster", spring=0.18,
           deck_drop=0.42, covered=False, shops=False, lamps=True,
           ramp=MARBLE, steps=True, wall=CREAM, roof=ROOF_TERRA):
    """Canal crossing: masonry arch, stepped deck, balustraded parapet.

    The deck rises from both banks to a crown so it reads as crossable.
    """
    rng = random.Random(seed)
    img = canvas(w, h)
    cx = w / 2.0
    x0 = int(w * spring)
    x1 = w - 1 - x0
    R = (x1 - x0) / 2.0
    base_y = h - 1
    spring_y = base_y - 2
    crown_y = int(h * (1.0 - rise))                 # top of the deck at crown
    edge_y = crown_y + int((base_y - crown_y) * deck_drop)

    def deck_at(x):
        t = min(1.0, abs(x - cx) / (w / 2.0))
        y = crown_y + (edge_y - crown_y) * (t ** 1.5)
        if steps:
            y = crown_y + round((y - crown_y) / 3.0) * 3
        return int(round(y))

    # keep at least `depth` rows of masonry between the crown and the arch,
    # which turns a too-tall semicircle into a proper segmental arch
    Ry = max(6.0, min(R, spring_y - crown_y - 11))

    def intrados(x):
        dx = x - cx
        if abs(dx) >= R:
            return None
        return spring_y - Ry * math.sqrt(max(0.0, 1.0 - (dx / R) ** 2))

    # --- masonry body -----------------------------------------------------
    for x in range(w):
        dy = deck_at(x)
        inn = intrados(x)
        bot = base_y if inn is None else int(round(inn))
        if bot <= dy:
            continue
        for y in range(dy, bot + 1):
            t = (y - dy) / float(max(1, bot - dy))
            c = ramp[2] if t < 0.75 else ramp[1]
            px(img, x, y, c)
    # ashlar joints
    for y in range(crown_y, base_y + 1, 5):
        for x in range(w):
            if img.getpixel((x, y))[3] == 255:
                px(img, x, y, ramp[1])
            if img.getpixel((x, max(0, y - 4)))[3] == 255:
                px(img, x, y - 4, ramp[3])
    for x in range(0, w, 11):
        for y in range(crown_y, base_y + 1):
            if img.getpixel((x, y))[3] == 255:
                px(img, x, y, ramp[1])
    # --- voussoir ring along the intrados --------------------------------
    for x in range(x0 - 1, x1 + 2):
        inn = intrados(x)
        if inn is None:
            continue
        for k in range(3):
            y = int(round(inn)) - k
            if 0 <= y < h and img.getpixel((x, y))[3] == 255:
                px(img, x, y, ramp[4] if k == 1 else ramp[3])
        y = int(round(inn)) + 1
        if 0 <= y < h:
            px(img, x, y, VOID[0])
    ky = int(round(intrados(cx) if intrados(cx) else spring_y))
    for k in range(6):                                          # keystone
        for i in (-2, -1, 0, 1, 2):
            if abs(i) == 2 and k > 3:
                continue
            px(img, int(cx) + i, ky - k,
               ramp[4] if 0 < k < 5 else ramp[1])
    # --- deck coping ------------------------------------------------------
    for x in range(w):
        dy = deck_at(x)
        px(img, x, dy, ramp[4])
        px(img, x, dy + 1, ramp[3])
        px(img, x, dy + 2, ramp[1])
    if steps:
        prev = deck_at(0)
        for x in range(1, w):
            d = deck_at(x)
            if d != prev:
                lo, hi = min(d, prev), max(d, prev)
                for k in range(hi - lo + 3):
                    px(img, x, lo + k, ramp[1])
                px(img, x, lo, ramp[4])
                px(img, x + (1 if d < prev else -1), lo, ramp[4])
            prev = d
    # --- parapet ----------------------------------------------------------
    if parapet == "baluster":
        for x in range(1, w - 1):
            dy = deck_at(x)
            top = dy - 9
            hline(img, x, x, top, ramp[4])
            px(img, x, top + 1, ramp[2])
            px(img, x, top + 2, ramp[0])
            if x % 3 == 1:
                for k in range(3, 8):
                    px(img, x, top + k, ramp[3])
                    px(img, x + 1, top + k, ramp[1])
                px(img, x, top + 4, ramp[4])
            hline(img, x, x, dy - 1, ramp[2])
    elif parapet == "solid":
        for x in range(1, w - 1):
            dy = deck_at(x)
            for k in range(1, 10):
                px(img, x, dy - k, ramp[2] if k < 8 else ramp[1])
            px(img, x, dy - 10, ramp[4])
            px(img, x, dy - 9, ramp[3])
            px(img, x, dy - 8, ramp[1])
            if x % 9 == 4:
                for k in range(2, 7):
                    px(img, x, dy - k, ramp[1])
    # --- shop row / covered gallery --------------------------------------
    if shops:
        gy_top = deck_at(int(cx)) - 9
        gw = int(w * 0.62) | 1
        gx = int(cx - gw / 2)
        gh = 22
        _stucco(img, gx, gy_top - gh, gw, gh, wall, seed=seed + 3)
        _arcade(img, gx + 2, gy_top - gh + 9, gw - 4, gh - 9, 5, kind="round",
                glow=True, seed=seed + 4)
        _cornice(img, gx, gy_top - gh - 1, gw, ramp)
        _velmare_roof(img, gx - 4, gy_top - gh - 12, gw + 8, 12, roof,
                      seed=seed + 5, ridge_frac=0.8)
        shade_band(img, gx, gy_top - gh, gw, 2, strength=2)
    if covered:
        gy = deck_at(int(cx))
        gw = int(x1 - x0) + 8
        gx = int(cx - gw / 2)
        gh = 30
        _stucco(img, gx, gy - gh, gw, gh, wall, seed=seed + 3, quoins=True)
        _string_course(img, gx, gy - gh + 11, gw, ramp)
        _string_course(img, gx - 1, gy - 3, gw + 2, ramp, proj=2)
        shade_band(img, gx, gy - gh, gw, 3, strength=2)
        for wx in (gx + gw // 4 - 4, gx + 3 * gw // 4 - 4):
            _vwindow(img, wx, gy - gh + 15, 9, 12, kind="ogee", lit=False,
                     seed=seed + wx, grille=True, sill=False)
        for i in range(3):                                     # blind panels
            _quatrefoil(img, gx + gw // 4 + i * (gw // 4), gy - gh + 5, 2, ramp)
        _cornice(img, gx, gy - gh - 1, gw, ramp, proj=2)
        _merlons(img, gx + 2, gy - gh - 11, gw - 4, ramp, unit=6, gap=3)
        shade_band(img, gx, gy - gh, gw, 2, strength=2)
    if lamps:
        posts = ([int(cx) - 1] if w < 130 else
                 [int(cx) - int(w * 0.17), int(cx) + int(w * 0.17)])
        for lx in posts:
            top = deck_at(lx) - 9
            rect(img, lx - 2, top - 2, 5, 3, ramp[3])          # plinth
            hline(img, lx - 2, lx + 2, top - 2, ramp[4])
            vline(img, lx, top - 11, top - 3, IRON[1])
            vline(img, lx + 1, top - 11, top - 3, IRON[3])
            rect(img, lx - 2, top - 18, 6, 7, IRON[1])         # lantern box
            rect(img, lx - 1, top - 17, 4, 5, GLASS_LIT)
            px(img, lx - 1, top - 17, (252, 232, 178, 255))
            hline(img, lx - 3, lx + 4, top - 18, IRON[3])
            hline(img, lx - 3, lx + 4, top - 11, IRON[2])
            px(img, lx, top - 20, IRON[2])
            px(img, lx, top - 19, IRON[3])
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 7)
    return img


# ---------------------------------------------------------------------------
# Landmarks
# ---------------------------------------------------------------------------

def doge_palace(w=192, h=168, seed=11):
    """The grandest thing in Velmare: two tiers of pointed arcades under a
    rose-and-white diaper wall, crowned with fishtail merlons."""
    img = canvas(w, h)
    bx, bw = 5, w - 10
    wall_bot = h - 4
    drop_shadow(img, w // 2, h - 2, bw // 2 + 3)

    ground_h, loggia_h, upper_h, crown_h = 36, 30, 46, 12
    upper_top = wall_bot - 3 - ground_h - loggia_h - upper_h
    loggia_top = upper_top + upper_h
    ground_top = loggia_top + loggia_h

    # upper diaper wall
    _diaper(img, bx, upper_top, bw, upper_h, (232, 206, 200, 255),
            (244, 236, 226, 255), size=5)
    _ashlar(img, bx, loggia_top, bw, loggia_h + ground_h + 3, MARBLE,
            seed=seed, bw=13, bh=6)

    # ground arcade — heavy, stubby, pointed
    _arcade(img, bx + 2, ground_top + 6, bw - 4, ground_h - 3, 9,
            kind="point", glow=True, seed=seed, pier=5)
    # loggia — twice as many, slimmer, quatrefoils between the heads
    cent, aw, step, pier = _arcade(img, bx + 2, loggia_top + 8, bw - 4,
                                   loggia_h - 15, 18, kind="point",
                                   columns=True, seed=seed + 3, pier=3)
    # the gallery behind is open and lit, not a void
    dark = {VOID[0][:3], VOID[1][:3], VOID[2][:3]}
    for yy in range(loggia_top + 8, loggia_top + loggia_h - 6):
        for xx in range(bx + 2, bx + bw - 2):
            if img.getpixel((xx, yy))[:3] in dark:
                t = (yy - loggia_top - 8) / float(loggia_h - 14)
                px(img, xx, yy, VOID[1] if t < 0.22 else
                   ((86, 66, 56, 255) if t < 0.62 else (116, 92, 74, 255)))
    for cxp in cent:
        hline(img, cxp - aw // 2, cxp + aw // 2, loggia_top + loggia_h - 8,
              MARBLE[3])
        hline(img, cxp - aw // 2, cxp + aw // 2, loggia_top + loggia_h - 7,
              MARBLE[1])
    for i in range(len(cent) - 1):
        _quatrefoil(img, (cent[i] + cent[i + 1]) // 2, loggia_top + 4, 2,
                    MARBLE)
    _string_course(img, bx, loggia_top, bw, MARBLE, proj=2)
    _string_course(img, bx, upper_top + upper_h - 2, bw, MARBLE, proj=2)

    # great windows in the diaper wall
    for i, wx in enumerate((bx + 14, bx + 40, w // 2 - 13, w - bx - 66,
                            w - bx - 40 - 9, w - bx - 25)):
        pass
    xs = [bx + 16, bx + 44, w - bx - 53, w - bx - 25]
    for i, wx in enumerate(xs):
        _vwindow(img, wx, upper_top + 12, 9, 24, kind="ogee",
                 lit=(i % 2 == 0), seed=seed + i)
    # centre: balconied state window under a gable
    cwx = w // 2 - 8
    _vwindow(img, cwx, upper_top + 10, 17, 30, kind="ogee", lit=True,
             seed=seed + 9, ramp=GOLD)
    _balcony(img, cwx - 6, upper_top + 42, 29, cloth=None, rail=8, seed=seed)
    for i in range(2):                                   # flanking standards
        fx = cwx - 10 + i * 34
        vline(img, fx, upper_top + 6, upper_top + 40, WOOD[1])
        T.banner(img, fx + 1, upper_top + 8, 7, 18, ROOF_RED, GOLD[3])
    _lion_panel(img, w // 2 - 15, upper_top - 15, 30, 14)

    # crown
    _cornice(img, bx, upper_top - 2, bw, MARBLE, proj=3)
    _merlons(img, bx + 2, upper_top - 13, bw - 4, MARBLE, unit=7, gap=4)

    # water edge
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    for i in range(3):
        _mooring_pole(img, bx + 8 + i * (bw // 3), ground_top + 18, wall_bot)
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 4)
    return img


def basilica(w=168, h=152, seed=13):
    """Five golden portals, ogee gables, three verdigris domes behind."""
    img = canvas(w, h)
    bx, bw = 6, w - 12
    wall_bot = h - 5
    drop_shadow(img, w // 2, h - 2, bw // 2 + 3)

    body_top = 58
    # domes rise behind the facade
    _dome(img, w // 2, body_top + 2, 22, VERDIGRIS, seed=seed, drum=10)
    _dome(img, bx + 26, body_top + 6, 15, VERDIGRIS, seed=seed + 1, drum=8)
    _dome(img, w - bx - 26, body_top + 6, 15, VERDIGRIS, seed=seed + 2,
          drum=8)

    _ashlar(img, bx, body_top, bw, wall_bot - body_top, MARBLE, seed=seed,
            bw=13, bh=6)
    # upper terrace / gallery
    _string_course(img, bx, body_top + 30, bw, MARBLE, proj=2)
    # five portals
    cent, aw, step, pier = _arcade(img, bx + 2, body_top + 40, bw - 4,
                                   wall_bot - body_top - 42, 5, kind="round",
                                   glow=True, seed=seed, pier=6)
    # gold mosaic tympanum inside each portal head
    for i, cxp in enumerate(cent):
        mask, _, rise = _opening_mask(cxp - aw // 2, body_top + 40, aw,
                                      wall_bot - body_top - 42, "round")
        for (x, y) in mask:
            k = y - (body_top + 40)
            if k >= rise - 1:
                continue
            d = abs(x - cxp) / float(max(1, aw / 2.0))
            v = k / float(max(1, rise))
            c = GOLD[4] if (d < 0.3 and v > 0.45) else (
                GOLD[3] if d < 0.62 else GOLD[2])
            if v < 0.28:
                c = GOLD[1]
            px(img, x, y, c)
        for k in range(2, rise - 2, 3):                  # figure suggestion
            px(img, cxp, body_top + 41 + k, (176, 56, 54, 255))
        hline(img, cxp - aw // 2, cxp + aw // 2, body_top + 40 + rise - 1,
              GOLD[0])
    # ogee gables with crockets crowning the facade
    for i, cxp in enumerate(cent):
        gw = (aw + pier + 4) | 1
        gh = 22 if i == 2 else 17
        gy = body_top - gh + 4
        mask, _, rise = _opening_mask(cxp - gw // 2, gy, gw, gh, "ogee",
                                      rise=gh - 2)
        for (x, y) in mask:
            t = (y - gy) / float(gh)
            px(img, x, y, MARBLE[3] if t < 0.55 else MARBLE[2])
        for (x, y) in sorted(_dilate(mask, 1) - mask):
            px(img, x, y, MARBLE[4] if x <= cxp else MARBLE[1])
        for (x, y) in mask:                              # small gold roundel
            if abs(y - (gy + gh - 6)) <= 2 and abs(x - cxp) <= 2:
                px(img, x, y, GOLD[3] if (x + y) % 2 else GOLD[4])
        px(img, cxp, gy - 3, GOLD[4])                       # finial
        px(img, cxp, gy - 2, GOLD[3])
        px(img, cxp - 1, gy - 1, GOLD[2])
        px(img, cxp + 1, gy - 1, GOLD[2])
        for k in range(3, gh - 2, 3):                       # crockets
            hw = int(round(_arch_half(k, rise, gw // 2, "ogee")))
            px(img, cxp - hw - 1, gy + k, MARBLE[4])
            px(img, cxp + hw + 1, gy + k, MARBLE[4])
    _lion_panel(img, w // 2 - 13, body_top + 16, 26, 12)
    for sx in (bx + 6, w - bx - 10):                        # flag staffs
        vline(img, sx, body_top - 24, body_top + 2, WOOD[1])
        px(img, sx, body_top - 25, GOLD[4])
        T.banner(img, sx + 1, body_top - 22, 8, 15, ROOF_RED, GOLD[3])
    # steps onto the piazza
    for i in range(3):
        xx, ww = bx - 3 + i, bw + 6 - i * 2
        rect(img, xx, wall_bot - 1 + i, ww, 2, MARBLE[2])
        hline(img, xx, xx + ww - 1, wall_bot - 1 + i, MARBLE[4])
        hline(img, xx, xx + ww - 1, wall_bot + i, MARBLE[1])
    outline(img)
    return img


def campanile(w=52, h=192, seed=17):
    """Tall brick bell tower: lesene-striped shaft, marble belfry, green spire."""
    img = canvas(w, h)
    cx = w // 2
    base_y = h - 3
    drop_shadow(img, cx, h - 2, 22)
    # plinth
    _ashlar(img, cx - 22, base_y - 18, 44, 18, MARBLE, seed=seed, bw=11, bh=6)
    _arch_opening(img, cx - 5, base_y - 14, 11, 14, kind="round", glow=True,
                  seed=seed)
    _cornice(img, cx - 22, base_y - 21, 44, MARBLE, proj=2)
    # shaft
    sh_top, sh_bot = 46, base_y - 22
    T.brick_wall(img, cx - 17, sh_top, 34, sh_bot - sh_top, BRICK_V,
                 seed=seed + 1, bw=7, bh=4)
    for lx in (cx - 17, cx - 8, cx + 1, cx + 10):           # lesene strips
        vline(img, lx, sh_top, sh_bot, BRICK_V[4])
        vline(img, lx + 1, sh_top, sh_bot, BRICK_V[3])
        vline(img, lx + 6, sh_top, sh_bot, BRICK_V[0])
    for yy in range(sh_top + 6, sh_bot - 4, 24):            # slit vents
        for vx in (cx - 12, cx + 7):
            rect(img, vx, yy, 3, 9, VOID[0])
            px(img, vx + 1, yy - 1, BRICK_V[4])
    # belfry
    bel_top, bel_h = 20, 26
    _ashlar(img, cx - 19, bel_top, 38, bel_h, MARBLE, seed=seed + 2, bw=11,
            bh=6)
    _arcade(img, cx - 17, bel_top + 8, 34, bel_h - 8, 2, kind="round",
            columns=False, seed=seed + 3, pier=5, threshold=False)
    for bxp in (cx - 11, cx + 5):                            # the bells
        for k in range(7):
            half = int(1 + k * 0.5)
            hline(img, bxp - half, bxp + half, bel_top + 13 + k,
                  IRON[3] if k < 2 else (IRON[2] if k < 5 else IRON[1]))
        hline(img, bxp - 4, bxp + 4, bel_top + 20, IRON[4])
        px(img, bxp, bel_top + 12, IRON[4])
    _cornice(img, cx - 19, bel_top + bel_h - 1, 38, MARBLE, proj=2)
    _cornice(img, cx - 19, bel_top - 2, 38, MARBLE, proj=2)
    # attic band
    _diaper(img, cx - 17, bel_top - 10, 34, 8, (226, 194, 190, 255),
            (242, 234, 224, 255), size=4)
    _lion_panel(img, cx - 10, bel_top - 9, 20, 7)
    # spire
    sp_h = 16
    for k in range(sp_h):
        t = k / float(sp_h - 1)
        half = int(round(t * 17))
        for x in range(cx - half, cx + half + 1):
            rel = (x - cx) / float(max(1, half))
            c = VERDIGRIS[4] if rel < -0.4 else (
                VERDIGRIS[3] if rel < 0.15 else
                (VERDIGRIS[2] if rel < 0.6 else VERDIGRIS[1]))
            px(img, x, bel_top - 11 - sp_h + k, c)
        px(img, cx - half, bel_top - 11 - sp_h + k, VERDIGRIS[0])
        px(img, cx + half, bel_top - 11 - sp_h + k, VERDIGRIS[0])
    for k in range(sp_h):                                    # ribs
        t = k / float(sp_h - 1)
        px(img, cx, bel_top - 11 - sp_h + k, VERDIGRIS[4])
    # golden angel weathervane
    top = bel_top - 11 - sp_h
    vline(img, cx, top - 9, top - 1, GOLD[2])
    for (dx, dy) in ((0, -12), (-1, -11), (1, -11), (0, -10), (-2, -10),
                     (2, -10), (0, -9)):
        px(img, cx + dx, top + dy, GOLD[4])
    px(img, cx, top - 13, GOLD[3])
    outline(img)
    return img


def customs_house(w=144, h=104, seed=19):
    """Low white sea-customs hall with a corner turret and a golden globe."""
    img = canvas(w, h)
    bx, bw = 5, w - 10
    wall_bot = h - 4
    body_top = 34
    _ashlar(img, bx, body_top, bw, wall_bot - body_top, MARBLE, seed=seed,
            bw=13, bh=6)
    _arcade(img, bx + 2, body_top + 22, bw - 4, wall_bot - body_top - 25, 7,
            kind="round", glow=True, water=True, seed=seed, pier=5)
    _string_course(img, bx, body_top + 16, bw, MARBLE, proj=2)
    for i in range(6):
        _vwindow(img, bx + 9 + i * ((bw - 16) // 6), body_top + 4, 7, 11,
                 kind="round", lit=(i % 3 == 0), seed=seed + i)
    _cornice(img, bx, body_top - 2, bw, MARBLE, proj=2)
    _velmare_roof(img, bx - 4, body_top - 14, bw + 8, 13, ROOF_TERRA,
                  seed=seed + 2, ridge_frac=0.82)
    # turret with globe
    tx = w - 34
    _ashlar(img, tx, 12, 26, body_top - 12, MARBLE, seed=seed + 3, bw=9, bh=5)
    _arcade(img, tx + 2, 20, 22, 16, 2, kind="round", seed=seed + 4, pier=3)
    _cornice(img, tx, 10, 26, MARBLE, proj=2)
    gcx = tx + 13
    for dy in range(-5, 6):                                  # golden globe
        for dx in range(-5, 6):
            if dx * dx + dy * dy <= 26:
                d = (dx + 2) ** 2 + (dy + 2) ** 2
                c = GOLD[4] if d < 8 else (GOLD[3] if d < 30 else GOLD[2])
                px(img, gcx + dx, 4 + dy, c)
    for dy in range(-5, 6):                                  # rim
        for dx in range(-5, 6):
            if 21 <= dx * dx + dy * dy <= 26:
                px(img, gcx + dx, 4 + dy, GOLD[1])
    for dx in range(-4, 5):                                  # equator band
        px(img, gcx + dx, 4, GOLD[4] if dx < 0 else GOLD[2])
    for i in (-4, 0, 4):                                     # atlas figures
        rect(img, gcx + i - 1, 10, 3, 4, GOLD[2])
        px(img, gcx + i, 9, GOLD[3])
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    for i in range(4):
        _mooring_pole(img, bx + 10 + i * (bw // 4), body_top + 34, wall_bot)
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 6)
    return img


def arsenal_gate(w=144, h=124, seed=23):
    """Fortified shipyard gate: brick towers, marble portal, water passage."""
    img = canvas(w, h)
    wall_bot = h - 4
    drop_shadow(img, w // 2, h - 2, w // 2 - 8)
    # flanking towers
    for tx in (4, w - 30):
        T.brick_wall(img, tx, 22, 26, wall_bot - 22, BRICK_V, seed=seed + tx,
                     bw=7, bh=4)
        _cornice(img, tx, 20, 26, MARBLE, proj=2)
        _merlons(img, tx + 1, 10, 24, MARBLE, unit=6, gap=3)
        for yy in (40, 62, 84):
            rect(img, tx + 11, yy, 4, 11, VOID[0])
            px(img, tx + 12, yy - 1, BRICK_V[4])
            px(img, tx + 13, yy - 1, BRICK_V[4])
        _waterline(img, tx, wall_bot - 3, 26, seed=seed + tx)
    # centre block
    cx0, cw = 30, w - 60
    _ashlar(img, cx0, 34, cw, wall_bot - 34, MARBLE, seed=seed, bw=13, bh=6)
    aw = (cw - 22) | 1
    _arch_opening(img, cx0 + (cw - aw) // 2, 52, aw, wall_bot - 52 - 1,
                  kind="round", water=True, seed=seed, ring_t=3)
    for sx in (cx0 + 4, cx0 + cw - 9):                       # portal columns
        _column(img, sx, 54, 5, wall_bot - 56, MARBLE)
    _lion_panel(img, w // 2 - 15, 20, 30, 13)
    _pediment(img, w // 2 - 20, 6, 40, 14, MARBLE)
    _cornice(img, cx0, 32, cw, MARBLE, proj=2)
    px(img, w // 2, 4, GOLD[4])
    _waterline(img, cx0, wall_bot - 3, cw, seed=seed + 1)
    # chain across the water gate
    for x in range(cx0 + 6, cx0 + cw - 6, 3):
        px(img, x, wall_bot - 12, IRON[3])
        px(img, x + 1, wall_bot - 11, IRON[1])
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 8)
    return img


def clocktower(w=88, h=152, seed=29):
    """Torre dell'Orologio: passage arch, zodiac clock, bell terrace."""
    img = canvas(w, h)
    bx, bw = 6, w - 12
    wall_bot = h - 5
    drop_shadow(img, w // 2, h - 2, bw // 2 + 2)
    body_top = 30
    _ashlar(img, bx, body_top, bw, wall_bot - body_top, MARBLE, seed=seed,
            bw=13, bh=6)
    # passage
    aw = (bw - 24) | 1
    _arch_opening(img, bx + (bw - aw) // 2, wall_bot - 46, aw, 45,
                  kind="round", glow=True, seed=seed, ring_t=3)
    for sx in (bx + 3, bx + bw - 8):
        _column(img, sx, wall_bot - 44, 5, 43, MARBLE)
    for i in range(3):
        xx, ww = bx - 2 + i, bw + 4 - i * 2
        rect(img, xx, wall_bot - 1 + i, ww, 2, MARBLE[2])
        hline(img, xx, xx + ww - 1, wall_bot - 1 + i, MARBLE[4])
    # clock stage
    _string_course(img, bx, wall_bot - 50, bw, MARBLE, proj=2)
    _diaper(img, bx + 1, body_top + 26, bw - 2, wall_bot - 50 - body_top - 26,
            (226, 194, 190, 255), (242, 234, 224, 255), size=5)
    _clock(img, w // 2, wall_bot - 68, 15)
    # bell terrace
    _cornice(img, bx, body_top + 22, bw, MARBLE, proj=2)
    _lion_panel(img, w // 2 - 16, body_top + 6, 32, 15)
    _cornice(img, bx, body_top - 1, bw, MARBLE, proj=3)
    _merlons(img, bx + 2, body_top - 12, bw - 4, MARBLE, unit=6, gap=4)
    # bell and the two bronze giants
    bcx = w // 2
    for dy in range(8):
        half = int(2 + dy * 0.55)
        hline(img, bcx - half, bcx + half, body_top - 20 + dy,
              IRON[3] if dy < 2 else (IRON[2] if dy < 6 else IRON[1]))
    hline(img, bcx - 6, bcx + 6, body_top - 12, IRON[4])
    px(img, bcx, body_top - 21, IRON[4])
    for sx in (bcx - 16, bcx + 13):                          # giants
        rect(img, sx, body_top - 20, 4, 9, (118, 86, 52, 255))
        px(img, sx + 1, body_top - 21, (150, 112, 68, 255))
        px(img, sx + 2, body_top - 21, (150, 112, 68, 255))
        px(img, sx + (3 if sx < bcx else 0), body_top - 18, (92, 68, 42, 255))
    outline(img)
    return img


def campo_well(w=44, h=52, seed=31):
    """Not used as a structure entry — kept for local composition tests."""
    return None


# ---------------------------------------------------------------------------
# Water infrastructure
# ---------------------------------------------------------------------------

def boathouse(w=112, h=104, seed=37):
    """Squat brick shed whose big arch swallows a whole gondola."""
    img = canvas(w, h)
    bx, bw = 4, w - 8
    wall_bot = h - 4
    body_top = 26
    T.brick_wall(img, bx, body_top + 22, bw, wall_bot - body_top - 22,
                 BRICK_V, seed=seed, bw=7, bh=4)
    _stucco(img, bx, body_top, bw, 22, CREAM, seed=seed + 1, quoins=True)
    _string_course(img, bx, body_top + 20, bw, MARBLE)
    aw = 41
    ax = bx + (bw - aw) // 2
    _arch_opening(img, ax, body_top + 26, aw, wall_bot - body_top - 26,
                  kind="round", water=True, seed=seed, ring_t=2)
    mk, mcx, mrise = _opening_mask(ax, body_top + 26, aw,
                                   wall_bot - body_top - 26, "round")
    for (x_, y_) in mk:                                  # lantern-lit interior
        if body_top + 34 < y_ < wall_bot - 14:
            d = abs(x_ - mcx) / float(aw / 2.0)
            v = (y_ - body_top - 34) / float(max(1, wall_bot - 48 - body_top))
            e = d * d * 1.1 + (1 - v) * 0.5
            if e < 0.55:
                px(img, x_, y_, LAMP[1])
            elif e < 0.95:
                px(img, x_, y_, LAMP[0])
            elif e < 1.3:
                px(img, x_, y_, VOID[3])
    _lantern(img, mcx - 3, body_top + 32)
    _gondola(img, ax + (aw - 22) // 2, wall_bot - 11)
    for sx in (bx + 5, bx + bw - 14):                   # side doors
        _arch_opening(img, sx, body_top + 34, 9, wall_bot - body_top - 34,
                      kind="round", glow=(sx < bx + 10), seed=seed + sx,
                      ring_t=1)
        _vwindow(img, sx, body_top + 24, 9, 8, kind="flat", lit=False,
                 seed=seed + sx, grille=True)
    for i in range(3):
        _vwindow(img, bx + 8 + i * ((bw - 16) // 3), body_top + 5, 7, 9,
                 kind="flat", lit=(i == 1), seed=seed + i)
    _cornice(img, bx, body_top - 2, bw, MARBLE, proj=2)
    _velmare_roof(img, 0, 0, w, body_top - 1, ROOF_CLAY, seed=seed + 2,
                  ridge_frac=0.78)
    shade_band(img, bx, body_top, bw, 3, strength=2)
    _venetian_chimney(img, int(w * 0.78), 0, body_top - 3, seed=seed)
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    _mooring_pole(img, 1, body_top + 30, wall_bot)
    _mooring_pole(img, w - 4, body_top + 30, wall_bot)
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 3)
    return img


def gondola_dock(w=112, h=80, seed=41):
    """Striped mooring field, plank pontoon, ferry shelter and two gondolas."""
    img = canvas(w, h)
    deck_y = h - 22
    # pontoon
    rect(img, 6, deck_y, w - 12, 6, WOOD[2])
    for sx in range(6, w - 6, 5):
        vline(img, sx, deck_y, deck_y + 5, WOOD[1])
        vline(img, sx + 1, deck_y, deck_y + 5, WOOD[3])
    hline(img, 6, w - 7, deck_y, WOOD_PALE[4])
    hline(img, 6, w - 7, deck_y + 5, WOOD[0])
    for sx in range(10, w - 10, 16):                          # piles
        rect(img, sx, deck_y + 6, 4, 12, WOOD[1])
        vline(img, sx, deck_y + 6, deck_y + 17, WOOD[0])
        hline(img, sx, sx + 3, deck_y + 15, ALGAE[1])
        hline(img, sx, sx + 3, deck_y + 16, ALGAE[0])
    # shelter
    sx0, sw = w // 2 - 26, 52
    for cxp in (sx0 + 3, sx0 + sw - 6):
        _column(img, cxp, deck_y - 24, 4, 24, MARBLE)
    rect(img, sx0 + 1, deck_y - 30, sw - 2, 6, MARBLE[2])
    _cornice(img, sx0 + 1, deck_y - 31, sw - 2, MARBLE, proj=2)
    _velmare_roof(img, sx0 - 3, deck_y - 42, sw + 6, 12, ROOF_TERRA,
                  seed=seed, ridge_frac=0.8)
    _stucco(img, sx0 + 8, deck_y - 24, sw - 16, 12, CREAM, seed=seed + 7)
    T.sign_board(img, w // 2 - 8, deck_y - 22, 16, 9)
    _string_course(img, sx0 + 8, deck_y - 13, sw - 16, MARBLE)
    for bxp in range(sx0 + 10, sx0 + sw - 12, 6):       # bench along the back
        rect(img, bxp, deck_y - 8, 5, 3, WOOD[2])
        hline(img, bxp, bxp + 4, deck_y - 8, WOOD[4])
    _lantern(img, sx0 + 1, deck_y - 22)
    _lantern(img, sx0 + sw - 8, deck_y - 22)
    # mooring poles
    for (px_, ytop) in ((2, deck_y - 26), (w - 6, deck_y - 30),
                        (18, deck_y - 18), (w - 24, deck_y - 20)):
        _mooring_pole(img, px_, ytop, h - 5, w=4)
    _gondola(img, 8, h - 13)
    _gondola(img, w - 32, h - 10)
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 2)
    return img


def warehouse(w=112, h=112, *, seed=43, wall=OCHRE, roof=ROOF_CLAY, hoist=True,
              doors=2, banner_ramp=None):
    """Fondaco: broad goods store, water arches below, loading hoist above."""
    img = canvas(w, h)
    bx, bw = 4, w - 8
    wall_bot = h - 4
    body_top = 20
    _stucco(img, bx, body_top, bw, wall_bot - body_top, wall, seed=seed,
            quoins=True)
    ground_h = 34
    _arcade(img, bx + 2, wall_bot - 3 - ground_h, bw - 4, ground_h, doors + 1,
            kind="round", glow=True, water=True, seed=seed, pier=6)
    _string_course(img, bx, wall_bot - 3 - ground_h - 3, bw, MARBLE)
    mid_top = body_top + 16
    n = doors + 2
    step = (bw - 10) // n
    for i in range(n):
        _vwindow(img, bx + 5 + i * step + (step - 9) // 2, mid_top, 9,
                 wall_bot - 3 - ground_h - 8 - mid_top, kind="round",
                 lit=(i % 2 == 1), seed=seed + i, grille=True)
    for i in range(n):
        _vwindow(img, bx + 5 + i * step + (step - 7) // 2, body_top + 4, 7, 9,
                 kind="flat", lit=False, seed=seed + 20 + i, grille=True)
    _cornice(img, bx, body_top - 2, bw, MARBLE, proj=2)
    _velmare_roof(img, 0, 0, w, body_top - 1, roof, seed=seed + 2,
                  ridge_frac=0.82)
    shade_band(img, bx, body_top, bw, 3, strength=2)
    if hoist:
        hx = w // 2
        rect(img, hx - 8, body_top - 8, 16, 8, WOOD[2])
        hline(img, hx - 8, hx + 7, body_top - 8, WOOD[4])
        for k in range(9):                                    # jib beam
            px(img, hx + 6 + k, body_top - 6 - k // 2, WOOD[1])
            px(img, hx + 6 + k, body_top - 5 - k // 2, WOOD[3])
        vline(img, hx + 14, body_top - 10, body_top + 12, IRON[2])
        rect(img, hx + 12, body_top + 12, 5, 5, WOOD[2])
        hline(img, hx + 12, hx + 16, body_top + 12, WOOD[4])
    if banner_ramp:
        T.banner(img, bx + 6, mid_top - 2, 8, 24, banner_ramp, GOLD[3])
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    _venetian_chimney(img, int(w * 0.2), 0, body_top - 3, seed=seed)
    outline(img)
    _mooring_pole(img, 1, wall_bot - 30, wall_bot)
    _mooring_pole(img, w - 4, wall_bot - 26, wall_bot)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 4)
    return img


def fish_market(w=128, h=96, seed=47):
    """Open loggia hall: gothic arches, striped awnings, hanging catch."""
    img = canvas(w, h)
    bx, bw = 5, w - 10
    wall_bot = h - 4
    body_top = 26
    _stucco(img, bx, body_top, bw, 22, TERRA, seed=seed, quoins=True)
    # open hall below the upper storey: columns carrying pointed arches
    hall_top = body_top + 22
    _stucco(img, bx, hall_top, bw, wall_bot - 3 - hall_top, TERRA, seed=seed + 1,
            edges=False)
    _arcade(img, bx + 1, hall_top + 4, bw - 2, wall_bot - 4 - hall_top, 5,
            kind="point", columns=True, glow=True, seed=seed, pier=6)
    for i in range(5):
        _vwindow(img, bx + 7 + i * ((bw - 14) // 5), body_top + 5, 7, 12,
                 kind="ogee", lit=(i % 2 == 0), seed=seed + i)
    _string_course(img, bx, hall_top, bw, MARBLE)
    _cornice(img, bx, body_top - 2, bw, MARBLE, proj=2)
    _velmare_roof(img, 0, 0, w, body_top - 1, ROOF_TERRA, seed=seed + 2,
                  ridge_frac=0.8)
    shade_band(img, bx, body_top, bw, 3, strength=2)
    T.awning(img, bx + 3, hall_top + 3, bw - 6, 7, ROOF_GREEN, MARBLE)
    for i in range(6):                                        # hanging fish
        fx = bx + 10 + i * ((bw - 18) // 6)
        vline(img, fx, hall_top + 10, hall_top + 13, IRON[2])
        for k in range(5):
            hline(img, fx - 1, fx + 1, hall_top + 14 + k,
                  MARBLE[3] if k % 2 else STONE_GREY[3])
        px(img, fx, hall_top + 19, STONE_GREY[1])
    for i in range(3):                                        # crates on the quay
        cx0 = bx + 6 + i * (bw // 3)
        rect(img, cx0, wall_bot - 12, 10, 9, WOOD[2])
        hline(img, cx0, cx0 + 9, wall_bot - 12, WOOD[4])
        hline(img, cx0, cx0 + 9, wall_bot - 4, WOOD[0])
        vline(img, cx0 + 4, wall_bot - 12, wall_bot - 4, WOOD[1])
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 3)
    return img


def water_gate(w=104, h=112, seed=53):
    """Guarded canal entrance: twin turrets, portcullis, chained arch."""
    img = canvas(w, h)
    wall_bot = h - 4
    for tx in (3, w - 25):
        _ashlar(img, tx, 18, 22, wall_bot - 18, MARBLE, seed=seed + tx, bw=9,
                bh=5)
        _cornice(img, tx, 16, 22, MARBLE, proj=2)
        _merlons(img, tx + 1, 7, 20, MARBLE, unit=6, gap=3)
        for yy in (34, 56):
            _vwindow(img, tx + 8, yy, 7, 11, kind="point", lit=(yy == 34),
                     seed=seed + yy, grille=True)
        _waterline(img, tx, wall_bot - 3, 22, seed=seed + tx)
    cx0, cw = 24, w - 48
    _ashlar(img, cx0, 30, cw, wall_bot - 30, MARBLE, seed=seed, bw=11, bh=6)
    aw = (cw - 10) | 1
    ax = cx0 + (cw - aw) // 2
    _arch_opening(img, ax, 46, aw, wall_bot - 46 - 1, kind="round",
                  water=True, seed=seed, ring_t=3)
    for gx in range(ax + 2, ax + aw - 1, 4):                   # portcullis
        vline(img, gx, 52, wall_bot - 14, IRON[2])
        vline(img, gx + 1, 52, wall_bot - 14, IRON[1])
    for gy in range(54, wall_bot - 14, 8):
        hline(img, ax + 1, ax + aw - 2, gy, IRON[3])
    _lion_panel(img, w // 2 - 13, 16, 26, 12)
    _cornice(img, cx0, 28, cw, MARBLE, proj=2)
    _merlons(img, cx0 + 2, 4, cw - 4, MARBLE, unit=7, gap=4)
    _waterline(img, cx0, wall_bot - 3, cw, seed=seed + 2)
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 5)
    return img


# ---------------------------------------------------------------------------
# Roster
# ---------------------------------------------------------------------------

RED_CLOTH = ROOF_RED
GRN_CLOTH = ROOF_GREEN


def _roster():
    """(filename, size, factory, role, kind) for every Velmare structure."""
    R = []

    def add(name, size, fn, role, kind):
        R.append((name, size, fn, role, kind))

    # ---- canal houses ----------------------------------------------------
    houses = [
        ("a", (56, 116), CREAM, ROOF_TERRA, dict(seed=101, head="ogee",
         storeys=3, win=2, chimneys=1, poles=((1, 82, 112),))),
        ("b", (52, 108), OCHRE, ROOF_CLAY, dict(seed=113, head="round",
         storeys=3, win=2, quoins=True, cloth=RED_CLOTH)),
        ("c", (60, 124), ROSE, ROOF_TERRA, dict(seed=127, head="ogee",
         storeys=4, win=2, balcony=(1, 2), terrace=True, chimneys=2)),
        ("d", (48, 100), SEAGREEN, ROOF_CLAY, dict(seed=131, head="round",
         storeys=3, win=1, balcony=(), lanterns=((3, 6),))),
        ("e", (64, 120), SAND, ROOF_TERRA, dict(seed=137, head="ogee",
         storeys=3, win=3, shop=True, sign=True, cloth=GRN_CLOTH)),
        ("f", (52, 112), TERRA, ROOF_CLAY, dict(seed=139, head="point",
         storeys=3, win=2, arch_kind="point", quoins=True,
         poles=((48, 78, 108),))),
        ("g", (58, 104), APRICOT, ROOF_TERRA, dict(seed=149, head="round",
         storeys=2, win=3, chimneys=2, terrace=True, flat_top=True)),
        ("h", (54, 128), PEACH, ROOF_CLAY, dict(seed=151, head="ogee",
         storeys=4, win=2, balcony=(1,), chimneys=1, cloth=RED_CLOTH)),
    ]
    for suffix, (w, h), wall, roof, kw in houses:
        add("vel_canal_house_%s" % suffix, (w, h),
            (lambda w=w, h=h, wall=wall, roof=roof, kw=kw:
             canal_house(w, h, wall, roof, **kw)),
            "house", "narrow canal-front town house")

    # ---- palazzos --------------------------------------------------------
    pal = [
        ("a", (96, 140), CREAM, dict(seed=201, arches=3, loggia=4, storeys=3,
         cloth=RED_CLOTH, crest=True)),
        ("b", (88, 132), ROSE, dict(seed=211, arches=3, loggia=4, storeys=3,
         head="ogee", terrace=True)),
        ("c", (104, 148), OCHRE, dict(seed=223, arches=4, loggia=5, storeys=4,
         cloth=GRN_CLOTH, banner_ramp=ROOF_BLUE_V)),
        ("d", (92, 128), SEAGREEN, dict(seed=227, arches=3, loggia=4,
         storeys=3, head="point")),
        ("e", (112, 152), None, dict(seed=229, arches=4, loggia=6, storeys=4,
         marble_face=True, crest=True, cloth=RED_CLOTH)),
        ("f", (84, 124), APRICOT, dict(seed=233, arches=2, loggia=3,
         storeys=3, terrace=True, chimneys=1)),
    ]
    for suffix, (w, h), wall, kw in pal:
        add("vel_palazzo_%s" % suffix, (w, h),
            (lambda w=w, h=h, wall=wall, kw=kw:
             palazzo(w, h, wall or CREAM, **kw)),
            "palazzo", "grand canal palace with piano nobile loggia")

    # ---- landmarks -------------------------------------------------------
    add("vel_doge_palace", (192, 168), lambda: doge_palace(), "landmark",
        "the Doge's palace, seat of the Serene Council")
    add("vel_basilica", (168, 152), lambda: basilica(), "landmark",
        "domed golden basilica on the great plaza")
    add("vel_campanile", (52, 192), lambda: campanile(), "landmark",
        "brick bell tower with verdigris spire")
    add("vel_customs_house", (144, 104), lambda: customs_house(), "landmark",
        "sea customs hall with the golden globe turret")
    add("vel_arsenal_gate", (144, 124), lambda: arsenal_gate(), "landmark",
        "fortified arsenal water gate")
    add("vel_clocktower", (88, 152), lambda: clocktower(), "landmark",
        "zodiac clock tower over a passage arch")

    # ---- bridges ---------------------------------------------------------
    add("vel_bridge_small", (80, 56),
        lambda: bridge(80, 56, seed=301, rise=0.58, parapet="solid",
                       lamps=False, spring=0.22),
        "bridge", "plain stone footbridge")
    add("vel_bridge_arch", (104, 72),
        lambda: bridge(104, 72, seed=307, rise=0.62, parapet="baluster",
                       spring=0.20),
        "bridge", "balustraded marble arch bridge")
    add("vel_bridge_grand", (168, 96),
        lambda: bridge(168, 96, seed=311, rise=0.60, parapet="baluster",
                       shops=True, spring=0.14),
        "bridge", "grand bridge lined with arcaded shops")
    add("vel_bridge_covered", (120, 96),
        lambda: bridge(120, 96, seed=313, rise=0.52, parapet="solid",
                       covered=True, steps=False, lamps=False),
        "bridge", "enclosed bridge of sighs")

    # ---- arcades & civic -------------------------------------------------
    arcs = [
        ("a", (96, 88), CREAM, dict(seed=401, arches=4, storeys=2,
         head="round")),
        ("b", (96, 88), SAND, dict(seed=409, arches=5, storeys=2, head="point",
         marble_face=False)),
        ("c", (112, 96), OCHRE, dict(seed=419, arches=5, storeys=2,
         head="round", marble_face=False, cloth=RED_CLOTH)),
        ("d", (112, 96), ROSE, dict(seed=421, arches=6, storeys=2,
         head="point", marble_face=False, terrace=True)),
    ]
    for suffix, (w, h), wall, kw in arcs:
        add("vel_arcade_%s" % suffix, (w, h),
            (lambda w=w, h=h, wall=wall, kw=kw:
             civic_block(w, h, wall, **kw)),
            "civic", "arcaded plaza range")
    add("vel_loggia", (128, 88),
        lambda: civic_block(128, 88, MARBLE, seed=431, arches=7, storeys=2,
                            head="round", marble_face=True, pediment=True,
                            flag=ROOF_RED),
        "civic", "open marble loggia on the piazza")
    add("vel_council_hall", (152, 128),
        lambda: civic_block(152, 128, MARBLE, seed=439, arches=7, storeys=3,
                            head="point", marble_face=True, lion=True,
                            cloth=RED_CLOTH, flag=ROOF_BLUE_V),
        "civic", "hall of the Serene Council")
    add("vel_courthouse", (128, 116),
        lambda: civic_block(128, 116, MARBLE, seed=443, arches=5, storeys=3,
                            head="round", marble_face=True, merlons=True,
                            lion=True),
        "civic", "courthouse with fishtail merlons")

    # ---- trade -----------------------------------------------------------
    guilds = [
        ("a", (72, 116), OCHRE, dict(seed=501, storeys=3, win=2, shop=True,
         sign=True, base="dry", cloth=RED_CLOTH)),
        ("b", (68, 112), SEAGREEN, dict(seed=509, storeys=3, win=2, shop=True,
         sign=True, quoins=True)),
        ("c", (76, 120), TERRA, dict(seed=521, storeys=3, win=3, shop=True,
         sign=True, terrace=True, banner_ramp=ROOF_GREEN)),
        ("d", (64, 108), CREAM, dict(seed=523, storeys=3, win=2, shop=True,
         sign=True, base="dry")),
        ("e", (80, 124), ROSE, dict(seed=541, storeys=4, win=2, shop=True,
         sign=True, cloth=GRN_CLOTH, chimneys=2)),
    ]
    for suffix, (w, h), wall, kw in guilds:
        add("vel_guild_house_%s" % suffix, (w, h),
            (lambda w=w, h=h, wall=wall, kw=kw:
             canal_house(w, h, wall, ROOF_TERRA, **kw)),
            "trade", "merchant guild house with a shop arcade")
    add("vel_glassworks", (96, 112), lambda: glassworks(), "trade",
        "glass furnace with kiln chimneys")
    add("vel_mask_shop", (64, 108),
        lambda: canal_house(64, 108, PEACH, ROOF_CLAY, seed=547, storeys=3,
                            win=2, shop=True, sign=True, base="dry",
                            cloth=RED_CLOTH, lanterns=((4, 4), (52, 4))),
        "trade", "carnival mask maker's shop")
    add("vel_silk_house", (76, 120),
        lambda: canal_house(76, 120, ROSE, ROOF_TERRA, seed=557, storeys=4,
                            win=2, shop=True, sign=True, cloth=GRN_CLOTH,
                            banner_ramp=ROOF_RED),
        "trade", "silk merchant's house with dyed bolts on show")
    add("vel_spice_house", (72, 112),
        lambda: canal_house(72, 112, OCHRE, ROOF_CLAY, seed=563, storeys=3,
                            win=3, shop=True, sign=True, quoins=True,
                            chimneys=2),
        "trade", "spice importer over a canal loading arch")
    add("vel_bank", (96, 116),
        lambda: civic_block(96, 116, MARBLE, seed=569, arches=3, storeys=3,
                            head="round", marble_face=True, pediment=True,
                            lion=False),
        "trade", "banco with a columned marble front")

    # ---- water infrastructure -------------------------------------------
    add("vel_boathouse", (112, 104), lambda: boathouse(), "water",
        "gondola boathouse with a full-height water arch")
    add("vel_gondola_dock", (112, 80), lambda: gondola_dock(), "water",
        "pontoon dock, ferry shelter and moored gondolas")
    add("vel_warehouse_a", (112, 112),
        lambda: warehouse(112, 112, seed=571, wall=OCHRE, roof=ROOF_CLAY,
                          doors=2, banner_ramp=ROOF_BLUE_V),
        "water", "fondaco goods warehouse with loading hoist")
    add("vel_warehouse_b", (128, 104),
        lambda: warehouse(128, 104, seed=577, wall=SAND, roof=ROOF_TERRA,
                          doors=3, hoist=False),
        "water", "wide canal-side warehouse")
    add("vel_fish_market", (128, 96), lambda: fish_market(), "water",
        "open gothic fish market loggia")
    add("vel_water_gate", (104, 112), lambda: water_gate(), "water",
        "portcullised canal gate between turrets")

    # ---- residential fill ------------------------------------------------
    add("vel_villa_a", (88, 104),
        lambda: canal_house(88, 104, CREAM, ROOF_TERRA, seed=601, storeys=2,
                            win=3, base="dry", quoins=True, chimneys=2,
                            cloth=RED_CLOTH),
        "fill", "low garden villa on a paved campo")
    add("vel_villa_b", (80, 100),
        lambda: canal_house(80, 100, SEAGREEN, ROOF_CLAY, seed=607,
                            storeys=2, win=3, base="dry", terrace=True,
                            flat_top=True),
        "fill", "flat-roofed villa with a roof terrace")
    add("vel_villa_c", (84, 108),
        lambda: canal_house(84, 108, APRICOT, ROOF_TERRA, seed=613,
                            storeys=3, win=3, base="dry", chimneys=2),
        "fill", "three-storey villa off the canal")
    add("vel_tenement_a", (72, 136),
        lambda: canal_house(72, 136, SAND, ROOF_CLAY, seed=617, storeys=5,
                            win=3, balcony=(1, 2), chimneys=2),
        "fill", "tall stacked tenement over the water")
    add("vel_tenement_b", (68, 132),
        lambda: canal_house(68, 132, TERRA, ROOF_TERRA, seed=619, storeys=5,
                            win=2, balcony=(1, 3), quoins=True, terrace=True),
        "fill", "narrow tenement with an altana")
    return R


def glassworks(w=96, h=112, seed=587):
    """Murano furnace: brick kiln stacks, glowing mouth, a shop below."""
    img = canvas(w, h)
    bx, bw = 4, w - 8
    wall_bot = h - 4
    body_top = 30
    _stucco(img, bx, body_top, bw, wall_bot - body_top, SAND, seed=seed,
            quoins=True)
    # furnace hall: a wide glowing arch
    aw = (bw - 34) | 1
    ax = bx + 6
    fh = 30
    _arch_opening(img, ax, wall_bot - 4 - fh, aw, fh, kind="round", seed=seed,
                  ring_t=2)
    fy = wall_bot - 4 - fh
    # the furnace itself: a squat brick kiln inside the dark hall
    kx, kw2, kh = ax + (aw - 21) // 2, 21, 18
    ky = wall_bot - 6 - kh
    T.brick_wall(img, kx, ky, kw2, kh, BRICK_V, seed=seed + 4, bw=6, bh=3)
    mouth, mcx, _ = _opening_mask(kx + 5, ky + 5, 11, kh - 6, "round")
    for (x, y) in mouth:
        d = abs(x - mcx) / 5.5
        v = (y - (ky + 5)) / float(max(1, kh - 6))
        e = d * d + (1 - v) * 0.55
        px(img, x, y, T.FIRE[4] if e < 0.42 else
           (T.FIRE[3] if e < 0.78 else (T.FIRE[2] if e < 1.1 else T.FIRE[1])))
    for (bxp, byp) in sorted(_dilate(mouth, 1) - mouth):
        px(img, bxp, byp, T.FIRE[0])
    for k in range(6):                                        # glow spill
        hline(img, kx - 3 - k, kx + kw2 + 2 + k, wall_bot - 6 + 0,
              T.FIRE[1] if k else T.FIRE[2])
        break
    for sx in (ax + 3, ax + aw - 6):                          # workers
        rect(img, sx, wall_bot - 16, 3, 10, VOID[0])
        px(img, sx + 1, wall_bot - 17, VOID[1])
    for k in range(5):                                        # blowpipe
        px(img, ax + 7 + k, wall_bot - 13, IRON[2])
    px(img, ax + 12, wall_bot - 13, T.FIRE[4])
    # shop counter side
    sx = ax + aw + 5
    _arch_opening(img, sx, wall_bot - 4 - 26, 15, 26, kind="round", glow=True,
                  seed=seed + 1)
    T.awning(img, sx - 3, wall_bot - 4 - 30, 21, 7, ROOF_GREEN, MARBLE)
    _string_course(img, bx, wall_bot - 4 - fh - 5, bw, MARBLE)
    for i in range(3):
        _vwindow(img, bx + 8 + i * ((bw - 16) // 3), body_top + 5, 9, 18,
                 kind="round", lit=(i != 1), seed=seed + i)
    _cornice(img, bx, body_top - 2, bw, MARBLE, proj=2)
    _velmare_roof(img, 0, 0, w, body_top - 1, ROOF_CLAY, seed=seed + 2,
                  ridge_frac=0.78)
    shade_band(img, bx, body_top, bw, 3, strength=2)
    for i, cxk in enumerate((int(w * 0.18), int(w * 0.5), int(w * 0.8))):
        _venetian_chimney(img, cxk, 0, body_top - 2 + (0 if i != 1 else -4),
                          seed=seed + i, shaft=6)
        px(img, cxk + 2, 0, T.FIRE[3])
    # glass wares on a rack
    for i in range(4):
        gx = sx + 1 + i * 4
        px(img, gx, wall_bot - 22, VERDIGRIS[4])
        px(img, gx, wall_bot - 21, VERDIGRIS[3])
        px(img, gx + 1, wall_bot - 21, VERDIGRIS[2])
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 3)
    return img


# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------

def main():
    entries = []
    for name, size, fn, role, kind in _roster():
        img = fn()
        assert img.size == tuple(size), \
            "%s: built %s, roster says %s" % (name, img.size, tuple(size))
        save(img, name + ".png", expect_size=size)
        entries.append({"file": name + ".png", "w": size[0], "h": size[1],
                        "kind": kind, "role": role})
    path = os.path.join(os.path.dirname(__file__), "manifest_velmare.json")
    with open(path, "w") as fh:
        json.dump(entries, fh, indent=2)
        fh.write("\n")
    print("\n%d structures -> %s" % (len(entries), path))


if __name__ == "__main__":
    main()
