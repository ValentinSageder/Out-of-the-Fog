"""Hohenfels, the Royal City — art for the three-ring imperial capital.

DESIGN.md section 8: a huge walled capital of three concentric rings.

  outer commons  — ordinary houses: boarded gables, rubble footings
  noble quarter  — dressed ashlar, quoins, heraldic banners, grander roofs
  palace ward    — white marble, blue-and-gold roofs, gilded trim, columns

Everything here is drawn in ONE camera and ONE rendering language, the
reference village idiom:

  * the roof RIDGE RUNS FRONT-TO-BACK, so the camera sees two roof planes
    meeting along a vertical ridge and the near end closing in a gable that
    points up.  The roof silhouette is a hexagon — short far eave on top,
    sides flaring with perspective, chevron bottom edge where the gable
    projects toward the viewer (``ridge_roof``).
  * roofs are chunky, individually readable tiles in staggered courses with
    real tone variation (``townstyle.slate_field`` / ``tile_seams``).
  * the palette is muted and desaturated: grey-brown slate, warm mid-brown
    boarding, grey fieldstone, cream plaster, dressed warm-grey ashlar.
  * outlines are SOFT_OUTLINE (#2e261e), a warm dark brown, never black.

The three registers stay legible through MATERIAL and SCALE, not through
different cameras: commons = boarded gable over rubble; noble = ashlar gable
over a dressed plinth, bigger and multi-bay; palace = marble under muted
royal-blue tiles with gilded ridges, domes and colonnades.

Two rival houses hang their arms all over the middle and inner rings:
  von Falkenrath  crimson / gold   falcon displayed
  von Drachenstein deep blue / silver dragon
Their colours stay saturated on purpose — they are the accent the muted
base palette exists to set off.

Every filename is prefixed ``hoh_``. Run:  python3 tools/townart/gen_hohenfels.py
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import townstyle as T  # noqa: E402

OUTLINE = T.SOFT_OUTLINE          # warm dark brown; the whole city uses it

# ---------------------------------------------------------------------------
# Palette — one muted family, three registers
# ---------------------------------------------------------------------------

# Roof tiles.  All four sit inside the reference's narrow tonal band so a
# street of mixed roofs reads as one material with weathering variation.
SLATE = T.SLATE                                    # grey-brown, the default
SLATE_WARM = T.SLATE_WARM                          # warm brown slate
SLATE_COOL = [(44, 46, 52, 255), (62, 65, 72, 255), (84, 88, 96, 255),
              (106, 110, 120, 255), (128, 133, 144, 255)]
SLATE_MOSS = [(48, 54, 46, 255), (66, 74, 62, 255), (88, 98, 82, 255),
              (110, 122, 102, 255), (134, 146, 124, 255)]

TIMBER = T.TIMBER                                  # warm mid-brown boarding
FIELD = T.FIELDSTONE                               # grey rubble footings

# Noble register: dressed warm-grey ashlar, one step lighter and cleaner
# than the commons rubble, one step darker and greyer than palace marble.
ASHLAR = [(84, 80, 74, 255), (110, 106, 98, 255), (136, 132, 122, 255),
          (160, 156, 145, 255), (184, 180, 168, 255)]
ASHLAR_DK = [(60, 58, 56, 255), (82, 80, 76, 255), (104, 102, 96, 255),
             (126, 124, 116, 255), (148, 146, 137, 255)]

# Palace register: warm off-white marble (shared with townstyle) under a
# muted royal blue, gilded with a duller gold than the raw GOLD ramp so the
# ring reads rich rather than gaudy.
MARBLE = T.MARBLE
ROYAL = [(28, 38, 58, 255), (40, 55, 82, 255), (56, 76, 108, 255),
         (76, 100, 136, 255), (102, 128, 164, 255)]
GILT = [(96, 62, 22, 255), (134, 92, 34, 255), (172, 126, 48, 255),
        (204, 162, 84, 255), (230, 198, 132, 255)]

# House colours — deliberately the most saturated things in the city.
CRIMSON = [(62, 18, 24, 255), (94, 26, 32, 255), (134, 40, 44, 255),
           (168, 60, 56, 255), (198, 92, 80, 255)]
DEEPBLUE = [(16, 24, 48, 255), (26, 40, 76, 255), (40, 62, 106, 255),
            (60, 88, 138, 255), (92, 120, 168, 255)]
SILVER = [(96, 102, 112, 255), (132, 139, 150, 255), (170, 177, 189, 255),
          (204, 211, 222, 255), (234, 239, 246, 255)]

# Muted market cloth — awnings still read as cloth without shouting.
AWN_RED = [(74, 34, 32, 255), (104, 46, 40, 255), (140, 64, 52, 255),
           (170, 94, 74, 255), (198, 130, 104, 255)]
AWN_BLUE = [(32, 44, 60, 255), (46, 64, 86, 255), (64, 88, 114, 255),
            (88, 116, 144, 255), (118, 148, 174, 255)]
CREAM = [(150, 142, 126, 255), (178, 170, 152, 255), (204, 196, 176, 255),
         (224, 217, 198, 255), (240, 235, 220, 255)]

INK = (30, 26, 24, 255)          # dark interior of arches / passages / bays
INK2 = (46, 40, 36, 255)

FALKENRATH = "falkenrath"
DRACHENSTEIN = "drachenstein"


def darker(ramp):
    return [ramp[0], ramp[0], ramp[1], ramp[2], ramp[3]]


def lighter(ramp):
    return [ramp[1], ramp[2], ramp[3], ramp[4], ramp[4]]


# ---------------------------------------------------------------------------
# Masonry
# ---------------------------------------------------------------------------

def _hash_tone(seed, col, row, ramp, choices=(2, 2, 2, 3, 1), period=None):
    """Deterministic per-block tone. With `period` set the pattern repeats
    every `period` block columns, which is what makes wall runs tileable."""
    if period:
        col %= period
    h = (seed * 2654435761 + col * 40503 + row * 12289) & 0x7FFFFFFF
    h ^= h >> 7
    return ramp[choices[h % len(choices)]]


def ashlar(img, x, y, w, h, ramp=ASHLAR, seed=0, bw=8, bh=5,
           period=None, quoins=False, qramp=None):
    """Coursed dressed stone: lit top edge per block, dark bed and head joints."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    T.rect(img, x, y, w, h, ramp[1])                      # joint colour
    row = 0
    for yy in range(y, y + h, bh):
        off = (bw // 2) if row % 2 else 0
        bx = x - off
        while bx < x + w:
            x0, x1 = max(x, bx), min(x + w - 1, bx + bw - 2)
            if x1 >= x0:
                tone = _hash_tone(seed, (bx - x) // bw, row, ramp, period=period)
                for yyy in range(yy, min(yy + bh - 1, y + h)):
                    T.hline(img, x0, x1, yyy, tone)
                T.hline(img, x0, x1, yy, ramp[3])
            bx += bw
        row += 1
    if quoins:
        q = qramp or lighter(ramp)
        qw = min(4, w // 4)
        for yy in range(y, y + h, bh * 2):
            hh = min(bh * 2 - 1, y + h - yy)
            if hh < 2:
                continue
            for qx in (x, x + w - qw):
                T.rect(img, qx, yy, qw, hh, q[2])
                T.hline(img, qx, qx + qw - 1, yy, q[4])
                T.hline(img, qx, qx + qw - 1, yy + hh - 1, q[1])


def rubble(img, x, y, w, h, ramp=FIELD, seed=0):
    """Rounded fieldstone footing — the commons ring's ground floor."""
    T.cobble_wall(img, x, y, w, h, ramp, seed=seed)


def string_course(img, x, y, w, ramp=MARBLE):
    """Horizontal moulding band that separates storeys."""
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + 1, ramp[2])
    T.hline(img, x, x + w - 1, y + 2, ramp[1])


def plinth(img, x, y, w, h, ramp=ASHLAR, seed=0):
    """Pale dressed-stone footing the whole structure sits on."""
    ashlar(img, x, y, w, h, ramp, seed=seed, bw=9, bh=max(3, h))
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + h - 1, ramp[1])


def gilt_band(img, x, y, w, h=2, period=8):
    """Gilded moulding. `period` divides the wall tile widths, so this stays
    safe to use on the seamlessly tiling curtain walls."""
    T.rect(img, x, y, w, h, GILT[2])
    T.hline(img, x, x + w - 1, y, GILT[4])
    T.hline(img, x, x + w - 1, y + h - 1, GILT[1])
    for sx in range(int(x) + 2, int(x + w) - 1, period):
        T.px(img, sx, y + h // 2, GILT[1])


def steps(img, cx, y, w, n=3, ramp=MARBLE):
    """Front steps, each course 2px tall and 2px wider than the one above."""
    for i in range(n):
        yy = y + i * 2
        ww = w + i * 4
        x0 = cx - ww // 2
        T.rect(img, x0, yy, ww, 2, ramp[2])
        T.hline(img, x0, x0 + ww - 1, yy, ramp[4])
        T.hline(img, x0, x0 + ww - 1, yy + 1, ramp[1])


# ---------------------------------------------------------------------------
# Battlements, walkways
# ---------------------------------------------------------------------------

def merlons(img, x, y, w, h, ramp, period=8, mw=5, phase=2, gilt=False):
    """Crenellated parapet. Gaps stay transparent so the silhouette reads.

    With phase=2, period=8, mw=5 a merlon straddles x=0 and x=w-1 for widths
    that are multiples of the period — required for seamless wall tiles.
    """
    x, y, w, h = int(x), int(y), int(w), int(h)
    for xx in range(x, x + w):
        m = (xx - x + phase) % period
        if m >= mw:
            continue
        for j in range(h):
            c = ramp[4] if j == 0 else (ramp[1] if j >= h - 1 else ramp[2])
            T.px(img, xx, y + j, c)
        if m == mw - 1:
            T.vline(img, xx, y + 1, y + h - 1, ramp[1])
        if gilt and h >= 3:
            T.px(img, xx, y + 1, GILT[2] if m in (1, 2, 3) else ramp[2])


def crenel_floor(img, x, y, w, ramp, period=8, mw=5, phase=2):
    """Lit parapet top seen through the crenel gaps."""
    for xx in range(int(x), int(x + w)):
        m = (xx - int(x) + phase) % period
        T.px(img, xx, y, ramp[2] if m < mw else ramp[4])


def walk_top(img, x, y, w, h, ramp, slab=8, row_h=5):
    """Top-down flagstone walkway (period `slab` in x -> tileable)."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    T.rect(img, x, y, w, h, ramp[2])
    for i, yy in enumerate(range(y, y + h, row_h)):
        hh = min(row_h, y + h - yy)
        for sx in range(x, x + w, slab):
            if ((sx - x) // slab + i) % 2 == 0:
                T.rect(img, sx, yy, min(slab, x + w - sx), hh, ramp[3])
        T.hline(img, x, x + w - 1, yy, ramp[1])
        for sx in range(x, x + w, slab):
            T.vline(img, sx, yy, yy + hh - 1, ramp[1])


def corbels(img, x0, x1, y, ramp, step=4):
    """Machicolation teeth under a parapet lip."""
    for x in range(int(x0), int(x1) - 1, step):
        T.rect(img, x, y, 2, 2, ramp[1])
        T.px(img, x, y, ramp[3])


def arrow_slit(img, cx, y, h, ramp):
    T.rect(img, cx - 1, y, 3, h, ramp[1])
    T.vline(img, cx, y + 1, y + h - 2, INK)
    T.hline(img, cx - 1, cx + 1, y + h - 1, ramp[4])


# ---------------------------------------------------------------------------
# Arches and openings
# ---------------------------------------------------------------------------

def arch_halfs(r, h):
    """Half-widths of a round-headed opening: semicircular head then straight."""
    out = []
    for j in range(int(h)):
        dy = r - j
        if dy > 0:
            out.append(int(round(math.sqrt(max(0.0, r * r - dy * dy)))))
        else:
            out.append(r)
    return out


def arch_passage(img, cx, y, r, h, ramp, gilt=False, floor=True, seed=0):
    """A walkable arched gateway: voussoir ring, dark reveal open at the
    bottom edge, cobbled floor receding into it."""
    hs = arch_halfs(r, h)
    for j, half in enumerate(hs):
        for k in (1, 2):
            T.hline(img, cx - half - k, cx - half - k, y + j, ramp[1])
            T.hline(img, cx + half + k, cx + half + k, y + j, ramp[1])
        if j < r:
            T.hline(img, cx - half, cx + half, y + j - 2, ramp[1])
            T.hline(img, cx - half, cx + half, y + j - 1, ramp[0])
    T.rect(img, cx - 2, y - 3, 5, 5, ramp[4] if not gilt else GILT[3])
    T.hline(img, cx - 2, cx + 2, y - 3, ramp[3] if not gilt else GILT[4])
    for j, half in enumerate(hs):
        T.hline(img, cx - half, cx + half, y + j, INK)
    if floor:
        rng = random.Random(seed + 91)
        base = y + len(hs) - 1
        for j in range(6):
            yy = base - j
            half = max(1, hs[len(hs) - 1 - j] - 1)
            for xx in range(cx - half, cx + half + 1):
                if rng.random() < 0.55:
                    T.px(img, xx, yy, FIELD[0] if j > 2 else FIELD[1])
        T.hline(img, cx - r, cx + r, base, FIELD[2])
    if gilt:
        for j, half in enumerate(hs):
            if j < r:
                T.px(img, cx - half - 1, y + j, GILT[2])
                T.px(img, cx + half + 1, y + j, GILT[2])


def arch_opening(img, cx, y, r, h, ramp, keystone=True, fill=INK, seed=0,
                 floor=False):
    """An arch CARVED into an existing wall: thin voussoir ring, dark reveal.

    A thick pale ring over pale masonry reads as a mushroom rather than a
    hole, so the ring stays 2px and the reveal edge is the wall's darkest
    tone — that contrast is what makes the opening read as depth.
    """
    hs = arch_halfs(r, h)
    for j, half in enumerate(hs):
        T.hline(img, cx - half, cx + half, y + j, fill)
        T.px(img, cx - half - 1, y + j, ramp[3])
        T.px(img, cx - half - 2, y + j, ramp[1])
        T.px(img, cx + half + 1, y + j, ramp[3])
        T.px(img, cx + half + 2, y + j, ramp[1])
        T.px(img, cx - half, y + j, ramp[0])
        T.px(img, cx + half, y + j, ramp[0])
        if j < r:
            T.hline(img, cx - half, cx + half, y + j - 1, ramp[3])
            T.hline(img, cx - half, cx + half, y + j - 2, ramp[1])
    T.shade_band(img, cx - r, y, 2 * r + 1, max(3, r // 2), strength=2)
    if keystone:
        T.rect(img, cx - 2, y - 3, 5, 4, ramp[4])
        T.hline(img, cx - 2, cx + 2, y - 3, ramp[3])
        T.hline(img, cx - 2, cx + 2, y, ramp[1])
    if floor:
        rng = random.Random(seed + 47)
        base = y + h - 1
        for j in range(5):
            yy = base - j
            half = max(1, hs[min(len(hs) - 1, h - 1 - j)] - 1)
            for xx in range(cx - half, cx + half + 1):
                if rng.random() < 0.5:
                    T.px(img, xx, yy, ramp[0] if j > 2 else ramp[1])


def portcullis(img, cx, y, r, h, drop=None, spacing=4):
    """Raised iron grid hanging inside a passage — reads open/passable."""
    hs = arch_halfs(r, h)
    drop = drop if drop is not None else int(h * 0.55)
    for bx in range(cx - r + 1, cx + r, spacing):
        for j in range(drop):
            if abs(bx - cx) <= hs[j]:
                T.px(img, bx, y + j, T.IRON[3])
                T.px(img, bx + 1, y + j, T.IRON[1])
        j = drop
        if 0 <= j < len(hs) and abs(bx - cx) <= hs[j]:
            T.px(img, bx, y + j, T.IRON[1])
    for by in range(2, drop, 6):
        half = hs[by]
        T.hline(img, cx - half + 1, cx + half - 1, y + by, T.IRON[2])
        T.hline(img, cx - half + 1, cx + half - 1, y + by - 1, T.IRON[4])


def arch_window(img, cx, y, r, h, ramp=MARBLE, lit=False, mullion=True,
                sill=True):
    """Tall round-headed window with a dressed surround and blue glass."""
    hs = arch_halfs(r, h)
    for j, half in enumerate(hs):
        T.hline(img, cx - half - 1, cx + half + 1, y + j, ramp[3])
        if j < r:
            T.hline(img, cx - half, cx + half, y + j - 1, ramp[3])
    glass = T.GLASS_LIT if lit else T.GLASS
    gd = (200, 160, 90, 255) if lit else T.GLASS_DARK
    for j, half in enumerate(hs):
        T.hline(img, cx - half, cx + half, y + j, gd if j % 3 == 0 else glass)
    if mullion:
        T.vline(img, cx, y + max(1, r // 2), y + h - 1, ramp[1])
        if r >= 5:
            for dx in (-3, 3):
                T.vline(img, cx + dx, y + r - 1, y + h - 1, ramp[1])
        for ty in range(r + 2, h, max(8, r + 2)):
            half = hs[min(len(hs) - 1, ty)]
            T.hline(img, cx - half, cx + half, y + ty, ramp[1])
    if sill:
        T.hline(img, cx - r - 2, cx + r + 2, y + h, ramp[4])
        T.hline(img, cx - r - 2, cx + r + 2, y + h + 1, ramp[1])


def round_window(img, cx, cy, r, ramp=MARBLE, tracery=True):
    """Rose / oculus window."""
    for j in range(-r, r + 1):
        half = int(round(math.sqrt(max(0.0, r * r - j * j))))
        T.hline(img, cx - half, cx + half, cy + j, ramp[3])
    for j in range(-r + 1, r):
        half = int(round(math.sqrt(max(0.0, (r - 1) ** 2 - j * j))))
        T.hline(img, cx - half, cx + half, cy + j,
                T.GLASS_DARK if j % 3 == 0 else T.GLASS)
    if tracery:
        T.vline(img, cx, cy - r + 1, cy + r - 1, ramp[4])
        T.hline(img, cx - r + 1, cx + r - 1, cy, ramp[4])
        for dx, dy in ((-1, -1), (1, 1), (-1, 1), (1, -1)):
            for k in range(1, r - 1):
                T.px(img, cx + dx * k, cy + dy * k, ramp[2])


def stone_door(img, cx, y, w, h, ramp=ASHLAR, wood=TIMBER, gilt=False,
               arched=True):
    """Arched double door in a dressed stone surround."""
    x = cx - w // 2
    r = w // 2
    hs = arch_halfs(r, h) if arched else [r] * h
    for j, half in enumerate(hs):
        T.hline(img, cx - half - 2, cx + half + 2, y + j, ramp[2])
        T.hline(img, cx - half - 2, cx - half - 1, y + j, ramp[1])
        T.hline(img, cx + half + 1, cx + half + 2, y + j, ramp[1])
        if j < r:
            T.hline(img, cx - half, cx + half, y + j - 2, ramp[2])
    for j, half in enumerate(hs):
        T.hline(img, cx - half, cx + half, y + j, wood[1])
    for sx in range(cx - r + 1, cx + r, 3):
        for j, half in enumerate(hs):
            if abs(sx - cx) <= half - 1:
                T.px(img, sx, y + j, wood[2])
                T.px(img, sx + 1, y + j, wood[3])
    for by in (y + int(h * 0.35), y + int(h * 0.72)):
        j = by - y
        if 0 <= j < len(hs):
            half = hs[j] - 1
            T.hline(img, cx - half, cx + half, by,
                    T.IRON[2] if not gilt else GILT[2])
            T.hline(img, cx - half, cx + half, by - 1,
                    T.IRON[4] if not gilt else GILT[4])
    T.vline(img, cx, y + max(1, r // 2), y + h - 1, INK)
    T.px(img, cx - 2, y + int(h * 0.55), GILT[3])
    T.px(img, cx + 2, y + int(h * 0.55), GILT[3])
    if gilt:
        T.rect(img, cx - 3, y - 4, 7, 3, GILT[2])
        T.hline(img, cx - 3, cx + 3, y - 4, GILT[4])
    return x


# ---------------------------------------------------------------------------
# THE ROOF LANGUAGE — ridge toward the camera, chunky tiles
# ---------------------------------------------------------------------------

def tile_seams(img, pts, tw=6, th=4, seed=0, dark=0.66, light=1.16):
    """Overlay chunky staggered tile courses on an already-shaded surface.

    ``slate_field`` paints flat tiles; this instead MODULATES what is there,
    so curved forms (cones, domes) keep their volume shading and still read
    as individually laid tiles, exactly like the reference roofs.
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


def ridge_roof(img, y0, roof_h, bays, ramp, seed=0, rise=None, top_shrink=0.82,
               tw=7, th=5, dim=0.80, gilt=False):
    """Ridge-toward-camera roof over one or more gabled bays.

    ``bays`` is [(centre_x, half_width_at_the_near_eave), ...].  The roof
    narrows toward the far eave by ``top_shrink``, which is what gives the
    hexagonal silhouette its perspective flare; each bay's near end closes
    in a chevron so the gable below it points up at the viewer.

    Returns (apex_y, rise) — where the gable walls hang from.
    """
    roof_h = int(roof_h)
    rise = int(roof_h * 0.34) if rise is None else int(rise)
    left_e = min(c - hw for c, hw in bays)
    right_e = max(c + hw for c, hw in bays)
    mid = (left_e + right_e) / 2.0
    apex = y0 + roof_h - 1 - rise

    lpts, rpts = [], []
    ridges = [[] for _ in bays]
    bottom = {}                                   # x -> lowest roof row
    edge = []
    for row in range(roof_h):
        t = row / float(max(1, roof_h - 1))
        s = top_shrink + (1.0 - top_shrink) * t
        yy = y0 + row
        for bi, (c0, hw0) in enumerate(bays):
            c = mid + (c0 - mid) * s
            hw = max(1.0, hw0 * s)
            lo, hi = int(round(c - hw)), int(round(c + hw))
            first = None
            last = None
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

    T.slate_field(img, lpts, ramp, seed=seed, tw=tw, th=th, dim=dim)
    T.slate_field(img, rpts, ramp, seed=seed + 1, tw=tw, th=th, dim=1.0)

    for (x, yy) in edge:                           # crisp verge
        T.px(img, x, yy, ramp[0])
    for x, yy in bottom.items():                   # eave lip along the chevron
        T.px(img, x, yy, ramp[0])
        T.px(img, x, yy - 1, ramp[1])
    for pts in ridges:                             # the ridge itself
        for (x, yy) in pts:
            T.px(img, x, yy, ramp[0])
            T.px(img, x - 1, yy, ramp[3])
        if pts:
            T.px(img, pts[-1][0], pts[-1][1], ramp[4])
    if gilt:
        # gild the ridge cap brightly and the eave in a dark gold only — a
        # bright line along every chevron reads as rope draped over the roof
        for pts in ridges:
            for i, (x, yy) in enumerate(pts):
                T.px(img, x, yy, GILT[2])
                T.px(img, x - 1, yy, GILT[4] if i < 4 else GILT[3])
        for x, yy in bottom.items():
            T.px(img, x, yy, GILT[1])
    return apex, rise


def gable_boards(img, cx, apex, wall_y, rise, half_eave, body_half, seed=0,
                 ramp=TIMBER, plaster=False):
    """The commons gable: horizontal boarding filling the roof's chevron."""
    rng = random.Random(seed + 17)
    for y in range(apex, wall_y):
        d = (y - apex) / float(max(1, rise))
        half = int(min(body_half, d * half_eave * 0.94))
        if half <= 0:
            continue
        if plaster:
            T.hline(img, cx - half, cx + half, y, T.PLASTER_WARM)
            for _ in range(max(1, half // 5)):
                T.px(img, rng.randint(cx - half, cx + half), y,
                     T.PLASTER_SHADE)
        else:
            band = (y - apex) // 3
            tone = ramp[2] if band % 2 == 0 else ramp[3]
            T.hline(img, cx - half, cx + half, y, tone)
            if (y - apex) % 3 == 2:
                T.hline(img, cx - half, cx + half, y, ramp[1])
            for vx in range(cx - half + 3, cx + half, 9):
                T.px(img, vx, y, ramp[1])
        T.px(img, cx - half, y, ramp[0])
        T.px(img, cx + half, y, ramp[0])
        T.px(img, cx - half + 1, y, ramp[1])
        T.px(img, cx + half - 1, y, ramp[1])
        if y < apex + 3:
            T.hline(img, cx - half, cx + half, y, ramp[0])


def gable_stone(img, cx, apex, wall_y, rise, half_eave, body_half, ramp=ASHLAR,
                seed=0, bw=8, bh=5, qramp=None, gilt=False):
    """The noble/palace gable: dressed ashlar filling the roof's chevron,
    with a raking verge — the register step up from boarded timber."""
    q = qramp or lighter(ramp)
    for y in range(apex, wall_y):
        d = (y - apex) / float(max(1, rise))
        half = int(min(body_half, d * half_eave * 0.94))
        if half <= 0:
            continue
        row = (y - apex) // bh
        off = (bw // 2) if row % 2 else 0
        for x in range(cx - half, cx + half + 1):
            col = (x + off) // bw
            tone = _hash_tone(seed, col, row, ramp)
            if (y - apex) % bh == 0:
                tone = ramp[3]
            elif (x + off) % bw == 0:
                tone = ramp[1]
            T.px(img, x, y, tone)
        T.px(img, cx - half, y, ramp[0])
        T.px(img, cx + half, y, ramp[0])
        T.px(img, cx - half + 1, y, q[4] if not gilt else GILT[3])
        T.px(img, cx + half - 1, y, q[1] if not gilt else GILT[2])
        if y < apex + 3:
            T.hline(img, cx - half, cx + half, y, ramp[0])


def finial(img, cx, y, ramp=GILT, height=6):
    T.vline(img, cx, y - height + 2, y, ramp[2])
    T.px(img, cx, y - height + 1, ramp[4])
    T.px(img, cx - 1, y - height + 3, ramp[3])
    T.px(img, cx + 1, y - height + 3, ramp[3])
    T.px(img, cx, y - height + 4, ramp[1])


def spire_cap(img, cx, y0, y1, half_w, ramp, seed=0, gilt=False, eave=2,
              tw=6, th=4, tip=True):
    """Steep pointed cap for towers and spires: pyramidal silhouette shaded
    as a solid, then broken into the same chunky tile courses as the roofs."""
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
            T.px(img, xx, yy, c)
            pts.append((xx, yy))
    tile_seams(img, pts, tw=tw, th=th, seed=seed)
    for yy in range(y0, y1 + 1):                       # crisp hips
        t = (yy - y0) / float(max(1, y1 - y0))
        hw = max(0, int(round(t * half_w)))
        T.px(img, cx - hw, yy, ramp[0] if not gilt else GILT[2])
        T.px(img, cx + hw, yy, ramp[0] if not gilt else GILT[2])
    for k in range(eave):                              # flared eave lip
        T.hline(img, cx - half_w - eave + k, cx + half_w + eave - k,
                y1 + 1 + k, ramp[0] if k else ramp[1])
    if gilt:
        T.hline(img, cx - half_w - eave, cx + half_w + eave, y1 + 1, GILT[2])
        T.vline(img, cx, y0 + 2, y1, GILT[3])
    if tip:
        finial(img, cx, y0 - 1)


def dome(img, cx, base_y, rx, ry, ramp=ROYAL, ribs=True, gilt=True, seed=0,
         seam=1.0):
    """Lead-sheathed dome: curvature shading modulated by tile courses.

    ``seam`` scales how hard the courses cut in — a gilded dome wants them
    barely there, or the highlights turn it into a pineapple.
    """
    pts = []
    for j in range(ry + 1):
        yy = base_y - j
        t = j / float(max(1, ry))
        hw = int(round(rx * math.sqrt(max(0.0, 1.0 - t * t))))
        span = max(1, 2 * hw)
        for xx in range(cx - hw, cx + hw + 1):
            rel = (xx - (cx - hw)) / float(span)
            c = (ramp[4] if rel < 0.22 else ramp[3] if rel < 0.40 else
                 ramp[2] if rel < 0.70 else ramp[1] if rel < 0.88 else ramp[0])
            T.px(img, xx, yy, c)
            pts.append((xx, yy))
    tile_seams(img, pts, tw=5, th=4, seed=seed,
               dark=1.0 - 0.34 * seam, light=1.0 + 0.16 * seam)
    if ribs:
        for frac, tone in ((0.10, 1), (0.32, 2), (0.68, 2), (0.90, 1)):
            for j in range(ry + 1):
                yy = base_y - j
                t = j / float(max(1, ry))
                hw = int(round(rx * math.sqrt(max(0.0, 1.0 - t * t))))
                xx = int(round(cx + (frac * 2 - 1) * hw))
                T.px(img, xx, yy, GILT[tone] if gilt else ramp[1])
    if gilt:
        gilt_band(img, cx - rx, base_y - 1, 2 * rx + 1, 2)
    finial(img, cx, base_y - ry - 1)


# ---------------------------------------------------------------------------
# Columns, porticos
# ---------------------------------------------------------------------------

def column(img, x, y, w, h, ramp=MARBLE, fluted=True, gilt=False):
    T.rect(img, x, y, w, h, ramp[2])
    T.vline(img, x, y, y + h - 1, ramp[3])
    T.vline(img, x + 1, y, y + h - 1, ramp[4])
    T.vline(img, x + w - 1, y, y + h - 1, ramp[0])
    T.vline(img, x + w - 2, y, y + h - 1, ramp[1])
    if fluted and w >= 5:
        for fx in range(x + 2, x + w - 2, 2):
            T.vline(img, fx, y + 3, y + h - 4, ramp[1])
    T.rect(img, x - 1, y, w + 2, 3, ramp[3])
    T.hline(img, x - 1, x + w, y, ramp[4] if not gilt else GILT[4])
    T.hline(img, x - 1, x + w, y + 2, ramp[1] if not gilt else GILT[2])
    T.rect(img, x - 1, y + h - 3, w + 2, 3, ramp[3])
    T.hline(img, x - 1, x + w, y + h - 3, ramp[4])
    T.hline(img, x - 1, x + w, y + h - 1, ramp[1])


def colonnade(img, x, y, w, h, n, ramp=MARBLE, gilt=False, back=None,
              arched=False, seed=0):
    """`n` columns spanning [x, x+w) with a shaded recess behind them."""
    if back is None:
        ashlar(img, x, y, w, h, darker(ramp), seed=seed + 4, bw=9, bh=5)
        T.shade_band(img, x, y, w, h, strength=2)
        T.shade_band(img, x, y, w, max(4, h // 4), strength=2)
    else:
        T.rect(img, x, y, w, h, back)
    cw = max(5, min(9, w // (n * 2)))
    gap = (w - n * cw) / float(max(1, n - 1)) if n > 1 else 0
    xs = [int(round(x + i * (cw + gap))) for i in range(n)]
    if arched:
        for i in range(n - 1):
            a0, a1 = xs[i] + cw, xs[i + 1]
            r = max(2, (a1 - a0) // 2)
            cx = (a0 + a1) // 2
            for j in range(r + 1):
                half = int(round(math.sqrt(max(0.0, r * r - (r - j) ** 2))))
                T.hline(img, cx - half - 2, cx - half, y + j, ramp[2])
                T.hline(img, cx + half, cx + half + 2, y + j, ramp[2])
                T.hline(img, cx - half, cx + half, y + j - 1, ramp[3])
    for sx in xs:
        column(img, sx, y, cw, h, ramp, gilt=gilt)
    return xs, cw


def balustrade(img, x, y, w, h=8, ramp=MARBLE, gilt=False):
    x, y, w = int(x), int(y), int(w)
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + 1, ramp[2])
    for bx in range(x + 1, x + w - 1, 4):
        T.vline(img, bx, y + 2, y + h - 3, ramp[3])
        T.vline(img, bx + 1, y + 2, y + h - 3, ramp[1])
    T.hline(img, x, x + w - 1, y + h - 2, ramp[3])
    T.hline(img, x, x + w - 1, y + h - 1, ramp[1])
    if gilt:
        T.hline(img, x, x + w - 1, y, GILT[3])


def entablature(img, x, y, w, h=6, ramp=MARBLE, gilt=False):
    T.rect(img, x, y, w, h, ramp[2])
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + h - 1, ramp[1])
    if h >= 5:
        T.hline(img, x, x + w - 1, y + 2, ramp[3])
        for sx in range(int(x) + 2, int(x + w) - 1, 6):
            T.px(img, sx, y + h - 2, ramp[1])
    if gilt:
        gilt_band(img, x, y + h - 3, w, 2)


def pediment(img, cx, y, w, h, ramp=MARBLE, gilt=False, emblem=None,
             emblem_col=None):
    """Low triangular gable over a portico, with a raking cornice."""
    for j in range(h):
        t = (h - 1 - j) / float(max(1, h - 1))
        half = int(round((w / 2.0) * (1.0 - t)))
        T.hline(img, cx - half, cx + half, y + j, ramp[2])
        T.px(img, cx - half, y + j, ramp[4] if not gilt else GILT[3])
        T.px(img, cx - half + 1, y + j, ramp[3])
        T.px(img, cx + half, y + j, ramp[1] if not gilt else GILT[2])
    entablature(img, cx - w // 2, y + h, w, 5, ramp, gilt=gilt)
    if emblem:
        stamp(img, emblem, cx - len(emblem[0]) // 2, y + h - len(emblem) - 2,
              emblem_col or GILT[3], shade=GILT[1] if gilt else None)


# ---------------------------------------------------------------------------
# Heraldry
# ---------------------------------------------------------------------------

FALCON = [
    "......XXX....",
    ".....XXXXX...",
    "X....XXX.....",
    "XX...XXX....X",
    "XXXX.XXX..XXX",
    ".XXXXXXXXXXXX",
    "..XXXXXXXXXX.",
    "....XXXXXX...",
    ".....XXXX....",
    "....XX.XX....",
    "...XX...XX...",
]

DRAGON = [
    "...........X.",
    "........XXXX.",
    "....X...XXXXX",
    "...XXX..XX.XX",
    "..XXXXX.XXXX.",
    ".XXXXXXXXXX..",
    "XXXXXXXXX....",
    ".XXXXXXXX....",
    "..XXXXXXXX...",
    "...XXXXXXXX..",
    "...XX...XXXX.",
    "..XX......XX.",
    ".X.........XX",
]

FALCON_S = [
    "....XX...",
    "...XXX...",
    "X..XX...X",
    "XX.XX..XX",
    "XXXXXXXXX",
    ".XXXXXXX.",
    "..XXXXX..",
    "..XX.XX..",
]

DRAGON_S = [
    ".....XXX.",
    "..X..XX.X",
    ".XXX.XXX.",
    "XXXXXXX..",
    ".XXXXXX..",
    "..XXXXXX.",
    "..XX..XXX",
    ".X......X",
]

CROWN = [
    "X..X..X..X",
    "XX.XXXX.XX",
    "XXXXXXXXXX",
    ".XXXXXXXX.",
    ".XXXXXXXX.",
    "..XXXXXX..",
]

SWORDS = [
    "X.......X",
    ".X.....X.",
    "..X...X..",
    "...X.X...",
    "..XXXXX..",
    "...X.X...",
    "..X...X..",
    ".X.....X.",
]


def stamp(img, glyph, x, y, color, shade=None):
    for j, row in enumerate(glyph):
        for i, ch in enumerate(row):
            if ch == "X":
                T.px(img, x + i, y + j, color)
    if shade:
        for j, row in enumerate(glyph):
            for i, ch in enumerate(row):
                if ch != "X":
                    continue
                below = glyph[j + 1][i] if j + 1 < len(glyph) and \
                    i < len(glyph[j + 1]) else "."
                if below != "X":
                    T.px(img, x + i, y + j, shade)


def house_colors(house, small=False):
    if house == FALKENRATH:
        return CRIMSON, GILT, (FALCON_S if small else FALCON)
    return DEEPBLUE, SILVER, (DRAGON_S if small else DRAGON)


def shield(img, cx, y, house, w=19, h=22):
    """Heraldic shield: field in the house colour, emblem in the metal."""
    small = w < 16
    field, metal, glyph = house_colors(house, small=small)
    x = cx - w // 2
    for j in range(h):
        t = j / float(h - 1)
        if t < 0.60:
            half = w // 2
        else:
            k = (t - 0.60) / 0.40
            half = int(round((w // 2) * math.sqrt(max(0.0, 1.0 - k * k))))
        T.hline(img, cx - half, cx + half, y + j, field[2])
        T.px(img, cx - half, y + j, field[3])
        T.px(img, cx - half + 1, y + j, field[3])
        T.px(img, cx + half, y + j, field[0])
        T.px(img, cx + half - 1, y + j, field[1])
    T.hline(img, x, x + w - 1, y, metal[3])
    T.hline(img, x, x + w - 1, y + 1, metal[1])
    gw, gh = len(glyph[0]), len(glyph)
    stamp(img, glyph, cx - gw // 2, y + 3 + max(0, (h - 6 - gh) // 3),
          metal[3], shade=metal[1])


def house_banner(img, x, y, w, h, house, pole=True):
    """Long hanging banner with a swallow tail and the house emblem."""
    field, metal, glyph = house_colors(house, small=(w < 17))
    if pole:
        T.hline(img, x - 1, x + w, y - 1, TIMBER[1])
        T.hline(img, x - 1, x + w, y - 2, TIMBER[3])
        T.px(img, x - 2, y - 2, GILT[3])
        T.px(img, x + w + 1, y - 2, GILT[3])
    T.rect(img, x, y, w, h, field[2])
    T.vline(img, x, y, y + h - 1, field[3])
    T.vline(img, x + 1, y, y + h - 1, field[4])
    T.vline(img, x + w - 1, y, y + h - 1, field[0])
    T.vline(img, x + w - 2, y, y + h - 1, field[1])
    T.hline(img, x, x + w - 1, y, field[4])
    tail = min(6, w // 2)
    for i in range(tail):
        for k in range(tail - i):
            T.px(img, x + w // 2 - k - 1, y + h - 1 - i, (0, 0, 0, 0))
            T.px(img, x + w // 2 + k, y + h - 1 - i, (0, 0, 0, 0))
    gw = len(glyph[0])
    if w >= gw + 2 and h >= len(glyph) + 6:
        stamp(img, glyph, x + (w - gw) // 2, y + 3, metal[3], shade=metal[1])
    gilt_band(img, x, y + 1, w, 1)


def pennant(img, x, y, h=18, house=None, ramp=None, side=1):
    """Flagpole with a triangular pennant."""
    T.vline(img, x, y, y + h, MARBLE[1])
    T.vline(img, x + 1, y, y + h, MARBLE[3])
    T.px(img, x, y - 1, GILT[2])
    T.px(img, x + 1, y - 1, GILT[4])
    T.px(img, x, y - 2, GILT[3])
    field = ramp or (house_colors(house)[0] if house else CRIMSON)
    ln = 12
    for j in range(8):
        span = int(ln * (1 - abs(j - 3.5) / 5.0))
        for i in range(span):
            T.px(img, x + 2 + i * side, y + 1 + j,
                 field[3] if j < 4 else field[2])
    T.vline(img, x + 2, y + 1, y + 8, field[4])


# ---------------------------------------------------------------------------
# Props and dressing
# ---------------------------------------------------------------------------

def lantern(img, x, y):
    T.rect(img, x, y, 5, 6, T.IRON[2])
    T.rect(img, x + 1, y + 1, 3, 4, T.GLASS_LIT)
    T.px(img, x + 2, y + 3, (255, 240, 190, 255))
    T.hline(img, x, x + 4, y, T.IRON[4])
    T.hline(img, x, x + 4, y + 5, T.IRON[0])
    T.px(img, x + 2, y - 1, T.IRON[3])


def statue(img, cx, base_y, h=24, ramp=MARBLE, sceptre=True):
    """Standing figure on a stepped pedestal — noble/palace dressing.

    Drawn on its own canvas and outlined before pasting, because a pale
    figure standing against a pale wall has no silhouette otherwise.
    """
    ped_h = 7
    tw = 24
    th = h + ped_h + 6
    tmp = T.canvas(tw, th)
    c = tw // 2
    by = th - 1
    T.rect(tmp, c - 6, by - ped_h, 13, ped_h, ramp[2])
    T.hline(tmp, c - 6, c + 6, by - ped_h, ramp[4])
    T.hline(tmp, c - 6, c + 6, by - ped_h + 1, ramp[3])
    T.hline(tmp, c - 6, c + 6, by - 1, ramp[1])
    T.rect(tmp, c - 5, by - ped_h - 2, 11, 2, ramp[3])
    T.hline(tmp, c - 5, c + 5, by - ped_h - 2, ramp[4])
    fig_b = by - ped_h - 2
    top = fig_b - h
    for j in range(h - 8):
        yy = fig_b - 1 - j
        half = 2 + int(j / max(1, (h - 8)) * 3)
        T.hline(tmp, c - half, c + half, yy, ramp[3])
        T.px(tmp, c - half, yy, ramp[1])
        T.px(tmp, c + half, yy, ramp[1])
        if j % 5 == 2:
            T.px(tmp, c - 1, yy, ramp[2])
            T.px(tmp, c + 2, yy, ramp[2])
    T.rect(tmp, c - 4, top + 5, 9, 4, ramp[3])
    T.hline(tmp, c - 4, c + 4, top + 5, ramp[4])
    T.px(tmp, c - 4, top + 6, ramp[1])
    T.px(tmp, c + 4, top + 6, ramp[1])
    T.rect(tmp, c, top + 4, 2, 2, ramp[2])
    for j in range(4):
        half = 2 if 0 < j < 3 else 1
        T.hline(tmp, c - half, c + half + 1, top + j, ramp[4])
    T.px(tmp, c - 1, top + 2, ramp[1])
    T.px(tmp, c + 2, top + 2, ramp[1])
    if sceptre:
        T.vline(tmp, c + 6, top + 2, top + h - 8, GILT[2])
        T.px(tmp, c + 6, top + 1, GILT[4])
        T.px(tmp, c + 5, top + 3, GILT[3])
    T.outline(tmp, OUTLINE)
    T.paste(img, tmp, cx - c, base_y - by)


def hedge(img, x, y, w, h, seed=0):
    rng = random.Random(seed)
    T.rect(img, x, y, w, h, T.GRASS[1])
    for _ in range(int(w * h * 0.5)):
        xx = x + rng.randrange(int(w))
        yy = y + rng.randrange(int(h))
        T.px(img, xx, yy, T.GRASS[rng.choice([2, 2, 3, 3, 4])])
    T.hline(img, x, x + w - 1, y, T.GRASS[4])
    T.hline(img, x, x + w - 1, y + h - 1, T.GRASS[0])


def topiary(img, cx, base_y, r=6, seed=0):
    rng = random.Random(seed)
    T.rect(img, cx - 1, base_y - 4, 3, 5, TIMBER[1])
    for j in range(-r, r + 1):
        half = int(round(math.sqrt(max(0.0, r * r - j * j))))
        for xx in range(cx - half, cx + half + 1):
            rel = (xx - (cx - half)) / float(max(1, 2 * half))
            c = T.GRASS[3] if rel < 0.35 else (T.GRASS[1] if rel > 0.8
                                               else T.GRASS[2])
            if rng.random() < 0.18:
                c = T.GRASS[4] if rel < 0.5 else T.GRASS[0]
            T.px(img, xx, base_y - 5 - r + (j + r), c)


def barrel(img, x, y, w=8, h=10):
    T.rect(img, x, y, w, h, TIMBER[2])
    T.vline(img, x, y + 1, y + h - 2, TIMBER[1])
    T.vline(img, x + w - 1, y + 1, y + h - 2, TIMBER[0])
    for sx in range(x + 1, x + w - 1, 3):
        T.vline(img, sx, y + 1, y + h - 2, TIMBER[3])
    for by in (y + 2, y + h - 3):
        T.hline(img, x, x + w - 1, by, T.IRON[3])
    T.hline(img, x + 1, x + w - 2, y, TIMBER[4])


def crate(img, x, y, w=9, h=9):
    T.rect(img, x, y, w, h, TIMBER[2])
    T.hline(img, x, x + w - 1, y, TIMBER[4])
    T.hline(img, x, x + w - 1, y + h - 1, TIMBER[0])
    T.vline(img, x, y, y + h - 1, TIMBER[1])
    T.vline(img, x + w - 1, y, y + h - 1, TIMBER[0])
    for i in range(min(w, h)):
        T.px(img, x + i, y + i, TIMBER[3])


def awning_stripes(img, x, y, w, h, a=AWN_RED, b=CREAM):
    for i in range(int(w)):
        stripe = a[2] if (i // 4) % 2 == 0 else b[3]
        T.vline(img, x + i, y, y + h - 2, stripe)
        T.px(img, x + i, y, a[0] if (i // 4) % 2 == 0 else b[1])
        if i % 4 in (1, 2):
            T.px(img, x + i, y + h - 1, stripe)


def sign_board(img, x, y, w=14, h=9):
    T.rect(img, x, y, w, h, TIMBER[1])
    T.rect(img, x + 1, y + 1, w - 2, h - 2, TIMBER[2])
    T.hline(img, x + 1, x + w - 2, y + 1, TIMBER[3])
    for i in range(2, w - 2, 3):
        T.px(img, x + i, y + h // 2, GILT[3])


def hanging_sign(img, x, y, side=1):
    """Bracket + swinging shop sign."""
    T.hline(img, x, x + 6 * side, y, T.IRON[2])
    T.hline(img, x, x + 6 * side, y - 1, T.IRON[4])
    sx = x + 5 * side - (7 if side > 0 else 0)
    T.vline(img, sx + 3, y + 1, y + 2, T.IRON[2])
    sign_board(img, sx, y + 3, 12, 9)


def lean_to(img, x, y, w, h, roof=SLATE, seed=0):
    """Shed leaning on a wall: sloping tiled roof over a plank front."""
    T.plank_wall(img, x, y + 7, w, h - 7, TIMBER, seed=seed)
    pts = []
    for j in range(7):
        x0 = x - 2 + j // 2
        for xx in range(x0, x + w + 2):
            pts.append((xx, y + j))
    T.slate_field(img, pts, roof, seed=seed + 3, tw=5, th=4, dim=0.92)
    T.hline(img, x - 2, x + w + 1, y + 6, roof[0])
    T.vline(img, x, y + 7, y + h - 1, TIMBER[1])
    T.vline(img, x + w - 1, y + 7, y + h - 1, TIMBER[0])
    dw = min(9, w - 6)
    if dw >= 6 and h - 9 >= 8:
        T.door(img, x + (w - dw) // 2, y + h - (h - 9), dw, h - 9, ramp=TIMBER)


def paste_clip(dst, src, x, y):
    """alpha_composite that tolerates being pasted partly off-canvas."""
    x, y = int(x), int(y)
    sx0, sy0 = max(0, -x), max(0, -y)
    sx1 = min(src.width, dst.width - x)
    sy1 = min(src.height, dst.height - y)
    if sx1 <= sx0 or sy1 <= sy0:
        return
    if (sx0, sy0, sx1, sy1) != (0, 0, src.width, src.height):
        src = src.crop((sx0, sy0, sx1, sy1))
    dst.alpha_composite(src, (x + sx0, y + sy0))


# ---------------------------------------------------------------------------
# Composite builders
# ---------------------------------------------------------------------------

def bay_list(w, n, span=0.98, centre=None):
    """Evenly spaced gable bays filling `span` of the canvas width."""
    centre = w / 2.0 if centre is None else centre
    total = w * span
    bw = total / float(n)
    return [(centre - total / 2.0 + (i + 0.5) * bw, bw / 2.0)
            for i in range(n)]


def gable_geom(w, h, roof_frac=0.58, gable_rise=0.34, body_half=0.37,
               base_frac=0.26, bot_half=0.49):
    """Mirror of townstyle.gable_house()'s layout so callers can hang extra
    detail on the result without guessing."""
    roof_h = max(14, int(h * roof_frac))
    rise = gable_rise * roof_h
    return {
        "cx": w // 2,
        "roof_h": roof_h,
        "apex": int(roof_h - rise),
        "wall_y": roof_h - 2,
        "bot": h - 1,
        "stone_top": h - 1 - max(8, int(h * base_frac)),
        "bod": int(body_half * w),
        "bh": bot_half * w,
    }


def gable_block(w, h, *, bays=1, roof=SLATE, roof_frac=0.50, gable_rise=0.34,
                top_shrink=0.82, span=0.98, seed=0, upper="timber",
                upper_h=None, base="rubble", base_h=None, base_ramp=FIELD,
                wall_ramp=None, body_inset=6, ledge=True, gable="boards",
                gable_ramp=None, gilt=False, qramp=None, shadow=True,
                plaster_gable=False, tw=7, th=5):
    """A structure in the reference camera: N gabled bays whose ridges run
    toward the viewer, over an upper wall, over a masonry footing.

    Returns (img, geom).  Callers place doors, windows and dressing using
    geom, then call ``T.outline(img, OUTLINE)``.
    """
    img = T.canvas(w, h)
    roof_h = max(14, int(h * roof_frac))
    bx = body_inset
    bw_ = w - 2 * body_inset
    bot = h - 1
    ledge_h = 2 if ledge else 0
    wall_y = roof_h - 2
    base_h = base_h if base_h is not None else max(10, int(h * 0.24))
    stone_top = bot - base_h
    if upper_h is not None:
        stone_top = wall_y + upper_h
    if shadow:
        T.drop_shadow(img, w // 2, h - 2, bw_ // 2 + 3)

    # --- footing ----------------------------------------------------------
    if base == "rubble":
        rubble(img, bx, stone_top, bw_, bot - stone_top, base_ramp,
               seed=seed + 3)
    elif base == "plinth":
        ashlar(img, bx, stone_top, bw_, bot - stone_top, base_ramp,
               seed=seed + 3, bw=9, bh=6, quoins=True, qramp=qramp)
    else:
        ashlar(img, bx, stone_top, bw_, bot - stone_top, base_ramp,
               seed=seed + 3, bw=8, bh=5)

    # --- upper wall -------------------------------------------------------
    wr = wall_ramp or TIMBER
    if wall_y < stone_top:
        uh = stone_top - wall_y
        if upper == "timber":
            T.timber_wall(img, bx, wall_y, bw_, uh, seed=seed + 1, ramp=wr)
        elif upper == "plaster":
            T.plaster_wall(img, bx, wall_y, bw_, uh, seed=seed + 1)
        elif upper == "plank":
            T.plank_wall(img, bx, wall_y, bw_, uh, wr, seed=seed + 1)
        elif upper == "ashlar":
            ashlar(img, bx, wall_y, bw_, uh, wr, seed=seed + 1, bw=8, bh=5,
                   quoins=True, qramp=qramp)
        elif upper == "marble":
            ashlar(img, bx, wall_y, bw_, uh, wr, seed=seed + 1, bw=9, bh=5,
                   quoins=True, qramp=qramp)
    if ledge:
        T.foundation_ledge(img, bx - 1, bot - 1, bw_ + 2,
                           qramp or lighter(base_ramp))

    # --- gable faces, then the roof over them ------------------------------
    bl = bay_list(w, bays, span=span)
    rise = int(gable_rise * roof_h)
    apex = roof_h - 1 - rise
    gr = gable_ramp or (TIMBER if gable == "boards" else base_ramp)
    for (c0, hw0) in bl:
        c = int(round(c0))
        limit = min(int(hw0) - 1, bw_ // 2 if bays == 1 else int(hw0) - 1)
        if gable == "boards":
            gable_boards(img, c, apex, wall_y, rise, hw0, limit, seed=seed,
                         ramp=gr, plaster=plaster_gable)
        else:
            gable_stone(img, c, apex, wall_y, rise, hw0, limit, ramp=gr,
                        seed=seed + 11, qramp=qramp, gilt=gilt)
    ridge_roof(img, 0, roof_h, bl, roof, seed=seed + 5, rise=rise,
               top_shrink=top_shrink, gilt=gilt, tw=tw, th=th)

    geom = {
        "roof_h": roof_h, "apex": apex, "rise": rise, "wall_y": wall_y,
        "bx": bx, "bw": bw_, "stone_top": stone_top, "bot": bot,
        "ledge_h": ledge_h, "bays": bl,
    }
    return img, geom


# ---------------------------------------------------------------------------
# OUTER COMMONS — ordinary houses in the reference idiom
# ---------------------------------------------------------------------------

def commons_house(w, h, seed, **kw):
    return T.gable_house(w, h, seed=seed, **kw)


def hoh_commons_house_a():
    return commons_house(64, 80, 101, roof=SLATE, wall="timber",
                         roof_frac=0.58, chimney_side=-1, windows=2, lit=True)


def hoh_commons_house_b():
    return commons_house(68, 82, 102, roof=SLATE_WARM, wall="plaster",
                         roof_frac=0.56, top_half=0.38, bot_half=0.50,
                         chimney_side=1, windows=2, lit=False)


def hoh_commons_house_c():
    return commons_house(72, 88, 103, roof=SLATE_COOL, wall="timber",
                         roof_frac=0.60, bot_half=0.50, gable_rise=0.36,
                         body_half=0.36, chimney_side=-1, windows=2)


def hoh_commons_house_d():
    return commons_house(64, 84, 104, roof=SLATE_WARM, wall="plank",
                         roof_frac=0.55, gable_rise=0.30, top_half=0.42,
                         base_frac=0.29, chimney_side=1, windows=2, lit=False)


def hoh_commons_house_e():
    return commons_house(72, 84, 105, roof=SLATE, wall="plaster",
                         roof_frac=0.59, body_half=0.38, top_half=0.37,
                         chimney_side=-1, windows=2)


def hoh_commons_house_f():
    return commons_house(80, 88, 106, roof=SLATE_MOSS, wall="timber",
                         roof_frac=0.57, top_half=0.42, bot_half=0.48,
                         gable_rise=0.32, chimney_side=1, windows=2)


def _shop(w, h, seed, roof, wall, awn_a, roof_frac=0.55, shed=False,
          **kw):
    """A commons house with the ground floor opened up as a shopfront."""
    img = commons_house(w, h, seed, roof=roof, wall=wall,
                        roof_frac=roof_frac, **kw)
    g = gable_geom(w, h, roof_frac=roof_frac,
                   gable_rise=kw.get("gable_rise", 0.34),
                   body_half=kw.get("body_half", 0.37),
                   base_frac=kw.get("base_frac", 0.26))
    bod, cx = g["bod"], g["cx"]
    # counter opening beside the door, under a striped cloth
    oy = g["stone_top"] + 4
    ow = bod - 10
    ox = cx - bod + 4
    if ow >= 12:
        T.rect(img, ox, oy, ow, g["bot"] - oy - 2, INK)
        T.rect(img, ox - 1, oy - 2, ow + 2, 3, TIMBER[1])
        T.hline(img, ox - 1, ox + ow, oy - 2, TIMBER[3])
        T.rect(img, ox, g["bot"] - 8, ow, 4, TIMBER[2])       # counter
        T.hline(img, ox, ox + ow - 1, g["bot"] - 8, TIMBER[4])
        for i in range(3):
            T.rect(img, ox + 2 + i * 5, g["bot"] - 13, 4, 4,
                   [AWN_RED[3], GILT[3], T.GRASS[3]][i])
    awning_stripes(img, cx - bod, g["stone_top"] - 6, bod * 2, 7, awn_a, CREAM)
    T.hline(img, cx - bod, cx + bod - 1, g["stone_top"] - 7, TIMBER[1])
    # sign bracketed off the facade, hanging clear of the awning
    hanging_sign(img, cx + bod - 6, g["stone_top"] - 20, side=1)
    if shed:
        lean_to(img, cx - bod - 14, g["stone_top"] - 2, 16,
                g["bot"] - g["stone_top"] + 1, roof, seed=seed + 9)
    T.outline(img, OUTLINE)
    return img


def hoh_commons_shop_a():
    return _shop(72, 84, 107, SLATE_WARM, "timber", AWN_RED, roof_frac=0.55)


def hoh_commons_shop_b():
    return _shop(72, 84, 108, SLATE_COOL, "plaster", AWN_BLUE, roof_frac=0.57,
                 top_half=0.38)


def hoh_commons_shop_c():
    return _shop(80, 84, 109, SLATE, "timber", AWN_RED, roof_frac=0.54,
                 body_half=0.34, shed=True)


def hoh_commons_inn():
    """A double-gabled inn: two ridges toward the viewer over one long body."""
    W, H = 96, 104
    img, g = gable_block(W, H, bays=2, roof=SLATE, roof_frac=0.50, seed=110,
                         upper="timber", base="rubble", base_ramp=FIELD,
                         body_inset=7, base_h=30, gable_rise=0.34,
                         qramp=lighter(FIELD))
    cx = W // 2
    # gable lights, one per bay
    for (c0, _hw) in g["bays"]:
        T.window(img, int(c0) - 3, g["apex"] + 7, 7, 7, lit=True)
    # first floor lights
    for i in range(4):
        wx = g["bx"] + 4 + i * ((g["bw"] - 12) // 3)
        T.window(img, wx, g["wall_y"] + 4, 8, 9, lit=(i in (0, 2)))
    # ground floor: door, two windows, a bench and a barrel
    T.door(img, cx - 6, g["bot"] - 15, 12, 14, ramp=TIMBER)
    T.window(img, g["bx"] + 5, g["stone_top"] + 5, 8, 9, lit=True)
    T.window(img, g["bx"] + g["bw"] - 13, g["stone_top"] + 5, 8, 9, lit=True)
    hanging_sign(img, g["bx"] + g["bw"] - 3, g["wall_y"] + 6, side=1)
    lantern(img, cx + 10, g["stone_top"] + 4)
    barrel(img, g["bx"] + 2, g["bot"] - 11)
    barrel(img, g["bx"] + 11, g["bot"] - 10)
    house_banner(img, g["bx"] + g["bw"] - 16, g["wall_y"] + 4, 13, 20,
                 FALKENRATH)
    T.chimney(img, int(W * 0.30), 3, 7, 16, FIELD, seed=118)
    T.outline(img, OUTLINE)
    return img


def hoh_commons_smithy():
    W, H = 84, 92
    img, g = gable_block(W, H, bays=1, roof=SLATE_COOL, roof_frac=0.52,
                         seed=111, upper="timber", base="rubble",
                         base_ramp=FIELD, body_inset=8, base_h=32,
                         qramp=lighter(FIELD))
    cx = W // 2
    T.window(img, cx - 3, g["apex"] + 7, 7, 7, lit=True)
    T.window(img, g["bx"] + 4, g["wall_y"] + 4, 8, 9, lit=True)
    T.window(img, g["bx"] + g["bw"] - 12, g["wall_y"] + 4, 8, 9)
    # the whole ground floor is one open forge bay under a timber lintel
    ox, ow = g["bx"] + 4, g["bw"] - 8
    oy = g["stone_top"] + 5
    ground = g["bot"] - 1
    T.rect(img, ox, oy, ow, ground - oy, INK)
    T.rect(img, ox - 2, oy - 3, ow + 4, 4, TIMBER[1])
    T.hline(img, ox - 2, ox + ow + 1, oy - 3, TIMBER[3])
    for vx in (ox, ox + ow - 2):
        T.rect(img, vx, oy, 3, ground - oy, TIMBER[1])
        T.vline(img, vx, oy, ground - 1, TIMBER[3])
    hx = ox + ow - 23
    T.rect(img, hx, ground - 22, 19, 5, FIELD[1])
    T.hline(img, hx, hx + 18, ground - 22, FIELD[3])
    T.rect(img, hx + 2, ground - 15, 15, 15, FIELD[1])
    T.rect(img, hx + 4, ground - 12, 11, 10, T.FIRE[0])
    T.rect(img, hx + 5, ground - 10, 9, 7, T.FIRE[1])
    T.rect(img, hx + 6, ground - 8, 7, 4, T.FIRE[2])
    T.rect(img, hx + 8, ground - 6, 3, 2, T.FIRE[3])
    for k in range(4):
        T.px(img, hx + 5 + k * 3, ground - 17 - (k % 3) * 2, T.FIRE[3])
    ax = ox + 8
    T.rect(img, ax, ground - 8, 12, 3, T.IRON[2])
    T.hline(img, ax, ax + 11, ground - 8, T.IRON[4])
    T.rect(img, ax + 3, ground - 5, 6, 3, T.IRON[1])
    T.rect(img, ax + 1, ground - 2, 10, 2, TIMBER[1])
    T.vline(img, ax + 12, ground - 14, ground - 3, TIMBER[2])
    T.rect(img, ax + 11, ground - 16, 4, 3, T.IRON[3])
    T.chimney(img, int(W * 0.76), 4, 8, 20, FIELD, seed=114)
    for k in range(4):
        T.px(img, int(W * 0.76) + 3 + (k % 2), 3 - k, FIELD[3])
    barrel(img, g["bx"] + 1, ground - 9)
    sign_board(img, g["bx"] - 6, g["wall_y"] + 6, 12, 9)
    T.outline(img, OUTLINE)
    return img


def hoh_market_hall():
    """Three gabled bays over an open stone arcade — the city's market."""
    W, H = 128, 96
    img, g = gable_block(W, H, bays=3, roof=SLATE, roof_frac=0.42, seed=121,
                         upper="timber", base="rubble", base_ramp=FIELD,
                         body_inset=8, base_h=34, qramp=lighter(FIELD))
    ground = g["bot"] - 1
    arc_y = g["stone_top"] + 7
    # four arches carved into the rubble footing = the open market floor
    bayw = (g["bw"] - 6) // 4
    for i in range(4):
        cxa = g["bx"] + 3 + bayw * i + bayw // 2
        arch_opening(img, cxa, arc_y, bayw // 2 - 3, ground - arc_y, FIELD,
                     seed=121 + i, floor=True)
        if i != 1:
            awning_stripes(img, cxa - 9, arc_y + 12, 19, 6, AWN_RED, CREAM)
            T.rect(img, cxa - 8, arc_y + 19, 17, 4, TIMBER[2])
            T.hline(img, cxa - 8, cxa + 8, arc_y + 19, TIMBER[4])
            crate(img, cxa - 5, arc_y + 23)
    # gable lights and first-floor lights
    for (c0, _hw) in g["bays"]:
        T.window(img, int(c0) - 3, g["apex"] + 5, 7, 7, lit=True)
    for i in range(5):
        wx = g["bx"] + 6 + i * ((g["bw"] - 18) // 4)
        T.window(img, wx, g["wall_y"] + 3, 8, 9, lit=(i == 2))
    house_banner(img, g["bx"] + 3, g["wall_y"] + 2, 13, 18, FALKENRATH)
    house_banner(img, g["bx"] + g["bw"] - 16, g["wall_y"] + 2, 13, 18,
                 DRACHENSTEIN)
    # a small tiled bell turret straddling the middle ridge
    cx = W // 2
    T.rect(img, cx - 7, 12, 15, 11, FIELD[2])
    T.hline(img, cx - 7, cx + 7, 12, FIELD[4])
    T.rect(img, cx - 4, 14, 9, 8, INK)
    T.rect(img, cx - 2, 15, 5, 5, GILT[2])
    T.rect(img, cx - 1, 16, 3, 3, GILT[3])
    spire_cap(img, cx, 0, 12, 9, SLATE_COOL, seed=122)
    T.outline(img, OUTLINE)
    return img


def hoh_market_stall_a():
    W, H = 56, 56
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 22)
    for px_ in (6, W - 9):
        T.rect(img, px_, 14, 3, H - 18, TIMBER[1])
        T.vline(img, px_, 14, H - 5, TIMBER[3])
    awning_stripes(img, 4, 10, W - 8, 9, AWN_RED, CREAM)
    T.hline(img, 4, W - 5, 9, TIMBER[1])
    T.rect(img, 7, 32, W - 14, 6, TIMBER[2])
    T.hline(img, 7, W - 8, 32, TIMBER[4])
    T.hline(img, 7, W - 8, 37, TIMBER[0])
    T.rect(img, 9, 38, W - 18, H - 42, TIMBER[1])
    for vx in range(11, W - 10, 4):
        T.vline(img, vx, 38, H - 5, TIMBER[2])
    crate(img, 9, 23)
    crate(img, 20, 24)
    barrel(img, 33, 22)
    for i, c in enumerate((AWN_RED[3], GILT[3], T.GRASS[3])):
        T.rect(img, 42 + (i % 2) * 4, 24 + i * 3, 3, 3, c)
    T.outline(img, OUTLINE)
    return img


def hoh_market_stall_b():
    """A booth rather than a cloth stall: a little tiled ridge roof, so the
    market keeps the same roof language at its smallest scale."""
    W, H = 56, 56
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 22)
    ground = H - 4
    cx = W // 2
    roof_h = 24
    rise = 8
    apex = roof_h - 1 - rise
    gable_boards(img, cx, apex, roof_h - 2, rise, 24.0, 17, seed=124)
    T.plank_wall(img, cx - 17, roof_h - 2, 34, ground - roof_h + 2, TIMBER,
                 seed=125)
    ridge_roof(img, 0, roof_h, [(cx, 24.0)], SLATE_WARM, seed=126, rise=rise,
               tw=6, th=4)
    T.shade_band(img, cx - 17, roof_h - 2, 34, 2, strength=2)
    T.rect(img, cx - 15, ground - 20, 30, 4, TIMBER[2])       # counter
    T.hline(img, cx - 15, cx + 14, ground - 20, TIMBER[4])
    T.rect(img, cx - 14, ground - 16, 28, 12, TIMBER[1])
    for vx in range(cx - 12, cx + 13, 4):
        T.vline(img, vx, ground - 16, ground - 1, TIMBER[2])
    wares = [AWN_RED, GILT, SLATE_MOSS, AWN_BLUE]
    for i in range(4):
        hx = cx - 13 + i * 9
        T.vline(img, hx, roof_h + 1, roof_h + 4, TIMBER[0])
        T.rect(img, hx - 2, roof_h + 4, 5, 6, wares[i][2])
        T.hline(img, hx - 2, hx + 2, roof_h + 4, wares[i][4])
    barrel(img, cx - 24, ground - 11)
    crate(img, cx + 16, ground - 10)
    sign_board(img, cx - 7, ground - 15, 15, 9)
    T.outline(img, OUTLINE)
    return img


def hoh_commons_well():
    W, H = 48, 52
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 17)
    cx = W // 2
    base_y = H - 6
    rubble(img, cx - 14, base_y - 12, 29, 13, FIELD, seed=131)
    T.foundation_ledge(img, cx - 15, base_y + 1, 31, lighter(FIELD))
    for j in range(4):
        T.hline(img, cx - 9 + j, cx + 8 - j, base_y - 11 + j,
                T.WATER[1] if j else INK)
    T.hline(img, cx - 12, cx + 11, base_y - 13, FIELD[4])
    for px_ in (cx - 12, cx + 10):
        T.rect(img, px_, base_y - 32, 3, 20, TIMBER[1])
        T.vline(img, px_, base_y - 32, base_y - 13, TIMBER[3])
    # a proper little ridged canopy in the city's roof language
    ridge_roof(img, 2, 18, [(cx, 19.0)], SLATE, seed=132, rise=6, tw=6, th=4)
    T.rect(img, cx - 13, base_y - 28, 25, 2, TIMBER[1])       # windlass
    T.rect(img, cx + 11, base_y - 29, 4, 4, TIMBER[2])
    T.vline(img, cx, base_y - 26, base_y - 19, T.IRON[3])
    barrel(img, cx - 5, base_y - 19, 10, 9)
    T.hline(img, cx - 5, cx + 4, base_y - 19, T.IRON[3])
    T.outline(img, OUTLINE)
    return img


def hoh_granary():
    W, H = 84, 104
    img, g = gable_block(W, H, bays=1, roof=SLATE_WARM, roof_frac=0.46,
                         seed=141, upper="plank", base="rubble",
                         base_ramp=FIELD, body_inset=10, base_h=28,
                         gable_rise=0.36, qramp=lighter(FIELD))
    ground = g["bot"] - 1
    lx = W // 2
    # corner and mid posts so the plank box reads as framed timber
    for vx in (g["bx"], g["bx"] + g["bw"] // 2 - 1, g["bx"] + g["bw"] - 3):
        T.rect(img, vx, g["wall_y"], 3, g["stone_top"] - g["wall_y"], TIMBER[1])
        T.vline(img, vx + 1, g["wall_y"], g["stone_top"] - 1, TIMBER[3])
    for hy in (g["wall_y"] + 1, g["stone_top"] - 3):
        T.hline(img, g["bx"], g["bx"] + g["bw"] - 1, hy, TIMBER[1])
        T.hline(img, g["bx"], g["bx"] + g["bw"] - 1, hy + 1, TIMBER[3])
    # loading door in the gable, its shutter swung open against the boarding
    dy = g["apex"] + 13
    T.rect(img, lx - 8, dy, 17, 17, INK2)
    for i in range(6):
        T.px(img, lx - 6 + i * 3, dy + 13 + (i % 2), T.THATCH[1])
    T.rect(img, lx - 9, dy - 2, 19, 3, TIMBER[1])
    T.hline(img, lx - 9, lx + 9, dy - 2, TIMBER[3])
    T.rect(img, lx + 9, dy + 1, 6, 15, TIMBER[1])
    for vx in (lx + 10, lx + 13):
        T.vline(img, vx, dy + 2, dy + 14, TIMBER[3])
    for i in range(8):
        T.px(img, lx - 6 + i * 2, dy + 16, T.THATCH[2])
    # hoist beam projecting from just under the gable apex, with a pulley
    by = g["apex"] + 6
    T.rect(img, lx - 4, by, 20, 3, TIMBER[2])
    T.hline(img, lx - 4, lx + 15, by, TIMBER[4])
    T.hline(img, lx - 4, lx + 15, by + 2, TIMBER[0])
    for k in range(3):                                   # brace back to the wall
        T.px(img, lx - 3 + k, by + 3 + k, TIMBER[1])
    T.rect(img, lx + 12, by + 3, 4, 4, T.IRON[3])
    T.px(img, lx + 13, by + 4, T.IRON[0])
    T.vline(img, lx + 14, by + 7, dy + 4, T.IRON[2])
    T.rect(img, lx + 10, dy + 4, 9, 9, T.THATCH[2])
    T.hline(img, lx + 10, lx + 18, dy + 4, T.THATCH[4])
    T.hline(img, lx + 10, lx + 18, dy + 12, T.THATCH[0])
    T.window(img, g["bx"] + 4, g["wall_y"] + 6, 8, 9, lit=True)
    stone_door(img, W // 2, ground - 20, 19, 20, FIELD, wood=TIMBER)
    for vx in (g["bx"] + 5, g["bx"] + g["bw"] - 8):
        T.rect(img, vx, ground - 18, 4, 11, FIELD[1])
        T.vline(img, vx + 1, ground - 17, ground - 9, INK)
        T.vline(img, vx + 2, ground - 17, ground - 9, INK)
    crate(img, g["bx"] - 8, ground - 8)
    barrel(img, g["bx"] + g["bw"] + 1, ground - 9)
    T.outline(img, OUTLINE)
    return img


# ---------------------------------------------------------------------------
# THE THREE RINGS — tileable curtain walls, towers, gates
# ---------------------------------------------------------------------------

def wall_run(w, h, *, wall=ASHLAR, seed=0, gilt=False, band=False,
             qramp=None, merlon_h=8, walk_h=8, machicolation=True,
             face=None, base_h=3):
    """Horizontally tileable curtain-wall segment.

    Every feature is constant in x or repeats with a period that divides 32,
    and one merlon straddles x=0 / x=w-1, so pasted copies join with no
    visible seam.  ``wall_run(64) == wall_run(32) tiled twice`` exactly.
    """
    img = T.canvas(w, h)
    q = qramp or lighter(wall)
    face = face or wall
    y = 1
    merlons(img, 0, y, w, merlon_h, wall, period=8, mw=5, phase=2, gilt=gilt)
    y += merlon_h
    crenel_floor(img, 0, y, w, lighter(wall), period=8, mw=5, phase=2)
    y += 1
    walk_top(img, 0, y, w, walk_h, lighter(wall), slab=8, row_h=4)
    y += walk_h
    T.hline(img, 0, w - 1, y, q[4])
    T.hline(img, 0, w - 1, y + 1, wall[0])
    y += 2
    if machicolation:
        corbels(img, 0, w, y, wall, step=4)
        y += 2
    face_y = y
    face_h = h - 1 - base_h - y
    ashlar(img, 0, y, w, face_h, face, seed=seed, bw=8, bh=5, period=4)
    T.shade_band(img, 0, face_y, w, 3, strength=2)
    if band:
        string_course(img, 0, y + face_h // 2 - 1, w, q)
    if gilt:
        gilt_band(img, 0, y + 3, w, 2, period=8)
    # one arrow slit every 32px, so the feature repeats with the tile period
    sl_y = face_y + face_h // 2 + (4 if band else 0)
    if face_h >= 20:
        for sx in range(16, w, 32):
            arrow_slit(img, sx, sl_y - 5, min(12, face_h // 2 - 2), face)
    ashlar(img, 0, h - 1 - base_h, w, base_h, darker(face), seed=seed + 4,
           bw=8, bh=3, period=4)
    T.hline(img, 0, w - 1, h - 1 - base_h, q[3])
    T.outline(img, OUTLINE)
    return img


def hoh_wall_outer(w=32):
    return wall_run(w, 58, wall=FIELD, face=FIELD, seed=201,
                    qramp=lighter(FIELD), merlon_h=7, walk_h=7,
                    machicolation=False)


def hoh_wall_middle(w=32):
    return wall_run(w, 66, wall=ASHLAR, face=ASHLAR, seed=202,
                    band=True, merlon_h=8, walk_h=8)


def hoh_wall_inner(w=32):
    return wall_run(w, 76, wall=MARBLE, face=MARBLE, seed=203, gilt=True,
                    band=True, merlon_h=9, walk_h=9, qramp=MARBLE)


def ring_tower(w, h, *, wall, roof, seed, gilt=False, qramp=None, house=None,
               spire_frac=0.0, spire_half=None, statue_niche=False, slits=3,
               round_body=False):
    """Wall tower.  Where it is roofed the cap is a STEEP POINTED spire tiled
    exactly like the houses' roofs, so the skyline is one language."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 1)
    q = qramp or lighter(wall)
    cx = w // 2
    ground = h - 4
    y = 1
    if spire_frac:
        cone_h = int(h * spire_frac)
        spire_cap(img, cx, 3, cone_h, spire_half or (w // 2 - 9), roof,
                  gilt=gilt, eave=2, seed=seed)
        y = cone_h + 5
    merlons(img, 2, y, w - 4, 9, wall, period=7, mw=4, phase=1, gilt=gilt)
    crenel_floor(img, 2, y + 9, w - 4, wall, period=7, mw=4, phase=1)
    walk_top(img, 3, y + 10, w - 6, 5, lighter(wall), slab=7, row_h=5)
    T.hline(img, 2, w - 3, y + 15, q[4])
    T.hline(img, 2, w - 3, y + 16, wall[0])
    body_y = y + 17
    corbels(img, 3, w - 3, body_y, wall, step=4)
    bwd = w - 6
    if round_body:
        ashlar(img, 3, body_y, bwd // 3, ground - body_y, lighter(wall),
               seed=seed + 1, bw=6, bh=4)
        ashlar(img, 3 + bwd // 3, body_y, bwd - 2 * (bwd // 3),
               ground - body_y, wall, seed=seed + 2, bw=6, bh=4)
        ashlar(img, 3 + bwd - bwd // 3, body_y, bwd // 3, ground - body_y,
               darker(wall), seed=seed + 3, bw=6, bh=4)
    else:
        ashlar(img, 3, body_y, bwd, ground - body_y, wall, seed=seed + 1,
               bw=8, bh=5, quoins=True, qramp=q)
    T.shade_band(img, 3, body_y, bwd, 3, strength=2)
    if gilt:
        gilt_band(img, 3, body_y + 5, bwd, 2)
    slit_y = body_y + 12
    gap = max(13, (ground - slit_y - 12) // max(1, slits))
    for i in range(slits):
        arrow_slit(img, cx, slit_y + i * gap, 10, wall)
    if house:
        house_banner(img, cx - 7, body_y + 8, 15, 24, house)
    if statue_niche:
        ny = ground - 40
        T.rect(img, cx - 11, ny, 23, 40, darker(wall)[1])
        for j in range(11):
            half = int(round(math.sqrt(max(0.0, 121 - (11 - j) ** 2))))
            T.hline(img, cx - half - 1, cx + half + 1, ny - 11 + j, q[3])
            T.hline(img, cx - half, cx + half, ny - 11 + j, darker(wall)[1])
        T.shade_band(img, cx - 11, ny - 11, 23, 30, strength=2)
        statue(img, cx, ground - 3, 24, q, sceptre=False)
        for j in range(12):
            half = int(round(math.sqrt(max(0.0, 144 - (12 - j) ** 2))))
            T.px(img, cx - half - 1, ny - 12 + j, GILT[2])
            T.px(img, cx + half + 1, ny - 12 + j, GILT[2])
    T.hline(img, 1, w - 2, ground - 7, q[4])
    ashlar(img, 1, ground - 6, w - 2, 7, darker(wall), seed=seed + 5, bw=8,
           bh=3)
    plinth(img, 0, ground - 1, w, 4, q, seed=seed + 6)
    T.outline(img, OUTLINE)
    return img


def hoh_tower_outer():
    return ring_tower(48, 92, wall=FIELD, roof=SLATE, seed=211,
                      slits=3, round_body=True, spire_frac=0.28)


def hoh_tower_middle():
    return ring_tower(48, 108, wall=ASHLAR, roof=SLATE_COOL, seed=212,
                      spire_frac=0.30, slits=3, house=DRACHENSTEIN)


def hoh_tower_inner():
    return ring_tower(56, 128, wall=MARBLE, roof=ROYAL, seed=213,
                      spire_frac=0.30, gilt=True, slits=2, statue_niche=True,
                      qramp=MARBLE)


def gate(w, h, *, wall, roof, seed, gilt=False, qramp=None, houses=(),
         spire_frac=0.0, statues=False, crest=None, tower_frac=0.24,
         roofed=True):
    """Ring gatehouse: twin towers around a walkable arched passage, with a
    gabled ridge roof over the central block so it belongs to the city."""
    img = T.canvas(w, h)
    q = qramp or lighter(wall)
    cx = w // 2
    ground = h - 4
    tw = max(22, int(w * tower_frac))
    cx0, cx1 = tw - 2, w - tw + 2
    cwid = cx1 - cx0
    T.drop_shadow(img, cx, h - 2, w // 2 - 2)

    # ---- central block ---------------------------------------------------
    ctop = int(h * 0.22)
    if roofed:
        roof_h = int(h * 0.34)
        rise = int(roof_h * 0.40)
        apex = roof_h - 1 - rise
        gable_stone(img, cx, apex, roof_h - 2, rise, cwid / 2.0,
                    cwid // 2 - 2, ramp=lighter(wall), seed=seed + 3,
                    qramp=q, gilt=gilt)
        ridge_roof(img, 0, roof_h, [(cx, cwid / 2.0 - 1)], roof,
                   seed=seed + 4, rise=rise, gilt=gilt, tw=6, th=4)
        cbody = roof_h - 2
    else:
        merlons(img, cx0, ctop, cwid, 9, wall, period=8, mw=5, phase=2,
                gilt=gilt)
        crenel_floor(img, cx0, ctop + 9, cwid, wall, period=8, mw=5, phase=2)
        walk_top(img, cx0, ctop + 10, cwid, 6, lighter(wall), slab=8, row_h=5)
        T.hline(img, cx0, cx1 - 1, ctop + 16, q[4])
        T.hline(img, cx0, cx1 - 1, ctop + 17, wall[0])
        cbody = ctop + 18
    ashlar(img, cx0, cbody, cwid, ground - cbody + 4, wall, seed=seed + 1,
           bw=8, bh=5)
    T.shade_band(img, cx0, cbody, cwid, 3, strength=2)
    if gilt:
        gilt_band(img, cx0, cbody + 6, cwid, 2)
    plinth(img, cx0, ground, cwid, 4, q, seed=seed + 8)

    # ---- the passage -----------------------------------------------------
    r = cwid // 2 - 7
    pa_h = h - 1 - (ground - int(h * 0.40))
    ay = h - 1 - pa_h
    arch_passage(img, cx, ay, r, pa_h, wall, gilt=gilt, seed=seed)
    portcullis(img, cx, ay, r, pa_h)
    if crest:
        stamp(img, crest, cx - len(crest[0]) // 2, ay - 14, GILT[3],
              shade=GILT[1])

    # ---- twin towers -----------------------------------------------------
    for ti, tx in enumerate((0, w - tw)):
        ty = int(h * 0.06)
        if spire_frac:
            cone_h = int(h * spire_frac)
            spire_cap(img, tx + tw // 2, 2, cone_h, tw // 2 - 5, roof,
                      gilt=gilt, eave=2, seed=seed + ti)
            ty = cone_h + 4
        merlons(img, tx + 1, ty, tw - 2, 8, wall, period=7, mw=4, phase=1,
                gilt=gilt)
        crenel_floor(img, tx + 1, ty + 8, tw - 2, wall, period=7, mw=4,
                     phase=1)
        walk_top(img, tx + 2, ty + 9, tw - 4, 5, lighter(wall), slab=7,
                 row_h=5)
        T.hline(img, tx + 1, tx + tw - 2, ty + 14, q[4])
        T.hline(img, tx + 1, tx + tw - 2, ty + 15, wall[0])
        tb = ty + 16
        ashlar(img, tx + 2, tb, tw - 4, ground - tb + 4, wall,
               seed=seed + 20 + ti, bw=7, bh=5, quoins=True, qramp=q)
        corbels(img, tx + 3, tx + tw - 3, tb, wall, step=4)
        T.shade_band(img, tx + 2, tb, tw - 4, 3, strength=2)
        for k in range(3):
            sy = tb + 12 + k * max(14, (ground - tb - 16) // 3)
            if sy < ground - 8:
                arrow_slit(img, tx + tw // 2, sy, 10, wall)
        if gilt:
            gilt_band(img, tx + 2, tb + 5, tw - 4, 2)
        if ti < len(houses):
            house_banner(img, tx + tw // 2 - 7, tb + 8, 15, 24, houses[ti])
        T.hline(img, tx, tx + tw - 1, ground - 6, q[4])
        ashlar(img, tx, ground - 5, tw, 6, darker(wall), seed=seed + 30 + ti,
               bw=8, bh=3)
        plinth(img, tx, ground, tw, 4, q, seed=seed + 40 + ti)
        T.vline(img, tx + tw - 1 if ti == 0 else tx, tb, ground, wall[0])
    if statues:
        statue(img, cx - r - 13, ground - 1, 22, ASHLAR)
        statue(img, cx + r + 13, ground - 1, 22, ASHLAR)
    T.outline(img, OUTLINE)
    return img


def hoh_gate_outer():
    return gate(96, 96, wall=FIELD, roof=SLATE, seed=221,
                houses=(FALKENRATH,), spire_frac=0.18,
                qramp=lighter(FIELD))


def hoh_gate_middle():
    return gate(112, 108, wall=ASHLAR, roof=SLATE_COOL, seed=222,
                spire_frac=0.20, houses=(FALKENRATH, DRACHENSTEIN))


def hoh_gate_inner():
    return gate(128, 124, wall=MARBLE, roof=ROYAL, seed=223,
                spire_frac=0.22, gilt=True,
                houses=(FALKENRATH, DRACHENSTEIN), statues=True, crest=CROWN,
                qramp=MARBLE)


# ---------------------------------------------------------------------------
# MIDDLE RING — the noble quarter: ashlar, slate, quoins, heraldry
# ---------------------------------------------------------------------------

def corner_turret(img, x, base_y, w, h, wall, roof, seed=0, gilt=False,
                  qramp=None, pennant_house=None):
    """Turret projecting from a building's corner: a steep tiled spire over a
    round shaft, corbelled at the join.

    Built on its own canvas and outlined before pasting — a turret in the
    same masonry as the wall behind it has no silhouette otherwise.
    """
    q = qramp or lighter(wall)
    w = max(15, w | 1)
    pad = 3
    tw, th = w + 2 * pad, h + 10
    tmp = T.canvas(tw, th)
    lx = pad
    lb = th - 5
    cx = lx + w // 2
    cone_h = max(16, int(h * 0.34))
    top = lb - h
    spire_cap(tmp, cx, top, top + cone_h, w // 2, roof, gilt=gilt, eave=2,
              seed=seed)
    T.hline(tmp, lx - 2, lx + w + 1, top + cone_h + 3, q[4])
    T.hline(tmp, lx - 2, lx + w + 1, top + cone_h + 4, q[1])
    body_y = top + cone_h + 6
    body_h = lb - body_y - 3
    third = w // 3
    ashlar(tmp, lx, body_y, third, body_h, lighter(wall), seed=seed + 1, bw=6,
           bh=4)
    ashlar(tmp, lx + third, body_y, w - 2 * third, body_h, wall, seed=seed + 2,
           bw=6, bh=4)
    ashlar(tmp, lx + w - third, body_y, third, body_h, darker(wall),
           seed=seed + 3, bw=6, bh=4)
    T.hline(tmp, lx, lx + w - 1, body_y, wall[0])
    corbels(tmp, lx + 1, lx + w - 1, body_y + 1, wall, step=4)
    T.shade_band(tmp, lx, body_y, w, 3, strength=2)
    if gilt:
        gilt_band(tmp, lx, body_y + 4, w, 2)
    for k in range(max(1, (body_h - 16) // 22)):
        arch_window(tmp, cx, body_y + 11 + k * 22, 3, 13, q, lit=(k == 0))
    T.hline(tmp, lx - 1, lx + w, lb - 5, q[4])
    ashlar(tmp, lx - 1, lb - 4, w + 2, 5, darker(wall), seed=seed + 4, bw=7,
           bh=3)
    plinth(tmp, lx - 2, lb - 1, w + 4, 5, q, seed=seed + 5)
    T.outline(tmp, OUTLINE)
    paste_clip(img, tmp, x - pad, base_y - lb)
    if pennant_house:
        pennant(img, x + w // 2, base_y - lb + top - 12, 12,
                house=pennant_house)


def noble_hall(w, h, *, bays=2, seed=0, wall=ASHLAR, roof=SLATE_COOL,
               roof_frac=0.44, gable_rise=0.34, inset=8, plinth_h=5,
               qramp=None, gilt=False, span=0.98, upper_h=None,
               top_shrink=0.82):
    """Ashlar hall under ridge-toward-camera gables: the noble register's
    workhorse.  Returns (img, geom).

    The gable faces are laid in a paler dressed stone than the wall below so
    the chevron reads as its own plane, the way the commons' boarded gable
    reads against its rubble footing.
    """
    q = qramp or lighter(wall)
    img, g = gable_block(w, h, bays=bays, roof=roof, roof_frac=roof_frac,
                         gable_rise=gable_rise, seed=seed, upper="ashlar",
                         wall_ramp=wall, base="plinth", base_ramp=darker(wall),
                         base_h=plinth_h + 8, body_inset=inset, ledge=False,
                         gable="stone", gable_ramp=lighter(wall), qramp=q,
                         gilt=gilt, span=span, upper_h=upper_h,
                         top_shrink=top_shrink)
    plinth(img, g["bx"] - 2, h - plinth_h, g["bw"] + 4, plinth_h, q,
           seed=seed + 7)
    T.shade_band(img, g["bx"], g["wall_y"], g["bw"], 3, strength=2)
    g["ground"] = h - plinth_h
    return img, g


def manor(w, h, *, seed, bays=2, wall=ASHLAR, roof=SLATE_COOL, house=None,
          turrets=0, gilt=False, qramp=None, chimneys=2, roof_frac=0.44,
          shield_over_door=False, hedges=False, statue_pair=False,
          win_cols=None, span=0.98):
    q = qramp or lighter(wall)
    inset = 16 if turrets else 7
    img, g = noble_hall(w, h, bays=bays, seed=seed, wall=wall, roof=roof,
                        roof_frac=roof_frac, inset=inset, plinth_h=5,
                        qramp=q, gilt=gilt, span=span)
    ground = g["ground"]
    cx = w // 2
    bx, bw_ = g["bx"], g["bw"]
    body_y = g["wall_y"]
    string_course(img, bx, body_y + (ground - body_y) // 2 - 1, bw_, q)
    # a light in each gable, then a rank of tall lights on the body
    for (c0, _hw) in g["bays"]:
        arch_window(img, int(c0), g["apex"] + 7, 3, 11, q, lit=True)
    cols = win_cols or max(3, bays * 2)
    step = (bw_ - 12) / float(cols)
    mid = body_y + (ground - body_y) // 2
    for i in range(cols):
        wx = int(bx + 6 + step * (i + 0.5))
        arch_window(img, wx, body_y + 5, 4, min(17, mid - body_y - 6), q,
                    lit=(i == 1))
    door_h = 24
    for i in range(cols):
        wx = int(bx + 6 + step * (i + 0.5))
        if abs(wx - cx) < 17:
            continue
        gy = mid + 6
        gh = min(16, ground - gy - 4)
        if gh >= 10:
            arch_window(img, wx, gy, 4, gh, q)
    stone_door(img, cx, ground - door_h, 17, door_h, wall, wood=TIMBER,
               gilt=gilt)
    steps(img, cx, ground, 23, 2, q)
    for i in range(chimneys):
        chx = int(w * (0.80 if i == 0 else 0.18))
        T.chimney(img, chx, 2, 7, max(11, g["roof_h"] // 3), wall,
                  seed=seed + 7 + i)
    if house:
        house_banner(img, bx + 3, body_y + 4, 13, 24, house)
        house_banner(img, bx + bw_ - 16, body_y + 4, 13, 24, house)
    if shield_over_door and house:
        shield(img, cx, body_y + 6, house, 19, 22)
    for i in range(turrets):
        tx = 2 if i == 0 else w - 21
        corner_turret(img, tx, h - 3, 19, int(h * 0.88), wall, roof,
                      seed=seed + 50 + i, gilt=gilt, qramp=q)
    if hedges:
        hedge(img, 1, h - 11, bx - 2, 8, seed=seed)
        hedge(img, w - bx + 1, h - 11, bx - 2, 8, seed=seed + 1)
    if statue_pair:
        off = 24
        statue(img, cx - off, h - 4, 20, q)
        statue(img, cx + off, h - 4, 20, q)
    T.outline(img, OUTLINE)
    return img


def hoh_manor_a():
    return manor(88, 108, seed=301, bays=2, chimneys=2, hedges=True)


def hoh_manor_b():
    return manor(96, 112, seed=302, bays=2, chimneys=2, turrets=1,
                 roof_frac=0.46)


def hoh_manor_c():
    return manor(88, 104, seed=303, bays=1, wall=ASHLAR_DK, roof=SLATE_MOSS,
                 chimneys=1, hedges=True, roof_frac=0.48, win_cols=3)


def hoh_manor_d():
    return manor(104, 116, seed=304, bays=3, chimneys=2, turrets=2,
                 statue_pair=True, roof_frac=0.44)


def _house_seat(seed, house, wall, roof, qramp):
    """A great house's town seat: the roof itself carries the house colour,
    which is what makes the two seats unmistakable at a glance."""
    # No roof gilding: gilt is the palace ward's mark, and a gold line down
    # every verge fights the house colour it is meant to set off.
    W, H = 128, 132
    img = manor(W, H, seed=seed, bays=3, wall=wall, roof=roof, house=house,
                turrets=2, gilt=False, chimneys=1,
                shield_over_door=True, statue_pair=True, roof_frac=0.44,
                qramp=qramp)
    roof_h = int(H * 0.44)
    rise = int(roof_h * 0.34)
    apex = roof_h - 1 - rise
    field, metal, glyph = house_colors(house, small=True)
    # the centre gable carries the charge, cut straight into the stone
    stamp(img, glyph, W // 2 - len(glyph[0]) // 2, apex + 22, metal[4],
          shade=metal[1])
    T.outline(img, OUTLINE)
    return img


def hoh_falkenrath_manor():
    """House von Falkenrath: crimson roof, gold falcon."""
    return _house_seat(311, FALKENRATH, ASHLAR, CRIMSON, MARBLE)


def hoh_drachenstein_manor():
    """House von Drachenstein: deep blue roof, silver dragon."""
    return _house_seat(312, DRACHENSTEIN, ASHLAR_DK, DEEPBLUE, SILVER)


def hoh_barracks():
    """Four gabled bays over a long ashlar block — a soldiers' terrace."""
    W, H = 120, 92
    img, g = noble_hall(W, H, bays=4, seed=321, wall=ASHLAR, roof=SLATE_COOL,
                        roof_frac=0.38, inset=6, plinth_h=5)
    ground = g["ground"]
    bx, bw_ = g["bx"], g["bw"]
    body_y = g["wall_y"]
    string_course(img, bx, body_y + 20, bw_, lighter(ASHLAR))
    for (c0, _hw) in g["bays"]:
        arrow_slit(img, int(c0), g["apex"] + 7, 10, ASHLAR)
    for i in range(6):
        cxx = bx + 10 + i * ((bw_ - 20) // 5)
        arch_window(img, cxx, body_y + 4, 3, 13, lighter(ASHLAR),
                    lit=(i in (1, 4)))
    stone_door(img, W // 2, ground - 24, 19, 24, ASHLAR, wood=TIMBER)
    steps(img, W // 2, ground, 25, 2, lighter(ASHLAR))
    for cxx in (bx + 16, W - bx - 17):
        T.rect(img, cxx - 8, ground - 19, 17, 3, TIMBER[1])
        T.hline(img, cxx - 8, cxx + 8, ground - 19, TIMBER[3])
        for k in range(4):
            sx = cxx - 6 + k * 4
            T.vline(img, sx, ground - 18, ground - 3, TIMBER[2])
            T.vline(img, sx, ground - 18, ground - 13, T.IRON[3])
            T.px(img, sx, ground - 19, T.IRON[4])
    house_banner(img, bx + 3, body_y + 3, 13, 20, FALKENRATH)
    house_banner(img, bx + bw_ - 16, body_y + 3, 13, 20, DRACHENSTEIN)
    T.outline(img, OUTLINE)
    return img


def stall_door(img, cx, y, w, h, open_=False, ramp=TIMBER, arch_ramp=None):
    """Arched stall opening: stone voussoir, dark reveal, split door."""
    arch_ramp = arch_ramp or ASHLAR
    r = w // 2
    hs = arch_halfs(r, h)
    arch_opening(img, cx, y, r, h, arch_ramp, keystone=True, fill=INK)
    if open_:
        return
    split = y + h - int(h * 0.42)
    for j, half in enumerate(hs):
        yy = y + j
        if yy < split:
            continue
        T.hline(img, cx - half, cx + half, yy, ramp[1])
    for vx in range(cx - r + 1, cx + r, 4):
        for j, half in enumerate(hs):
            if y + j >= split and abs(vx - cx) <= half - 1:
                T.px(img, vx, y + j, ramp[2])
                T.px(img, vx + 1, y + j, ramp[3])
    T.hline(img, cx - r, cx + r, split, ramp[4])
    T.hline(img, cx - r + 1, cx + r - 1, split + 4, T.IRON[2])
    T.hline(img, cx - r + 1, cx + r - 1, split + 3, T.IRON[4])
    T.px(img, cx + r - 3, split + 8, T.IRON[4])


def hoh_stable():
    W, H = 104, 90
    img, g = gable_block(W, H, bays=2, roof=SLATE_COOL, roof_frac=0.46,
                         seed=331, upper="timber", base="ashlar",
                         base_ramp=ASHLAR, body_inset=6, base_h=32,
                         ledge=False, qramp=lighter(ASHLAR))
    plinth(img, g["bx"] - 1, H - 5, g["bw"] + 2, 5, lighter(ASHLAR), seed=333)
    ground = H - 5
    loft_y = g["wall_y"]
    loft_h = g["stone_top"] - loft_y
    # hay loft opening under each gable, hay spilling over its sill
    for (c0, _hw) in g["bays"]:
        c = int(c0)
        oy = g["apex"] + 9
        oh = max(8, g["wall_y"] - oy - 1)
        T.rect(img, c - 7, oy, 15, oh, INK2)
        T.rect(img, c - 8, oy - 2, 17, 3, TIMBER[1])
        T.hline(img, c - 8, c + 8, oy - 2, TIMBER[3])
        T.rect(img, c - 8, oy + oh, 17, 2, TIMBER[1])
        T.hline(img, c - 8, c + 8, oy + oh, TIMBER[3])
        for i in range(8):
            T.px(img, c - 6 + i * 2, oy + oh + 2 + (i % 2), T.THATCH[3])
            T.px(img, c - 5 + i * 2, oy + oh + 2, T.THATCH[2])
    for i in range(3):
        wx = g["bx"] + 8 + i * ((g["bw"] - 22) // 2)
        T.window(img, wx, loft_y + max(2, (loft_h - 9) // 2), 8, 9,
                 lit=(i == 1))
    sy = g["stone_top"] + 7
    sh = ground - sy - 1
    for i in range(3):
        cxx = g["bx"] + 17 + i * ((g["bw"] - 34) // 2)
        stall_door(img, cxx, sy, 19, sh, open_=(i == 1))
        if i == 1:
            T.rect(img, cxx - 7, ground - 16, 14, 11, TIMBER[1])
            T.rect(img, cxx + 1, ground - 23, 7, 9, TIMBER[1])
            T.rect(img, cxx + 4, ground - 24, 6, 4, TIMBER[2])
            T.px(img, cxx + 8, ground - 22, INK)
            T.rect(img, cxx - 5, ground - 6, 3, 6, TIMBER[0])
            T.rect(img, cxx + 3, ground - 6, 3, 6, TIMBER[0])
    T.rect(img, g["bx"] + 1, ground - 10, 13, 10, T.THATCH[2])
    T.hline(img, g["bx"] + 1, g["bx"] + 13, ground - 10, T.THATCH[4])
    T.hline(img, g["bx"] + 1, g["bx"] + 13, ground - 5, T.THATCH[1])
    barrel(img, g["bx"] + g["bw"] - 10, ground - 10)
    T.outline(img, OUTLINE)
    return img


def hoh_garden_pavilion():
    """Not gabled: a garden pavilion is a canopy, so it keeps a low tiled
    pyramid over an open arcade."""
    W, H = 72, 80
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 28)
    ground = H - 6
    cx = W // 2
    hedge(img, 2, ground - 5, W - 4, 8, seed=341)
    plinth(img, 6, ground - 6, W - 12, 6, MARBLE, seed=342)
    steps(img, cx, ground, 22, 2, MARBLE)
    colonnade(img, 10, 28, W - 20, ground - 34, 4, MARBLE, arched=True,
              seed=343)
    entablature(img, 8, 22, W - 16, 6, MARBLE)
    spire_cap(img, cx, 1, 24, W // 2 - 4, darker(SLATE_MOSS), seed=344,
              eave=2)
    T.shade_band(img, 10, 28, W - 20, 3, strength=2)
    topiary(img, 10, ground + 1, 5, seed=345)
    topiary(img, W - 11, ground + 1, 5, seed=346)
    T.rect(img, cx - 9, ground - 16, 19, 3, MARBLE[3])
    T.hline(img, cx - 9, cx + 9, ground - 16, MARBLE[4])
    T.rect(img, cx - 8, ground - 13, 3, 6, MARBLE[2])
    T.rect(img, cx + 6, ground - 13, 3, 6, MARBLE[2])
    T.outline(img, OUTLINE)
    return img


def hoh_noble_chapel():
    """Nave under a steep ridge gable, with the bell tower standing clear of
    it at the west end so the spire keeps its own silhouette."""
    W, H = 84, 120
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 34)
    ground = H - 5
    q = lighter(ASHLAR)
    # ---- bell tower, hard against the left edge --------------------------
    tw_, tx = 22, 2
    tcx = tx + tw_ // 2
    ashlar(img, tx, 30, tw_, ground - 30, ASHLAR, seed=355, bw=6, bh=4,
           quoins=True, qramp=q)
    spire_cap(img, tcx, 2, 30, tw_ // 2 - 1, SLATE_COOL, seed=356, eave=2)
    T.rect(img, tcx - 5, 38, 11, 12, INK)
    T.rect(img, tcx - 3, 41, 6, 7, GILT[2])
    T.hline(img, tcx - 3, tcx + 2, 41, GILT[4])
    T.rect(img, tcx - 6, 36, 13, 3, q[3])
    T.hline(img, tcx - 6, tcx + 6, 36, q[4])
    arrow_slit(img, tcx, 62, 14, ASHLAR)
    arch_window(img, tcx, 84, 3, 14, q, lit=True)
    plinth(img, tx - 1, ground, tw_ + 2, 5, q, seed=357)
    # ---- nave ------------------------------------------------------------
    bx, bw_ = 28, W - 34
    ncx = bx + bw_ // 2
    roof_h = 56
    rise = 24
    apex = roof_h - 1 - rise
    wall_y = roof_h - 2
    ashlar(img, bx, wall_y, bw_, ground - wall_y, ASHLAR, seed=351,
           bw=8, bh=5, quoins=True, qramp=q)
    plinth(img, bx - 2, ground, bw_ + 4, 5, q, seed=352)
    gable_stone(img, ncx, apex, wall_y, rise, 27.0, bw_ // 2, ramp=q,
                seed=353, qramp=q)
    ridge_roof(img, 0, roof_h, [(ncx, 27.0)], SLATE_COOL, seed=354, rise=rise,
               tw=7, th=5)
    T.shade_band(img, bx, wall_y, bw_, 3, strength=2)
    round_window(img, ncx, apex + 24, 9, q)
    for sx in (bx + 8, bx + bw_ - 9):
        arch_window(img, sx, wall_y + 8, 4, 20, q, lit=True)
    stone_door(img, ncx, ground - 26, 19, 26, ASHLAR, wood=TIMBER)
    steps(img, ncx, ground, 25, 2, q)
    T.outline(img, OUTLINE)
    return img


def hoh_academy():
    W, H = 116, 116
    img, g = noble_hall(W, H, bays=2, seed=361, wall=ASHLAR, roof=SLATE_COOL,
                        roof_frac=0.36, inset=8, plinth_h=5)
    ground = g["ground"]
    cx = W // 2
    bx, bw_ = g["bx"], g["bw"]
    body_y = g["wall_y"]
    q = lighter(ASHLAR)
    string_course(img, bx, body_y + 30, bw_, q)
    for i in range(5):
        wx = int(bx + 8 + (bw_ - 16) / 5.0 * (i + 0.5))
        arch_window(img, wx, body_y + 5, 4, 18, q, lit=(i == 3))
    for i in (0, 4):
        wx = int(bx + 8 + (bw_ - 16) / 5.0 * (i + 0.5))
        arch_window(img, wx, body_y + 38, 4, 18, q)
    stone_door(img, cx, ground - 26, 19, 26, ASHLAR, wood=TIMBER)
    steps(img, cx, ground, 25, 2, q)
    # astral dial in the left gable, so it reads against the sky
    dy = g["apex"] + 20
    for j in range(-9, 10):
        half = int(round(math.sqrt(max(0.0, 81 - j * j))))
        T.hline(img, cx - half, cx + half, dy + j, q[3])
    for j in range(-7, 8):
        half = int(round(math.sqrt(max(0.0, 49 - j * j))))
        T.hline(img, cx - half, cx + half, dy + j, ASHLAR_DK[2])
    for ang in range(0, 360, 30):
        rad = math.radians(ang)
        T.px(img, int(cx + 6 * math.sin(rad)), int(dy - 6 * math.cos(rad)),
             GILT[3])
    T.vline(img, cx, dy - 5, dy, GILT[4])
    for k in range(4):
        T.px(img, cx + k, dy + k // 2, GILT[2])
    corner_turret(img, W - 22, H - 4, 19, int(H * 0.88), ASHLAR, ROYAL,
                  seed=362, gilt=True)
    house_banner(img, 12, body_y + 4, 13, 22, DRACHENSTEIN)
    T.outline(img, OUTLINE)
    return img


def hoh_guardhouse():
    """Deliberately NOT gabled: the guardhouse is a fighting platform, so it
    keeps a crenellated top — the one place in the quarter that does."""
    W, H = 68, 84
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 26)
    ground = H - 5
    bx, bw_ = 6, W - 12
    top = 20
    merlons(img, bx, top - 9, bw_, 9, ASHLAR, period=8, mw=5, phase=2)
    crenel_floor(img, bx, top, bw_, ASHLAR, period=8, mw=5, phase=2)
    walk_top(img, bx + 1, top + 1, bw_ - 2, 6, lighter(ASHLAR), slab=8,
             row_h=5)
    T.hline(img, bx, bx + bw_ - 1, top + 7, lighter(ASHLAR)[4])
    T.hline(img, bx, bx + bw_ - 1, top + 8, ASHLAR[0])
    body = top + 9
    ashlar(img, bx, body, bw_, ground - body, ASHLAR, seed=371, bw=8, bh=5,
           quoins=True)
    corbels(img, bx + 2, bx + bw_ - 2, body, ASHLAR, step=4)
    T.shade_band(img, bx, body, bw_, 3, strength=2)
    plinth(img, bx - 1, ground, bw_ + 2, 5, lighter(ASHLAR), seed=372)
    stone_door(img, W // 2, ground - 26, 17, 26, ASHLAR, wood=TIMBER)
    steps(img, W // 2, ground, 23, 2, lighter(ASHLAR))
    for sx in (bx + 8, bx + bw_ - 9):
        arch_window(img, sx, body + 8, 3, 12, lighter(ASHLAR),
                    lit=(sx == bx + 8))
    lantern(img, W // 2 - 15, ground - 32)
    lantern(img, W // 2 + 11, ground - 32)
    house_banner(img, W // 2 - 6, body + 4, 13, 20, FALKENRATH)
    T.outline(img, OUTLINE)
    return img


def hoh_noble_gate():
    """Ornamental gate into a manor court — a noble-quarter street piece."""
    W, H = 80, 84
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 34)
    ground = H - 4
    cx = W // 2
    for px_ in (4, W - 20):
        ashlar(img, px_, 24, 16, ground - 24, ASHLAR, seed=381 + px_,
               bw=8, bh=5, quoins=True)
        plinth(img, px_ - 1, ground, 18, 4, lighter(ASHLAR), seed=382)
        T.rect(img, px_ - 1, 20, 18, 5, lighter(ASHLAR)[3])
        T.hline(img, px_ - 1, px_ + 16, 20, lighter(ASHLAR)[4])
        T.hline(img, px_ - 1, px_ + 16, 24, ASHLAR[1])
        spire_cap(img, px_ + 8, 2, 19, 10, SLATE_COOL, seed=383 + px_, eave=1)
    T.rect(img, 20, 36, W - 40, ground - 36, INK)
    for vx in range(21, W - 20, 5):
        T.vline(img, vx, 32, ground - 1, T.IRON[3])
        T.vline(img, vx + 1, 32, ground - 1, T.IRON[1])
        T.px(img, vx, 31, GILT[3])
    for hy in (40, ground - 12):
        T.hline(img, 20, W - 21, hy, T.IRON[4])
        T.hline(img, 20, W - 21, hy + 1, T.IRON[2])
    T.vline(img, cx, 32, ground - 1, T.IRON[0])
    shield(img, cx, 42, FALKENRATH, 19, 22)
    T.outline(img, OUTLINE)
    return img


# ---------------------------------------------------------------------------
# INNER RING — the palace ward: white marble, blue-and-gold roofs, gilding
# ---------------------------------------------------------------------------

def portico(img, cx, y, w, h, n=6, ramp=MARBLE, gilt=True, ped_h=14,
            emblem=None, seed=0):
    """Columned front with an entablature and a pediment. Returns the y of
    the colonnade floor."""
    col_y = y + ped_h + 5
    colonnade(img, cx - w // 2 + 3, col_y, w - 6, h, n, ramp, gilt=gilt,
              arched=False, seed=seed)
    entablature(img, cx - w // 2, y + ped_h, w, 5, ramp, gilt=gilt)
    pediment(img, cx, y, w, ped_h, ramp, gilt=gilt, emblem=emblem)
    return col_y + h


def hoh_palace_center():
    """The imperial palace — stepped masses rising to a gilded dome.

    Height hierarchy does the work: outer pavilions lowest under blue-gold
    ridge roofs, link galleries lower still, then the great central block,
    its balustraded deck, the drum, and the dome above everything.
    """
    W, H = 192, 200
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 92)
    ground = H - 10
    cx = W // 2

    # ---- outer pavilions -------------------------------------------------
    for pi, px_ in enumerate((0, W - 36)):
        pw = 36
        pcx = px_ + pw // 2
        ashlar(img, px_ + 3, 92, pw - 6, ground - 92, MARBLE, seed=402 + pi,
               bw=9, bh=5, quoins=True)
        gable_stone(img, pcx, 62, 90, 30, 17.0, 14, ramp=MARBLE,
                    seed=403 + pi, qramp=MARBLE, gilt=True)
        ridge_roof(img, 58, 34, [(pcx, 17.0)], ROYAL, seed=401 + pi, rise=30,
                   gilt=True, tw=6, th=4)
        T.shade_band(img, px_ + 3, 92, pw - 6, 3, strength=2)
        string_course(img, px_ + 3, 128, pw - 6, MARBLE)
        arch_window(img, pcx, 100, 5, 22, MARBLE, lit=True)
        arch_window(img, pcx, 136, 5, 22, MARBLE)
        plinth(img, px_ + 1, ground, pw - 2, 10, MARBLE, seed=404 + pi)
        house_banner(img, pcx - 7, 96, 15, 28,
                     FALKENRATH if pi == 0 else DRACHENSTEIN)
        pennant(img, pcx, 40, 14, ramp=GILT, side=1 if pi == 0 else -1)

    # ---- link galleries (the low valley between the masses) --------------
    for li, lx in enumerate((34, W - 52)):
        lw = 18
        lcx = lx + lw // 2
        ashlar(img, lx, 112, lw, ground - 112, MARBLE, seed=405 + li,
               bw=9, bh=5)
        gable_stone(img, lcx, 96, 110, 18, 11.0, 9, ramp=MARBLE,
                    seed=406 + li, qramp=MARBLE, gilt=True)
        ridge_roof(img, 92, 22, [(lcx, 11.0)], ROYAL, seed=407 + li, rise=18,
                   gilt=True, tw=5, th=4)
        T.shade_band(img, lx, 112, lw, 3, strength=2)
        gilt_band(img, lx, 118, lw, 2)
        arch_opening(img, lcx, ground - 34, 6, 35, MARBLE, seed=408 + li,
                     floor=True)
        for j in range(7):                       # gilded voussoir ring
            half = int(round(math.sqrt(max(0.0, 36 - (6 - j) ** 2))))
            T.px(img, lcx - half - 1, ground - 34 + j, GILT[2])
            T.px(img, lcx + half + 1, ground - 34 + j, GILT[2])
        plinth(img, lx - 1, ground, lw + 2, 10, MARBLE, seed=409 + li)

    # ---- central block ---------------------------------------------------
    bx, bw_ = 52, W - 104
    body_y = 72
    ashlar(img, bx, body_y, bw_, ground - body_y, MARBLE, seed=411, bw=9,
           bh=5, quoins=True)
    plinth(img, bx - 3, ground, bw_ + 6, 10, MARBLE, seed=412)
    entablature(img, bx - 2, 64, bw_ + 4, 8, MARBLE, gilt=True)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    balustrade(img, bx, 56, 26, 8, MARBLE, gilt=True)
    balustrade(img, bx + bw_ - 26, 56, 26, 8, MARBLE, gilt=True)
    for sx in (61, W - 62):
        arch_window(img, sx, 82, 3, 18, MARBLE, lit=True)
        arch_window(img, sx, 112, 3, 18, MARBLE)

    # ---- drum + great dome ----------------------------------------------
    ashlar(img, 76, 38, 40, 26, MARBLE, seed=413, bw=8, bh=5)
    T.shade_band(img, 76, 38, 40, 2, strength=2)
    entablature(img, 73, 58, 46, 7, MARBLE, gilt=True)
    for i in range(3):
        arch_window(img, 84 + i * 12, 42, 3, 13, MARBLE, lit=True, sill=False)
    dome(img, cx, 38, 24, 30, ROYAL, ribs=True, gilt=True, seed=415)

    # ---- the grand portico ----------------------------------------------
    p_x0, p_w = 62, 68
    col_y, col_b = 100, ground - 12
    ashlar(img, p_x0, col_y, p_w, col_b - col_y, MARBLE, seed=414, bw=9, bh=5)
    T.shade_band(img, p_x0, col_y, p_w, col_b - col_y, strength=2)
    T.shade_band(img, p_x0, col_y, p_w, 8, strength=2)
    stone_door(img, cx, col_b - 44, 23, 44, MARBLE, gilt=True)
    for cxp in (p_x0 + 1, p_x0 + 13, p_x0 + p_w - 21, p_x0 + p_w - 9):
        column(img, cxp, col_y, 8, col_b - col_y, MARBLE, gilt=True)
    entablature(img, p_x0 - 3, col_y - 8, p_w + 6, 8, MARBLE, gilt=True)
    pediment(img, cx, col_y - 28, p_w + 10, 20, MARBLE, gilt=True,
             emblem=CROWN)
    steps(img, cx, ground, 60, 5, MARBLE)
    statue(img, 26, ground + 1, 26, ASHLAR)
    statue(img, W - 27, ground + 1, 26, ASHLAR)
    lantern(img, p_x0 - 8, col_b - 30)
    lantern(img, p_x0 + p_w + 3, col_b - 30)
    T.outline(img, OUTLINE)
    return img


def _palace_wing(seed, house):
    W, H = 116, 116
    img, g = gable_block(W, H, bays=3, roof=ROYAL, roof_frac=0.36, seed=seed,
                         upper="marble", wall_ramp=MARBLE, base="ashlar",
                         base_ramp=MARBLE, body_inset=6, base_h=40,
                         ledge=False, gable="stone", gable_ramp=MARBLE,
                         qramp=MARBLE, gilt=True, tw=6, th=4)
    ground = H - 6
    bx, bw_ = g["bx"], g["bw"]
    body_y = g["wall_y"]
    plinth(img, bx - 2, ground, bw_ + 4, 6, MARBLE, seed=seed + 1)
    string_course(img, bx, body_y + 22, bw_, MARBLE)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    for (c0, _hw) in g["bays"]:
        arch_window(img, int(c0), g["apex"] + 8, 3, 12, MARBLE, lit=True)
    for i in range(4):
        arch_window(img, bx + 13 + i * 24, body_y + 3, 4, 16, MARBLE,
                    lit=(i == 2))
    colonnade(img, bx + 4, body_y + 28, bw_ - 8, ground - body_y - 28, 5,
              MARBLE, gilt=True, arched=True, seed=seed + 3)
    entablature(img, bx + 2, body_y + 24, bw_ - 4, 5, MARBLE, gilt=True)
    steps(img, W // 2, ground, 30, 2, MARBLE)
    house_banner(img, bx + 3, body_y + 2, 13, 20, house)
    corner_turret(img, W - 22, ground + 5, 19, 104, MARBLE, ROYAL,
                  seed=seed + 4, gilt=True, qramp=MARBLE)
    T.outline(img, OUTLINE)
    return img


def hoh_palace_wing_l():
    return _palace_wing(421, FALKENRATH)


def hoh_palace_wing_r():
    return T.flip_h(_palace_wing(431, DRACHENSTEIN))


def hoh_throne_hall():
    """One great hall: three ridges toward the viewer, the middle one wider,
    over a giant order of gilded lights, with a crowned porch."""
    W, H = 156, 148
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 72)
    ground = H - 8
    cx = W // 2
    bx, bw_ = 22, W - 44
    roof_h = 52
    rise = 20
    apex = roof_h - 1 - rise
    body_y = roof_h - 2

    ashlar(img, bx, body_y, bw_, ground - body_y, MARBLE, seed=441, bw=9,
           bh=5)
    plinth(img, bx - 4, ground, bw_ + 8, 8, MARBLE, seed=442)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)

    bays = [(cx - 44, 22.0), (cx, 26.0), (cx + 44, 22.0)]
    for (c0, hw0) in bays:
        gable_stone(img, int(c0), apex, body_y, rise, hw0, int(hw0) - 2,
                    ramp=MARBLE, seed=443, qramp=MARBLE, gilt=True)
    ridge_roof(img, 0, roof_h, bays, ROYAL, seed=444, rise=rise, gilt=True,
               tw=6, th=4)
    entablature(img, bx - 2, body_y, bw_ + 4, 7, MARBLE, gilt=True)

    for (c0, _hw) in bays:
        stamp(img, CROWN, int(c0) - len(CROWN[0]) // 2, apex + 10, GILT[3],
              shade=GILT[1])

    bay = (bw_ - 6) / 4.0
    pil = [int(bx + i * bay) for i in range(5)]
    for pxx in pil:
        column(img, pxx, body_y + 7, 6, ground - body_y - 7, MARBLE,
               fluted=True, gilt=True)
    for i in (0, 3):
        bx0 = pil[i] + 6
        bcx = int(bx0 + (bay - 6) / 2)
        arch_window(img, bcx, body_y + 16, 6, 48, MARBLE, lit=True)
    house_banner(img, int(pil[1] + bay / 2) - 1, body_y + 14, 15, 30,
                 FALKENRATH)
    house_banner(img, int(pil[2] + bay / 2) - 1, body_y + 14, 15, 30,
                 DRACHENSTEIN)

    p_w = 58
    col_y, col_b = ground - 48, ground - 6
    ashlar(img, cx - p_w // 2, col_y, p_w, col_b - col_y, MARBLE, seed=445,
           bw=9, bh=5)
    T.shade_band(img, cx - p_w // 2, col_y, p_w, col_b - col_y, strength=2)
    stone_door(img, cx, col_b - 34, 27, 34, MARBLE, gilt=True)
    for cxp in (cx - p_w // 2 + 1, cx - p_w // 2 + 11,
                cx + p_w // 2 - 17, cx + p_w // 2 - 7):
        column(img, cxp, col_y, 7, col_b - col_y, MARBLE, gilt=True)
    entablature(img, cx - p_w // 2 - 3, col_y - 7, p_w + 6, 7, MARBLE,
                gilt=True)
    pediment(img, cx, col_y - 25, p_w + 8, 18, MARBLE, gilt=True,
             emblem=CROWN)
    steps(img, cx, ground, 50, 4, MARBLE)
    lantern(img, cx - p_w // 2 - 9, col_b - 26)
    lantern(img, cx + p_w // 2 + 4, col_b - 26)

    corner_turret(img, 2, ground + 5, 19, 130, MARBLE, ROYAL, seed=446,
                  gilt=True, qramp=MARBLE)
    corner_turret(img, W - 21, ground + 5, 19, 130, MARBLE, ROYAL, seed=447,
                  gilt=True, qramp=MARBLE)
    T.outline(img, OUTLINE)
    return img


def hoh_cathedral():
    W, H = 132, 180
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 58)
    ground = H - 6
    cx = W // 2
    # ---- twin spires -----------------------------------------------------
    for tx in (10, W - 34):
        ashlar(img, tx, 48, 24, ground - 48, MARBLE, seed=452 + tx, bw=8,
               bh=5, quoins=True)
        spire_cap(img, tx + 12, 4, 46, 13, ROYAL, gilt=True, eave=2,
                  seed=451 + tx)
        plinth(img, tx - 1, ground, 26, 6, MARBLE, seed=453)
        T.shade_band(img, tx, 48, 24, 3, strength=2)
        for k in range(3):
            arch_window(img, tx + 12, 58 + k * 30, 4, 20, MARBLE, lit=(k == 0))
        gilt_band(img, tx, 53, 24, 2)
    # ---- nave ------------------------------------------------------------
    bx, bw_ = 32, W - 64
    roof_h = 82
    rise = 34
    apex = roof_h - 1 - rise
    nave_y = roof_h - 2
    ashlar(img, bx, nave_y, bw_, ground - nave_y, MARBLE, seed=454, bw=9,
           bh=5)
    plinth(img, bx - 2, ground, bw_ + 4, 6, MARBLE, seed=455)
    gable_stone(img, cx, apex, nave_y, rise, 36.0, bw_ // 2 + 2, ramp=MARBLE,
                seed=456, qramp=MARBLE, gilt=True)
    ridge_roof(img, 0, roof_h, [(cx, 36.0)], ROYAL, seed=457, rise=rise,
               gilt=True, tw=6, th=4)
    T.shade_band(img, bx, nave_y, bw_, 3, strength=2)
    round_window(img, cx, apex + 26, 13, MARBLE)
    for k in range(-13, 14):
        half = int(round(math.sqrt(max(0.0, 196 - k * k))))
        T.px(img, cx - half, apex + 26 + k, GILT[2])
        T.px(img, cx + half, apex + 26 + k, GILT[2])
    stone_door(img, cx, ground - 40, 31, 40, MARBLE, gilt=True)
    steps(img, cx, ground, 46, 3, MARBLE)
    statue(img, bx + 7, ground - 1, 22, ASHLAR)
    statue(img, bx + bw_ - 8, ground - 1, 22, ASHLAR)
    T.outline(img, OUTLINE)
    return img


def hoh_treasury():
    W, H = 88, 104
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 38)
    ground = H - 7
    cx = W // 2
    bx, bw_ = 8, W - 16
    body_y = 40
    ashlar(img, bx, body_y, bw_, ground - body_y, MARBLE, seed=461, bw=11,
           bh=6, quoins=True)
    plinth(img, bx - 2, ground, bw_ + 4, 7, MARBLE, seed=462)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    dome(img, cx, 40, 26, 30, GILT, ribs=True, gilt=False, seed=463, seam=0.35)
    gilt_band(img, cx - 26, 38, 53, 3)
    for sx in (bx + 10, bx + bw_ - 11):
        T.rect(img, sx - 4, body_y + 14, 9, 16, ASHLAR_DK[1])
        T.rect(img, sx - 3, body_y + 15, 7, 14, INK)
        for vx in range(sx - 2, sx + 3, 2):
            T.vline(img, vx, body_y + 15, body_y + 28, T.IRON[3])
        T.hline(img, sx - 3, sx + 3, body_y + 21, T.IRON[4])
    T.rect(img, cx - 13, ground - 30, 27, 30, T.IRON[1])
    T.rect(img, cx - 11, ground - 28, 23, 28, T.IRON[2])
    for by in (ground - 24, ground - 14, ground - 5):
        T.hline(img, cx - 12, cx + 12, by, GILT[2])
        T.hline(img, cx - 12, cx + 12, by - 1, GILT[4])
    T.vline(img, cx, ground - 28, ground - 1, T.IRON[0])
    for k in (-4, 4):
        T.rect(img, cx + k - 1, ground - 17, 3, 3, GILT[3])
    stamp(img, CROWN, cx - len(CROWN[0]) // 2, body_y + 4, GILT[3],
          shade=GILT[1])
    steps(img, cx, ground, 34, 3, MARBLE)
    T.outline(img, OUTLINE)
    return img


def hoh_royal_stable():
    W, H = 108, 92
    img, g = gable_block(W, H, bays=3, roof=ROYAL, roof_frac=0.40, seed=471,
                         upper="marble", wall_ramp=MARBLE, base="ashlar",
                         base_ramp=MARBLE, body_inset=6, base_h=30,
                         ledge=False, gable="stone", gable_ramp=MARBLE,
                         qramp=MARBLE, gilt=True, tw=6, th=4)
    ground = H - 6
    bx, bw_ = g["bx"], g["bw"]
    body_y = g["wall_y"]
    plinth(img, bx - 2, ground, bw_ + 4, 6, MARBLE, seed=472)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    for (c0, _hw) in g["bays"]:
        stamp(img, CROWN, int(c0) - len(CROWN[0]) // 2, g["apex"] + 8,
              GILT[3], shade=GILT[1])
    for i, (c0, _hw) in enumerate(g["bays"]):
        cxx = int(c0)
        r = 12
        hs = arch_halfs(r, ground - body_y - 8)
        for j, half in enumerate(hs):
            T.hline(img, cxx - half - 2, cxx + half + 2, body_y + 8 + j,
                    MARBLE[3])
            T.hline(img, cxx - half, cxx + half, body_y + 8 + j,
                    INK if i == 1 else TIMBER[1])
        if i != 1:
            for vx in range(cxx - r + 1, cxx + r, 4):
                for j, half in enumerate(hs):
                    if abs(vx - cxx) <= half - 1:
                        T.px(img, vx, body_y + 8 + j, TIMBER[2])
                        T.px(img, vx + 1, body_y + 8 + j, TIMBER[3])
            T.hline(img, cxx - r + 1, cxx + r - 1, body_y + 26, T.IRON[2])
            T.hline(img, cxx - r + 1, cxx + r - 1, body_y + 25, T.IRON[4])
        else:
            T.rect(img, cxx - 7, ground - 18, 15, 12, TIMBER[1])
            T.rect(img, cxx + 2, ground - 26, 7, 10, TIMBER[1])
            T.rect(img, cxx + 6, ground - 27, 5, 4, TIMBER[2])
            T.rect(img, cxx - 6, ground - 7, 3, 7, TIMBER[0])
            T.rect(img, cxx + 3, ground - 7, 3, 7, TIMBER[0])
        gilt_band(img, cxx - r - 3, body_y + 4, 2 * r + 7, 2)
    T.outline(img, OUTLINE)
    return img


def hoh_court_house():
    W, H = 116, 112
    img, g = gable_block(W, H, bays=2, roof=ROYAL, roof_frac=0.38, seed=481,
                         upper="marble", wall_ramp=MARBLE, base="ashlar",
                         base_ramp=MARBLE, body_inset=8, base_h=30,
                         ledge=False, gable="stone", gable_ramp=MARBLE,
                         qramp=MARBLE, gilt=True, tw=6, th=4)
    ground = H - 8
    cx = W // 2
    bx, bw_ = g["bx"], g["bw"]
    body_y = g["wall_y"]
    plinth(img, bx - 3, ground, bw_ + 6, 8, MARBLE, seed=482)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    for sx in (bx + 8, bx + bw_ - 9):
        arch_window(img, sx, body_y + 6, 4, 18, MARBLE, lit=True)
    for (c0, _hw) in g["bays"]:
        stamp(img, SWORDS, int(c0) - len(SWORDS[0]) // 2, g["apex"] + 10,
              GILT[3], shade=GILT[1])
    portico(img, cx, ground - 62, 72, 42, n=6, ped_h=16, emblem=SWORDS,
            seed=484)
    stone_door(img, cx, ground - 30, 23, 30, MARBLE, gilt=True)
    steps(img, cx, ground, 44, 4, MARBLE)
    lantern(img, cx - 34, ground - 30)
    lantern(img, cx + 30, ground - 30)
    T.outline(img, OUTLINE)
    return img


def _colonnade_piece(seed, W, H, arched, corner=False):
    """Deliberately NOT gabled: a colonnade is a run of columns, so it keeps
    its entablature and balustrade — only the end pavilion takes a roof."""
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, W // 2 - 3)
    ground = H - 8
    top = 18
    col_y = top + 9
    run_w = W - 2 if not corner else W - 28          # leave room for the end bay
    colonnade(img, 3, col_y, run_w - 4, ground - col_y, 4 if not corner else 3,
              MARBLE, gilt=True, arched=arched, seed=seed)
    entablature(img, 1, top, run_w, 8, MARBLE, gilt=True)
    balustrade(img, 0, top - 9, run_w, 9, MARBLE, gilt=True)
    plinth(img, 1, ground, run_w, 8, MARBLE, seed=seed + 1)
    steps(img, run_w // 2, ground, run_w - 16, 2, MARBLE)
    if corner:
        # an end pavilion closes the run: solid bay under its own blue-gold
        # gable, sized to fit the canvas above the arcade's entablature
        pw = 28
        pcx = W - pw // 2 - 1
        p_roof_h, p_rise = 30, 13
        p_apex = p_roof_h - 1 - p_rise
        p_wall = p_roof_h - 2
        ashlar(img, W - pw, p_wall, pw, ground - p_wall, MARBLE,
               seed=seed + 2, bw=9, bh=5, quoins=True)
        gable_stone(img, pcx, p_apex, p_wall, p_rise, 14.0, 12, ramp=MARBLE,
                    seed=seed + 3, qramp=MARBLE, gilt=True)
        ridge_roof(img, 0, p_roof_h, [(pcx, 14.0)], ROYAL, seed=seed + 4,
                   rise=p_rise, gilt=True, tw=5, th=4)
        T.shade_band(img, W - pw, p_wall, pw, 3, strength=2)
        arch_window(img, pcx, p_wall + 8, 4, 18, MARBLE, lit=True)
        arch_window(img, pcx, col_y + 16, 4, 22, MARBLE)
        plinth(img, W - pw - 1, ground, pw + 1, 8, MARBLE, seed=seed + 5)
        statue(img, 20, ground + 3, 22, ASHLAR)
    else:
        for lx in (6, W - 11):
            lantern(img, lx, col_y + 6)
    T.outline(img, OUTLINE)
    return img


def hoh_colonnade_a():
    return _colonnade_piece(491, 76, 88, arched=True)


def hoh_colonnade_b():
    return _colonnade_piece(492, 76, 96, arched=False, corner=True)


def hoh_fountain_house():
    W, H = 80, 92
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 34)
    ground = H - 8
    cx = W // 2
    colonnade(img, 8, 34, W - 16, ground - 44, 4, MARBLE, gilt=True,
              arched=True, seed=501)
    entablature(img, 6, 28, W - 12, 6, MARBLE, gilt=True)
    dome(img, cx, 28, 26, 24, ROYAL, ribs=True, gilt=True, seed=503)
    for j in range(8):
        inset = max(0, 3 - j) if j < 3 else 0
        T.hline(img, 12 + inset, W - 13 - inset, ground - 8 + j,
                MARBLE[2] if j % 3 else MARBLE[3])
    T.hline(img, 12, W - 13, ground - 8, MARBLE[4])
    T.rect(img, 15, ground - 7, W - 30, 4, T.WATER[2])
    for i in range(15, W - 15, 4):
        T.px(img, i, ground - 7, T.WATER[4])
        T.px(img, i + 2, ground - 6, T.WATER[3])
    plinth(img, 10, ground, W - 20, 8, MARBLE, seed=502)
    T.rect(img, cx - 3, ground - 26, 7, 20, MARBLE[3])
    T.rect(img, cx - 8, ground - 20, 17, 3, MARBLE[4])
    T.hline(img, cx - 8, cx + 8, ground - 20, MARBLE[4])
    T.hline(img, cx - 8, cx + 8, ground - 18, MARBLE[1])
    T.px(img, cx, ground - 28, GILT[4])
    for j in range(6):
        T.px(img, cx - 7 + j % 2, ground - 17 + j, T.WATER[4])
        T.px(img, cx + 7 - j % 2, ground - 17 + j, T.WATER[3])
    T.outline(img, OUTLINE)
    return img


def hoh_royal_gate():
    W, H = 132, 128
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 60)
    ground = H - 6
    cx = W // 2
    for px_ in (4, W - 34):
        ashlar(img, px_, 34, 30, ground - 34, MARBLE, seed=511 + px_, bw=9,
               bh=5, quoins=True)
        plinth(img, px_ - 2, ground, 34, 6, MARBLE, seed=512)
        entablature(img, px_ - 3, 26, 36, 8, MARBLE, gilt=True)
        spire_cap(img, px_ + 15, 2, 25, 14, ROYAL, gilt=True, eave=2,
                  seed=513 + px_)
        T.shade_band(img, px_, 34, 30, 3, strength=2)
        arch_window(img, px_ + 15, 44, 4, 18, MARBLE, lit=True)
    r = 24
    pa_h = H - 1 - (ground - 62)
    ay = H - 1 - pa_h
    ashlar(img, 30, 40, W - 60, ground - 40, MARBLE, seed=514, bw=9, bh=5)
    entablature(img, 28, 32, W - 56, 8, MARBLE, gilt=True)
    arch_passage(img, cx, ay, r, pa_h, MARBLE, gilt=True, seed=515)
    portcullis(img, cx, ay, r, pa_h)
    pediment(img, cx, 12, 68, 18, MARBLE, gilt=True, emblem=CROWN)
    house_banner(img, cx - r - 20, 48, 15, 30, FALKENRATH)
    house_banner(img, cx + r + 6, 48, 15, 30, DRACHENSTEIN)
    statue(img, 19, ground - 1, 22, ASHLAR)
    statue(img, W - 20, ground - 1, 22, ASHLAR)
    T.outline(img, OUTLINE)
    return img


def hoh_royal_monument():
    """Victory column: a fluted marble shaft on a stepped pedestal, carrying
    a gilded imperial falcon — reads at a glance as a monument, not a spike."""
    W, H = 64, 128
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 26)
    ground = H - 6
    cx = W // 2
    steps(img, cx, ground - 8, 28, 4, MARBLE)
    ashlar(img, cx - 14, ground - 32, 29, 24, MARBLE, seed=521, bw=10, bh=6)
    T.hline(img, cx - 14, cx + 14, ground - 32, MARBLE[4])
    T.rect(img, cx - 16, ground - 36, 33, 4, MARBLE[3])
    T.hline(img, cx - 16, cx + 16, ground - 36, MARBLE[4])
    T.hline(img, cx - 16, cx + 16, ground - 33, MARBLE[1])
    stamp(img, CROWN, cx - len(CROWN[0]) // 2, ground - 27, GILT[3],
          shade=GILT[1])
    shaft_top = 34
    for yy in range(shaft_top, ground - 36):
        t = (yy - shaft_top) / float(ground - 36 - shaft_top)
        half = int(round(5 + 2.0 * t))
        for xx in range(cx - half, cx + half + 1):
            rel = (xx - (cx - half)) / float(max(1, 2 * half))
            c = (MARBLE[4] if rel < 0.26 else MARBLE[3] if rel < 0.5
                 else MARBLE[2] if rel < 0.78 else MARBLE[1])
            T.px(img, xx, yy, c)
        for fx in range(cx - half + 2, cx + half - 1, 3):
            T.px(img, fx, yy, MARBLE[1])
    T.rect(img, cx - 9, shaft_top - 5, 19, 5, MARBLE[3])
    T.hline(img, cx - 9, cx + 9, shaft_top - 5, MARBLE[4])
    T.hline(img, cx - 9, cx + 9, shaft_top - 1, MARBLE[1])
    gilt_band(img, cx - 9, shaft_top - 3, 19, 2)
    T.rect(img, cx - 6, shaft_top - 10, 13, 5, MARBLE[2])
    T.hline(img, cx - 6, cx + 6, shaft_top - 10, MARBLE[4])
    stamp(img, FALCON, cx - len(FALCON[0]) // 2, shaft_top - 22, GILT[3],
          shade=GILT[1])
    T.outline(img, OUTLINE)
    return img


# ---------------------------------------------------------------------------

JOBS = [
    # (function, filename, ring, kind)
    (hoh_commons_house_a, "hoh_commons_house_a.png", "commons",
     "commons house: boarded gable, slate ridge roof, rubble footing"),
    (hoh_commons_house_b, "hoh_commons_house_b.png", "commons",
     "commons house: plaster panels under a warm slate roof"),
    (hoh_commons_house_c, "hoh_commons_house_c.png", "commons",
     "tall commons house, steep cool-slate roof"),
    (hoh_commons_house_d, "hoh_commons_house_d.png", "commons",
     "planked commons cottage, low broad roof"),
    (hoh_commons_house_e, "hoh_commons_house_e.png", "commons",
     "wide commons house, plastered gable"),
    (hoh_commons_house_f, "hoh_commons_house_f.png", "commons",
     "big commons house, mossy slate roof"),
    (hoh_commons_shop_a, "hoh_commons_shop_a.png", "commons",
     "commons shopfront: counter bay, striped cloth, hanging sign"),
    (hoh_commons_shop_b, "hoh_commons_shop_b.png", "commons",
     "plastered commons shop, blue awning"),
    (hoh_commons_shop_c, "hoh_commons_shop_c.png", "commons",
     "corner commons shop with a lean-to store shed"),
    (hoh_commons_inn, "hoh_commons_inn.png", "commons",
     "commons inn: twin gables, lit lights, sign, lantern, house banner"),
    (hoh_commons_smithy, "hoh_commons_smithy.png", "commons",
     "smithy with an open forge bay, hearth glow and anvil"),
    (hoh_market_hall, "hoh_market_hall.png", "commons",
     "market hall: three gabled bays over an open stone arcade"),
    (hoh_market_stall_a, "hoh_market_stall_a.png", "commons",
     "market stall, red-striped awning and crates"),
    (hoh_market_stall_b, "hoh_market_stall_b.png", "commons",
     "market booth under a small tiled ridge roof"),
    (hoh_commons_well, "hoh_commons_well.png", "commons",
     "public well with a tiled canopy and windlass"),
    (hoh_granary, "hoh_granary.png", "commons",
     "granary with hoist beam, gable loading door and vent slits"),

    (hoh_wall_outer, "hoh_wall_outer.png", "wall",
     "outer ring rubble curtain wall, tileable horizontally"),
    (hoh_wall_middle, "hoh_wall_middle.png", "wall",
     "middle ring ashlar curtain wall, tileable horizontally"),
    (hoh_wall_inner, "hoh_wall_inner.png", "wall",
     "inner ring marble curtain wall with gilding, tileable horizontally"),
    (hoh_tower_outer, "hoh_tower_outer.png", "wall",
     "outer ring rubble wall tower with a tiled pointed cap"),
    (hoh_tower_middle, "hoh_tower_middle.png", "wall",
     "middle ring ashlar tower, tiled spire and Drachenstein banner"),
    (hoh_tower_inner, "hoh_tower_inner.png", "wall",
     "inner ring marble tower, blue-gold spire and statue niche"),
    (hoh_gate_outer, "hoh_gate_outer.png", "wall",
     "outer ring gatehouse, gabled block over a portcullis passage"),
    (hoh_gate_middle, "hoh_gate_middle.png", "wall",
     "middle ring gatehouse, spired towers and both houses' banners"),
    (hoh_gate_inner, "hoh_gate_inner.png", "wall",
     "inner ring gatehouse: marble, gilding, statues, imperial crest"),

    (hoh_manor_a, "hoh_manor_a.png", "noble",
     "noble manor: twin ashlar gables and garden hedges"),
    (hoh_manor_b, "hoh_manor_b.png", "noble",
     "noble manor with a corner turret"),
    (hoh_manor_c, "hoh_manor_c.png", "noble",
     "older dark-ashlar manor, mossy slate roof"),
    (hoh_manor_d, "hoh_manor_d.png", "noble",
     "great manor: three gables, two turrets, flanking statues"),
    (hoh_falkenrath_manor, "hoh_falkenrath_manor.png", "noble",
     "House von Falkenrath seat: crimson roof, gold falcon arms"),
    (hoh_drachenstein_manor, "hoh_drachenstein_manor.png", "noble",
     "House von Drachenstein seat: deep blue roof, silver dragon arms"),
    (hoh_barracks, "hoh_barracks.png", "noble",
     "city barracks: four gabled bays, arrow slits and arms racks"),
    (hoh_stable, "hoh_stable.png", "noble",
     "noble stable: twin gables, hay lofts and three stalls"),
    (hoh_garden_pavilion, "hoh_garden_pavilion.png", "noble",
     "garden pavilion: arcaded marble under a tiled green cap"),
    (hoh_noble_chapel, "hoh_noble_chapel.png", "noble",
     "noble chapel: rose window in the gable, tiled bell spire"),
    (hoh_academy, "hoh_academy.png", "noble",
     "imperial academy with an astral dial and observation turret"),
    (hoh_guardhouse, "hoh_guardhouse.png", "noble",
     "quarter guardhouse, battlemented with lanterns"),
    (hoh_noble_gate, "hoh_noble_gate.png", "noble",
     "manor court gate: capped stone piers and a wrought-iron leaf"),

    (hoh_palace_center, "hoh_palace_center.png", "palace",
     "the imperial palace: gilded dome, grand portico, blue-gold gables"),
    (hoh_palace_wing_l, "hoh_palace_wing_l.png", "palace",
     "palace west wing, arcaded, Falkenrath banner"),
    (hoh_palace_wing_r, "hoh_palace_wing_r.png", "palace",
     "palace east wing, arcaded, Drachenstein banner"),
    (hoh_throne_hall, "hoh_throne_hall.png", "palace",
     "throne hall: three blue-gold gables over a giant order"),
    (hoh_cathedral, "hoh_cathedral.png", "palace",
     "imperial cathedral: twin gilded spires and a rose window"),
    (hoh_treasury, "hoh_treasury.png", "palace",
     "treasury: gold dome, barred slits, iron-banded vault door"),
    (hoh_royal_stable, "hoh_royal_stable.png", "palace",
     "royal stable: three arched stalls under blue-gold gables"),
    (hoh_court_house, "hoh_court_house.png", "palace",
     "succession court house with a columned portico"),
    (hoh_colonnade_a, "hoh_colonnade_a.png", "palace",
     "palace ward arcade, arched bay"),
    (hoh_colonnade_b, "hoh_colonnade_b.png", "palace",
     "palace ward colonnade with a gabled end pavilion"),
    (hoh_fountain_house, "hoh_fountain_house.png", "palace",
     "domed fountain house over an octagonal basin"),
    (hoh_royal_gate, "hoh_royal_gate.png", "palace",
     "royal gate into the palace ward, crowned pediment"),
    (hoh_royal_monument, "hoh_royal_monument.png", "palace",
     "imperial victory column on a stepped plinth"),
]


def main():
    import json
    manifest = []
    for fn, name, ring, kind in JOBS:
        img = fn()
        T.save(img, name)
        manifest.append({"file": name, "w": img.width, "h": img.height,
                         "kind": kind, "ring": ring})
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                        "manifest_hohenfels.json")
    with open(path, "w") as fh:
        json.dump(manifest, fh, indent=2)
        fh.write("\n")
    print(f"wrote manifest_hohenfels.json ({len(manifest)} entries)")
    return manifest


if __name__ == "__main__":
    main()
