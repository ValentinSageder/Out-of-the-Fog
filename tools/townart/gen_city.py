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
# City-only primitives — same gamut, grander register
# ---------------------------------------------------------------------------

BANNER_RED = V.desat_ramp(T.ROOF_RED, 0.50)
BANNER_BLUE = V.desat_ramp(T.ROOF_BLUE, 0.50)
BANNER_GREEN = V.desat_ramp(T.ROOF_GREEN, 0.50)
COPPER = V.desat_ramp(T.GOLD, 0.30)
STONE_PALE, STONE_DK = V.STONE_PALE, V.STONE_DK
TIMBER, TIMBER_DK, TIMBER_PALE = V.TIMBER, V.TIMBER_DK, V.TIMBER_PALE
FIELDSTONE, IRON_M, BRASS = V.FIELDSTONE, V.IRON_M, V.BRASS
SLATE, SLATE_WARM, SLATE_COOL, SLATE_DK = V.SLATE, V.SLATE_WARM, V.SLATE_COOL, V.SLATE_DK
WATER_M, CLOTH, STRAW, SOFT = V.WATER_M, V.CLOTH, V.STRAW, V.SOFT
house, mid, desat = V.house, V.mid, V.desat


def column(img, x, y, w, h, ramp=None):
    """Fluted column with a plinth and a flared capital."""
    ramp = ramp or STONE_PALE
    x, y, w, h = int(x), int(y), int(w), int(h)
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


def steps(img, x, y, w, n=3, ramp=None):
    ramp = ramp or STONE_PALE
    for i in range(n):
        hline(img, x - i, x + w + i - 1, y + i, ramp[4])
        hline(img, x - i, x + w + i - 1, y + i + 1, ramp[2])


def entablature(img, x, y, w, ramp=None, h=5):
    """The lintel band a colonnade carries — reads as the civic register."""
    ramp = ramp or STONE_PALE
    rect(img, x, y, w, h, ramp[2])
    hline(img, x, x + w - 1, y, ramp[4])
    hline(img, x, x + w - 1, y + h - 2, ramp[1])
    hline(img, x, x + w - 1, y + h - 1, ramp[3])
    for sx in range(x + 3, x + w - 1, 7):          # triglyph ticks
        px(img, sx, y + 2, ramp[1])
        px(img, sx, y + 3, ramp[1])


def colonnade(img, g, n=4, ramp=None, cw=6, inset=3, dark=True):
    """A row of columns standing in front of the footing, under a lintel, with
    the hall's dark interior showing between them."""
    ramp = ramp or STONE_PALE
    y0 = g["stone_top"] + 3
    y1 = g["body_bot"] - 1
    x0 = g["body_x"] + inset
    x1 = g["body_x"] + g["body_w"] - 1 - inset
    if dark:
        V.dark_bay(img, x0, y0, x1 - x0 + 1, y1 - y0 + 1, STONE_DK)
    entablature(img, g["body_x"] - 1, y0 - 5, g["body_w"] + 2, ramp)
    span = x1 - x0 + 1
    gap = (span - n * cw) / float(max(1, n - 1))
    for i in range(n):
        column(img, int(x0 + i * (cw + gap)), y0, cw, y1 - y0 + 1, ramp)
    return y0, y1


def wall_banner(img, x, y, h, ramp, emblem=None, w=8):
    """Cloth hung from an iron rod on the facade — the civic/guild marker."""
    hline(img, x - 1, x + w, y, IRON_M[1])
    hline(img, x - 1, x + w, y + 1, IRON_M[3])
    T.banner(img, x, y + 2, w, h, ramp, emblem or BRASS[3])


def gable_disc(img, g, r=8, ramp=None, face=None):
    """A clock or emblem roundel set into the boarded gable."""
    ramp = ramp or STONE_PALE
    cx = g["cx"]
    cy = g["apex_y"] + r + 3
    for j in range(-r, r + 1):
        half = (max(0.0, r * r - j * j)) ** 0.5
        x0, x1 = int(round(cx - half)), int(round(cx + half))
        hline(img, x0, x1, cy + j, ramp[4] if abs(j) < r - 1 else ramp[3])
        px(img, x0, cy + j, V.BEAM_DK)                 # dark rim, so it reads
        px(img, x1, cy + j, V.BEAM_DK)
        if abs(j) >= r - 1:
            hline(img, x0, x1, cy + j, V.BEAM_DK)
    for j in range(-r + 1, r):
        half = (max(0.0, (r - 1) * (r - 1) - j * j)) ** 0.5
        px(img, int(round(cx - half)), cy + j, (face or BRASS)[2])
        px(img, int(round(cx + half)), cy + j, (face or BRASS)[2])
    for a in ((0, -r + 3), (r - 3, 0), (0, r - 3), (-r + 3, 0)):
        px(img, cx + a[0], cy + a[1], T.CHARRED[0])
    vline(img, cx, cy - r + 4, cy, T.CHARRED[0])       # hands
    hline(img, cx, cx + r - 5, cy, T.CHARRED[0])
    px(img, cx, cy, (face or BRASS)[1])
    return cy


def ridge_lantern(img, g, y, w, h, ramp=None, lit=True):
    """A little roof lantern standing on the ridge — vents a hall or a bath."""
    ramp = ramp or g["roof"]
    cx = g["cx"]
    x = cx - w // 2
    T.shade_band(img, x - 2, y + h, w + 4, 3, strength=2)
    V.boards_v(img, x, y, w, h, TIMBER, seed=17, pw=4)
    for sx in (x, x + w - 2):
        vline(img, sx, y, y + h - 1, V.POST)
        vline(img, sx + 1, y, y + h - 1, V.POST_LIT)
    hline(img, x, x + w - 1, y + h - 1, V.BEAM_DK)
    if w >= 9 and h >= 6:
        rect(img, cx - 2, y + 2, 5, h - 4, T.GLASS_LIT if lit else T.GLASS)
        hline(img, cx - 2, cx + 2, y + 2, (200, 160, 90, 255) if lit
              else T.GLASS_DARK)
    V.slate_cone(img, cx, y - h + 2, h - 1, w / 2.0 + 1, ramp, seed=19,
                 eaves=1, flare=1.5, shoulder=0.5)


