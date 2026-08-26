"""Velmare, the Serene City — Venice-inspired capital built on the water.

Drawn in the SAME camera and the same rendering language as the village,
the city and Hohenfels:

  * the roof RIDGE RUNS FRONT-TO-BACK, so the camera sees two roof planes
    meeting along a vertical ridge and the near end closing in a gable that
    points up at the viewer.  The roof silhouette is a hexagon — short far
    eave along the top, sides flaring with perspective, chevron bottom edge
    where the gable projects forward (``_ridge_roof``).  Wide buildings get
    a ROW of such bays, never one slab.
  * roofs are chunky, individually readable tiles laid in staggered courses
    with real tone variation; curved forms (domes, spires) keep their volume
    shading and take the same courses through ``_tile_seams``.
  * the palette is muted and desaturated, and outlines are SOFT_OUTLINE
    (#2e261e), a warm dark brown — never pure black.

What stays unmistakably Venetian is MATERIAL and PLAN, not camera: warm
terracotta pantiles rather than grey slate, stucco in muted creams, ochres,
rose and sea-greens, dressed marble trim, water-level arcades and arched
doorways that the lagoon comes straight into, ogee lights, corbelled
balconies, altane, bell-mouth chimney pots and green-stained waterlines.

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
    MARBLE, IRON, WATER, WOOD, WOOD_PALE, STONE_GREY, ROOF_GREEN,
    GLASS, GLASS_DARK, GLASS_LIT, canvas, px, rect, hline, vline,
    drop_shadow, shade_band, slate_field, save,
)

OUTLINE = T.SOFT_OUTLINE          # warm dark brown; the whole city uses it


def outline(img, color=OUTLINE):
    """Every structure in Velmare outlines in the soft warm brown."""
    T.outline(img, color)

# ---------------------------------------------------------------------------
# Velmare palette — warm lagoon stucco, all 5-step darkest -> lightest
# ---------------------------------------------------------------------------


# --- stucco: the muted lagoon washes.  Every one of these sits inside the
# reference village's narrow tonal band, so a Velmare street and a village
# street read as the same game lit by the same sun.
CREAM = [(140, 128, 108, 255), (170, 158, 136, 255), (200, 188, 164, 255),
         (220, 210, 188, 255), (234, 226, 208, 255)]
OCHRE = [(120, 96, 60, 255), (150, 124, 82, 255), (182, 154, 106, 255),
         (206, 182, 136, 255), (226, 206, 168, 255)]
ROSE = [(114, 86, 82, 255), (144, 112, 106, 255), (176, 142, 134, 255),
        (200, 170, 160, 255), (220, 196, 188, 255)]
TERRA = [(112, 74, 54, 255), (142, 100, 74, 255), (172, 126, 96, 255),
         (198, 154, 122, 255), (220, 184, 154, 255)]
SEAGREEN = [(64, 90, 84, 255), (90, 116, 106, 255), (118, 144, 132, 255),
            (150, 174, 160, 255), (184, 202, 188, 255)]
SAND = [(126, 112, 84, 255), (156, 142, 112, 255), (186, 172, 140, 255),
        (210, 198, 168, 255), (230, 220, 196, 255)]
APRICOT = [(130, 96, 68, 255), (160, 124, 90, 255), (192, 154, 116, 255),
           (214, 182, 146, 255), (232, 208, 180, 255)]
PEACH = [(132, 100, 84, 255), (162, 128, 108, 255), (192, 158, 136, 255),
         (214, 186, 164, 255), (232, 210, 192, 255)]

# --- pantiles.  Warm clay rather than the village's grey slate, but pulled
# into the same value range: nothing here is brighter than SLATE's highlight.
ROOF_TERRA = [(88, 56, 44, 255), (118, 78, 58, 255), (152, 106, 78, 255),
              (180, 134, 102, 255), (204, 164, 132, 255)]
ROOF_CLAY = [(92, 64, 46, 255), (124, 90, 62, 255), (158, 120, 86, 255),
             (186, 148, 112, 255), (208, 176, 142, 255)]
ROOF_UMBER = [(74, 60, 50, 255), (100, 82, 68, 255), (130, 110, 92, 255),
              (156, 136, 114, 255), (180, 160, 138, 255)]
ROOF_ROSA = [(94, 64, 58, 255), (124, 88, 78, 255), (158, 116, 102, 255),
             (186, 144, 126, 255), (208, 172, 154, 255)]
ROOF_BLUE_V = [(38, 48, 70, 255), (52, 66, 94, 255), (72, 90, 122, 255),
               (96, 116, 150, 255), (124, 146, 178, 255)]
VERDIGRIS = [(34, 68, 60, 255), (48, 92, 78, 255), (68, 120, 100, 255),
             (94, 148, 122, 255), (126, 178, 150, 255)]
BRICK_V = [(76, 48, 42, 255), (100, 64, 52, 255), (128, 86, 68, 255),
           (152, 110, 88, 255), (176, 138, 114, 255)]

# Gold, dulled to a gilt so the landmarks read rich rather than gaudy.
GOLD = [(96, 64, 26, 255), (132, 92, 38, 255), (168, 124, 54, 255),
        (200, 160, 92, 255), (226, 196, 140, 255)]
# Cloth accents — the most saturated things in the city, and deliberately so.
ROOF_RED = [(74, 34, 32, 255), (104, 46, 40, 255), (140, 64, 52, 255),
            (170, 94, 74, 255), (198, 130, 104, 255)]

ALGAE = [(38, 52, 44, 255), (52, 72, 56, 255), (68, 92, 70, 255)]
WET = (68, 70, 68, 255)
VOID = [(32, 26, 24, 255), (46, 38, 34, 255), (62, 50, 44, 255),
        (80, 64, 54, 255)]
LAMP = [(118, 78, 40, 255), (162, 112, 52, 255), (206, 154, 76, 255),
        (234, 196, 126, 255)]

# Venetian chimney pots are plastered white over a brick shaft, which is
# exactly what makes them read against a warm roof at 1x.
POT = [(122, 110, 96, 255), (154, 142, 126, 255), (188, 176, 158, 255),
       (214, 204, 186, 255), (236, 228, 212, 255)]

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


def _venetian_chimney(img, x, y, h, ramp=BRICK_V, seed=0, shaft=5, pot=None):
    """Flared bell-mouth chimney pot — the Venetian skyline signature.

    Drawn ON the roof plane (like the reference village's stacks), so `y` is
    the top of the pot and `h` runs down into the tiles.  The pot is plastered
    pale over a brick shaft, which is what makes it read at 1x against a warm
    roof instead of vanishing into it.
    """
    x, y, h = int(x), int(y), int(h)
    pot = pot or POT
    rect(img, x, y + 6, shaft, h - 6, ramp[2])
    vline(img, x, y + 6, y + h - 1, ramp[3])
    vline(img, x + shaft - 1, y + 6, y + h - 1, ramp[0])
    for row in range(y + 9, y + h, 4):
        hline(img, x, x + shaft - 1, row, ramp[1])
        hline(img, x, x + shaft - 1, row - 1, ramp[3])
    for k, wd in enumerate((shaft + 2, shaft + 4, shaft + 4)):
        xx = x + (shaft - wd) // 2
        hline(img, xx, xx + wd - 1, y + 5 - k, pot[2])
        px(img, xx, y + 5 - k, pot[4])
        px(img, xx + wd - 1, y + 5 - k, pot[1])
    top_w = shaft + 4
    tx = x + (shaft - top_w) // 2
    hline(img, tx, tx + top_w - 1, y + 2, pot[3])
    hline(img, tx - 1, tx + top_w, y + 1, pot[4])
    hline(img, tx - 1, tx + top_w, y, pot[1])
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


# ---------------------------------------------------------------------------
# Ornament
# ---------------------------------------------------------------------------

def _quatrefoil(img, cx, cy, r=3, ramp=MARBLE):
    """Pierced marble roundel.

    Kept deliberately PALE: a fat dressed ring with a small pierced centre.
    Big dark lobes turn a row of these into a black band at 1x, which is the
    exact failure the loggia above had to be rescued from.
    """
    R = r + 2
    for dy in range(-R, R + 1):
        for dx in range(-R, R + 1):
            d = dx * dx + dy * dy
            if d <= R * R:
                edge = d >= (R - 1) ** 2
                c = ramp[1] if edge and (dx > 0 or dy > 0) else (
                    ramp[4] if dx + dy < 0 else ramp[3])
                px(img, cx + dx, cy + dy, c)
    lr = max(1, r - 2)
    for (ox, oy) in ((0, -r + 1), (0, r - 1), (-r + 1, 0), (r - 1, 0)):
        for dy in range(-lr, lr + 1):
            for dx in range(-lr, lr + 1):
                if dx * dx + dy * dy <= lr * lr:
                    px(img, cx + ox + dx, cy + oy + dy, VOID[1])
    px(img, cx, cy, VOID[1])
    px(img, cx - 1, cy - 1, ramp[4])


def _balustrade_row(img, x, y, w, ramp=MARBLE, h=8):
    """Open baluster parapet — the turret gallery / terrace rail."""
    x, y, w = int(x), int(y), int(w)
    hline(img, x, x + w - 1, y, ramp[4])
    hline(img, x, x + w - 1, y + 1, ramp[2])
    for bx in range(x + 1, x + w - 1, 4):
        vline(img, bx, y + 2, y + h - 3, ramp[3])
        vline(img, bx + 1, y + 2, y + h - 3, ramp[1])
    hline(img, x, x + w - 1, y + h - 2, ramp[3])
    hline(img, x, x + w - 1, y + h - 1, ramp[1])


def _oculus(img, cx, cy, r=4, ramp=MARBLE, lit=False):
    """Small round gable light: dressed marble ring over dark glass."""
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d = dx * dx + dy * dy
            if d <= r * r:
                px(img, cx + dx, cy + dy,
                   ramp[4] if dx + dy < 0 else (ramp[1] if d >= (r - 1) ** 2
                                                else ramp[3]))
    g = GLASS_LIT if lit else GLASS
    gd = (196, 150, 74, 255) if lit else GLASS_DARK
    ri = r - 1
    for dy in range(-ri, ri + 1):
        for dx in range(-ri, ri + 1):
            if dx * dx + dy * dy <= ri * ri:
                px(img, cx + dx, cy + dy, gd if (dy + ri) % 3 == 0 else g)
    vline(img, cx, cy - ri, cy + ri, ramp[2])
    hline(img, cx - ri, cx + ri, cy, ramp[2])
    px(img, cx, cy, ramp[4])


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
    """Lead-sheathed dome: curvature shading MODULATED by laid tile courses,
    so it keeps its volume and still reads as the same material as the roofs.
    A dome is never forced into gable form — it just takes the same tiles."""
    H = int(R * 1.28)
    top = base_y - H
    pts = []
    for k in range(H):
        t = (k + 1) / float(H)
        half = R * math.sqrt(max(0.0, 1 - (1 - t) ** 2))
        half *= (1 + 0.10 * math.sin(math.pi * t))
        hw = int(round(min(half, R)))
        span = max(1, 2 * hw)
        for x in range(cx - hw, cx + hw + 1):
            rel = (x - (cx - hw)) / float(span)
            c = (ramp[4] if rel < 0.22 else ramp[3] if rel < 0.42 else
                 ramp[2] if rel < 0.70 else ramp[1] if rel < 0.88 else ramp[0])
            if k < 2:
                c = ramp[4]
            px(img, x, top + k, c)
            pts.append((x, top + k))
        px(img, cx - hw, top + k, ramp[0])
        px(img, cx + hw, top + k, ramp[0])
    _tile_seams(img, pts, tw=5, th=4, seed=seed, dark=0.78, light=1.10)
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
# THE ROOF LANGUAGE — ridge toward the camera, chunky pantiles
# ---------------------------------------------------------------------------
# One camera for the whole game.  A Velmare roof is the same hexagon as a
# village roof: short far eave along the top, sides flaring with perspective,
# and a chevron bottom edge where the near gable projects at the viewer.  Only
# the material changes — warm clay pantile instead of grey slate.

TILE_W, TILE_H = 7, 5             # the reference course size, city-wide
PITCH = 0.74                      # roof height as a share of ONE bay's width


def _tile_seams(img, pts, tw=6, th=4, seed=0, dark=0.66, light=1.16):
    """Overlay staggered tile courses on an ALREADY-shaded surface.

    ``slate_field`` paints flat tiles; this modulates what is there instead,
    so a dome or a spire keeps its curvature and still reads as laid tile.
    """
    for (x, y) in pts:
        if not (0 <= x < img.width and 0 <= y < img.height):
            continue
        r, g, b, a = img.getpixel((x, y))
        if a < 200:
            continue
        row = y // th
        off = (tw // 2) if row % 2 else 0
        k = (x + off) // tw
        if (x + off) % tw == 0 or y % th == th - 1:
            f = dark
        elif y % th == 0:
            f = light
        else:
            f = 1.0 + 0.055 * (((k * 7 + row * 13 + seed) % 5) - 2)
        img.putpixel((x, y), (min(255, int(r * f)), min(255, int(g * f)),
                              min(255, int(b * f)), 255))


def _bay_list(w, n, span=0.96, centre=None):
    """`n` evenly spaced gable bays filling `span` of the canvas width."""
    centre = w / 2.0 if centre is None else centre
    total = w * span
    bw = total / float(n)
    return [(centre - total / 2.0 + (i + 0.5) * bw, bw / 2.0)
            for i in range(n)]


def _roof_height(bays, pitch=PITCH, lo=22, hi=48):
    """Roof height follows ONE BAY's width, so a wide hall gets a row of
    normal-sized gables instead of one enormous slab."""
    bay_w = 2.0 * min(hw for _, hw in bays)
    return max(lo, min(hi, int(round(bay_w * pitch))))


def _ridge_roof(img, y0, roof_h, bays, ramp, seed=0, rise=None,
                top_shrink=0.82, tw=TILE_W, th=TILE_H, dim=0.84, gilt=None):
    """Ridge-toward-camera roof over one or more gabled bays.

    ``bays`` is [(centre_x, half_width_at_the_near_eave), ...].  Returns
    (apex_y, rise) — the row the gable walls hang from.
    """
    roof_h = int(roof_h)
    rise = int(roof_h * 0.34) if rise is None else int(rise)
    left_e = min(c - hw for c, hw in bays)
    right_e = max(c + hw for c, hw in bays)
    mid = (left_e + right_e) / 2.0
    apex = y0 + roof_h - 1 - rise

    lpts, rpts = [], []
    ridges = [[] for _ in bays]
    bottom = {}
    edge = []
    for row in range(roof_h):
        t = row / float(max(1, roof_h - 1))
        s = top_shrink + (1.0 - top_shrink) * t
        yy = y0 + row
        for bi, (c0, hw0) in enumerate(bays):
            c = mid + (c0 - mid) * s
            hw = max(1.0, hw0 * s)
            lo, hi = int(round(c - hw)), int(round(c + hw))
            first = last = None
            for x in range(lo, hi + 1):
                d = min(1.0, abs(x - c) / hw)
                if row > (roof_h - 1) - rise * (1.0 - d):
                    continue
                (lpts if x < c else rpts).append((x, yy))
                bottom[x] = max(bottom.get(x, -1), yy)
                if first is None:
                    first = x
                last = x
            if first is not None:
                edge.append((first, yy))
                edge.append((last, yy))
            if row <= roof_h - 1 - rise:
                ridges[bi].append((int(round(c)), yy))

    slate_field(img, lpts, ramp, seed=seed, tw=tw, th=th, dim=dim)
    slate_field(img, rpts, ramp, seed=seed + 1, tw=tw, th=th, dim=1.0)

    for (x, yy) in edge:                          # crisp verge
        px(img, x, yy, ramp[0])
    for x, yy in sorted(bottom.items()):          # eave lip along the chevron
        px(img, x, yy, ramp[0])
        px(img, x, yy - 1, ramp[1])
    for pts in ridges:                            # capping tiles on the ridge
        for i, (x, yy) in enumerate(pts):
            px(img, x, yy, ramp[0])
            px(img, x - 1, yy, ramp[3])
            if i % 4 == 1:
                px(img, x + 1, yy, ramp[1])
        if pts:
            px(img, pts[-1][0], pts[-1][1], ramp[4])
    if gilt:
        for pts in ridges:
            for i, (x, yy) in enumerate(pts):
                px(img, x, yy, gilt[2])
                px(img, x - 1, yy, gilt[4] if i < 4 else gilt[3])
    return apex, rise


def _gable_face(img, cx, apex, wall_y, rise, half_eave, body_half, ramp,
                seed=0, material="stucco", verge=None, quoin=False):
    """The wall filling the roof's chevron — the near gable end.

    This is the piece that makes the camera read: a triangle of wall pointing
    up at the viewer, tucked just inside the roof's overhang.
    """
    rng = random.Random(seed + 17)
    prev = prev2 = -1
    for y in range(apex, wall_y):
        d = (y - apex) / float(max(1, rise))
        half = int(min(body_half, d * half_eave * 0.94))
        if half <= 0:
            continue
        if material == "ashlar":
            row = (y - apex) // 5
            off = 5 if row % 2 else 0
            for x in range(cx - half, cx + half + 1):
                col = (x + off) // 11
                tone = ramp[[2, 2, 3, 2, 1][(col * 7 + row * 13 + seed) % 5]]
                if (y - apex) % 5 == 0:
                    tone = ramp[3]
                elif (x + off) % 11 == 0:
                    tone = ramp[1]
                px(img, x, y, tone)
        elif material == "brick":
            row = (y - apex) // 4
            off = 3 if row % 2 else 0
            for x in range(cx - half, cx + half + 1):
                col = (x + off) // 7
                tone = ramp[[2, 3, 2, 2, 1][(col * 5 + row * 11 + seed) % 5]]
                if (x + off) % 7 == 0 or (y - apex) % 4 == 3:
                    tone = ramp[1]
                px(img, x, y, tone)
        else:
            hline(img, cx - half, cx + half, y, ramp[2])
            for _ in range(max(1, half // 6)):
                px(img, rng.randint(cx - half, cx + half), y,
                   ramp[1] if rng.random() < 0.6 else ramp[3])
        # The roof throws a shadow onto the gable right under its chevron:
        # every pixel newly exposed as the triangle widens is in that shade.
        # Without it the gable melts into the facade and the camera dies.
        if prev >= 0:
            for k in range(prev + 1, min(half, prev + 4) + 1):   # deepest step
                px(img, cx - k, y, ramp[0])
                px(img, cx + k, y, ramp[0])
            for k in range(prev2 + 1, min(prev, prev2 + 4) + 1):  # one down
                px(img, cx - k, y, ramp[1])
                px(img, cx + k, y, ramp[1])
        prev2, prev = prev, half
        if verge is not None:                     # dressed raking cornice
            px(img, cx - half, y, verge[4])
            px(img, cx + half, y, verge[1])
            px(img, cx - half + 1, y, verge[3])
            px(img, cx + half - 1, y, verge[2])
        else:
            px(img, cx - half, y, ramp[0])
            px(img, cx + half, y, ramp[0])
            px(img, cx - half + 1, y, ramp[3])
            px(img, cx + half - 1, y, ramp[1])
        if y < apex + 3:
            hline(img, cx - half, cx + half, y, ramp[0])
    if quoin and verge is not None:               # marble corner blocks
        for i, y in enumerate(range(wall_y - 2, apex + 3, -6)):
            half = int(min(body_half,
                           ((y - apex) / float(max(1, rise))) * half_eave * 0.94))
            if half < 6:
                break
            wd = 4 if i % 2 == 0 else 3
            for bx in (cx - half + 1, cx + half - wd):
                rect(img, bx, y - 4, wd, 5, verge[3])
                hline(img, bx, bx + wd - 1, y - 4, verge[4])
                hline(img, bx, bx + wd - 1, y, verge[1])


def _spire_cap(img, cx, y0, y1, half_w, ramp, seed=0, eave=2, tw=6, th=4,
               tip=True, gilt=None):
    """Steep pointed cap: a pyramid shaded as a solid, then broken into the
    same laid courses as the roofs so it belongs to the same material."""
    y0, y1 = int(y0), int(y1)
    pts = []
    for yy in range(y0, y1 + 1):
        t = (yy - y0) / float(max(1, y1 - y0))
        hw = max(0, int(round(t * half_w)))
        span = max(1, 2 * hw)
        for xx in range(cx - hw, cx + hw + 1):
            rel = (xx - (cx - hw)) / float(span)
            c = (ramp[4] if rel < 0.24 else ramp[3] if rel < 0.44 else
                 ramp[2] if rel < 0.72 else ramp[1] if rel < 0.90 else ramp[0])
            px(img, xx, yy, c)
            pts.append((xx, yy))
    _tile_seams(img, pts, tw=tw, th=th, seed=seed)
    for yy in range(y0, y1 + 1):
        t = (yy - y0) / float(max(1, y1 - y0))
        hw = max(0, int(round(t * half_w)))
        px(img, cx - hw, yy, ramp[0])
        px(img, cx + hw, yy, ramp[0])
    for k in range(eave):
        hline(img, cx - half_w - eave + k, cx + half_w + eave - k, y1 + 1 + k,
              ramp[0] if k else ramp[1])
    if tip:
        g = gilt or GOLD
        vline(img, cx, y0 - 5, y0, g[2])
        px(img, cx, y0 - 6, g[4])
        px(img, cx - 1, y0 - 3, g[3])
        px(img, cx + 1, y0 - 3, g[3])


def _roof_band(img, cx, wall_y, half_eave, ramp, *, seed=0, bays=1,
               body_half=None, pitch=PITCH, roof_h=None, gable="stucco",
               gable_ramp=None, verge=None, gable_rise=0.34, top_shrink=0.80,
               roof_lo=18, roof_hi=46, tw=TILE_W, th=TILE_H, clamp_top=False):
    """Gable faces + ridge roof sitting on a body whose top row is `wall_y`.

    For structures that build their own facade rather than going through
    ``_shell`` — bridge galleries, dock shelters, turret caps.
    """
    bl = [(cx - half_eave + (i + 0.5) * (2.0 * half_eave / bays),
           half_eave / bays) for i in range(bays)]
    if roof_h is None:
        roof_h = _roof_height(bl, pitch, lo=roof_lo, hi=roof_hi)
    roof_h = int(roof_h)
    if clamp_top:                       # a roof that runs off the top of the
        roof_h = max(10, min(roof_h, wall_y + 2))   # canvas loses its ridge
    y0 = wall_y + 2 - roof_h
    rise = int(gable_rise * roof_h)
    apex = y0 + roof_h - 1 - rise
    bh = body_half if body_half is not None else half_eave * 0.92
    for i, (c0, hw0) in enumerate(bl):
        limit = int(hw0) - 1 if bays > 1 else min(int(hw0) - 1, int(bh))
        _gable_face(img, int(round(c0)), apex, wall_y, rise, hw0, limit,
                    gable_ramp or MARBLE, seed=seed + i * 13, material=gable,
                    verge=verge)
    _ridge_roof(img, y0, roof_h, bl, ramp, seed=seed + 5, rise=rise,
                top_shrink=top_shrink, tw=tw, th=th)
    return roof_h, apex, y0


def _altana(img, x, y, w, h, seed=0, ramp=WOOD):
    """Venetian roof terrace: a plank deck on posts, standing on the roof."""
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    deck = y + h - 3
    for sx in range(x + 2, x + w - 2, 7):                      # legs into tile
        vline(img, sx, deck + 3, deck + 6, ramp[0])
        vline(img, sx + 1, deck + 3, deck + 6, ramp[1])
    rect(img, x, deck, w, 3, ramp[2])
    hline(img, x, x + w - 1, deck, ramp[4])
    hline(img, x, x + w - 1, deck + 2, ramp[0])
    for sx in range(x, x + w, 4):
        vline(img, sx, deck, deck + 2, ramp[1])
    for sx in range(x + 1, x + w - 1, 3):                      # rail balusters
        vline(img, sx, y + 2, deck - 1, ramp[1])
        px(img, sx, y + 3, ramp[3])
    hline(img, x, x + w - 1, y, ramp[3])
    hline(img, x, x + w - 1, y + 1, ramp[0])
    for _ in range(max(1, w // 14)):                           # potted plants
        pxx = rng.randrange(x + 1, max(x + 2, x + w - 3))
        rect(img, pxx, deck - 3, 3, 3, TERRA[2])
        px(img, pxx + 1, deck - 4, (60, 110, 72, 255))
        px(img, pxx, deck - 5, (78, 132, 90, 255))
        px(img, pxx + 2, deck - 5, (46, 88, 58, 255))


# ---------------------------------------------------------------------------
# Composite: the Velmare house family
# ---------------------------------------------------------------------------
# Every one of these is the same shell — a ridge-toward-camera roof over a
# gable face over a facade — and differs only in what Venice hangs on it.

def _storey_split(total, n):
    """Ground floor tallest, upper floors slightly shorter going up."""
    if n == 1:
        return [total]
    weights = [1.30] + [1.0] * (n - 2) + [0.86]
    s = sum(weights)
    hs = [max(12, int(total * wgt / s)) for wgt in weights]
    hs[0] += total - sum(hs)
    return hs                                     # [ground, ..., top]


def _shell(w, h, wall, roof, *, seed=0, bays=1, bot_half=0.47,
           body_half=0.41, top_shrink=0.80, gable_rise=0.36, pitch=PITCH,
           roof_h=None, base="water", face="stucco", quoins=False,
           verge=None, gable=None, gable_ramp=None, crown=None,
           tw=TILE_W, th=TILE_H, roof_lo=22, roof_hi=48, gable_quoin=False):
    """The Velmare shell in the reference camera.

    Draws (in this order) the facade ground, the gable face(s) filling the
    roof's chevron, and the roof itself so its eave overhangs the wall.
    Returns (img, geom); callers punch their arcades and windows into the
    facade using geom.
    """
    img = canvas(w, h)
    cx = w // 2
    half_eave = bot_half * w
    bl = [(cx - half_eave + (i + 0.5) * (2.0 * half_eave / bays),
           half_eave / bays) for i in range(bays)]
    roof_h = _roof_height(bl, pitch, lo=roof_lo, hi=roof_hi) \
        if roof_h is None else int(roof_h)
    rise = int(gable_rise * roof_h)
    apex = roof_h - 1 - rise
    wall_y = roof_h - 2
    bx = int(round(cx - body_half * w))
    bw = int(round(2.0 * body_half * w))
    wall_bot = h - 4 if base == "water" else h - 3
    wall_h = wall_bot - wall_y + 1

    if base != "water":
        drop_shadow(img, cx, h - 2, bw // 2 + 2)

    if face == "marble":
        _ashlar(img, bx, wall_y, bw, wall_h, MARBLE, seed=seed, bw=13, bh=6)
    elif face == "ashlar":
        _ashlar(img, bx, wall_y, bw, wall_h, wall, seed=seed, bw=11, bh=5)
    elif face == "brick":
        T.brick_wall(img, bx, wall_y, bw, wall_h, wall, seed=seed, bw=7, bh=4)
    else:
        _stucco(img, bx, wall_y, bw, wall_h, wall, seed=seed, quoins=quoins)

    gmat = gable or ("ashlar" if face in ("marble", "ashlar") else
                     ("brick" if face == "brick" else "stucco"))
    gramp = gable_ramp or (MARBLE if face == "marble" else wall)
    for i, (c0, hw0) in enumerate(bl):
        limit = int(hw0) - 1 if bays > 1 else min(int(hw0) - 1, bw // 2)
        _gable_face(img, int(round(c0)), apex, wall_y, rise, hw0, limit,
                    gramp, seed=seed + i * 13, material=gmat, verge=verge,
                    quoin=gable_quoin)
    _ridge_roof(img, 0, roof_h, bl, roof, seed=seed + 5, rise=rise,
                top_shrink=top_shrink, tw=tw, th=th)
    shade_band(img, bx, wall_y, bw, 3, strength=2)          # under-eave AO

    return img, {"cx": cx, "roof_h": roof_h, "apex": apex, "rise": rise,
                 "wall_y": wall_y, "bx": bx, "bw": bw, "wall_bot": wall_bot,
                 "wall_h": wall_h, "half_eave": half_eave, "bays": bl}


def _roof_furniture(img, g, *, chimneys=1, terrace=False, seed=0,
                    chim_ramp=BRICK_V, shaft=5):
    """Bell-mouth chimney pots and an altana, standing on the roof plane."""
    cx, roof_h, he = g["cx"], g["roof_h"], g["half_eave"]
    if terrace:
        aw = max(16, int(he * 1.15))
        ah = min(14, max(10, roof_h // 2))
        _altana(img, cx - aw // 2, 1, aw, ah, seed=seed)
    for i in range(chimneys):
        side = -1 if i % 2 == 0 else 1
        off = he * (0.56 if not terrace else 0.80)
        chx = int(round(cx + side * off)) - shaft // 2
        ch = max(13, roof_h // 2 + 1)
        top = 1 if not terrace else 0
        _venetian_chimney(img, chx, top, ch, chim_ramp, seed=seed + i,
                          shaft=shaft)


def canal_house(w, h, wall, roof=ROOF_TERRA, *, seed=0, head="ogee",
                storeys=3, win=2, balcony=(1,), terrace=False, chimneys=1,
                quoins=False, base="water", shop=False, poles=(),
                cloth=None, lanterns=(), banner_ramp=None, sign=False,
                grille_ground=True, arch_kind=None,
                bays=1, bot_half=0.47, body_half=0.41, pitch=PITCH):
    """Narrow tall Velmare house rising straight out of the canal.

    The roof is the reference hexagon with its ridge running away from the
    viewer; what makes it Venetian is everything below — the water-level
    arch the lagoon laps into, the ogee lights, the corbelled balcony and
    the algae-stained waterline.
    """
    rng = random.Random(seed)
    img, g = _shell(w, h, wall, roof, seed=seed, bays=bays,
                    bot_half=bot_half, body_half=body_half, base=base,
                    quoins=quoins, pitch=pitch)
    bx, bw = g["bx"], g["bw"]
    wall_y, wall_bot = g["wall_y"], g["wall_bot"]

    # eaves cornice, then the storeys hang below it
    _cornice(img, bx, wall_y + 1, bw, MARBLE, proj=1, dentil=False)
    face_top = wall_y + 6
    body_h = wall_bot - face_top + 1

    hs = _storey_split(body_h - 4, storeys)
    tops, yy = [], wall_bot - 3
    for sh_ in hs:
        yy -= sh_
        tops.append(yy)                           # tops[0] = ground floor top
    ground_top, ground_h = tops[0], hs[0]

    # ---- water floor -----------------------------------------------------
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
        n = win
        wwid = 9 if bw >= 40 else 7
        if si == storeys - 1 and storeys >= 3:
            wwid = 7
        gap = (bw - 8 - n * wwid) / float(max(1, n - 1)) if n > 1 else 0
        xs = ([bx + (bw - wwid) // 2] if n == 1 else
              [int(bx + 4 + i * (wwid + gap)) for i in range(n)])
        wh = max(11, sh_ - (8 if si == 1 else 9))
        kind = head if si == 1 else ("round" if head != "point" else "point")
        for i, wx in enumerate(xs):
            _vwindow(img, wx, top + 4, wwid, wh, kind=kind,
                     lit=(rng.random() < 0.4), seed=seed + si * 7 + i)
        if si in balcony:
            bal_x = xs[0] - 2
            bal_w = xs[-1] + wwid + 2 - bal_x
            _balcony(img, bal_x, top + 4 + wh + 2, bal_w, cloth=cloth,
                     seed=seed + si)

    # ---- the gable window, up in the chevron -----------------------------
    # The reference village puts a small light in every gable; here it is a
    # round-headed one, and it is what tells the eye the triangle is a WALL.
    if g["rise"] >= 9:
        gw = 7
        gy = g["apex"] + max(3, g["rise"] - 9)
        gh = min(9, g["wall_y"] - gy - 1)
        if gh >= 6:
            _vwindow(img, g["cx"] - gw // 2, gy, gw, gh, kind="round",
                     lit=(rng.random() < 0.5), seed=seed + 71, sill=False)

    _roof_furniture(img, g, chimneys=chimneys, terrace=terrace, seed=seed)
    if banner_ramp:
        T.banner(img, bx + 4, face_top + 6, 7, 20, banner_ramp, GOLD[3])
    if sign:
        T.sign_board(img, bx + bw - 16, tops[0] - 12, 14, 9)
    for (lx, ly) in lanterns:
        _lantern(img, bx + lx, tops[0] + ly)

    outline(img)
    for (px_, y0, y1) in poles:
        _mooring_pole(img, px_, y0, y1,
                      c_b=rng.choice([(150, 60, 58, 255), (52, 78, 118, 255),
                                      (54, 100, 90, 255)]))
    if base == "water":
        _ripples(img, 1, h - 2, w - 2, seed=seed + 3)
    return img


def palazzo(w, h, wall, roof=ROOF_TERRA, *, seed=0, head="ogee", storeys=3,
            arches=3, loggia=4, terrace=False, chimneys=2, base="water",
            cloth=None, marble_face=False, banner_ramp=None, quoins=True,
            crest=None, poles=(), bays=None):
    """Grander water-front house: arcaded water floor under a colonnaded
    piano nobile, crowned by a ROW of gables rather than one slab."""
    rng = random.Random(seed)
    bays = bays or (2 if w < 100 else 3)
    img, g = _shell(w, h, wall, roof, seed=seed, bays=bays, bot_half=0.47,
                    body_half=0.43, base=base, quoins=quoins,
                    face="marble" if marble_face else "stucco",
                    verge=MARBLE, gable_quoin=not marble_face)
    bx, bw = g["bx"], g["bw"]
    wall_y, wall_bot = g["wall_y"], g["wall_bot"]

    _cornice(img, bx, wall_y + 1, bw, MARBLE, proj=2)
    face_top = wall_y + 7
    body_h = wall_bot - face_top + 1
    hs = _storey_split(body_h - 4, storeys)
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

    # ---- piano nobile: ogee lights behind a long balcony -----------------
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

    # ---- a pierced roundel in each gable ---------------------------------
    if g["rise"] >= 10:
        for i, (c0, _hw) in enumerate(g["bays"]):
            _oculus(img, int(round(c0)), g["apex"] + g["rise"] // 2 + 1, 4,
                    MARBLE, lit=(i % 2 == 0))

    _roof_furniture(img, g, chimneys=chimneys, terrace=terrace, seed=seed)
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
                base="dry", lion=False, cloth=None, lanterns=True,
                terrace=False, bays=None, chimneys=0, pitch=PITCH):
    """Plaza-facing public building: arcaded loggia over a stepped platform,
    under a row of gables (or, where it is a palace, behind a crenellated
    parapet with the roof showing over it)."""
    rng = random.Random(seed)
    bays = bays or max(2, int(round(w / 54.0)))
    img, g = _shell(w, h, wall, roof, seed=seed, bays=bays, bot_half=0.47,
                    body_half=0.44, base=base, quoins=not marble_face,
                    face="marble" if marble_face else "stucco",
                    verge=MARBLE if marble_face else None, pitch=pitch,
                    roof_hi=42)
    bx, bw = g["bx"], g["bw"]
    wall_y, wall_bot = g["wall_y"], g["wall_bot"]

    if merlons:
        # A crenellated parapet standing in FRONT of the roof.  It needs a
        # solid band behind the teeth, or the crenel gaps show sky where the
        # wall should be and the crown reads as debris.
        _ashlar(img, bx, wall_y - 10, bw, 12, MARBLE, seed=seed + 9, bw=11,
                bh=5)
        shade_band(img, bx, wall_y - 10, bw, 3, strength=2)
        _merlons(img, bx + 2, wall_y - 20, bw - 4, MARBLE, unit=7, gap=4)
        _cornice(img, bx, wall_y - 1, bw, MARBLE, proj=3)
        face_top = wall_y + 5
    else:
        _cornice(img, bx, wall_y + 1, bw, MARBLE, proj=2)
        face_top = wall_y + 7
    body_h = wall_bot - face_top + 1
    hs = _storey_split(body_h - 3, storeys)
    tops, yy = [], wall_bot - 2
    for sh_ in hs:
        yy -= sh_
        tops.append(yy)

    g_top, g_h = tops[0], hs[0]
    _arcade(img, bx + 2, g_top + 5, bw - 4, g_h - 5, arches, kind=head,
            glow=True, water=(base == "water"), seed=seed)
    if base == "water":
        _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    elif steps:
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
    if pediment and not merlons:
        pw = (g["bw"] // 3) | 1
        _pediment(img, w // 2 - pw // 2, g["apex"] - 2, pw, g["rise"] + 8,
                  MARBLE)
        _quatrefoil(img, w // 2, g["apex"] + g["rise"] // 2 + 2, 3, GOLD)
    elif not merlons and g["rise"] >= 9:
        for (c0, _hw) in g["bays"]:
            _oculus(img, int(round(c0)), g["apex"] + g["rise"] // 2 + 1, 3,
                    MARBLE)

    if terrace or chimneys:
        _roof_furniture(img, g, chimneys=chimneys, terrace=terrace, seed=seed)
    if flag:
        for fx in (bx + 9, bx + bw - 11):
            vline(img, fx, face_top + 2, face_top + 26, WOOD[1])
            vline(img, fx + 1, face_top + 2, face_top + 26, WOOD[3])
            px(img, fx, face_top + 1, GOLD[4])
            T.banner(img, fx + 2, face_top + 4, 8, 18, flag, GOLD[3])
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
        # A row of little shops standing on the crown, each under its own
        # gable — the roofline is what tells you they are separate lock-ups.
        gy_top = deck_at(int(cx)) - 9
        gw = int(w * 0.62) | 1
        gx = int(cx - gw / 2)
        gh = 18
        _stucco(img, gx, gy_top - gh, gw, gh, wall, seed=seed + 3)
        _arcade(img, gx + 2, gy_top - gh + 9, gw - 4, gh - 9, 5, kind="round",
                glow=True, seed=seed + 4)
        _cornice(img, gx, gy_top - gh - 1, gw, ramp)
        _roof_band(img, int(cx), gy_top - gh - 2, gw / 2.0 + 4, roof,
                   seed=seed + 5, bays=4, body_half=gw / 2.0,
                   gable_ramp=wall, verge=ramp, roof_lo=14, clamp_top=True)
        shade_band(img, gx, gy_top - gh, gw, 2, strength=2)
    if covered:
        # The Bridge of Sighs problem: marble gallery on a marble span reads
        # as one lump.  Giving the gallery a stucco body under its OWN clay
        # roof separates it from the arch it rides on, and the crossing reads.
        gy = deck_at(int(cx))
        gw = int(x1 - x0) + 8
        gx = int(cx - gw / 2)
        gh = 28
        _stucco(img, gx, gy - gh, gw, gh, wall, seed=seed + 3, quoins=True)
        _string_course(img, gx, gy - gh + 12, gw, ramp)
        _string_course(img, gx - 1, gy - 3, gw + 2, ramp, proj=2)
        shade_band(img, gx, gy - gh, gw, 3, strength=2)
        for wx in (gx + gw // 4 - 4, gx + 3 * gw // 4 - 4):
            _vwindow(img, wx, gy - gh + 16, 9, 11, kind="ogee", lit=False,
                     seed=seed + wx, grille=True, sill=False)
        for i in range(3):                                     # blind panels
            _quatrefoil(img, gx + gw // 4 + i * (gw // 4), gy - gh + 6, 2, ramp)
        _cornice(img, gx, gy - gh - 1, gw, ramp, proj=2)
        rh, gap_, y0_ = _roof_band(img, int(cx), gy - gh - 2, gw / 2.0 + 3,
                                   roof, seed=seed + 6, bays=2,
                                   body_half=gw / 2.0, gable_ramp=wall,
                                   verge=ramp, roof_lo=16, roof_hi=26,
                                   clamp_top=True)
        _venetian_chimney(img, int(cx) - 2, y0_ + 1, max(11, rh - 4),
                          seed=seed + 2)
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
    _arcade(img, bx + 2, ground_top + 6, bw - 4, ground_h - 3, 8,
            kind="point", glow=True, seed=seed, pier=6)
    # loggia — twice as many as the ground arcade would be unreadable at 1x:
    # nine WIDE bays keep the doubling legible instead of smearing into a
    # dark band, and each head is big enough to carry its own quatrefoil.
    cent, aw, step, pier = _arcade(img, bx + 2, loggia_top + 8, bw - 4,
                                   loggia_h - 15, 9, kind="point",
                                   columns=True, seed=seed + 3, pier=5)
    # the gallery behind is open and lit, not a void
    dark = {VOID[0][:3], VOID[1][:3], VOID[2][:3]}
    for yy in range(loggia_top + 8, loggia_top + loggia_h - 6):
        for xx in range(bx + 2, bx + bw - 2):
            if img.getpixel((xx, yy))[:3] in dark:
                t = (yy - loggia_top - 8) / float(loggia_h - 14)
                px(img, xx, yy, VOID[1] if t < 0.22 else
                   ((92, 74, 60, 255) if t < 0.62 else (120, 98, 78, 255)))
    for cxp in cent:
        hline(img, cxp - aw // 2, cxp + aw // 2, loggia_top + loggia_h - 8,
              MARBLE[3])
        hline(img, cxp - aw // 2, cxp + aw // 2, loggia_top + loggia_h - 7,
              MARBLE[1])
    for i in range(len(cent) - 1):
        _quatrefoil(img, (cent[i] + cent[i + 1]) // 2, loggia_top + 4, 3,
                    MARBLE)
    _string_course(img, bx, loggia_top, bw, MARBLE, proj=2)
    _string_course(img, bx, upper_top + upper_h - 2, bw, MARBLE, proj=2)

    # great windows in the diaper wall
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

    # The palace roof stands BEHIND the crenellation, in the same camera and
    # the same clay tile as every other roof in the city — five bays of it
    # showing over the merlons is what ties the landmark to the skyline.
    _roof_band(img, w // 2, upper_top - 4, bw / 2.0 - 2, ROOF_TERRA,
               seed=seed + 21, bays=5, body_half=bw / 2.0 - 4,
               gable="ashlar", gable_ramp=MARBLE, roof_h=30)

    # crown
    _cornice(img, bx, upper_top - 2, bw, MARBLE, proj=3)
    _merlons(img, bx + 2, upper_top - 13, bw - 4, MARBLE, unit=7, gap=4)
    # central tabernacle riding the crenellation, carrying the winged lion
    tw_ = 34
    tx_ = w // 2 - tw_ // 2
    _ashlar(img, tx_, upper_top - 30, tw_, 20, MARBLE, seed=seed + 31, bw=9,
            bh=5)
    _lion_panel(img, tx_ + 3, upper_top - 26, tw_ - 6, 13)
    _cornice(img, tx_, upper_top - 32, tw_, MARBLE, proj=2)
    _pediment(img, tx_ + 3, upper_top - 40, tw_ - 6, 9, MARBLE)
    px(img, w // 2, upper_top - 42, GOLD[4])
    px(img, w // 2, upper_top - 43, GOLD[3])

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
    # Domes rise BEHIND the facade — and they have to rise clear of the ogee
    # gables in front of them, or the crown is a zigzag of half-read shapes.
    _dome(img, w // 2, body_top - 6, 24, VERDIGRIS, seed=seed, drum=12)
    _dome(img, bx + 28, body_top - 1, 16, VERDIGRIS, seed=seed + 1, drum=9)
    _dome(img, w - bx - 28, body_top - 1, 16, VERDIGRIS, seed=seed + 2,
          drum=9)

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
            # gold mosaic on a deep blue ground, not a flat tan panel
            c = GOLD[4] if (d < 0.26 and v > 0.55) else (
                GOLD[3] if d < 0.5 else GOLD[2])
            if d > 0.78 or v < 0.30:
                c = (36, 46, 82, 255) if (x + y) % 3 else (48, 60, 100, 255)
            elif (x * 2 + y) % 7 == 0:
                c = GOLD[1]
            px(img, x, y, c)
        for k in range(2, rise - 2, 3):                  # figure suggestion
            px(img, cxp, body_top + 41 + k, (176, 56, 54, 255))
        hline(img, cxp - aw // 2, cxp + aw // 2, body_top + 40 + rise - 1,
              GOLD[0])
    # ogee gables with crockets crowning the facade
    for i, cxp in enumerate(cent):
        gw = (aw + pier + 4) | 1
        gh = 20 if i == 2 else 15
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
    sh_top, sh_bot = 70, base_y - 22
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
    bel_top, bel_h = 44, 26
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
    # spire — NOT forced into gable form.  It keeps its pyramidal volume and
    # takes the same laid tile courses as every roof in the city.  The whole
    # cap now fits on the canvas, finial and angel included.
    sp_h = 18
    top = bel_top - 13 - sp_h
    _spire_cap(img, cx, top, top + sp_h - 1, 17, VERDIGRIS, seed=seed + 5,
               eave=2, tw=6, th=4, tip=False)
    # golden angel weathervane
    vline(img, cx, top - 8, top - 1, GOLD[2])
    for (dx, dy) in ((0, -11), (-1, -10), (1, -10), (0, -9), (-2, -9),
                     (2, -9), (0, -8)):
        px(img, cx + dx, top + dy, GOLD[4])
    px(img, cx, top - 12, GOLD[3])
    px(img, cx, top - 13, GOLD[4])
    outline(img)
    return img


def customs_house(w=144, h=104, seed=19):
    """Sea-customs hall: a long arcaded shed under a row of clay gables,
    with the golden-globe turret standing off its seaward corner."""
    img = canvas(w, h)
    bx, bw = 4, 104
    wall_bot = h - 4
    body_top = 27
    _ashlar(img, bx, body_top, bw, wall_bot - body_top, MARBLE, seed=seed,
            bw=13, bh=6)
    _arcade(img, bx + 2, body_top + 24, bw - 4, wall_bot - body_top - 27, 6,
            kind="round", glow=True, water=True, seed=seed, pier=5)
    _string_course(img, bx, body_top + 18, bw, MARBLE, proj=2)
    for i in range(5):
        _vwindow(img, bx + 9 + i * ((bw - 16) // 5), body_top + 5, 7, 11,
                 kind="round", lit=(i % 3 == 0), seed=seed + i)
    _cornice(img, bx, body_top - 2, bw, MARBLE, proj=2)
    _roof_band(img, bx + bw // 2, body_top - 3, bw / 2.0 + 3, ROOF_TERRA,
               seed=seed + 2, bays=3, body_half=bw / 2.0, gable="ashlar",
               gable_ramp=MARBLE, verge=None)
    shade_band(img, bx, body_top - 2, bw, 3, strength=2)

    # --- the seaward turret and its golden globe --------------------------
    tx, tw_ = 110, 30
    _ashlar(img, tx, 30, tw_, wall_bot - 30, MARBLE, seed=seed + 3, bw=9,
            bh=5)
    _arcade(img, tx + 2, 38, tw_ - 4, 18, 2, kind="round", seed=seed + 4,
            pier=3)
    _string_course(img, tx, 56, tw_, MARBLE, proj=1)
    _cornice(img, tx, 28, tw_, MARBLE, proj=2)
    _balustrade_row(img, tx + 1, 19, tw_ - 2, MARBLE)
    gcx = tx + tw_ // 2
    for i in (-7, 0, 7):                                     # atlas figures
        rect(img, gcx + i - 1, 13, 3, 6, MARBLE[2])
        px(img, gcx + i, 12, MARBLE[3])
        px(img, gcx + i + 1, 12, MARBLE[3])
    for dy in range(-5, 6):                                  # golden globe
        for dx in range(-5, 6):
            if dx * dx + dy * dy <= 26:
                d = (dx + 2) ** 2 + (dy + 2) ** 2
                c = GOLD[4] if d < 8 else (GOLD[3] if d < 30 else GOLD[2])
                px(img, gcx + dx, 6 + dy, c)
    for dx in range(-4, 5):
        px(img, gcx + dx, 6, GOLD[4] if dx < 0 else GOLD[2])
    px(img, gcx, 0, GOLD[4])                                 # fortune's vane
    vline(img, gcx, 0, 1, GOLD[3])
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    _waterline(img, tx, wall_bot - 3, tw_, seed=seed + 4)
    for px_ in (bx + 1, bx + bw - 5, tx + tw_ - 4):
        _mooring_pole(img, px_, wall_bot - 24, wall_bot)
    outline(img)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 6)
    return img


def arsenal_gate(w=144, h=124, seed=23):
    """Fortified shipyard gate: brick towers, a marble portal block under a
    clay roof, and a chained water passage the galleys come out of."""
    img = canvas(w, h)
    wall_bot = h - 4
    drop_shadow(img, w // 2, h - 2, w // 2 - 8)
    # --- centre block, drawn first so the towers overlap its edges --------
    cx0, cw = 28, w - 56
    _ashlar(img, cx0, 34, cw, wall_bot - 34, MARBLE, seed=seed, bw=13, bh=6)
    aw = (cw - 24) | 1
    _arch_opening(img, cx0 + (cw - aw) // 2, 52, aw, wall_bot - 52 - 1,
                  kind="round", water=True, seed=seed, ring_t=3)
    for sx in (cx0 + 4, cx0 + cw - 9):                       # portal columns
        _column(img, sx, 54, 5, wall_bot - 56, MARBLE)
    _lion_panel(img, w // 2 - 15, 36, 30, 13)
    _cornice(img, cx0, 32, cw, MARBLE, proj=2)
    _roof_band(img, w // 2, 31, cw / 2.0 + 3, ROOF_TERRA, seed=seed + 3,
               bays=2, body_half=cw / 2.0, gable="ashlar", gable_ramp=MARBLE,
               roof_h=28)
    shade_band(img, cx0, 32, cw, 3, strength=2)
    px(img, w // 2, 2, GOLD[4])
    # --- flanking towers --------------------------------------------------
    for tx in (4, w - 30):
        T.brick_wall(img, tx, 26, 26, wall_bot - 26, BRICK_V, seed=seed + tx,
                     bw=7, bh=4)
        _cornice(img, tx, 24, 26, MARBLE, proj=2)
        _merlons(img, tx + 1, 14, 24, MARBLE, unit=6, gap=3)
        for yy in (44, 66, 88):
            rect(img, tx + 11, yy, 4, 11, VOID[0])
            px(img, tx + 12, yy - 1, BRICK_V[4])
            px(img, tx + 13, yy - 1, BRICK_V[4])
        _waterline(img, tx, wall_bot - 3, 26, seed=seed + tx)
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
    """Squero: ONE brick shed, ridge running back over a water arch big
    enough to swallow a gondola whole.

    The old version stacked a brick box, a cream band and a roof and read as
    three unrelated buildings; here a single volume in a single material,
    with the gable face carrying the loft door, keeps it one building.
    """
    img, g = _shell(w, h, BRICK_V, ROOF_CLAY, seed=seed, bays=1,
                    bot_half=0.47, body_half=0.44, base="water",
                    face="brick", pitch=0.44, gable="brick", gable_rise=0.50,
                    gable_ramp=BRICK_V, roof_hi=46)
    bx, bw = g["bx"], g["bw"]
    wall_y, wall_bot = g["wall_y"], g["wall_bot"]
    cx = g["cx"]

    # loft door up in the gable, with the hoist beam that serves it
    gy = g["apex"] + g["rise"] // 2 - 1
    gh = g["wall_y"] - gy - 2
    if gh >= 9:
        _arch_opening(img, cx - 7, gy, 15, gh, kind="round", ring=BRICK_V,
                      ring_t=2, seed=seed + 5, threshold=False, keystone=False)
        for sx in range(cx - 5, cx + 6, 3):                   # shutter boards
            vline(img, sx, gy + 6, gy + gh - 1, WOOD[1])
            vline(img, sx + 1, gy + 6, gy + gh - 1, WOOD[2])
        hline(img, cx - 5, cx + 5, gy + gh - 1, WOOD[0])
        for k in range(11):                                   # projecting jib
            px(img, cx + 9 + k, gy - 3 + k // 3, WOOD[1])
            px(img, cx + 9 + k, gy - 2 + k // 3, WOOD[3])
        px(img, cx + 19, gy + 2, IRON[3])
        vline(img, cx + 19, gy + 2, gy + 8, IRON[2])
        rect(img, cx + 17, gy + 8, 5, 4, WOOD[2])             # dangling crate
        hline(img, cx + 17, cx + 21, gy + 8, WOOD[4])

    _string_course(img, bx, wall_y + 2, bw, MARBLE)
    aw = 47
    ax = cx - aw // 2
    a_top = wall_y + 8
    _arch_opening(img, ax, a_top, aw, wall_bot - a_top, kind="round",
                  water=True, seed=seed, ring_t=2)
    mk, mcx, mrise = _opening_mask(ax, a_top, aw, wall_bot - a_top, "round")
    # Inside: a flat planked back wall in warm shadow with ONE compact lantern
    # pool on it.  Painting the whole interior as a gradient turned it into a
    # glowing shell; a flat wall plus a small light reads as a room.
    BACK = (88, 70, 54, 255)
    BACK_D = (64, 50, 40, 255)
    lcx, lcy = mcx, a_top + mrise + 7
    for (x_, y_) in sorted(mk):
        if not (a_top + mrise - 1 < y_ < wall_bot - 8):
            continue
        px(img, x_, y_, BACK_D if (x_ - mcx) % 7 == 0 else BACK)
        if y_ >= wall_bot - 12:                       # shadowed floor/quay
            px(img, x_, y_, BACK_D)
    for (x_, y_) in sorted(mk):
        if not (a_top + mrise - 2 < y_ < wall_bot - 9):
            continue
        dx = (x_ - lcx) / 8.5
        dy = (y_ - lcy) / 8.0
        e = dx * dx + dy * dy
        if e < 0.22:
            px(img, x_, y_, LAMP[2])
        elif e < 0.55:
            px(img, x_, y_, LAMP[1])
        elif e < 1.0:
            px(img, x_, y_, LAMP[0])
    _lantern(img, lcx - 3, a_top + mrise - 1)
    _gondola(img, ax + (aw - 22) // 2, wall_bot - 10)
    for sx in (bx + 3, bx + bw - 12):                   # side doors + lights
        _arch_opening(img, sx, wall_bot - 30, 9, 29, kind="round",
                      glow=(sx < cx), seed=seed + sx, ring_t=1)
        _vwindow(img, sx, wall_y + 10, 9, 10, kind="round", lit=False,
                 seed=seed + sx, grille=True)
    _roof_furniture(img, g, chimneys=1, seed=seed)
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    outline(img)
    _mooring_pole(img, 1, wall_y + 12, wall_bot)
    _mooring_pole(img, w - 4, wall_y + 12, wall_bot)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 3)
    return img


def gondola_dock(w=112, h=80, seed=41):
    """Striped mooring field, plank pontoon, ferry shelter and two gondolas."""
    img = canvas(w, h)
    deck_y = h - 22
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
    _stucco(img, sx0 + 8, deck_y - 24, sw - 16, 12, CREAM, seed=seed + 7)
    rect(img, sx0 + 1, deck_y - 30, sw - 2, 6, MARBLE[2])
    _cornice(img, sx0 + 1, deck_y - 31, sw - 2, MARBLE, proj=2)
    _roof_band(img, w // 2, deck_y - 32, sw / 2.0 + 2, ROOF_TERRA,
               seed=seed + 3, bays=2, body_half=sw / 2.0 - 1,
               gable_ramp=CREAM, roof_lo=15, roof_hi=22, clamp_top=True)
    T.sign_board(img, w // 2 - 8, deck_y - 22, 16, 9)
    _string_course(img, sx0 + 8, deck_y - 13, sw - 16, MARBLE)
    for bxp in range(sx0 + 10, sx0 + sw - 12, 6):       # bench along the back
        rect(img, bxp, deck_y - 8, 5, 3, WOOD[2])
        hline(img, bxp, bxp + 4, deck_y - 8, WOOD[4])
    _lantern(img, sx0 + 1, deck_y - 22)
    _lantern(img, sx0 + sw - 8, deck_y - 22)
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
    bays = 2 if w < 120 else 3
    img, g = _shell(w, h, wall, roof, seed=seed, bays=bays, bot_half=0.47,
                    body_half=0.44, base="water", quoins=True)
    bx, bw = g["bx"], g["bw"]
    wall_y, wall_bot = g["wall_y"], g["wall_bot"]
    _cornice(img, bx, wall_y + 1, bw, MARBLE, proj=2)
    body_top = wall_y + 7

    ground_h = 34
    _arcade(img, bx + 2, wall_bot - 3 - ground_h, bw - 4, ground_h, doors + 1,
            kind="round", glow=True, water=True, seed=seed, pier=6)
    _string_course(img, bx, wall_bot - 3 - ground_h - 3, bw, MARBLE)
    mid_top = body_top + 14
    n = doors + 2
    step = (bw - 10) // n
    for i in range(n):
        _vwindow(img, bx + 5 + i * step + (step - 9) // 2, mid_top, 9,
                 wall_bot - 3 - ground_h - 8 - mid_top, kind="round",
                 lit=(i % 2 == 1), seed=seed + i, grille=True)
    for i in range(n):
        _vwindow(img, bx + 5 + i * step + (step - 7) // 2, body_top + 2, 7, 9,
                 kind="flat", lit=False, seed=seed + 20 + i, grille=True)
    if hoist:
        hx = g["cx"]
        rect(img, hx - 8, body_top - 9, 16, 7, WOOD[2])
        hline(img, hx - 8, hx + 7, body_top - 9, WOOD[4])
        hline(img, hx - 8, hx + 7, body_top - 3, WOOD[0])
        for k in range(9):                                    # jib beam
            px(img, hx + 6 + k, body_top - 7 - k // 2, WOOD[1])
            px(img, hx + 6 + k, body_top - 6 - k // 2, WOOD[3])
        vline(img, hx + 14, body_top - 11, body_top + 11, IRON[2])
        rect(img, hx + 12, body_top + 11, 5, 5, WOOD[2])
        hline(img, hx + 12, hx + 16, body_top + 11, WOOD[4])
    if banner_ramp:
        T.banner(img, bx + 6, mid_top - 2, 8, 24, banner_ramp, GOLD[3])
    _waterline(img, bx, wall_bot - 3, bw, seed=seed)
    _roof_furniture(img, g, chimneys=1, seed=seed)
    outline(img)
    _mooring_pole(img, 1, wall_bot - 30, wall_bot)
    _mooring_pole(img, w - 4, wall_bot - 26, wall_bot)
    _ripples(img, 2, h - 2, w - 4, seed=seed + 4)
    return img


def fish_market(w=128, h=96, seed=47):
    """Open loggia hall: gothic arches, striped awnings, hanging catch."""
    img, g = _shell(w, h, TERRA, ROOF_TERRA, seed=seed, bays=3, bot_half=0.47,
                    body_half=0.44, base="water", quoins=True)
    bx, bw = g["bx"], g["bw"]
    wall_y, wall_bot = g["wall_y"], g["wall_bot"]
    _cornice(img, bx, wall_y + 1, bw, MARBLE, proj=2)
    body_top = wall_y + 7
    hall_top = body_top + 20
    _arcade(img, bx + 1, hall_top + 4, bw - 2, wall_bot - 4 - hall_top, 5,
            kind="point", columns=True, glow=True, seed=seed, pier=6)
    for i in range(5):
        _vwindow(img, bx + 7 + i * ((bw - 14) // 5), body_top + 3, 7, 12,
                 kind="ogee", lit=(i % 2 == 0), seed=seed + i)
    _string_course(img, bx, hall_top, bw, MARBLE)
    T.awning(img, bx + 3, hall_top + 3, bw - 6, 7, ROOF_GREEN, MARBLE)
    for i in range(6):                                        # hanging fish
        fx = bx + 10 + i * ((bw - 18) // 6)
        vline(img, fx, hall_top + 10, hall_top + 13, IRON[2])
        for k in range(5):
            hline(img, fx - 1, fx + 1, hall_top + 14 + k,
                  MARBLE[3] if k % 2 else STONE_GREY[3])
        px(img, fx, hall_top + 19, STONE_GREY[1])
    for i in range(3):                                    # crates on the quay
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
        ("f", (52, 112), TERRA, ROOF_UMBER, dict(seed=139, head="point",
         storeys=3, win=2, arch_kind="point", quoins=True,
         poles=((48, 78, 108),))),
        ("g", (58, 104), APRICOT, ROOF_ROSA, dict(seed=149, head="round",
         storeys=2, win=3, chimneys=2, terrace=True)),
        ("h", (54, 128), PEACH, ROOF_ROSA, dict(seed=151, head="ogee",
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
        lambda: bridge(168, 96, seed=311, rise=0.50, parapet="baluster",
                       shops=True, spring=0.14),
        "bridge", "grand bridge lined with arcaded shops")
    add("vel_bridge_covered", (120, 96),
        lambda: bridge(120, 96, seed=313, rise=0.46, parapet="solid",
                       covered=True, steps=False, lamps=False, wall=SAND),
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
                            storeys=2, win=3, base="dry", terrace=True),
        "fill", "garden villa with an altana on its roof")
    add("vel_villa_c", (84, 108),
        lambda: canal_house(84, 108, APRICOT, ROOF_TERRA, seed=613,
                            storeys=3, win=3, base="dry", chimneys=2),
        "fill", "three-storey villa off the canal")
    add("vel_tenement_a", (72, 136),
        lambda: canal_house(72, 136, SAND, ROOF_CLAY, seed=617, storeys=4,
                            win=3, balcony=(1, 2), chimneys=2),
        "fill", "tall stacked tenement over the water")
    add("vel_tenement_b", (68, 132),
        lambda: canal_house(68, 132, TERRA, ROOF_UMBER, seed=619, storeys=4,
                            win=2, balcony=(1, 3), quoins=True, terrace=True),
        "fill", "narrow tenement with an altana")
    return R


def glassworks(w=96, h=112, seed=587):
    """Murano furnace: brick kiln stacks, glowing mouth, a shop below."""
    img, g = _shell(w, h, SAND, ROOF_CLAY, seed=seed, bays=2, bot_half=0.47,
                    body_half=0.44, base="water", quoins=True)
    bx, bw = g["bx"], g["bw"]
    wall_bot = g["wall_bot"]
    _cornice(img, bx, g["wall_y"] + 1, bw, MARBLE, proj=2)
    body_top = g["wall_y"] + 7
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
        _vwindow(img, bx + 8 + i * ((bw - 16) // 3), body_top + 3, 9, 16,
                 kind="round", lit=(i != 1), seed=seed + i)
    # three kiln stacks standing on the roof, smoking
    for i, cxk in enumerate((int(w * 0.20), int(w * 0.50), int(w * 0.78))):
        top = 1 if i != 1 else 0
        _venetian_chimney(img, cxk, top, g["roof_h"] - 4 - top,
                          seed=seed + i, shaft=6)
        px(img, cxk + 2, top, T.FIRE[3])
        px(img, cxk + 3, top, T.FIRE[2])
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