def crenellation(img, x, y, w, h, ramp=None, phase=2, period=8, solid=5):
    """Merlons + crenels. `phase` shifts the pattern so a merlon can straddle
    a tile seam, which is what keeps the wall pieces tiling."""
    ramp = ramp or FIELDSTONE
    x, y, w, h = int(x), int(y), int(w), int(h)
    notch = max(2, h // 4)          # only the notch itself breaks the outline
    for i in range(w):
        merlon = (i + phase) % period < solid
        for j in range(h):
            if not merlon:
                if j < notch:
                    continue
                # the crenel floor: sunken, and lit only where it meets the walk
                c = ramp[0] if j < h - 2 else ramp[1]
                if j == notch:
                    c = T.CHARRED[1]
                px(img, x + i, y + j, c)
                continue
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
    hline(img, x, x + w - 1, y + h, ramp[4])          # walk behind the crenels
    hline(img, x, x + w - 1, y + h + 1, ramp[2])
    for i in range(w):
        if (i + phase) % period < solid:
            px(img, x + i, y + h, ramp[1])


def slab_deck(img, x, y, w, h, ramp=None, seed=0, s=8):
    """Flagstone walkway seen from above. Joints key off ABSOLUTE position, so
    a strip built from this repeats without a seam."""
    ramp = ramp or FIELDSTONE
    V.slab_deck_flat(img, x, y, w, h, ramp, seed=seed, s=s)


def arch_opening(img, x, y, w, h, ramp=None, fill=None):
    """Round-headed archway with a voussoir ring."""
    ramp = ramp or FIELDSTONE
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
        vline(img, x + i, y, y + h - 1, IRON_M[3])
        vline(img, x + i + 1, y, y + h - 1, IRON_M[1])
    for j in range(0, h, 5):
        hline(img, x, x + w - 1, y + j, IRON_M[2])
    for i in range(0, w, 4):
        px(img, x + i, y + h - 1, IRON_M[4])


def tower_shaft(img, cx, top, base_y, keys, ramp=None, seed=0, kind="ashlar"):
    """Tapered masonry shaft, barrel-shaded — the town's one round form."""
    ramp = ramp or FIELDSTONE
    return V.cylinder_body(img, cx, top, base_y, keys, ramp, seed=seed,
                           kind=kind, mortar=ramp[0])


# ---------------------------------------------------------------------------
# Civic buildings — the village form, built wider and richer
# ---------------------------------------------------------------------------

def _town_hall_extra(img, g):
    V.stone_face(img, g, STONE_PALE, seed=301, bw=12, bh=6)
    y0, y1 = colonnade(img, g, n=4, cw=6)
    dw, dh = 20, min(24, y1 - y0)
    V.double_door(img, g["cx"] - dw // 2, y1 - dh + 1, dw, dh)
    steps(img, g["cx"] - 18, g["body_bot"], 36, 3)
    gable_disc(img, g, r=9)
    for sx in (g["body_x"] + 4, g["body_x"] + g["body_w"] - 13):
        wall_banner(img, sx, g["wall_y"] + 3, 20,
                    BANNER_BLUE if sx < g["cx"] else BANNER_RED)


def town_hall():
    return house(96, 104, roof=SLATE_COOL, roof_frac=0.56, top_frac=0.84,
                 wall="plaster", seed=301, base_frac=0.34, body_frac=0.84,
                 chimneys=2, chimney_side=1, windows=0, door=False,
                 gable_window=False, extra=_town_hall_extra)


def _guild_hall_extra(img, g):
    dw = 24
    dh = min(g["base_h"] - 2, 24)
    dx = g["cx"] - dw // 2
    V.double_door(img, dx, g["body_bot"] - 1 - dh, dw, dh)
    steps(img, dx - 1, g["body_bot"], dw + 2, 3)
    for sx in (g["body_x"] + 3, g["body_x"] + g["body_w"] - 12):
        wall_banner(img, sx, g["wall_y"] + 3, 22,
                    BANNER_GREEN if sx < g["cx"] else COPPER)
    V.hang_sign(img, g["cx"] - 7, g["stone_top"] - 17, BRASS[3], 14, 13)


def guild_hall():
    return house(96, 96, roof=SLATE, roof_frac=0.60, top_frac=0.82,
                 wall="timber", seed=302, base_frac=0.32, body_frac=0.82,
                 chimneys=2, chimney_side=-1, windows=2, lit=True, door=False,
                 extra=_guild_hall_extra)


def _temple_extra(img, g):
    V.stone_face(img, g, STONE_PALE, seed=311, bw=13, bh=7)
    y0, y1 = colonnade(img, g, n=5, cw=7, inset=2)
    dw, dh = 18, min(26, y1 - y0)
    V.plank_door(img, g["cx"] - dw // 2, y1 - dh + 1, dw, dh)
    px(img, g["cx"], y1 - dh // 2, BRASS[3])
    steps(img, g["cx"] - 28, g["body_bot"], 56, 5)
    # sunburst emblem in the gable, where a pediment's tympanum would sit
    cy = g["apex_y"] + 12
    rect(img, g["cx"] - 4, cy, 9, 6, BRASS[2])
    hline(img, g["cx"] - 3, g["cx"] + 3, cy, BRASS[4])
    for a in (-8, -5, 5, 8):
        vline(img, g["cx"] + a, cy + 1, cy + 4, BRASS[1])
    for bx in (g["body_x"] - 4, g["body_x"] + g["body_w"] + 1):  # braziers
        rect(img, bx, g["body_bot"] - 9, 6, 3, IRON_M[2])
        vline(img, bx + 2, g["body_bot"] - 6, g["body_bot"] - 1, IRON_M[1])
        vline(img, bx + 3, g["body_bot"] - 6, g["body_bot"] - 1, IRON_M[3])
        rect(img, bx + 1, g["body_bot"] - 12, 4, 3, T.FIRE[2])
        px(img, bx + 2, g["body_bot"] - 14, T.FIRE[3])
        px(img, bx + 3, g["body_bot"] - 13, T.FIRE[4])


def temple():
    return house(96, 112, roof=SLATE_COOL, roof_frac=0.52, top_frac=0.86,
                 wall="plaster", seed=311, base_frac=0.36, body_frac=0.84,
                 chimneys=0, windows=0, door=False, gable_window=False,
                 extra=_temple_extra)


def _courthouse_extra(img, g):
    V.stone_face(img, g, STONE_PALE, seed=321, bw=12, bh=7)
    y0, y1 = colonnade(img, g, n=4, cw=7)
    dw, dh = 22, min(26, y1 - y0)
    V.double_door(img, g["cx"] - dw // 2, y1 - dh + 1, dw, dh)
    steps(img, g["cx"] - 24, g["body_bot"], 48, 4)
    # scales of justice in the gable
    cx, cy = g["cx"], g["apex_y"] + 9
    vline(img, cx, cy, cy + 9, BRASS[2])
    hline(img, cx - 8, cx + 8, cy + 2, BRASS[3])
    for sx in (cx - 8, cx + 8):
        vline(img, sx, cy + 2, cy + 4, BRASS[2])
        hline(img, sx - 2, sx + 2, cy + 5, BRASS[3])
        hline(img, sx - 1, sx + 1, cy + 6, BRASS[1])
    px(img, cx, cy - 1, BRASS[4])


def courthouse():
    return house(96, 96, roof=SLATE, roof_frac=0.52, top_frac=0.84,
                 wall="plaster", seed=321, base_frac=0.38, body_frac=0.84,
                 chimneys=2, chimney_side=1, windows=0, door=False,
                 gable_window=False, extra=_courthouse_extra)


def _bathhouse_extra(img, g):
    V.stone_face(img, g, STONE_PALE, seed=331, bw=11, bh=6)
    # arcade of arches with the pools glinting inside
    n, aw = 4, 12
    span = g["body_w"] - 10
    gap = (span - n * aw) / float(n - 1)
    ah = min(26, g["base_h"] + 3)
    ay = g["body_bot"] - ah
    for i in range(n):
        ax = int(g["body_x"] + 5 + i * (aw + gap))
        arch_opening(img, ax, ay, aw, ah, STONE_PALE, fill=WATER_M[1])
        for j in range(6):
            yy = g["body_bot"] - 6 + (j % 3)
            hline(img, ax + 1, ax + aw - 2, yy - j,
                  WATER_M[2] if j % 2 else WATER_M[3])
        hline(img, ax + 2, ax + aw - 3, g["body_bot"] - 3, WATER_M[4])
    V.ledge_band(img, g["body_x"] - 1, g["body_bot"] - 1, g["body_w"] + 2, 2)
    ridge_lantern(img, g, int(g["roof_h"] * 0.52), 19, 11, lit=True)
    oc = g["apex_y"] + 8                                   # oculus in the gable
    for j in range(-5, 6):
        half = (max(0.0, 25 - j * j)) ** 0.5
        x0, x1 = int(round(g["cx"] - half)), int(round(g["cx"] + half))
        hline(img, x0, x1, oc + j, WATER_M[2] if (j + 5) % 3 else WATER_M[1])
        px(img, x0, oc + j, V.BEAM_DK)
        px(img, x1, oc + j, V.BEAM_DK)
    hline(img, g["cx"] - 4, g["cx"] + 3, oc - 4, STONE_PALE[4])
    vline(img, g["cx"], oc - 4, oc + 4, STONE_PALE[3])
    for i, sx in enumerate((g["cx"] - 13, g["cx"] + 10)):  # steam off the vent
        for j in range(4):
            px(img, sx + (j % 2), int(g["roof_h"] * 0.32) - j - i * 2,
               STONE_PALE[4])


def bathhouse():
    return house(88, 80, roof=SLATE_COOL, roof_frac=0.52, top_frac=0.88,
                 wall="plaster", seed=331, base_frac=0.34, body_frac=0.86,
                 chimneys=0, windows=0, door=False, gable_window=False,
                 extra=_bathhouse_extra)


# ---------------------------------------------------------------------------
# Residences
# ---------------------------------------------------------------------------

def _manor_a_extra(img, g):
    dw = 16
    dh = min(g["base_h"] - 2, 22)
    dx = g["cx"] - dw // 2
    dy = g["body_bot"] - 1 - dh
    V.plank_door(img, dx, dy, dw, dh)
    for cx in (dx - 8, dx + dw + 2):                       # columned entry
        column(img, cx, dy - 2, 6, dh + 3)
    entablature(img, dx - 10, dy - 7, dw + 22, STONE_PALE, h=5)
    steps(img, dx - 12, g["body_bot"], dw + 24, 3)
    for sx in (g["body_x"] + 4, g["body_x"] + g["body_w"] - 13):
        V.win4(img, sx, g["wall_y"] + 4, 9, 10, lit=(sx < g["cx"]))


def manor_a():
    return house(88, 104, roof=SLATE, roof_frac=0.56, top_frac=0.84,
                 wall="plaster", seed=341, base_frac=0.32, body_frac=0.82,
                 chimneys=2, chimney_side=1, windows=0, door=False,
                 extra=_manor_a_extra)


def _manor_b_extra(img, g):
    """Corner turret projecting toward the camera on the right flank."""
    tcx = g["body_x"] + g["body_w"] - 4
    tw = 19
    ttop = int(g["roof_h"] * 0.52)
    V.fieldstone(img, tcx - tw // 2, ttop, tw, g["body_bot"] - ttop, FIELDSTONE,
                 seed=71)
    V.ledge_band(img, tcx - tw // 2 - 1, g["body_bot"] - 1, tw + 2, 2)
    T.shade_band(img, tcx - tw // 2, ttop, tw, 3, strength=2)
    V.slate_cone(img, tcx, ttop - 21, 22, tw / 2.0 + 1, g["roof"], seed=72,
                 eaves=2, flare=1.5, shoulder=0.5)
    for sy in (ttop + 6, ttop + 22):
        V.win4(img, tcx - 4, sy, 8, 9, lit=(sy == ttop + 6))
    dw = 15
    dh = min(g["base_h"] - 2, 21)
    V.plank_door(img, g["body_x"] + 9, g["body_bot"] - 1 - dh, dw, dh)
    steps(img, g["body_x"] + 8, g["body_bot"], dw + 2, 3)
    V.win4(img, g["body_x"] + 4, g["wall_y"] + 4, 9, 10, lit=True)


def manor_b():
    return house(88, 104, roof=SLATE_WARM, roof_frac=0.56, top_frac=0.80,
                 wall="timber", seed=342, base_frac=0.30, body_frac=0.78,
                 chimneys=1, chimney_side=-1, windows=0, door=False,
                 extra=_manor_b_extra)


def _inn_extra(img, g):
    dw = 15
    dh = min(g["base_h"] - 2, 21)
    V.plank_door(img, g["cx"] - dw // 2, g["body_bot"] - 1 - dh, dw, dh)
    V.eave_sign(img, g, BRASS[3], side=-1, w=11, h=12)
    V.barrel(img, g["body_x"] + g["body_w"] - 10, g["body_bot"] - 10)
    V.barrel(img, g["body_x"] + g["body_w"] - 18, g["body_bot"] - 10)
    lx = g["cx"] + dw // 2 + 5                             # lantern by the door
    vline(img, lx, g["body_bot"] - 22, g["body_bot"] - 18, IRON_M[2])
    rect(img, lx - 1, g["body_bot"] - 18, 4, 5, IRON_M[1])
    rect(img, lx, g["body_bot"] - 17, 2, 3, T.GLASS_LIT)


def inn():
    return house(88, 96, roof=SLATE_WARM, roof_frac=0.56, top_frac=0.80,
                 wall="timber", seed=351, base_frac=0.30, body_frac=0.80,
                 chimneys=2, chimney_side=1, windows=2, lit=True, door=False,
                 extra=_inn_extra)


def _tavern_extra(img, g):
    V.eave_sign(img, g, BANNER_RED[3], side=-1, w=10, h=12)
    V.barrel(img, g["body_x"] + 3, g["body_bot"] - 10)
    V.barrel(img, g["body_x"] + 11, g["body_bot"] - 10)
    V.crate(img, g["body_x"] + g["body_w"] - 11, g["body_bot"] - 9, 8)
    bx = g["body_x"] + g["body_w"] - 26                    # bench under the window
    rect(img, bx, g["body_bot"] - 7, 13, 2, TIMBER[2])
    hline(img, bx, bx + 12, g["body_bot"] - 7, TIMBER[4])
    vline(img, bx + 1, g["body_bot"] - 5, g["body_bot"] - 1, TIMBER_DK[1])
    vline(img, bx + 11, g["body_bot"] - 5, g["body_bot"] - 1, TIMBER_DK[1])


def tavern():
    return house(80, 88, roof=SLATE, roof_frac=0.60, top_frac=0.78,
                 wall="plaster", seed=352, base_frac=0.28, body_frac=0.78,
                 chimneys=1, chimney_side=1, windows=2, lit=True, door=True,
                 extra=_tavern_extra)


# ---------------------------------------------------------------------------
# Trades — the shopfronts survive the restyle
# ---------------------------------------------------------------------------

def _bakery_goods(img, x, cy, cw, top):
    for i in range(4):                                     # loaves on the counter
        gx = x + 3 + i * 9
        rect(img, gx, cy - 4, 7, 4, STRAW[2])
        hline(img, gx + 1, gx + 5, cy - 4, STRAW[4])
        px(img, gx + 3, cy - 3, STRAW[1])
        px(img, gx, cy - 4, (0, 0, 0, 0))
        px(img, gx + 6, cy - 4, (0, 0, 0, 0))
    for i in range(2):                                     # racks in the shop
        hline(img, x + 2, x + cw - 3, top + 5 + i * 6, TIMBER[1])
        for j in range(4):
            px(img, x + 5 + j * 9, top + 4 + i * 6, STRAW[3])
            px(img, x + 6 + j * 9, top + 4 + i * 6, STRAW[2])
    px(img, x + cw // 2, top + 3, T.FIRE[3])               # oven mouth glow
    px(img, x + cw // 2 + 1, top + 3, T.FIRE[2])


def _bakery_extra(img, g):
    V.shop_bay(img, g, _bakery_goods, seed=361)
    V.shop_awning(img, g, y=g["stone_top"] - 8)
    V.eave_sign(img, g, STRAW[3], side=-1)


def bakery():
    return house(72, 80, roof=SLATE_WARM, roof_frac=0.55, top_frac=0.80,
                 wall="plaster", seed=361, base_frac=0.34, body_frac=0.80,
                 chimneys=2, chimney_side=1, windows=0, door=False,
                 extra=_bakery_extra)


def _butcher_goods(img, x, cy, cw, top):
    for i in range(4):                                     # carcasses on hooks
        hx = x + 5 + i * 9
        vline(img, hx, top + 2, top + 4, IRON_M[3])
        rect(img, hx - 2, top + 5, 5, 8, V.MEAT)
        hline(img, hx - 2, hx + 2, top + 5, V.MEAT_LIT)
        px(img, hx, top + 8, mid(V.MEAT_LIT, STONE_PALE[4]))
    rect(img, x + 3, cy - 4, 10, 4, V.MEAT_LIT)            # cuts on the block
    hline(img, x + 4, x + 11, cy - 4, mid(V.MEAT_LIT, STONE_PALE[4]))
    rect(img, x + cw - 15, cy - 3, 9, 3, V.MEAT)
    vline(img, x + cw - 5, cy - 7, cy - 1, IRON_M[3])      # cleaver
    rect(img, x + cw - 7, cy - 7, 4, 3, IRON_M[4])


def _butcher_extra(img, g):
    V.shop_bay(img, g, _butcher_goods, seed=362)
    V.eave_sign(img, g, V.MEAT_LIT, side=-1)


def butcher():
    return house(72, 80, roof=SLATE, roof_frac=0.55, top_frac=0.78,
                 wall="timber", seed=362, base_frac=0.34, body_frac=0.80,
                 chimneys=1, chimney_side=-1, windows=0, door=False,
                 extra=_butcher_extra)


def _apothecary_extra(img, g):
    """Bay window of coloured bottles — the one place saturation is earned."""
    bx = g["body_x"] + 4
    bw_ = g["body_w"] - 8
    bh_ = 20
    by = g["body_bot"] - 4 - bh_
    rect(img, bx - 2, by - 2, bw_ + 4, bh_ + 3, V.BEAM_DK)
    V.dark_bay(img, bx, by, bw_, bh_, TIMBER_DK)
    for i in range(3):
        hline(img, bx, bx + bw_ - 1, by + 5 + i * 6, TIMBER[1])
        for j in range(5):
            cxx = bx + 3 + j * 9
            c = (BANNER_GREEN[3], BANNER_BLUE[3], COPPER[3], BANNER_RED[3],
                 WATER_M[3])[(i + j) % 5]
            rect(img, cxx, by + 2 + i * 6, 3, 3, c)
            px(img, cxx + 1, by + 1 + i * 6, STONE_PALE[4])
    for sx in range(bx, bx + bw_, 10):
        vline(img, sx, by, by + bh_ - 1, V.BEAM_DK)
    hline(img, bx - 2, bx + bw_ + 1, by + bh_ + 1, STONE_PALE[4])
    dh = min(g["body_bot"] - 1 - (by + bh_ + 2), 12)
    if dh >= 7:
        V.plank_door(img, g["cx"] - 6, g["body_bot"] - 1 - dh, 12, dh,
                     arched=False)
    V.eave_sign(img, g, BANNER_GREEN[3], side=-1)


def apothecary():
    return house(72, 88, roof=SLATE_COOL, roof_frac=0.58, top_frac=0.80,
                 wall="plaster", seed=363, base_frac=0.32, body_frac=0.80,
                 chimneys=1, chimney_side=1, windows=0, door=False,
                 extra=_apothecary_extra)


def _tailor_goods(img, x, cy, cw, top):
    for i, c in enumerate((BANNER_BLUE, BANNER_RED, BANNER_GREEN, COPPER)):
        bx = x + 3 + i * 9
        rect(img, bx, top + 3, 7, 12, c[2])                # bolts on the shelf
        hline(img, bx, bx + 6, top + 3, c[4])
        vline(img, bx + 6, top + 4, top + 14, c[1])
        px(img, bx + 2, top + 8, c[4])
    rect(img, x + 3, cy - 5, 13, 5, STONE_PALE[3])         # bolt on the counter
    hline(img, x + 3, x + 15, cy - 5, STONE_PALE[4])
    rect(img, x + cw - 13, cy - 4, 10, 4, BANNER_BLUE[3])
    px(img, x + cw - 8, cy - 6, IRON_M[4])                 # shears
    px(img, x + cw - 6, cy - 6, IRON_M[4])


def _tailor_extra(img, g):
    V.shop_bay(img, g, _tailor_goods, seed=364)
    V.shop_awning(img, g, y=g["stone_top"] - 8)
    V.eave_sign(img, g, BANNER_BLUE[3], side=-1)


def tailor():
    return house(72, 80, roof=SLATE, roof_frac=0.55, top_frac=0.82,
                 wall="plank", seed=364, base_frac=0.34, body_frac=0.80,
                 chimneys=1, chimney_side=-1, windows=0, door=False,
                 extra=_tailor_extra)


def _brewery_extra(img, g):
    """Copper mash tun steaming in an open bay on the right."""
    bx = g["body_x"] + g["body_w"] - 30
    by = g["stone_top"] - 5
    bot = g["body_bot"] - 1
    V.dark_bay(img, bx, by, 28, bot - by + 1)
    for sx in (bx - 2, bx + 28):
        vline(img, sx, by - 2, bot, V.POST)
        vline(img, sx + 1, by - 2, bot, V.POST_LIT)
    vx, vy, vw, vh = bx + 6, bot - 19, 15, 18
    for j in range(vh):
        bulge = 1 if 3 < j < vh - 3 else 0
        x0, x1 = vx - bulge, vx + vw - 1 + bulge
        for x in range(x0, x1 + 1):
            u = (x - x0) / float(max(1, x1 - x0))
            c = COPPER[0] if u < 0.12 or u > 0.86 else (
                COPPER[3] if 0.22 < u < 0.36 else
                (COPPER[2] if u < 0.62 else COPPER[1]))
            px(img, x, vy + j, c)
        if j in (2, vh - 4):
            hline(img, x0, x1, vy + j, IRON_M[2])
            hline(img, x0, x1, vy + j + 1, IRON_M[1])
    hline(img, vx - 1, vx + vw, vy, COPPER[3])
    hline(img, vx, vx + vw - 1, vy - 1, COPPER[4])
    hline(img, vx, vx + vw - 1, vy + vh - 1, COPPER[0])
    rect(img, vx + 7, vy - 5, 5, 4, IRON_M[2])             # flue off the tun
    hline(img, vx + 7, vx + 11, vy - 5, IRON_M[4])
    for j in range(4):
        px(img, vx + 8 + (j % 2), vy - 7 - j, STONE_PALE[3])
    rect(img, vx + 2, bot - 3, 4, 3, IRON_M[2])            # tap and pail
    px(img, vx + 6, bot - 2, COPPER[3])
    V.barrel(img, g["body_x"] + 4, g["body_bot"] - 10)
    V.barrel(img, g["body_x"] + 14, g["body_bot"] - 10)


def brewery():
    return house(80, 88, roof=SLATE, roof_frac=0.58, top_frac=0.82,
                 wall="timber", seed=365, base_frac=0.34, body_frac=0.82,
                 chimneys=2, chimney_side=1, windows=1, lit=True, door=False,
                 extra=_brewery_extra)


# ---------------------------------------------------------------------------
# Utility buildings
# ---------------------------------------------------------------------------

def _barracks_extra(img, g):
    V.stone_face(img, g, FIELDSTONE, seed=371, bw=10, bh=6)
    dw = 20
    dh = min(g["base_h"] - 2, 22)
    dx = g["cx"] - dw // 2
    V.double_door(img, dx, g["body_bot"] - 1 - dh, dw, dh)
    wall_banner(img, g["body_x"] + 4, g["wall_y"] + 3, 18, BANNER_RED)
    rx = g["body_x"] + g["body_w"] - 24                    # weapon rack
    hline(img, rx, rx + 16, g["body_bot"] - 15, TIMBER[1])
    hline(img, rx, rx + 16, g["body_bot"] - 2, TIMBER[1])
    for i in range(5):
        vline(img, rx + 2 + i * 3, g["body_bot"] - 16, g["body_bot"] - 3,
              TIMBER[2])
        px(img, rx + 2 + i * 3, g["body_bot"] - 18, IRON_M[3])
        px(img, rx + 2 + i * 3, g["body_bot"] - 17, IRON_M[4])
    for sx in (dx - 13, dx + dw + 5):                      # shields by the door
        rect(img, sx, g["body_bot"] - 21, 8, 7, BANNER_RED[2])
        hline(img, sx, sx + 7, g["body_bot"] - 21, BANNER_RED[3])
        hline(img, sx + 1, sx + 6, g["body_bot"] - 15, BANNER_RED[1])
        px(img, sx + 3, g["body_bot"] - 14, BANNER_RED[1])
        px(img, sx + 3, g["body_bot"] - 19, BRASS[3])


def barracks():
    return house(96, 80, roof=SLATE_DK, roof_frac=0.50, top_frac=0.86,
                 wall="plaster", seed=371, base_frac=0.38, body_frac=0.84,
                 chimneys=2, chimney_side=1, windows=0, door=False,
                 extra=_barracks_extra)


def _stable_extra(img, g):
    """Three stall bays with half-doors and hay poking over them."""
    base = g["body_bot"] - 1
    n, bw_ = 3, 16
    span = g["body_w"] - 10
    gap = (span - n * bw_) / float(n - 1)
    top = g["stone_top"] - 3
    for i in range(n):
        bx = int(g["body_x"] + 5 + i * (bw_ + gap))
        rect(img, bx - 2, top - 2, bw_ + 4, base - top + 4, TIMBER_DK[1])
        hline(img, bx - 2, bx + bw_ + 1, top - 2, TIMBER[3])
        V.dark_bay(img, bx, top, bw_, base - top + 1)
        V.boards_v(img, bx, base - 13, bw_, 14, V.BOARD_LIGHT, seed=382 + i,
                   pw=4)
        hline(img, bx, bx + bw_ - 1, base - 14, TIMBER_DK[0])
        hline(img, bx, bx + bw_ - 1, base - 13, V.BOARD_LIGHT[4])
        hline(img, bx, bx + bw_ - 1, base - 4, IRON_M[2])
        hline(img, bx, bx + bw_ - 1, base - 3, IRON_M[1])
        vline(img, bx, base - 13, base, TIMBER_DK[0])
        vline(img, bx + bw_ - 1, base - 13, base, TIMBER_DK[0])
        for j in range(3):
            px(img, bx + 4 + j * 5, base - 14, STRAW[3])
            px(img, bx + 5 + j * 5, base - 13, STRAW[2])
    hy = g["apex_y"] + 5                                   # hay loft in the gable
    hw = 18
    rect(img, g["cx"] - hw // 2 - 1, hy - 1, hw + 2, 14, V.BEAM_DK)
    V.dark_bay(img, g["cx"] - hw // 2, hy, hw, 12, TIMBER_DK)
    for i in range(11):
        px(img, g["cx"] - 6 + i, hy + 8 + (i % 3), STRAW[3])
        px(img, g["cx"] - 6 + i, hy + 9 + (i % 3), STRAW[1])


def stable():
    return house(88, 72, roof=SLATE_WARM, roof_frac=0.48, top_frac=0.86,
                 wall="plank", seed=381, base_frac=0.38, body_frac=0.84,
                 chimneys=0, windows=0, door=False, gable_window=False,
                 extra=_stable_extra)


def _warehouse_extra(img, g):
    V.cargo_doors(img, g, 36)
    V.loft_hoist(img, g)
    for i in range(3):
        V.crate(img, g["body_x"] + 3 + (i % 2) * 9,
                g["body_bot"] - 9 - (i // 2) * 8, 8)
    V.barrel(img, g["body_x"] + g["body_w"] - 10, g["body_bot"] - 10)
    V.barrel(img, g["body_x"] + g["body_w"] - 18, g["body_bot"] - 10)


def warehouse():
    return house(96, 80, roof=SLATE, roof_frac=0.50, top_frac=0.86,
                 wall="plank", seed=391, base_frac=0.38, body_frac=0.84,
                 chimneys=0, windows=2, lit=False, door=False,
                 extra=_warehouse_extra)


def _granary_extra(img, g):
    """Lift the store off the ground on staddle stones — vermin can't climb
    a mushroom cap, which is the whole point of the form."""
    w, h = g["w"], g["h"]
    floor = g["body_bot"] - 11
    for y in range(floor + 3, h):                          # clear the ground
        for x in range(w):
            px(img, x, y, (0, 0, 0, 0))
    T.drop_shadow(img, g["cx"], h - 2, g["bod"])
    hline(img, g["body_x"] - 1, g["body_x"] + g["body_w"], floor, V.POST_LIT)
    hline(img, g["body_x"] - 1, g["body_x"] + g["body_w"], floor + 1, V.BEAM_DK)
    hline(img, g["body_x"] - 1, g["body_x"] + g["body_w"], floor + 2, V.BEAM_DK)
    for sx in (g["body_x"] + 4, g["cx"] - 5, g["body_x"] + g["body_w"] - 14):
        V.fieldstone(img, sx, floor + 7, 10, h - floor - 8, FIELDSTONE, seed=401)
        rect(img, sx - 2, floor + 3, 14, 4, FIELDSTONE[3])  # mushroom cap
        hline(img, sx - 2, sx + 11, floor + 3, FIELDSTONE[4])
        hline(img, sx - 2, sx + 11, floor + 6, FIELDSTONE[1])
    for r in range(3):                                     # vent slots
        for c in range(4):
            vx = g["body_x"] + 6 + c * 11
            vy = g["wall_y"] + 5 + r * 11
            if vy + 4 >= floor:
                continue
            rect(img, vx, vy, 6, 3, T.CHARRED[0])
            hline(img, vx, vx + 5, vy - 1, TIMBER[4])
            hline(img, vx, vx + 5, vy + 3, TIMBER[0])
    dh = 20                                                # loading door + ladder
    V.plank_door(img, g["cx"] - 7, floor - dh, 15, dh)
    for j in range(6):
        hline(img, g["cx"] - 5, g["cx"] + 5, floor + 4 + j * 2, TIMBER[2])
    vline(img, g["cx"] - 6, floor + 3, h - 2, TIMBER[1])
    vline(img, g["cx"] + 6, floor + 3, h - 2, TIMBER[1])


def granary():
    return house(72, 96, roof=SLATE_WARM, roof_frac=0.44, top_frac=0.84,
                 wall="plank", seed=402, base_frac=0.12, body_frac=0.80,
                 chimneys=0, windows=0, door=False, gable_window=True,
                 extra=_granary_extra)


def watchtower():
    w, h = 48, 96
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 20)
    base_y = h - 4
    cx = (w - 1) / 2.0
    top = 28
    spans = tower_shaft(img, cx, top, base_y, [(0.0, 14), (1.0, 19)],
                        FIELDSTONE, seed=411)
    V.ledge_band(img, 3, base_y + 1, 42, 3)
    rect(img, 5, top - 4, 38, 4, FIELDSTONE[2])            # corbelled parapet
    hline(img, 5, 42, top - 4, FIELDSTONE[4])
    hline(img, 5, 42, top - 1, FIELDSTONE[0])
    crenellation(img, 6, top - 15, 36, 11, FIELDSTONE, phase=2)
    V.slate_cone(img, cx, 2, 15, 13.0, SLATE_DK, seed=412, eaves=1, flare=1.5,
                 shoulder=0.5)                             # roofed lookout
    for sx in (13, 33):
        vline(img, sx, 17, top - 15, TIMBER_DK[1])
        vline(img, sx + 1, 17, top - 15, TIMBER[3])
    rect(img, 20, top - 21, 7, 4, IRON_M[2])               # brazier
    rect(img, 21, top - 24, 5, 3, T.FIRE[2])
    px(img, 23, top - 26, T.FIRE[3])
    px(img, 22, top - 25, T.FIRE[4])
    V.win4(img, int(cx) - 4, top + 14, 8, 9, lit=True)
    V.win4(img, int(cx) - 4, top + 34, 8, 9)
    V.plank_door(img, int(cx) - 6, base_y - 19, 12, 20)
    T.outline(img, SOFT)
    return img


# ---------------------------------------------------------------------------
# Fortress — a wall is not a house, but it is the same stone and the same light
# ---------------------------------------------------------------------------

def fort_wall_h():
    """32x48, seamless when repeated horizontally: merlons straddle the seam,
    every course spans the full canvas width so outline() adds no side edge,
    and every tone keys off absolute position so neighbours match."""
    w, h = 32, 48
    img = T.canvas(w, h)
    crenellation(img, 0, 0, w, 11, FIELDSTONE, phase=2)
    slab_deck(img, 0, 13, w, 8, FIELDSTONE, seed=421, s=8)
    hline(img, 0, w - 1, 21, FIELDSTONE[4])                # front lip
    hline(img, 0, w - 1, 22, FIELDSTONE[0])
    V.ashlar_tile(img, 0, 23, w, 21, FIELDSTONE, bw=8, bh=5, seed=2)
    T.shade_band(img, 0, 23, w, 3, strength=2)             # AO under the lip
    hline(img, 0, w - 1, 44, FIELDSTONE[1])
    V.ashlar_tile(img, 0, 45, w, 2, STONE_DK, bw=8, bh=3, seed=1)
    hline(img, 0, w - 1, 47, STONE_DK[1])
    T.outline(img, SOFT)
    return img


def fort_wall_v():
    """32x64, seamless when repeated vertically: the run is seen from above
    with parapets down both flanks, all patterns on an 8px vertical period."""
    w, h = 32, 64
    img = T.canvas(w, h)
    slab_deck(img, 7, 0, 18, h, FIELDSTONE, seed=431, s=8)
    R = FIELDSTONE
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
    T.outline(img, SOFT)
    return img


def fort_tower():
    w, h = 48, 88
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 21)
    base_y = h - 4
    cx = (w - 1) / 2.0
    top = 26
    tower_shaft(img, cx, top, base_y, [(0.0, 16), (1.0, 21)], FIELDSTONE,
                seed=441)
    V.ledge_band(img, 1, base_y + 1, 46, 3)
    rect(img, 2, top - 5, 44, 5, FIELDSTONE[2])            # machicolated head
    hline(img, 2, 45, top - 5, FIELDSTONE[4])
    hline(img, 2, 45, top - 1, FIELDSTONE[0])
    for sx in range(4, 45, 5):                             # corbels
        px(img, sx, top, FIELDSTONE[0])
        px(img, sx + 1, top, FIELDSTONE[3])
    crenellation(img, 3, top - 16, 42, 11, FIELDSTONE, phase=1)
    V.slate_cone(img, cx, 1, 16, 14.0, SLATE_DK, seed=442, eaves=1, flare=1.5,
                 shoulder=0.5)
    V.win4(img, int(cx) - 4, top + 12, 8, 9, lit=True)
    for sy in (top + 28, top + 42):                        # arrow slits
        for sx in (int(cx) - 12, int(cx) + 9):
            rect(img, sx, sy, 3, 9, T.CHARRED[0])
            hline(img, sx, sx + 2, sy - 1, FIELDSTONE[4])
            hline(img, sx, sx + 2, sy + 9, FIELDSTONE[1])
    V.plank_door(img, int(cx) - 6, base_y - 19, 12, 20)
    T.outline(img, SOFT)
    return img


def fort_gate():
    w, h = 96, 80
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 44)
    base_y = h - 4
    cx = w // 2
    V.ashlar_tile(img, 24, 22, 48, base_y - 21, FIELDSTONE, bw=9, bh=5, seed=3)
    crenellation(img, 24, 10, 48, 10, FIELDSTONE, phase=4)
    hline(img, 24, 71, 21, FIELDSTONE[0])
    for tx in (2, 70):                                     # flanking towers
        V.ashlar_tile(img, tx, 14, 24, base_y - 13, STONE_DK, bw=8, bh=5,
                      seed=5)
        crenellation(img, tx, 2, 24, 10, STONE_DK, phase=2)
        hline(img, tx, tx + 23, 13, STONE_DK[0])
        V.ledge_band(img, tx - 1, base_y + 1, 26, 3)
        for sy in (26, 42):
            rect(img, tx + 10, sy, 3, 10, T.CHARRED[0])
            hline(img, tx + 10, tx + 12, sy - 1, STONE_DK[4])
    V.ledge_band(img, 23, base_y + 1, 50, 3)
    gw, gh = 30, 40                                        # gateway
    arch_opening(img, cx - gw // 2, base_y - gh + 1, gw, gh, FIELDSTONE)
    portcullis(img, cx - gw // 2 + 2, base_y - gh + 8, gw - 4, gh - 9)
    rect(img, cx - 20, base_y - gh - 6, 40, 5, FIELDSTONE[2])   # machicolation
    hline(img, cx - 20, cx + 19, base_y - gh - 6, FIELDSTONE[4])
    hline(img, cx - 20, cx + 19, base_y - gh - 2, FIELDSTONE[0])
    for sx in range(cx - 17, cx + 18, 6):
        rect(img, sx, base_y - gh - 5, 3, 3, T.CHARRED[0])
    for bx in (19, w - 27):
        wall_banner(img, bx, 26, 26, BANNER_RED)
    T.outline(img, SOFT)
    return img


def fort_keep():
    w, h = 128, 136
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 56)
    base_y = h - 5
    cx = w // 2
    bx, bw_ = 20, 88
    btop = 30
    V.ashlar_tile(img, bx, btop, bw_, base_y - btop + 1, FIELDSTONE, bw=11,
                  bh=6, seed=4)
    V.ledge_band(img, bx - 2, base_y + 1, bw_ + 4, 4)
    V.ledge_band(img, bx - 1, btop + 30, bw_ + 2, 3)
    crenellation(img, bx, btop - 12, bw_, 10, FIELDSTONE, phase=3)
    hline(img, bx, bx + bw_ - 1, btop - 1, FIELDSTONE[0])
    for tx in (4, w - 32):                                 # corner turrets
        V.ashlar_tile(img, tx, 22, 28, base_y - 21, STONE_DK, bw=9, bh=5,
                      seed=6)
        V.ledge_band(img, tx - 1, base_y + 1, 30, 4)
        crenellation(img, tx, 10, 28, 10, STONE_DK, phase=2)
        hline(img, tx, tx + 27, 21, STONE_DK[0])
        V.slate_cone(img, tx + 14, 1, 11, 13.0, SLATE_DK, seed=463, eaves=1,
                     flare=1.0, shoulder=0.5)
        for sy in (36, 54, 72):
            rect(img, tx + 12, sy, 4, 11, T.CHARRED[0])
            hline(img, tx + 12, tx + 15, sy - 1, STONE_DK[4])
            hline(img, tx + 12, tx + 15, sy + 11, STONE_DK[1])
    for sx in (cx - 30, cx - 6, cx + 18):                  # great hall windows
        V.arch_win(img, sx, btop + 8, 12, 20, lit=(sx == cx - 6))
    for sx in (cx - 26, cx + 14):
        V.win4(img, sx, btop + 40, 10, 11, lit=True)
    gw, gh = 26, 34                                        # gate
    arch_opening(img, cx - gw // 2, base_y - gh + 1, gw, gh, FIELDSTONE)
    V.double_door(img, cx - gw // 2 + 3, base_y - gh + 9, gw - 6, gh - 10)
    steps(img, cx - 16, base_y + 1, 32, 4)
    wall_banner(img, bx + 6, btop + 3, 30, BANNER_RED)
    wall_banner(img, bx + bw_ - 14, btop + 3, 30, BANNER_BLUE)
    T.outline(img, SOFT)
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
