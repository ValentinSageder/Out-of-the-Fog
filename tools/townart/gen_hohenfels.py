"""Hohenfels, the Royal City — art for the three-ring imperial capital.

DESIGN.md section 8: a huge walled capital of three concentric rings.

  outer commons  — markets and homes in the ordinary timber/cobble idiom,
                   closest to art/Forge/PNG/Exterior_house.png
  noble quarter  — dressed ashlar, slate roofs, quoins, heraldic banners
  palace ward    — white marble, blue-and-gold roofs, gilded trim, columns

Two rival houses hang their arms all over the middle and inner rings:
  von Falkenrath  crimson / gold   falcon displayed
  von Drachenstein deep blue / silver dragon

Every filename is prefixed ``hoh_``. Run:  python3 tools/townart/gen_hohenfels.py
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import townstyle as T  # noqa: E402

# ---------------------------------------------------------------------------
# House palettes (extensions of the shared ramps, same 5-step discipline)
# ---------------------------------------------------------------------------

CRIMSON = [(66, 16, 24, 255), (100, 24, 32, 255), (142, 34, 42, 255),
           (178, 54, 54, 255), (206, 84, 74, 255)]
DEEPBLUE = [(14, 24, 54, 255), (22, 38, 82, 255), (34, 58, 116, 255),
            (54, 84, 150, 255), (86, 118, 186, 255)]
SILVER = [(88, 96, 112, 255), (126, 134, 150, 255), (166, 174, 190, 255),
          (202, 209, 222, 255), (234, 239, 246, 255)]

INK = (30, 22, 26, 255)          # dark interior of arches / passages / doorways
INK2 = (46, 36, 40, 255)

# Warm neutral field stone for the outer ring — the reference house's rubble
# base, which reads greyer than the pinkish COBBLE cobblestone ramp.
FIELD = [(62, 54, 50, 255), (94, 84, 78, 255), (126, 114, 105, 255),
         (156, 144, 133, 255), (186, 175, 163, 255)]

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


def ashlar(img, x, y, w, h, ramp=T.STONE_GREY, seed=0, bw=8, bh=5,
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
        q = qramp or T.MARBLE
        qw = min(4, w // 4)
        for yy in range(y, y + h, bh * 2):
            hh = min(bh * 2 - 1, y + h - yy)
            if hh < 2:
                continue
            for qx in (x, x + w - qw):
                T.rect(img, qx, yy, qw, hh, q[2])
                T.hline(img, qx, qx + qw - 1, yy, q[4])
                T.hline(img, qx, qx + qw - 1, yy + hh - 1, q[1])


def string_course(img, x, y, w, ramp=T.MARBLE):
    """Horizontal moulding band that separates storeys."""
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + 1, ramp[2])
    T.hline(img, x, x + w - 1, y + 2, ramp[1])


def plinth(img, x, y, w, h, ramp=T.MARBLE, seed=0):
    """Pale dressed-stone footing the whole structure sits on."""
    ashlar(img, x, y, w, h, ramp, seed=seed, bw=9, bh=max(3, h))
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + h - 1, ramp[1])


def gold_band(img, x, y, w, h=2):
    T.rect(img, x, y, w, h, T.GOLD[2])
    T.hline(img, x, x + w - 1, y, T.GOLD[4])
    T.hline(img, x, x + w - 1, y + h - 1, T.GOLD[1])
    for sx in range(int(x) + 2, int(x + w) - 1, 6):
        T.px(img, sx, y + h // 2, T.GOLD[1])


def steps(img, cx, y, w, n=3, ramp=T.MARBLE):
    """Front steps, each course 2px tall and 2px wider than the one above."""
    for i in range(n):
        yy = y + i * 2
        ww = w + i * 4
        x0 = cx - ww // 2
        T.rect(img, x0, yy, ww, 2, ramp[2])
        T.hline(img, x0, x0 + ww - 1, yy, ramp[4])
        T.hline(img, x0, x0 + ww - 1, yy + 1, ramp[1])


# ---------------------------------------------------------------------------
# Battlements, walkways, arches
# ---------------------------------------------------------------------------

def merlons(img, x, y, w, h, ramp, period=8, mw=5, phase=2, gold=False):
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
        if gold and h >= 3:
            T.px(img, xx, y + 1, T.GOLD[2] if m in (1, 2, 3) else ramp[2])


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


def arch_passage(img, cx, y, r, h, ramp, gold=False, floor=True, seed=0):
    """A walkable arched gateway: voussoir ring, dark reveal open at the
    bottom edge, cobbled floor receding into it."""
    hs = arch_halfs(r, h)
    # voussoir ring, 2px
    for j, half in enumerate(hs):
        for k in (1, 2):
            T.hline(img, cx - half - k, cx - half - k, y + j, ramp[1])
            T.hline(img, cx + half + k, cx + half + k, y + j, ramp[1])
        if j < r:
            T.hline(img, cx - half, cx + half, y + j - 2, ramp[1])
            T.hline(img, cx - half, cx + half, y + j - 1, ramp[0])
    # keystone
    T.rect(img, cx - 2, y - 3, 5, 5, ramp[4] if not gold else T.GOLD[3])
    T.hline(img, cx - 2, cx + 2, y - 3, ramp[3] if not gold else T.GOLD[4])
    # dark reveal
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
                    T.px(img, xx, yy, T.COBBLE[0] if j > 2 else T.COBBLE[1])
        T.hline(img, cx - r, cx + r, base, T.COBBLE[2])
    if gold:
        for j, half in enumerate(hs):
            if j < r:
                T.px(img, cx - half - 1, y + j, T.GOLD[2])
                T.px(img, cx + half + 1, y + j, T.GOLD[2])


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


def arch_window(img, cx, y, r, h, ramp=T.MARBLE, lit=False, mullion=True,
                sill=True):
    """Tall round-headed window with a dressed surround and blue glass."""
    hs = arch_halfs(r, h)
    for j, half in enumerate(hs):          # surround
        T.hline(img, cx - half - 1, cx + half + 1, y + j, ramp[3])
        if j < r:
            T.hline(img, cx - half, cx + half, y + j - 1, ramp[3])
    glass = T.GLASS_LIT if lit else T.GLASS
    gd = (200, 160, 90, 255) if lit else T.GLASS_DARK
    for j, half in enumerate(hs):
        T.hline(img, cx - half, cx + half, y + j, gd if j % 3 == 0 else glass)
    if mullion:
        T.vline(img, cx, y + max(1, r // 2), y + h - 1, ramp[1])
        if r >= 5:                       # wide lights get leaded tracery
            for dx in (-3, 3):
                T.vline(img, cx + dx, y + r - 1, y + h - 1, ramp[1])
        for ty in range(r + 2, h, max(8, r + 2)):
            half = hs[min(len(hs) - 1, ty)]
            T.hline(img, cx - half, cx + half, y + ty, ramp[1])
    if sill:
        T.hline(img, cx - r - 2, cx + r + 2, y + h, ramp[4])
        T.hline(img, cx - r - 2, cx + r + 2, y + h + 1, ramp[1])


def round_window(img, cx, cy, r, ramp=T.MARBLE, tracery=True):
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


def stone_door(img, cx, y, w, h, ramp=T.STONE_GREY, wood=T.WOOD, gold=False,
               arched=True):
    """Arched double door in a dressed stone surround."""
    x = cx - w // 2
    r = w // 2
    hs = arch_halfs(r, h) if arched else [r] * h
    for j, half in enumerate(hs):          # surround
        T.hline(img, cx - half - 2, cx + half + 2, y + j, ramp[2])
        T.hline(img, cx - half - 2, cx - half - 1, y + j, ramp[1])
        T.hline(img, cx + half + 1, cx + half + 2, y + j, ramp[1])
        if j < r:
            T.hline(img, cx - half, cx + half, y + j - 2, ramp[2])
    for j, half in enumerate(hs):          # leaf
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
            T.hline(img, cx - half, cx + half, by, T.IRON[2] if not gold else T.GOLD[2])
            T.hline(img, cx - half, cx + half, by - 1,
                    T.IRON[4] if not gold else T.GOLD[4])
    T.vline(img, cx, y + max(1, r // 2), y + h - 1, INK)
    T.px(img, cx - 2, y + int(h * 0.55), T.GOLD[3])
    T.px(img, cx + 2, y + int(h * 0.55), T.GOLD[3])
    if gold:
        T.rect(img, cx - 3, y - 4, 7, 3, T.GOLD[2])
        T.hline(img, cx - 3, cx + 3, y - 4, T.GOLD[4])
    return x


# ---------------------------------------------------------------------------
# Roofs
# ---------------------------------------------------------------------------

def _roof_course_geom(w, h, ridge_frac, course_h=5):
    courses = max(2, int(h // course_h))
    ridge_w = max(6, int(w * ridge_frac))
    out = []
    for c in range(courses):
        t = c / float(max(1, courses - 1))
        cur_w = int(round(ridge_w + (w - ridge_w) * t))
        x0 = (w - cur_w) // 2
        out.append((c * course_h, x0, x0 + cur_w - 1))
    return ridge_w, out


def scallop(img, x, y, w, h, ramp, ridge_frac=0.5, seed=0, gold=False,
            finial=False):
    """The reference trapezoidal fish-scale roof, optionally gilded."""
    T.scallop_roof(img, x, y, w, h, ramp, ridge_frac=ridge_frac, seed=seed)
    if not gold:
        return
    ridge_w, courses = _roof_course_geom(w, h, ridge_frac)
    for cy, x0, x1 in courses:                      # gilded hip edges
        T.px(img, x + x0, y + cy, T.GOLD[3])
        T.px(img, x + x0, y + cy + 1, T.GOLD[2])
        T.px(img, x + x1, y + cy, T.GOLD[3])
        T.px(img, x + x1, y + cy + 1, T.GOLD[2])
    rx0 = x + (w - ridge_w) // 2
    gold_band(img, rx0, y, ridge_w, 2)
    T.hline(img, x, x + w - 1, y + h - 1, T.GOLD[2])   # gilded eave lip
    T.hline(img, x, x + w - 1, y + h - 2, T.GOLD[1])
    if finial:
        cx = x + w // 2
        T.vline(img, cx, y - 5, y - 1, T.GOLD[2])
        T.px(img, cx, y - 6, T.GOLD[4])
        T.px(img, cx - 1, y - 4, T.GOLD[3])
        T.px(img, cx + 1, y - 4, T.GOLD[3])


def gable(img, x, y, w, h, ramp, seed=0, gold=False):
    T.gable_roof(img, x, y, w, h, ramp, seed=seed)
    if gold:
        cx = x + w / 2.0
        for j in range(int(h)):
            t = j / float(max(1, h - 1))
            half = t * (w / 2.0)
            T.px(img, int(round(cx - half)), y + j, T.GOLD[2])
            T.px(img, int(round(cx + half)), y + j, T.GOLD[2])


def cone_roof(img, cx, y0, y1, half_w, ramp, gold=False, eave=2, seed=0):
    """Conical/pyramidal cap for towers and spires."""
    for yy in range(int(y0), int(y1) + 1):
        t = (yy - y0) / float(max(1, y1 - y0))
        hw = max(0, int(round(t * half_w)))
        span = max(1, 2 * hw)
        for xx in range(cx - hw, cx + hw + 1):
            rel = (xx - (cx - hw)) / float(span)
            if (yy - y0) % 5 == 2 and yy > y0 + 3:
                c = ramp[1]
            elif rel < 0.26:
                c = ramp[4]
            elif rel < 0.46:
                c = ramp[3]
            elif rel > 0.86:
                c = ramp[0]
            elif rel > 0.68:
                c = ramp[1]
            else:
                c = ramp[2]
            T.px(img, xx, yy, c)
    for k in range(eave):
        T.hline(img, cx - half_w - eave + k, cx + half_w + eave - k,
                int(y1) + 1 + k, ramp[0] if k else ramp[1])
    if gold:                        # gilded hip ribs + eave, not tent stripes
        for yy in range(int(y0), int(y1) + 1):
            t = (yy - y0) / float(max(1, y1 - y0))
            hw = max(0, int(round(t * half_w)))
            T.px(img, cx - hw, yy, T.GOLD[2])
            T.px(img, cx + hw, yy, T.GOLD[2])
            if yy == int(y1):
                T.hline(img, cx - hw, cx + hw, yy, T.GOLD[1])
        T.vline(img, cx, int(y0) + 2, int(y1), T.GOLD[3])
        T.hline(img, cx - half_w - eave, cx + half_w + eave, int(y1) + 1,
                T.GOLD[2])
    finial(img, cx, int(y0) - 1)


def finial(img, cx, y, ramp=T.GOLD, height=6):
    T.vline(img, cx, y - height + 2, y, ramp[2])
    T.px(img, cx, y - height + 1, ramp[4])
    T.px(img, cx - 1, y - height + 3, ramp[3])
    T.px(img, cx + 1, y - height + 3, ramp[3])
    T.px(img, cx, y - height + 4, ramp[1])


def dome(img, cx, base_y, rx, ry, ramp=T.ROOF_BLUE, ribs=True, gold=True):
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
    if ribs:
        for frac, tone in ((0.10, 1), (0.32, 2), (0.68, 2), (0.90, 1)):
            for j in range(ry + 1):
                yy = base_y - j
                t = j / float(max(1, ry))
                hw = int(round(rx * math.sqrt(max(0.0, 1.0 - t * t))))
                xx = int(round(cx + (frac * 2 - 1) * hw))
                T.px(img, xx, yy, T.GOLD[tone] if gold else ramp[1])
    if gold:
        gold_band(img, cx - rx, base_y - 1, 2 * rx + 1, 2)
    finial(img, cx, base_y - ry - 1)


def dormer(img, cx, y, w, h, ramp, ramp_wall=T.MARBLE):
    """Gabled roof dormer in the reference idiom: shingled cap over a pale
    plaster face with a small arched window in a dark timber frame."""
    w = max(15, w | 1)
    face_h = max(7, h - w // 2 - 1)
    gab_h = h - face_h
    gable(img, cx - w // 2, y, w, gab_h, ramp)
    T.hline(img, cx - w // 2 - 1, cx + w // 2 + 1, y + gab_h - 1, ramp[0])
    fy = y + gab_h
    T.rect(img, cx - w // 2 + 2, fy, w - 4, face_h, T.PLASTER)
    T.hline(img, cx - w // 2 + 2, cx + w // 2 - 2, fy, T.PLASTER_SHADE)
    T.vline(img, cx - w // 2 + 2, fy, fy + face_h - 1, T.WOOD[1])
    T.vline(img, cx + w // 2 - 2, fy, fy + face_h - 1, T.WOOD[1])
    T.hline(img, cx - w // 2 + 1, cx + w // 2 - 1, fy + face_h - 1, T.WOOD[1])
    r = max(2, (w - 9) // 2)
    hs = arch_halfs(r, face_h - 2)
    for j, half in enumerate(hs):
        T.hline(img, cx - half - 1, cx + half + 1, fy + 1 + j, T.WOOD[1])
        T.hline(img, cx - half, cx + half, fy + 1 + j,
                T.GLASS_DARK if j % 3 == 0 else T.GLASS)
    T.vline(img, cx, fy + 1 + r, fy + face_h - 2, T.WOOD[1])


# ---------------------------------------------------------------------------
# Columns, porticos
# ---------------------------------------------------------------------------

def column(img, x, y, w, h, ramp=T.MARBLE, fluted=True, gold=False):
    T.rect(img, x, y, w, h, ramp[2])
    T.vline(img, x, y, y + h - 1, ramp[3])
    T.vline(img, x + 1, y, y + h - 1, ramp[4])
    T.vline(img, x + w - 1, y, y + h - 1, ramp[0])
    T.vline(img, x + w - 2, y, y + h - 1, ramp[1])
    if fluted and w >= 5:
        for fx in range(x + 2, x + w - 2, 2):
            T.vline(img, fx, y + 3, y + h - 4, ramp[1])
    # capital
    T.rect(img, x - 1, y, w + 2, 3, ramp[3])
    T.hline(img, x - 1, x + w, y, ramp[4] if not gold else T.GOLD[4])
    T.hline(img, x - 1, x + w, y + 2, ramp[1] if not gold else T.GOLD[2])
    # base
    T.rect(img, x - 1, y + h - 3, w + 2, 3, ramp[3])
    T.hline(img, x - 1, x + w, y + h - 3, ramp[4])
    T.hline(img, x - 1, x + w, y + h - 1, ramp[1])


def colonnade(img, x, y, w, h, n, ramp=T.MARBLE, gold=False, back=None,
              arched=False, seed=0):
    """`n` columns spanning [x, x+w) with a shaded recess behind them."""
    if back is None:                    # shadowed back wall, not a black hole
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
        column(img, sx, y, cw, h, ramp, gold=gold)
    return xs, cw


def balustrade(img, x, y, w, h=8, ramp=T.MARBLE, gold=False):
    """Open stone railing along a roof deck or a stair."""
    x, y, w = int(x), int(y), int(w)
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + 1, ramp[2])
    for bx in range(x + 1, x + w - 1, 4):
        T.vline(img, bx, y + 2, y + h - 3, ramp[3])
        T.vline(img, bx + 1, y + 2, y + h - 3, ramp[1])
    T.hline(img, x, x + w - 1, y + h - 2, ramp[3])
    T.hline(img, x, x + w - 1, y + h - 1, ramp[1])
    if gold:
        T.hline(img, x, x + w - 1, y, T.GOLD[3])


def entablature(img, x, y, w, h=6, ramp=T.MARBLE, gold=False):
    T.rect(img, x, y, w, h, ramp[2])
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + h - 1, ramp[1])
    if h >= 5:
        T.hline(img, x, x + w - 1, y + 2, ramp[3])
        for sx in range(int(x) + 2, int(x + w) - 1, 6):   # dentils
            T.px(img, sx, y + h - 2, ramp[1])
    if gold:
        gold_band(img, x, y + h - 3, w, 2)


def pediment(img, cx, y, w, h, ramp=T.MARBLE, gold=False, emblem=None,
             emblem_col=None):
    """Low triangular gable over a portico, with a raking cornice."""
    for j in range(h):
        t = (h - 1 - j) / float(max(1, h - 1))
        half = int(round((w / 2.0) * (1.0 - t)))
        T.hline(img, cx - half, cx + half, y + j, ramp[2])
        T.px(img, cx - half, y + j, ramp[4] if not gold else T.GOLD[3])
        T.px(img, cx - half + 1, y + j, ramp[3])
        T.px(img, cx + half, y + j, ramp[1] if not gold else T.GOLD[2])
    entablature(img, cx - w // 2, y + h, w, 5, ramp, gold=gold)
    if emblem:
        stamp(img, emblem, cx - len(emblem[0]) // 2, y + h - len(emblem) - 2,
              emblem_col or T.GOLD[3], shade=T.GOLD[1] if gold else None)


# ---------------------------------------------------------------------------
# Heraldry
# ---------------------------------------------------------------------------

FALCON = [                       # falcon displayed, head raised to sinister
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

DRAGON = [                       # winged dragon passant, horned, tail barbed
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

FALCON_S = [                     # 9px reductions for narrow banners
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
                below = glyph[j + 1][i] if j + 1 < len(glyph) and i < len(glyph[j + 1]) else "."
                if below != "X":
                    T.px(img, x + i, y + j, shade)


def house_colors(house, small=False):
    if house == FALKENRATH:
        return CRIMSON, T.GOLD, (FALCON_S if small else FALCON)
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
        T.hline(img, x - 1, x + w, y - 1, T.WOOD[1])
        T.hline(img, x - 1, x + w, y - 2, T.WOOD[3])
        T.px(img, x - 2, y - 2, T.GOLD[3])
        T.px(img, x + w + 1, y - 2, T.GOLD[3])
    T.rect(img, x, y, w, h, field[2])
    T.vline(img, x, y, y + h - 1, field[3])
    T.vline(img, x + 1, y, y + h - 1, field[4])
    T.vline(img, x + w - 1, y, y + h - 1, field[0])
    T.vline(img, x + w - 2, y, y + h - 1, field[1])
    T.hline(img, x, x + w - 1, y, field[4])
    tail = min(6, w // 2)
    for i in range(tail):
        for k in range(tail - i):
            T.px(img, x + w // 2 - k - 1 + (0 if w % 2 else 0),
                 y + h - 1 - i, (0, 0, 0, 0))
            T.px(img, x + w // 2 + k, y + h - 1 - i, (0, 0, 0, 0))
    gw = len(glyph[0])
    if w >= gw + 2 and h >= len(glyph) + 6:
        stamp(img, glyph, x + (w - gw) // 2, y + 3, metal[3], shade=metal[1])
    gold_band(img, x, y + 1, w, 1)


def pennant(img, x, y, h=18, house=None, ramp=None, side=1):
    """Flagpole with a triangular pennant."""
    T.vline(img, x, y, y + h, T.MARBLE[1])
    T.vline(img, x + 1, y, y + h, T.MARBLE[3])
    T.px(img, x, y - 1, T.GOLD[2])
    T.px(img, x + 1, y - 1, T.GOLD[4])
    T.px(img, x, y - 2, T.GOLD[3])
    field = ramp or (house_colors(house)[0] if house else CRIMSON)
    ln = 12
    for j in range(8):
        span = int(ln * (1 - abs(j - 3.5) / 5.0))
        for i in range(span):
            T.px(img, x + 2 + i * side, y + 1 + j,
                 field[3] if j < 4 else field[2])
    T.vline(img, x + 2, y + 1, y + 8, field[4])


def lantern(img, x, y):
    T.rect(img, x, y, 5, 6, T.IRON[2])
    T.rect(img, x + 1, y + 1, 3, 4, T.GLASS_LIT)
    T.px(img, x + 2, y + 3, (255, 240, 190, 255))
    T.hline(img, x, x + 4, y, T.IRON[4])
    T.hline(img, x, x + 4, y + 5, T.IRON[0])
    T.px(img, x + 2, y - 1, T.IRON[3])


def statue(img, cx, base_y, h=24, ramp=T.MARBLE, sceptre=True):
    """Standing figure on a stepped pedestal — palace-ward dressing.

    Drawn on its own canvas and outlined before pasting, because a pale
    marble figure standing against a pale marble wall has no silhouette
    otherwise: the dark rim is what makes it read.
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
    for j in range(h - 8):                                   # flaring robe
        yy = fig_b - 1 - j
        half = 2 + int(j / max(1, (h - 8)) * 3)
        T.hline(tmp, c - half, c + half, yy, ramp[3])
        T.px(tmp, c - half, yy, ramp[1])
        T.px(tmp, c + half, yy, ramp[1])
        if j % 5 == 2:
            T.px(tmp, c - 1, yy, ramp[2])
            T.px(tmp, c + 2, yy, ramp[2])
    T.rect(tmp, c - 4, top + 5, 9, 4, ramp[3])               # shoulders
    T.hline(tmp, c - 4, c + 4, top + 5, ramp[4])
    T.px(tmp, c - 4, top + 6, ramp[1])
    T.px(tmp, c + 4, top + 6, ramp[1])
    T.rect(tmp, c, top + 4, 2, 2, ramp[2])                   # neck
    for j in range(4):                                       # head
        half = 2 if 0 < j < 3 else 1
        T.hline(tmp, c - half, c + half + 1, top + j, ramp[4])
    T.px(tmp, c - 1, top + 2, ramp[1])
    T.px(tmp, c + 2, top + 2, ramp[1])
    if sceptre:
        T.vline(tmp, c + 6, top + 2, top + h - 8, T.GOLD[2])
        T.px(tmp, c + 6, top + 1, T.GOLD[4])
        T.px(tmp, c + 5, top + 3, T.GOLD[3])
    T.outline(tmp)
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
    T.rect(img, cx - 1, base_y - 4, 3, 5, T.WOOD[1])
    for j in range(-r, r + 1):
        half = int(round(math.sqrt(max(0.0, r * r - j * j))))
        for xx in range(cx - half, cx + half + 1):
            rel = (xx - (cx - half)) / float(max(1, 2 * half))
            c = T.GRASS[3] if rel < 0.35 else (T.GRASS[1] if rel > 0.8 else T.GRASS[2])
            if rng.random() < 0.18:
                c = T.GRASS[4] if rel < 0.5 else T.GRASS[0]
            T.px(img, xx, base_y - 5 - r + (j + r), c)


def barrel(img, x, y, w=8, h=10):
    T.rect(img, x, y, w, h, T.WOOD[2])
    T.vline(img, x, y + 1, y + h - 2, T.WOOD[1])
    T.vline(img, x + w - 1, y + 1, y + h - 2, T.WOOD[0])
    for sx in range(x + 1, x + w - 1, 3):
        T.vline(img, sx, y + 1, y + h - 2, T.WOOD[3])
    for by in (y + 2, y + h - 3):
        T.hline(img, x, x + w - 1, by, T.IRON[3])
    T.hline(img, x + 1, x + w - 2, y, T.WOOD[4])


def crate(img, x, y, w=9, h=9):
    T.rect(img, x, y, w, h, T.WOOD[2])
    T.hline(img, x, x + w - 1, y, T.WOOD[4])
    T.hline(img, x, x + w - 1, y + h - 1, T.WOOD[0])
    T.vline(img, x, y, y + h - 1, T.WOOD[1])
    T.vline(img, x + w - 1, y, y + h - 1, T.WOOD[0])
    for i in range(min(w, h)):
        T.px(img, x + i, y + i, T.WOOD[3])


def flower_box(img, x, y, w):
    T.rect(img, x, y, w, 3, T.WOOD[1])
    T.hline(img, x, x + w - 1, y, T.WOOD[3])
    rng = random.Random(x * 7 + y)
    for i in range(w):
        if rng.random() < 0.7:
            T.px(img, x + i, y - 1, T.GRASS[3])
        if rng.random() < 0.35:
            T.px(img, x + i, y - 2, random.Random(i + x).choice(
                [T.ROOF_RED[3], T.GOLD[3], T.MARBLE[4]]))


def awning_stripes(img, x, y, w, h, a, b):
    for i in range(int(w)):
        stripe = a[2] if (i // 4) % 2 == 0 else b[3]
        T.vline(img, x + i, y, y + h - 2, stripe)
        T.px(img, x + i, y, a[0] if (i // 4) % 2 == 0 else b[1])
        if i % 4 in (1, 2):
            T.px(img, x + i, y + h - 1, stripe)


# ---------------------------------------------------------------------------
# Generic composites
# ---------------------------------------------------------------------------

def stone_hall(w, h, *, wall=T.STONE_GREY, roof=T.ROOF_SLATE, seed=0,
               roof_frac=0.34, ridge_frac=0.46, inset=6, plinth_h=4,
               win_r=4, win_h=16, win_cols=3, upper_cols=None, gold=False,
               quoins=True, door_w=15, door_h=22, bw=8, bh=5, band=True,
               chimneys=0, dormers=0, lit=(0,), qramp=None, finial_top=False,
               steps_n=2):
    """Ashlar hall used across the noble and palace rings."""
    img = T.canvas(w, h)
    body_w = w - 2 * inset
    T.drop_shadow(img, w // 2, h - 2, body_w // 2 + 3)
    roof_h = int(h * roof_frac)
    bx = inset
    body_y = roof_h
    body_h = h - roof_h - plinth_h
    ashlar(img, bx, body_y, body_w, body_h, wall, seed=seed, bw=bw, bh=bh,
           quoins=quoins, qramp=qramp)
    plinth(img, bx - 1, h - plinth_h, body_w + 2, plinth_h,
           qramp or T.MARBLE, seed=seed + 3)

    mid_y = body_y + int(body_h * 0.46)
    if band:
        string_course(img, bx, mid_y, body_w, qramp or T.MARBLE)

    # upper storey windows
    ucols = win_cols if upper_cols is None else upper_cols
    if ucols:
        span = body_w - 10
        step = span / float(max(1, ucols))
        for i in range(ucols):
            cx = int(bx + 5 + step * (i + 0.5))
            arch_window(img, cx, body_y + 5, win_r, min(win_h, mid_y - body_y - 8),
                        qramp or T.MARBLE, lit=(i in lit))
    # ground floor windows flanking the door
    gy = mid_y + 6
    gh = min(win_h, h - plinth_h - gy - 6)
    if gh >= 10 and win_cols:
        for i in range(win_cols):
            span = body_w - 10
            step = span / float(max(1, win_cols))
            cx = int(bx + 5 + step * (i + 0.5))
            if abs(cx - w // 2) < door_w // 2 + win_r + 3:
                continue
            arch_window(img, cx, gy, win_r, gh, qramp or T.MARBLE)
    # door
    if door_w:
        stone_door(img, w // 2, h - plinth_h - door_h, door_w, door_h,
                   wall, gold=gold)
        if steps_n:
            steps(img, w // 2, h - plinth_h, door_w + 6, steps_n,
                  qramp or T.MARBLE)
    # roof
    scallop(img, 0, 0, w, roof_h, roof, ridge_frac=ridge_frac, seed=seed + 2,
            gold=gold, finial=finial_top)
    T.shade_band(img, bx, body_y, body_w, 3, strength=2)
    for i in range(dormers):
        dx = int(w * (0.5 if dormers == 1 else 0.28 + 0.44 * i))
        dormer(img, dx, max(2, roof_h // 3), 17, roof_h - roof_h // 3 - 2,
               roof, qramp or T.MARBLE)
    for i in range(chimneys):
        cx = int(w * (0.82 if i == 0 else 0.16))
        T.chimney(img, cx, 1, 7, max(10, roof_h // 2), ramp=wall, seed=seed + 7)
    return img


def tower(w, h, *, wall=T.STONE_GREY, roof=T.ROOF_SLATE, seed=0, cap="cone",
          round_body=True, gold=False, banner_house=None, slits=3,
          qramp=None, cap_frac=0.36, base_flare=True):
    """Ring tower. `cap` is 'cone' (conical/spire) or 'crenel' (battlements)."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 1)
    cx = w // 2
    ground = h - 3
    q = qramp or T.MARBLE

    if cap == "cone":
        cap_h = int(h * cap_frac)
        body_y = cap_h + 3
        cone_roof(img, cx, 4, cap_h, w // 2 - 3, roof, gold=gold, seed=seed)
    else:
        cap_h = 0
        body_y = int(h * 0.16)
        merlons(img, 2, body_y - 9, w - 4, 8, wall, period=7, mw=4, phase=1,
                gold=gold)
        crenel_floor(img, 2, body_y - 1, w - 4, wall, period=7, mw=4, phase=1)
        walk_top(img, 3, body_y - 1, w - 6, 5, wall, slab=7, row_h=5)
        T.hline(img, 1, w - 2, body_y + 4, q[4])
        body_y += 5

    bw_ = w - 6
    if round_body:
        ashlar(img, 3, body_y, bw_ // 3, ground - body_y, lighter(wall),
               seed=seed + 1, bw=6, bh=4)
        ashlar(img, 3 + bw_ // 3, body_y, bw_ - 2 * (bw_ // 3), ground - body_y,
               wall, seed=seed + 2, bw=6, bh=4)
        ashlar(img, 3 + bw_ - (bw_ // 3), body_y, bw_ // 3, ground - body_y,
               darker(wall), seed=seed + 3, bw=6, bh=4)
    else:
        ashlar(img, 3, body_y, bw_, ground - body_y, wall, seed=seed + 1,
               bw=7, bh=5, quoins=True, qramp=q)
    T.hline(img, 3, w - 4, body_y, wall[0])
    corbels(img, 4, w - 4, body_y + 1, wall, step=4)

    step = max(12, (ground - body_y - 10) // max(1, slits))
    for i in range(slits):
        arrow_slit(img, cx, body_y + 8 + i * step, 9, wall)
    if base_flare:
        T.hline(img, 1, w - 2, ground - 6, q[4])
        ashlar(img, 1, ground - 5, w - 2, 6, darker(wall), seed=seed + 5,
               bw=8, bh=3)
        plinth(img, 0, ground - 1, w, 3, q, seed=seed + 6)
    if banner_house:
        house_banner(img, cx - 5, body_y + 6, 11, 20, banner_house)
    if gold and cap != "cone":
        gold_band(img, 3, body_y, w - 6, 2)
    return img


# ---------------------------------------------------------------------------
# OUTER COMMONS — the ordinary timber/cobble idiom of Exterior_house.png
# ---------------------------------------------------------------------------

def body_geom(w, h, roof_frac=0.42, lower_frac=0.34, overhang=0, ledge=True):
    """Mirror of townstyle.building()'s internal layout so local details can
    be placed onto a building() result without guessing."""
    roof_h = max(10, int(h * roof_frac))
    inset = max(3, (w - int(w * 0.80)) // 2) + overhang
    ledge_h = 2 if ledge else 0
    body_h = h - roof_h - 1 - ledge_h
    lower_h = max(10, int(body_h * lower_frac))
    upper_h = body_h - lower_h
    return {
        "roof_h": roof_h, "bx": inset, "bw": w - inset * 2,
        "wall_y": roof_h, "upper_h": upper_h,
        "low_y": roof_h + upper_h, "lower_h": lower_h,
        "ground": h - 1 - ledge_h,
    }


def ext_stair(img, x, y_top, y_bot, w=9, ramp=T.WOOD):
    """External wooden stair up the face of a commons house."""
    n = max(3, (y_bot - y_top) // 4)
    step = (y_bot - y_top) / float(n)
    for i in range(n):
        yy = int(y_bot - (i + 1) * step)
        ww = w - int(i * (w - 4) / float(n))
        T.rect(img, x, yy, ww, 3, ramp[2])
        T.hline(img, x, x + ww - 1, yy, ramp[4])
        T.hline(img, x, x + ww - 1, yy + 2, ramp[0])
    T.vline(img, x + w - 1, y_top, y_bot, ramp[1])
    for hx in range(x + 1, x + w, 4):
        T.vline(img, hx, max(y_top, y_bot - 20), y_bot, ramp[0])


def lean_to(img, x, y, w, h, roof=T.ROOF_RED, seed=0):
    """Shed leaning on a wall: sloping shingled roof, plank front, a door
    and a stacked barrel so it reads as a store, not a brown box."""
    T.plank_wall(img, x, y + 7, w, h - 7, T.WOOD, seed=seed)
    for j in range(7):                      # roof sloping down to the right
        x0 = x - 2 + j // 2
        c = roof[3] if j == 0 else (roof[0] if j >= 5 else roof[2])
        T.hline(img, x0, x + w + 1, y + j, c)
    T.hline(img, x - 2, x + w + 1, y + 6, roof[0])
    T.vline(img, x, y + 7, y + h - 1, T.WOOD[1])
    T.vline(img, x + w - 1, y + 7, y + h - 1, T.WOOD[0])
    dw = min(9, w - 6)
    if dw >= 6 and h - 9 >= 8:
        T.door(img, x + (w - dw) // 2, y + h - (h - 9), dw, h - 9)


def hanging_sign(img, x, y, side=1):
    """Bracket + swinging shop sign."""
    T.hline(img, x, x + 6 * side, y, T.IRON[2])
    T.hline(img, x, x + 6 * side, y - 1, T.IRON[4])
    sx = x + 5 * side - (7 if side > 0 else 0)
    T.vline(img, sx + 3, y + 1, y + 2, T.IRON[2])
    T.sign_board(img, sx, y + 3, 12, 9)


def commons(w, h, seed, *, roof=T.ROOF_RED, upper="timber", lower="cobble",
            stair=False, shed=False, sign=False, awning=False, props=0,
            banner=None, dormer_n=0, chimneys=1, wu=2, wl=2, ridge=0.5,
            lit=True, roof_frac=0.42):
    """A commons-ring house: townstyle.building() plus street-level life."""
    g = body_geom(w, h, roof_frac=roof_frac)
    img = T.building(w, h, roof=roof, upper=upper, lower=lower, seed=seed,
                     windows_upper=wu, windows_lower=wl, chimneys=chimneys,
                     ridge_frac=ridge, roof_frac=roof_frac, lit_window=lit,
                     awning_front=awning, banner_ramp=banner)
    if dormer_n:
        for i in range(dormer_n):
            dx = int(w * (0.5 if dormer_n == 1 else 0.32 + 0.36 * i))
            dormer(img, dx, max(2, g["roof_h"] // 3), 17,
                   g["roof_h"] - g["roof_h"] // 3 - 1, roof, T.MARBLE)
    if stair:
        ext_stair(img, g["bx"] + 1, g["low_y"] + 1, g["ground"] - 1, 9)
    if shed:
        lean_to(img, g["bx"] + g["bw"] - 20, g["low_y"] + 2, 19,
                g["ground"] - g["low_y"] - 2, roof, seed=seed + 9)
    if sign:
        hanging_sign(img, g["bx"] + 2, g["low_y"] - 6, side=1)
    rng = random.Random(seed + 31)
    for i in range(props):
        left = i % 2 == 0
        px_ = g["bx"] + 2 if left else g["bx"] + g["bw"] - 11
        if rng.random() < 0.5:
            barrel(img, px_, g["ground"] - 10)
        else:
            crate(img, px_, g["ground"] - 9)
    T.outline(img)
    return img


def hoh_commons_house_a():
    return commons(64, 80, 101, roof=T.ROOF_RED, upper="timber",
                   lower="cobble", props=1)


def hoh_commons_house_b():
    return commons(68, 82, 102, roof=T.ROOF_SLATE, upper="timber",
                   lower="cobble", shed=True, wl=1, chimneys=1, wu=2,
                   ridge=0.44)


def hoh_commons_house_c():
    return commons(72, 88, 103, roof=T.ROOF_RED, upper="timber",
                   lower="stone", wu=3, dormer_n=1, chimneys=2, props=2)


def hoh_commons_house_d():
    return commons(64, 84, 104, roof=T.THATCH, upper="plaster",
                   lower="cobble", ridge=0.34, shed=True)


def hoh_commons_house_e():
    return commons(72, 84, 105, roof=T.ROOF_GREEN, upper="timber",
                   lower="cobble", wu=3, props=2, chimneys=1,
                   dormer_n=1, ridge=0.38)


def hoh_commons_house_f():
    return commons(80, 88, 106, roof=T.ROOF_RED, upper="timber",
                   lower="cobble", wu=3, dormer_n=2, chimneys=2, props=2,
                   ridge=0.42)


def hoh_commons_shop_a():
    return commons(72, 84, 107, roof=T.ROOF_RED, upper="timber",
                   lower="cobble", awning=True, sign=True, wu=3, wl=0,
                   props=2)


def hoh_commons_shop_b():
    return commons(72, 84, 108, roof=T.ROOF_SLATE, upper="plaster",
                   lower="brick", awning=True, sign=True, wu=2, wl=0,
                   chimneys=1, props=1)


def hoh_commons_shop_c():
    return commons(80, 84, 109, roof=T.ROOF_GREEN, upper="timber",
                   lower="stone", awning=True, sign=True, wu=3, wl=0,
                   shed=True, ridge=0.44)


def hoh_commons_inn():
    img = commons(96, 104, 110, roof=T.ROOF_RED, upper="timber",
                  lower="cobble", wu=4, wl=2, chimneys=2, dormer_n=2,
                  sign=True, props=2, ridge=0.46)
    g = body_geom(96, 104)
    house_banner(img, g["bx"] + g["bw"] - 16, g["wall_y"] + 4, 13, 22,
                 FALKENRATH)
    lantern(img, g["bx"] + g["bw"] // 2 + 10, g["low_y"] + 4)
    T.outline(img)
    return img


def hoh_commons_smithy():
    W, H = 84, 92
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 36)
    ground = H - 5
    roof_h = 32
    bx, bw_ = 7, W - 14
    upper_h = 20
    T.timber_wall(img, bx, roof_h, bw_, upper_h, seed=111)
    low_y = roof_h + upper_h
    T.cobble_wall(img, bx, low_y, bw_, ground - low_y, T.COBBLE, seed=112)
    T.foundation_ledge(img, bx - 1, ground, bw_ + 2)
    T.rect(img, bx - 1, ground + 1, bw_ + 2, 2, T.MARBLE[2])
    scallop(img, 0, 0, W, roof_h, T.ROOF_SLATE, ridge_frac=0.48, seed=113)
    T.shade_band(img, bx, roof_h, bw_, 3, strength=2)
    T.window(img, bx + 5, roof_h + 5, 9, 11, lit=True)
    T.window(img, bx + bw_ - 14, roof_h + 5, 9, 11)
    # the whole ground floor is one open forge bay under a timber lintel
    ox, ow = bx + 4, bw_ - 8
    oy = low_y + 3
    T.rect(img, ox, oy, ow, ground - oy, INK)
    T.rect(img, ox - 2, oy - 3, ow + 4, 4, T.WOOD[1])
    T.hline(img, ox - 2, ox + ow + 1, oy - 3, T.WOOD[3])
    for vx in (ox, ox + ow - 2):
        T.rect(img, vx, oy, 3, ground - oy, T.WOOD[1])
        T.vline(img, vx, oy, ground - 1, T.WOOD[3])
    # hearth: stone hood, banked coals, sparks
    hx = ox + ow - 24
    T.rect(img, hx, ground - 24, 20, 6, T.COBBLE[1])
    T.hline(img, hx, hx + 19, ground - 24, T.COBBLE[3])
    T.rect(img, hx + 2, ground - 16, 16, 16, T.COBBLE[1])
    T.rect(img, hx + 4, ground - 13, 12, 11, T.FIRE[0])
    T.rect(img, hx + 5, ground - 11, 10, 8, T.FIRE[1])
    T.rect(img, hx + 6, ground - 9, 8, 5, T.FIRE[2])
    T.rect(img, hx + 8, ground - 7, 4, 3, T.FIRE[3])
    for k in range(5):
        T.px(img, hx + 5 + k * 3, ground - 18 - (k % 3) * 2, T.FIRE[3])
    # anvil on a stump, hammer leaning on it
    ax = ox + 9
    T.rect(img, ax, ground - 8, 12, 3, T.IRON[2])
    T.hline(img, ax, ax + 11, ground - 8, T.IRON[4])
    T.rect(img, ax + 3, ground - 5, 6, 3, T.IRON[1])
    T.rect(img, ax + 1, ground - 2, 10, 2, T.WOOD[1])
    T.vline(img, ax + 12, ground - 14, ground - 3, T.WOOD[2])
    T.rect(img, ax + 11, ground - 16, 4, 3, T.IRON[3])
    T.chimney(img, int(W * 0.78), 1, 9, roof_h // 2 + 8, ramp=T.COBBLE,
              seed=114)
    for k in range(4):                                    # smoke
        T.px(img, int(W * 0.78) + 3 + (k % 2), 1 - k, T.COBBLE[3])
    barrel(img, bx + 1, ground - 10)
    T.sign_board(img, bx - 5, roof_h + 8, 12, 9)
    T.outline(img)
    return img


def hoh_market_hall():
    W, H = 128, 96
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 56)
    ground = H - 3
    roof_h = 36
    bx, bw_ = 8, W - 16
    # ground floor: open arcade of stone piers (the market floor)
    arc_y = 60
    T.rect(img, bx, arc_y, bw_, ground - arc_y, INK)
    piers = [bx, bx + 24, bx + 48, bx + 72, bx + 96, bx + bw_ - 8]
    for i in range(len(piers) - 1):
        a0, a1 = piers[i] + 8, piers[i + 1]
        cxa = (a0 + a1) // 2
        r = max(3, (a1 - a0) // 2)
        for j in range(r + 1):
            half = int(round(math.sqrt(max(0.0, r * r - (r - j) ** 2))))
            T.hline(img, cxa - half - 3, cxa - half, arc_y + j, T.COBBLE[2])
            T.hline(img, cxa + half, cxa + half + 3, arc_y + j, T.COBBLE[1])
            T.hline(img, cxa - half, cxa + half, arc_y + j - 1, T.COBBLE[3])
    for pxx in piers:
        T.cobble_wall(img, pxx, arc_y, 8, ground - arc_y, T.COBBLE, seed=pxx)
    for i, sx in enumerate((bx + 12, bx + 60, bx + 96)):   # market stalls under
        awning_stripes(img, sx, arc_y + 14, 20, 6, T.ROOF_RED, T.MARBLE)
        T.rect(img, sx + 1, arc_y + 22, 18, 4, T.WOOD[2])
        T.hline(img, sx + 1, sx + 18, arc_y + 22, T.WOOD[4])
        crate(img, sx + 3, arc_y + 26)
    T.foundation_ledge(img, bx - 1, ground, bw_ + 2)
    T.rect(img, bx - 1, ground + 1, bw_ + 2, 2, T.MARBLE[2])
    # upper storey: timber hall
    T.timber_wall(img, bx, roof_h, bw_, arc_y - roof_h, seed=121)
    for i in range(5):
        T.window(img, bx + 8 + i * 22, roof_h + 5, 9, 12, lit=(i == 2))
    house_banner(img, bx + 4, roof_h + 3, 13, 20, FALKENRATH)
    house_banner(img, bx + bw_ - 17, roof_h + 3, 13, 20, DRACHENSTEIN)
    scallop(img, 0, 0, W, roof_h, T.ROOF_RED, ridge_frac=0.62, seed=122)
    T.shade_band(img, bx, roof_h, bw_, 3, strength=2)
    # bell cupola on the ridge
    cx = W // 2
    T.rect(img, cx - 8, 4, 17, 12, T.MARBLE[3])
    T.hline(img, cx - 8, cx + 8, 4, T.MARBLE[4])
    T.rect(img, cx - 5, 7, 11, 8, INK)
    T.rect(img, cx - 3, 8, 7, 6, T.GOLD[2])
    T.rect(img, cx - 2, 9, 5, 4, T.GOLD[3])
    cone_roof(img, cx, -4, 4, 10, T.ROOF_RED, gold=True, eave=1)
    T.outline(img)
    return img


def hoh_market_stall_a():
    W, H = 56, 56
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 22)
    for px_ in (6, W - 9):                                # posts
        T.rect(img, px_, 14, 3, H - 18, T.WOOD[1])
        T.vline(img, px_, 14, H - 5, T.WOOD[3])
    awning_stripes(img, 4, 10, W - 8, 9, T.ROOF_RED, T.MARBLE)
    T.hline(img, 4, W - 5, 9, T.WOOD[1])
    T.rect(img, 7, 32, W - 14, 6, T.WOOD[2])              # counter
    T.hline(img, 7, W - 8, 32, T.WOOD[4])
    T.hline(img, 7, W - 8, 37, T.WOOD[0])
    T.rect(img, 9, 38, W - 18, H - 42, T.WOOD[1])
    for vx in range(11, W - 10, 4):
        T.vline(img, vx, 38, H - 5, T.WOOD[2])
    crate(img, 9, 23)
    crate(img, 20, 24)
    barrel(img, 33, 22)
    for i, c in enumerate((T.ROOF_RED[3], T.GOLD[3], T.GRASS[3])):
        T.rect(img, 42 + (i % 2) * 4, 24 + i * 3, 3, 3, c)
    T.outline(img)
    return img


def hoh_market_stall_b():
    W, H = 56, 56
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 22)
    for px_ in (5, W - 8):
        T.rect(img, px_, 12, 3, H - 16, T.WOOD[1])
        T.vline(img, px_, 12, H - 5, T.WOOD[3])
    awning_stripes(img, 3, 8, W - 6, 9, T.ROOF_BLUE, T.MARBLE)
    T.hline(img, 3, W - 4, 7, T.WOOD[1])
    T.rect(img, 6, 30, W - 12, 6, T.WOOD[2])
    T.hline(img, 6, W - 7, 30, T.WOOD[4])
    T.rect(img, 8, 36, W - 16, H - 40, T.WOOD[1])
    wares = [T.ROOF_RED, T.GOLD, T.ROOF_GREEN, T.ROOF_BLUE]
    for i in range(4):                                    # hanging wares
        hx = 11 + i * 9
        T.vline(img, hx, 17, 21, T.WOOD[0])
        T.rect(img, hx - 2, 21, 5, 6, wares[i][2])
        T.hline(img, hx - 2, hx + 2, 21, wares[i][4])
    barrel(img, 10, 20)
    crate(img, 34, 21)
    T.sign_board(img, 20, 39, 16, 9)
    T.outline(img)
    return img


def hoh_commons_well():
    W, H = 48, 52
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 17)
    cx = W // 2
    base_y = H - 6
    T.cobble_wall(img, cx - 14, base_y - 12, 29, 13, T.COBBLE, seed=131)
    T.foundation_ledge(img, cx - 15, base_y + 1, 31)
    for j in range(4):                                    # water in the shaft
        T.hline(img, cx - 9 + j, cx + 8 - j, base_y - 11 + j,
                T.WATER[1] if j else INK)
    T.hline(img, cx - 12, cx + 11, base_y - 13, T.COBBLE[4])
    for px_ in (cx - 12, cx + 10):                        # posts
        T.rect(img, px_, base_y - 34, 3, 22, T.WOOD[1])
        T.vline(img, px_, base_y - 34, base_y - 13, T.WOOD[3])
    for j in range(9):                                    # little gable roof
        T.hline(img, cx - 4 - j * 2, cx + 3 + j * 2, base_y - 43 + j,
                T.ROOF_RED[2] if j % 3 else T.ROOF_RED[3])
    T.hline(img, cx - 20, cx + 19, base_y - 35, T.ROOF_RED[0])
    T.hline(img, cx - 18, cx + 17, base_y - 36, T.ROOF_RED[1])
    T.rect(img, cx - 13, base_y - 30, 25, 2, T.WOOD[1])   # windlass
    T.rect(img, cx + 11, base_y - 31, 4, 4, T.WOOD[2])
    T.vline(img, cx, base_y - 28, base_y - 20, T.IRON[3])
    barrel(img, cx - 5, base_y - 20, 10, 9)               # bucket
    T.hline(img, cx - 5, cx + 4, base_y - 20, T.IRON[3])
    T.outline(img)
    return img


def hoh_granary():
    W, H = 84, 104
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 34)
    ground = H - 5
    roof_h = 30
    bx, bw_ = 10, W - 20
    T.plank_wall(img, bx, roof_h, bw_, ground - 26 - roof_h, T.WOOD_PALE,
                 seed=141)
    T.cobble_wall(img, bx, ground - 26, bw_, 26, T.COBBLE, seed=142)
    T.foundation_ledge(img, bx - 2, ground, bw_ + 4)
    T.rect(img, bx - 2, ground + 1, bw_ + 4, 3, T.MARBLE[2])
    scallop(img, 2, 0, W - 4, roof_h, T.THATCH, ridge_frac=0.42, seed=143)
    T.shade_band(img, bx, roof_h, bw_, 3, strength=2)
    # corner and mid posts, so the plank box reads as framed timber
    for vx in (bx, bx + bw_ // 2 - 1, bx + bw_ - 3):
        T.rect(img, vx, roof_h, 3, ground - 26 - roof_h, T.WOOD[1])
        T.vline(img, vx + 1, roof_h, ground - 27, T.WOOD[3])
    for hy in (roof_h + 1, ground - 29):
        T.hline(img, bx, bx + bw_ - 1, hy, T.WOOD[1])
        T.hline(img, bx, bx + bw_ - 1, hy + 1, T.WOOD[3])
    # loading door high up, its shutter swung open against the wall
    lx = W // 2
    T.rect(img, lx - 9, roof_h + 9, 19, 20, INK)
    T.rect(img, lx - 10, roof_h + 8, 21, 2, T.WOOD[1])
    T.hline(img, lx - 10, lx + 10, roof_h + 8, T.WOOD[3])
    T.rect(img, lx + 10, roof_h + 10, 7, 18, T.WOOD[1])
    for vx in (lx + 11, lx + 14):
        T.vline(img, vx, roof_h + 11, roof_h + 26, T.WOOD[3])
    for i in range(9):                                    # sacks in the dark
        T.px(img, lx - 7 + i * 2, roof_h + 27, T.THATCH[2])
    # hoist beam and pulley over the loading door
    T.rect(img, lx - 3, roof_h - 14, 7, 16, T.WOOD[1])
    T.vline(img, lx - 2, roof_h - 14, roof_h + 1, T.WOOD[3])
    T.rect(img, lx - 4, roof_h - 17, 19, 4, T.WOOD[2])
    T.hline(img, lx - 4, lx + 14, roof_h - 17, T.WOOD[4])
    T.hline(img, lx - 4, lx + 14, roof_h - 14, T.WOOD[0])
    for k in range(4):
        T.px(img, lx - 4 - k, roof_h - 13 + k, T.WOOD[1])
        T.px(img, lx + 14 + k, roof_h - 13 + k, T.WOOD[1])
    T.rect(img, lx + 10, roof_h - 12, 4, 4, T.IRON[3])
    T.vline(img, lx + 12, roof_h - 8, roof_h + 12, T.IRON[2])
    T.rect(img, lx + 8, roof_h + 12, 9, 9, T.THATCH[2])   # sack on the hook
    T.hline(img, lx + 8, lx + 16, roof_h + 12, T.THATCH[4])
    T.hline(img, lx + 8, lx + 16, roof_h + 20, T.THATCH[0])
    # ground floor: banded double door and vent slits
    stone_door(img, W // 2, ground - 22, 21, 22, T.COBBLE, wood=T.WOOD)
    T.window(img, bx + 4, roof_h + 32, 9, 11, lit=True)
    for vx in (bx + 5, bx + bw_ - 8):
        T.rect(img, vx, ground - 20, 4, 12, T.COBBLE[1])
        T.vline(img, vx + 1, ground - 19, ground - 9, INK)
        T.vline(img, vx + 2, ground - 19, ground - 9, INK)
    crate(img, bx - 8, ground - 9)
    barrel(img, bx + bw_ + 1, ground - 10)
    T.outline(img)
    return img


# ---------------------------------------------------------------------------
# THE THREE RINGS — tileable curtain walls, towers, gates
# ---------------------------------------------------------------------------

def wall_run(w, h, *, wall=T.STONE_GREY, seed=0, gold=False, band=False,
             qramp=None, merlon_h=8, walk_h=8, machicolation=True,
             face=None, base_h=3):
    """Horizontally tileable curtain-wall segment.

    Every feature is constant in x or repeats with period 8, and one merlon
    straddles x=0 / x=w-1, so pasted copies join with no visible seam. No
    drop shadow (a shadow would not tile); the dark base course grounds it.
    """
    img = T.canvas(w, h)
    q = qramp or T.MARBLE
    face = face or wall
    y = 1
    merlons(img, 0, y, w, merlon_h, wall, period=8, mw=5, phase=2, gold=gold)
    y += merlon_h
    crenel_floor(img, 0, y, w, lighter(wall), period=8, mw=5, phase=2)
    y += 1
    walk_top(img, 0, y, w, walk_h, lighter(wall), slab=8, row_h=4)
    y += walk_h
    T.hline(img, 0, w - 1, y, q[4])                       # lit front lip
    T.hline(img, 0, w - 1, y + 1, wall[0])
    y += 2
    if machicolation:
        corbels(img, 0, w, y, wall, step=4)
        y += 2
    face_y = y
    face_h = h - 1 - base_h - y
    ashlar(img, 0, y, w, face_h, face, seed=seed, bw=8, bh=5, period=4)
    T.shade_band(img, 0, face_y, w, 3, strength=2)        # AO under the lip
    if band:
        string_course(img, 0, y + face_h // 2 - 1, w, q)
    if gold:
        gold_band(img, 0, y + 3, w, 2)
    # one arrow slit per tile, dead centre -> repeats with the tile period
    sl_y = face_y + face_h // 2 + (4 if band else 0)
    if face_h >= 20:
        arrow_slit(img, w // 2, sl_y - 5, min(12, face_h // 2 - 2), face)
    ashlar(img, 0, h - 1 - base_h, w, base_h, darker(face), seed=seed + 4,
           bw=8, bh=3, period=4)
    T.hline(img, 0, w - 1, h - 1 - base_h, q[3])
    T.outline(img)
    return img


def hoh_wall_outer():
    return wall_run(32, 58, wall=FIELD, face=FIELD, seed=201,
                    qramp=T.MARBLE, merlon_h=7, walk_h=7,
                    machicolation=False)


def hoh_wall_middle():
    return wall_run(32, 66, wall=T.STONE_GREY, face=T.STONE_GREY, seed=202,
                    band=True, merlon_h=8, walk_h=8)


def hoh_wall_inner():
    return wall_run(32, 76, wall=T.MARBLE, face=T.MARBLE, seed=203, gold=True,
                    band=True, merlon_h=9, walk_h=9, qramp=T.MARBLE)


def ring_tower(w, h, *, wall, roof, seed, cap="crenel", gold=False,
               qramp=None, house=None, cone_frac=0.0, statue_niche=False,
               slits=3, round_body=False):
    """Wall tower matching a wall_run's battlement idiom."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 1)
    q = qramp or T.MARBLE
    cx = w // 2
    ground = h - 4
    y = 1
    if cone_frac:
        cone_h = int(h * cone_frac)
        cone_roof(img, cx, 3, cone_h, w // 2 - 7, roof, gold=gold, eave=2,
                  seed=seed)
        y = cone_h + 4
    merlons(img, 2, y, w - 4, 9, wall, period=7, mw=4, phase=1, gold=gold)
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
    if gold:
        gold_band(img, 3, body_y + 5, bwd, 2)
    slit_y = body_y + 12
    gap = max(13, (ground - slit_y - 12) // max(1, slits))
    for i in range(slits):
        arrow_slit(img, cx, slit_y + i * gap, 10, wall)
    if house:
        house_banner(img, cx - 7, body_y + 8, 15, 24, house)
    if statue_niche:
        # gilded roundel over a deep niche with a statue standing in it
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
            T.px(img, cx - half - 1, ny - 12 + j, T.GOLD[2])
            T.px(img, cx + half + 1, ny - 12 + j, T.GOLD[2])
    T.hline(img, 1, w - 2, ground - 7, q[4])
    ashlar(img, 1, ground - 6, w - 2, 7, darker(wall), seed=seed + 5, bw=8,
           bh=3)
    plinth(img, 0, ground - 1, w, 4, q, seed=seed + 6)
    T.outline(img)
    return img


def hoh_tower_outer():
    return ring_tower(48, 92, wall=FIELD, roof=T.ROOF_SLATE, seed=211,
                      slits=3, round_body=True)


def hoh_tower_middle():
    return ring_tower(48, 108, wall=T.STONE_GREY, roof=T.ROOF_SLATE, seed=212,
                      cone_frac=0.24, slits=3, house=DRACHENSTEIN)


def hoh_tower_inner():
    return ring_tower(56, 128, wall=T.MARBLE, roof=T.ROOF_BLUE, seed=213,
                      cone_frac=0.28, gold=True, slits=2, statue_niche=True)


def gate(w, h, *, wall, roof, seed, gold=False, qramp=None, houses=(),
         cone_frac=0.0, statues=False, crest=None, tower_frac=0.24):
    """Ring gatehouse: twin towers around a walkable arched passage."""
    img = T.canvas(w, h)
    q = qramp or T.MARBLE
    cx = w // 2
    ground = h - 4
    tw = max(22, int(w * tower_frac))
    cx0, cx1 = tw - 2, w - tw + 2
    cwid = cx1 - cx0
    T.drop_shadow(img, cx, h - 2, w // 2 - 2)

    # ---- central block ---------------------------------------------------
    ctop = int(h * 0.22)
    merlons(img, cx0, ctop, cwid, 9, wall, period=8, mw=5, phase=2, gold=gold)
    crenel_floor(img, cx0, ctop + 9, cwid, wall, period=8, mw=5, phase=2)
    walk_top(img, cx0, ctop + 10, cwid, 6, lighter(wall), slab=8, row_h=5)
    T.hline(img, cx0, cx1 - 1, ctop + 16, q[4])
    T.hline(img, cx0, cx1 - 1, ctop + 17, wall[0])
    cbody = ctop + 18
    ashlar(img, cx0, cbody, cwid, ground - cbody + 4, wall, seed=seed + 1,
           bw=8, bh=5)
    corbels(img, cx0 + 2, cx1 - 2, cbody, wall, step=4)
    T.shade_band(img, cx0, cbody, cwid, 3, strength=2)
    if gold:
        gold_band(img, cx0, cbody + 6, cwid, 2)
    plinth(img, cx0, ground, cwid, 4, q, seed=seed + 8)

    # ---- the passage -----------------------------------------------------
    r = cwid // 2 - 7
    pa_h = h - 1 - (ground - int(h * 0.40))
    ay = h - 1 - pa_h
    arch_passage(img, cx, ay, r, pa_h, wall, gold=gold, seed=seed)
    portcullis(img, cx, ay, r, pa_h)
    if crest:
        stamp(img, crest, cx - len(crest[0]) // 2, ay - 14, T.GOLD[3],
              shade=T.GOLD[1])

    # ---- twin towers -----------------------------------------------------
    for ti, tx in enumerate((0, w - tw)):
        ty = int(h * 0.06)
        if cone_frac:
            cone_h = int(h * cone_frac)
            cone_roof(img, tx + tw // 2, 2, cone_h, tw // 2 - 5, roof,
                      gold=gold, eave=2, seed=seed + ti)
            ty = cone_h + 3
        merlons(img, tx + 1, ty, tw - 2, 8, wall, period=7, mw=4, phase=1,
                gold=gold)
        crenel_floor(img, tx + 1, ty + 8, tw - 2, wall, period=7, mw=4, phase=1)
        walk_top(img, tx + 2, ty + 9, tw - 4, 5, lighter(wall), slab=7,
                 row_h=5)
        T.hline(img, tx + 1, tx + tw - 2, ty + 14, q[4])
        T.hline(img, tx + 1, tx + tw - 2, ty + 15, wall[0])
        tb = ty + 16
        ashlar(img, tx + 2, tb, tw - 4, ground - tb + 4, wall, seed=seed + 20 + ti,
               bw=7, bh=5, quoins=True, qramp=q)
        corbels(img, tx + 3, tx + tw - 3, tb, wall, step=4)
        T.shade_band(img, tx + 2, tb, tw - 4, 3, strength=2)
        for k in range(3):
            sy = tb + 12 + k * max(14, (ground - tb - 16) // 3)
            if sy < ground - 8:
                arrow_slit(img, tx + tw // 2, sy, 10, wall)
        if gold:
            gold_band(img, tx + 2, tb + 5, tw - 4, 2)
        if ti < len(houses):
            house_banner(img, tx + tw // 2 - 7, tb + 8, 15, 24, houses[ti])
        T.hline(img, tx, tx + tw - 1, ground - 6, q[4])
        ashlar(img, tx, ground - 5, tw, 6, darker(wall), seed=seed + 30 + ti,
               bw=8, bh=3)
        plinth(img, tx, ground, tw, 4, q, seed=seed + 40 + ti)
        T.vline(img, tx + tw - 1 if ti == 0 else tx, tb, ground, wall[0])
    if statues:
        statue(img, cx - r - 13, ground - 1, 22, T.STONE_GREY)
        statue(img, cx + r + 13, ground - 1, 22, T.STONE_GREY)
    T.outline(img)
    return img


def hoh_gate_outer():
    return gate(96, 96, wall=FIELD, roof=T.ROOF_SLATE, seed=221,
                houses=(FALKENRATH,))


def hoh_gate_middle():
    return gate(112, 108, wall=T.STONE_GREY, roof=T.ROOF_SLATE, seed=222,
                cone_frac=0.20, houses=(FALKENRATH, DRACHENSTEIN))


def hoh_gate_inner():
    return gate(128, 124, wall=T.MARBLE, roof=T.ROOF_BLUE, seed=223,
                cone_frac=0.22, gold=True, houses=(FALKENRATH, DRACHENSTEIN),
                statues=True, crest=CROWN)


# ---------------------------------------------------------------------------
# MIDDLE RING — the noble quarter: ashlar, slate, quoins, heraldry
# ---------------------------------------------------------------------------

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


def corner_turret(img, x, base_y, w, h, wall, roof, seed=0, gold=False,
                  qramp=None, pennant_house=None):
    """Turret projecting from a building's corner: conical cap over a round
    shaft, corbelled at the join, lights up the shaft.

    Built on its own canvas and outlined before pasting — a turret in the
    same masonry as the wall behind it has no silhouette otherwise, and just
    reads as more wall with a spike on top.
    """
    q = qramp or T.MARBLE
    w = max(15, w | 1)
    pad = 3
    tw, th = w + 2 * pad, h + 10
    tmp = T.canvas(tw, th)
    lx = pad
    lb = th - 5
    cx = lx + w // 2
    cone_h = max(14, int(h * 0.36))
    top = lb - h
    cone_roof(tmp, cx, top, top + cone_h, w // 2, lighter(roof), gold=gold,
              eave=2, seed=seed)
    T.hline(tmp, lx - 2, lx + w + 1, top + cone_h + 2, q[4])
    T.hline(tmp, lx - 2, lx + w + 1, top + cone_h + 3, q[1])
    body_y = top + cone_h + 5
    body_h = lb - body_y - 3
    third = w // 3                       # three tonal bands -> cylindrical
    ashlar(tmp, lx, body_y, third, body_h, lighter(wall), seed=seed + 1, bw=6,
           bh=4)
    ashlar(tmp, lx + third, body_y, w - 2 * third, body_h, wall, seed=seed + 2,
           bw=6, bh=4)
    ashlar(tmp, lx + w - third, body_y, third, body_h, darker(wall),
           seed=seed + 3, bw=6, bh=4)
    T.hline(tmp, lx, lx + w - 1, body_y, wall[0])
    corbels(tmp, lx + 1, lx + w - 1, body_y + 1, wall, step=4)
    T.shade_band(tmp, lx, body_y, w, 3, strength=2)
    if gold:
        gold_band(tmp, lx, body_y + 4, w, 2)
    for k in range(max(1, (body_h - 16) // 22)):
        arch_window(tmp, cx, body_y + 11 + k * 22, 3, 13, q, lit=(k == 0))
    T.hline(tmp, lx - 1, lx + w, lb - 5, q[4])
    ashlar(tmp, lx - 1, lb - 4, w + 2, 5, darker(wall), seed=seed + 4, bw=7,
           bh=3)
    plinth(tmp, lx - 2, lb - 1, w + 4, 5, q, seed=seed + 5)
    T.outline(tmp)
    paste_clip(img, tmp, x - pad, base_y - lb)
    if pennant_house:
        pennant(img, x + w // 2, base_y - lb + top - 12, 12,
                house=pennant_house)


def manor(w, h, *, seed, wall=T.STONE_GREY, roof=T.ROOF_SLATE, house=None,
          turrets=0, gold=False, qramp=None, win_cols=3, chimneys=2,
          dormers=0, shield_over_door=False, hedges=False, roof_frac=0.34,
          ridge=0.46, statue_pair=False):
    inset = 18 if turrets else 8
    img = stone_hall(w, h, wall=wall, roof=roof, seed=seed,
                     roof_frac=roof_frac, ridge_frac=ridge, inset=inset,
                     plinth_h=5, win_r=4, win_h=17, win_cols=win_cols,
                     gold=gold, quoins=True, door_w=17, door_h=24,
                     chimneys=chimneys, dormers=dormers, qramp=qramp,
                     finial_top=gold)
    g_roof = int(h * roof_frac)
    bx, bw_ = inset, w - 2 * inset
    q = qramp or T.MARBLE
    if house:
        house_banner(img, bx + 3, g_roof + 4, 13, 24, house)
        house_banner(img, bx + bw_ - 16, g_roof + 4, 13, 24, house)
    if shield_over_door and house:
        shield(img, w // 2, g_roof + int((h - g_roof) * 0.30), house, 19, 22)
    for i in range(turrets):
        tx = 2 if i == 0 else w - 21
        corner_turret(img, tx, h - 3, 19, int(h * 0.90), wall, roof,
                      seed=seed + 50 + i, gold=gold, qramp=q)
    if hedges:
        hedge(img, 1, h - 12, bx - 1, 8, seed=seed)
        hedge(img, w - bx, h - 12, bx - 1, 8, seed=seed + 1)
    if statue_pair:
        off = 22
        statue(img, w // 2 - off, h - 5, 20, q)
        statue(img, w // 2 + off, h - 5, 20, q)
    T.outline(img)
    return img


def hoh_manor_a():
    return manor(88, 108, seed=301, win_cols=3, chimneys=2, hedges=True)


def hoh_manor_b():
    return manor(96, 112, seed=302, win_cols=4, chimneys=2, dormers=2,
                 turrets=1, ridge=0.42)


def hoh_manor_c():
    return manor(88, 104, seed=303, wall=T.COBBLE, roof=T.ROOF_GREEN,
                 win_cols=3, chimneys=1, hedges=True, ridge=0.5)


def hoh_manor_d():
    return manor(104, 116, seed=304, win_cols=4, chimneys=2, turrets=2,
                 dormers=1, statue_pair=True)


def hoh_falkenrath_manor():
    W, H = 128, 132
    img = manor(W, H, seed=311, wall=T.STONE_GREY, roof=CRIMSON,
                house=FALKENRATH, turrets=2, gold=True, win_cols=4,
                chimneys=1, dormers=1, shield_over_door=True,
                statue_pair=True, roof_frac=0.32, ridge=0.44)
    # crimson-and-gold crest banner over the ridge and pennants on the turrets
    roof_h = int(H * 0.32)
    for sx in (34, W - 47):
        shield(img, sx + 6, roof_h + 6, FALKENRATH, 15, 18)
    T.outline(img)
    return img


def hoh_drachenstein_manor():
    W, H = 128, 132
    img = manor(W, H, seed=312, wall=T.STONE_DARK, roof=DEEPBLUE,
                house=DRACHENSTEIN, turrets=2, win_cols=4, chimneys=1,
                dormers=1, shield_over_door=True, statue_pair=True,
                qramp=SILVER, roof_frac=0.32, ridge=0.44)
    roof_h = int(H * 0.32)
    for sx in (34, W - 47):
        shield(img, sx + 6, roof_h + 6, DRACHENSTEIN, 15, 18)
    T.outline(img)
    return img


def hoh_barracks():
    W, H = 120, 92
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 54)
    ground = H - 5
    roof_h = 26
    bx, bw_ = 6, W - 12
    ashlar(img, bx, roof_h, bw_, ground - roof_h, T.STONE_GREY, seed=321,
           bw=8, bh=5, quoins=True)
    plinth(img, bx - 1, ground, bw_ + 2, 5, T.MARBLE, seed=322)
    string_course(img, bx, roof_h + 22, bw_, T.MARBLE)
    for i in range(6):                                    # narrow barrack lights
        cx = bx + 10 + i * ((bw_ - 20) // 5)
        arch_window(img, cx, roof_h + 6, 3, 13, T.MARBLE, lit=(i in (1, 4)))
    stone_door(img, W // 2, ground - 26, 19, 26, T.STONE_GREY)
    steps(img, W // 2, ground, 25, 2, T.MARBLE)
    for i, cx in enumerate((bx + 16, W - bx - 17)):       # arms racks
        T.rect(img, cx - 8, ground - 20, 17, 3, T.WOOD[1])
        T.hline(img, cx - 8, cx + 8, ground - 20, T.WOOD[3])
        for k in range(4):
            sx = cx - 6 + k * 4
            T.vline(img, sx, ground - 19, ground - 3, T.WOOD[2])
            T.vline(img, sx, ground - 19, ground - 14, T.IRON[3])
            T.px(img, sx, ground - 20, T.IRON[4])
    merlons(img, bx, roof_h - 9, bw_, 9, T.STONE_GREY, period=8, mw=5, phase=2)
    crenel_floor(img, bx, roof_h, bw_, T.STONE_GREY, period=8, mw=5, phase=2)
    T.hline(img, bx, bx + bw_ - 1, roof_h + 1, T.STONE_GREY[0])
    for i in range(4):
        scallop(img, bx + 4 + i * ((bw_ - 8) // 4), roof_h - 26, 24, 18,
                T.ROOF_SLATE, ridge_frac=0.3, seed=323 + i)
    house_banner(img, bx + 4, roof_h + 4, 13, 22, FALKENRATH)
    house_banner(img, bx + bw_ - 17, roof_h + 4, 13, 22, DRACHENSTEIN)
    T.outline(img)
    return img


def stall_door(img, cx, y, w, h, open_=False, ramp=T.WOOD, arch_ramp=None):
    """Arched stall opening: stone voussoir, dark reveal, split door."""
    arch_ramp = arch_ramp or T.STONE_GREY
    r = w // 2
    hs = arch_halfs(r, h)
    for j, half in enumerate(hs):
        T.hline(img, cx - half - 3, cx + half + 3, y + j, arch_ramp[3])
        T.hline(img, cx - half - 3, cx - half - 2, y + j, arch_ramp[4])
        T.hline(img, cx + half + 2, cx + half + 3, y + j, arch_ramp[1])
        if j < r:
            T.hline(img, cx - half - 1, cx + half + 1, y + j - 2, arch_ramp[4])
            T.hline(img, cx - half, cx + half, y + j - 1, arch_ramp[2])
        T.hline(img, cx - half, cx + half, y + j, INK)
        T.px(img, cx - half, y + j, arch_ramp[0])
        T.px(img, cx + half, y + j, arch_ramp[0])
    if open_:
        return
    split = y + h - int(h * 0.42)                         # lower leaf shut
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
    T.hline(img, cx - r, cx + r, split, T.WOOD[4])
    T.hline(img, cx - r + 1, cx + r - 1, split + 4, T.IRON[2])
    T.hline(img, cx - r + 1, cx + r - 1, split + 3, T.IRON[4])
    T.px(img, cx + r - 3, split + 8, T.IRON[4])


def hoh_stable():
    W, H = 104, 90
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 46)
    ground = H - 5
    roof_h = 34
    bx, bw_ = 6, W - 12
    loft_h = 18
    loft_y = roof_h
    T.timber_wall(img, bx, loft_y, bw_, loft_h, seed=331)
    ashlar(img, bx, loft_y + loft_h, bw_, ground - loft_y - loft_h,
           T.STONE_GREY, seed=332, bw=8, bh=5, quoins=True)
    plinth(img, bx - 1, ground, bw_ + 2, 5, T.MARBLE, seed=333)
    scallop(img, 0, 0, W, roof_h, T.ROOF_SLATE, ridge_frac=0.60, seed=334)
    T.shade_band(img, bx, loft_y, bw_, 3, strength=2)
    # hay loft opening in the timber storey, hay spilling over the sill
    lx = W // 2
    T.rect(img, lx - 9, loft_y + 4, 19, loft_h - 6, INK)
    T.rect(img, lx - 10, loft_y + 3, 21, 2, T.WOOD[1])
    T.hline(img, lx - 10, lx + 10, loft_y + 3, T.WOOD[3])
    T.rect(img, lx - 9, loft_y + loft_h - 4, 19, 2, T.WOOD[1])
    for i in range(10):
        T.px(img, lx - 8 + i * 2, loft_y + loft_h - 2 + (i % 2), T.THATCH[3])
        T.px(img, lx - 7 + i * 2, loft_y + loft_h - 1, T.THATCH[2])
    T.rect(img, lx + 11, roof_h - 9, 4, 12, T.WOOD[1])          # hoist
    T.rect(img, lx + 9, roof_h - 12, 14, 4, T.WOOD[2])
    T.hline(img, lx + 9, lx + 22, roof_h - 12, T.WOOD[4])
    T.hline(img, lx + 9, lx + 22, roof_h - 9, T.WOOD[0])
    # three arched stalls; the middle one open with a horse in the dark
    sy = loft_y + loft_h + 6
    sh = ground - sy
    for i in range(3):
        cxx = bx + 17 + i * ((bw_ - 34) // 2)
        stall_door(img, cxx, sy, 21, sh, open_=(i == 1))
        if i == 1:
            T.rect(img, cxx - 8, ground - 17, 16, 12, T.WOOD[1])
            T.rect(img, cxx + 1, ground - 25, 8, 10, T.WOOD[1])
            T.rect(img, cxx + 5, ground - 26, 6, 4, T.WOOD[2])
            T.px(img, cxx + 9, ground - 24, T.C_BLACK)
            T.rect(img, cxx - 6, ground - 6, 3, 6, T.WOOD[0])
            T.rect(img, cxx + 3, ground - 6, 3, 6, T.WOOD[0])
            for k in range(5):
                T.px(img, cxx + 2 + k, ground - 27 - k // 2, T.WOOD[3])
    T.rect(img, bx + 1, ground - 10, 13, 10, T.THATCH[2])       # hay bale
    T.hline(img, bx + 1, bx + 13, ground - 10, T.THATCH[4])
    T.hline(img, bx + 1, bx + 13, ground - 5, T.THATCH[1])
    T.hline(img, bx + 1, bx + 13, ground - 1, T.THATCH[1])
    barrel(img, bx + bw_ - 10, ground - 10)
    T.outline(img)
    return img


def hoh_garden_pavilion():
    W, H = 72, 80
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 28)
    ground = H - 6
    cx = W // 2
    hedge(img, 2, ground - 5, W - 4, 8, seed=341)
    plinth(img, 6, ground - 6, W - 12, 6, T.MARBLE, seed=342)
    steps(img, cx, ground, 22, 2, T.MARBLE)
    colonnade(img, 10, 26, W - 20, ground - 32, 4, T.MARBLE, arched=True,
              seed=343)
    entablature(img, 8, 20, W - 16, 6, T.MARBLE)
    scallop(img, 2, 0, W - 4, 22, T.ROOF_GREEN, ridge_frac=0.24, seed=344,
            gold=True, finial=True)
    T.shade_band(img, 10, 26, W - 20, 3, strength=2)
    topiary(img, 10, ground + 1, 5, seed=345)
    topiary(img, W - 11, ground + 1, 5, seed=346)
    # a stone bench inside the shade
    T.rect(img, cx - 9, ground - 16, 19, 3, T.MARBLE[3])
    T.hline(img, cx - 9, cx + 9, ground - 16, T.MARBLE[4])
    T.rect(img, cx - 8, ground - 13, 3, 6, T.MARBLE[2])
    T.rect(img, cx + 6, ground - 13, 3, 6, T.MARBLE[2])
    T.outline(img)
    return img


def hoh_noble_chapel():
    W, H = 84, 120
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 32)
    ground = H - 5
    cx = W // 2
    bx, bw_ = 14, W - 28
    body_top = 44
    ashlar(img, bx, body_top, bw_, ground - body_top, T.STONE_GREY, seed=351,
           bw=8, bh=5, quoins=True)
    plinth(img, bx - 2, ground, bw_ + 4, 5, T.MARBLE, seed=352)
    gable(img, bx - 5, 18, bw_ + 10, 27, T.ROOF_SLATE, seed=353)
    T.hline(img, bx - 6, bx + bw_ + 5, 45, T.ROOF_SLATE[0])
    T.shade_band(img, bx, body_top, bw_, 3, strength=2)
    round_window(img, cx, body_top + 15, 9, T.MARBLE)
    for sx in (bx + 7, bx + bw_ - 8):
        arch_window(img, sx, body_top + 32, 4, 20, T.MARBLE, lit=True)
    stone_door(img, cx, ground - 28, 19, 28, T.STONE_GREY)
    steps(img, cx, ground, 25, 2, T.MARBLE)
    # bell spire on the left shoulder
    sx = bx + 4
    ashlar(img, sx - 8, 26, 15, body_top - 22, T.STONE_GREY, seed=354, bw=6,
           bh=4, quoins=True)
    cone_roof(img, sx - 1, 2, 25, 9, T.ROOF_SLATE, eave=2, seed=355)
    T.rect(img, sx - 5, 30, 9, 10, INK)
    T.rect(img, sx - 3, 32, 5, 6, T.GOLD[2])
    T.hline(img, sx - 3, sx + 1, 32, T.GOLD[4])
    T.outline(img)
    return img


def hoh_academy():
    W, H = 116, 116
    img = stone_hall(W, H, wall=T.STONE_GREY, roof=T.ROOF_SLATE, seed=361,
                     roof_frac=0.30, ridge_frac=0.5, inset=8, plinth_h=5,
                     win_r=4, win_h=18, win_cols=5, gold=False, quoins=True,
                     door_w=19, door_h=26, chimneys=2, dormers=2)
    roof_h = int(H * 0.30)
    # central clock / astral dial over the door
    cx = W // 2
    dy = roof_h + 16
    round_window(img, cx, dy, 10, T.MARBLE, tracery=False)
    for j in range(-9, 10):
        half = int(round(math.sqrt(max(0.0, 81 - j * j))))
        T.hline(img, cx - half, cx + half, dy + j, T.MARBLE[3])
    for j in range(-7, 8):
        half = int(round(math.sqrt(max(0.0, 49 - j * j))))
        T.hline(img, cx - half, cx + half, dy + j, T.STONE_DARK[2])
    for ang in range(0, 360, 30):
        rad = math.radians(ang)
        T.px(img, int(cx + 6 * math.sin(rad)), int(dy - 6 * math.cos(rad)),
             T.GOLD[3])
    T.vline(img, cx, dy - 5, dy, T.GOLD[4])
    for k in range(4):
        T.px(img, cx + k, dy + k // 2, T.GOLD[2])
    # a small observation turret
    corner_turret(img, W - 22, H - 4, 19, int(H * 0.90), T.STONE_GREY,
                  T.ROOF_BLUE, seed=362, gold=True)
    house_banner(img, 12, roof_h + 4, 13, 22, DRACHENSTEIN)
    T.outline(img)
    return img


def hoh_guardhouse():
    W, H = 68, 84
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 26)
    ground = H - 5
    bx, bw_ = 6, W - 12
    top = 20
    merlons(img, bx, top - 9, bw_, 9, T.STONE_GREY, period=8, mw=5, phase=2)
    crenel_floor(img, bx, top, bw_, T.STONE_GREY, period=8, mw=5, phase=2)
    walk_top(img, bx + 1, top + 1, bw_ - 2, 6, lighter(T.STONE_GREY),
             slab=8, row_h=5)
    T.hline(img, bx, bx + bw_ - 1, top + 7, T.MARBLE[4])
    T.hline(img, bx, bx + bw_ - 1, top + 8, T.STONE_GREY[0])
    body = top + 9
    ashlar(img, bx, body, bw_, ground - body, T.STONE_GREY, seed=371, bw=8,
           bh=5, quoins=True)
    corbels(img, bx + 2, bx + bw_ - 2, body, T.STONE_GREY, step=4)
    T.shade_band(img, bx, body, bw_, 3, strength=2)
    plinth(img, bx - 1, ground, bw_ + 2, 5, T.MARBLE, seed=372)
    stone_door(img, W // 2, ground - 26, 17, 26, T.STONE_GREY)
    steps(img, W // 2, ground, 23, 2, T.MARBLE)
    for sx in (bx + 8, bx + bw_ - 9):
        arch_window(img, sx, body + 8, 3, 12, T.MARBLE, lit=(sx == bx + 8))
    lantern(img, W // 2 - 15, ground - 32)
    lantern(img, W // 2 + 11, ground - 32)
    house_banner(img, W // 2 - 6, body + 4, 13, 20, FALKENRATH)
    T.outline(img)
    return img


def hoh_noble_gate():
    """Ornamental gate into a manor court — a noble-quarter street piece."""
    W, H = 80, 84
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 34)
    ground = H - 4
    cx = W // 2
    for px_ in (4, W - 20):                               # gate piers
        ashlar(img, px_, 18, 16, ground - 18, T.STONE_GREY, seed=381 + px_,
               bw=8, bh=5, quoins=True)
        plinth(img, px_ - 1, ground, 18, 4, T.MARBLE, seed=382)
        T.rect(img, px_ - 1, 14, 18, 5, T.MARBLE[3])      # cap
        T.hline(img, px_ - 1, px_ + 16, 14, T.MARBLE[4])
        T.hline(img, px_ - 1, px_ + 16, 18, T.MARBLE[1])
        topiary(img, px_ + 8, 13, 5, seed=px_)
    # wrought iron gate leaves between the piers
    T.rect(img, 20, 30, W - 40, ground - 30, INK)
    for vx in range(21, W - 20, 5):
        T.vline(img, vx, 26, ground - 1, T.IRON[3])
        T.vline(img, vx + 1, 26, ground - 1, T.IRON[1])
        T.px(img, vx, 25, T.GOLD[3])
    for hy in (34, ground - 12):
        T.hline(img, 20, W - 21, hy, T.IRON[4])
        T.hline(img, 20, W - 21, hy + 1, T.IRON[2])
    T.vline(img, cx, 26, ground - 1, T.IRON[0])
    shield(img, cx, 36, FALKENRATH, 19, 22)
    T.outline(img)
    return img


# ---------------------------------------------------------------------------
# INNER RING — the palace ward: white marble, blue-and-gold roofs, gilding
# ---------------------------------------------------------------------------

def portico(img, cx, y, w, h, n=6, ramp=T.MARBLE, gold=True, ped_h=14,
            emblem=None, seed=0):
    """Columned front with an entablature and a pediment. Returns the y of
    the colonnade floor."""
    col_y = y + ped_h + 5
    colonnade(img, cx - w // 2 + 3, col_y, w - 6, h, n, ramp, gold=gold,
              arched=False, seed=seed)
    entablature(img, cx - w // 2, y + ped_h, w, 5, ramp, gold=gold)
    pediment(img, cx, y, w, ped_h, ramp, gold=gold, emblem=emblem)
    return col_y + h


def hoh_palace_center():
    """The imperial palace — three stepped masses rising to a gilded dome.

    Height hierarchy does the work: outer pavilions lowest, link galleries
    lower still (so the eye reads a valley), then the great central block,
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
        scallop(img, px_, 62, pw, 30, T.ROOF_BLUE, ridge_frac=0.34,
                seed=401 + pi, gold=True, finial=True)
        ashlar(img, px_ + 3, 92, pw - 6, ground - 92, T.MARBLE, seed=402 + pi,
               bw=9, bh=5, quoins=True)
        T.shade_band(img, px_ + 3, 92, pw - 6, 3, strength=2)
        string_course(img, px_ + 3, 128, pw - 6, T.MARBLE)
        arch_window(img, px_ + pw // 2, 100, 5, 22, T.MARBLE, lit=True)
        arch_window(img, px_ + pw // 2, 136, 5, 22, T.MARBLE)
        plinth(img, px_ + 1, ground, pw - 2, 10, T.MARBLE, seed=403 + pi)
        house_banner(img, px_ + pw // 2 - 7, 96, 15, 28,
                     FALKENRATH if pi == 0 else DRACHENSTEIN)
        pennant(img, px_ + pw // 2, 44, 16, ramp=T.GOLD,
                side=1 if pi == 0 else -1)

    # ---- link galleries (the low valley between the masses) --------------
    for li, lx in enumerate((34, W - 52)):
        lw = 18
        scallop(img, lx - 3, 88, lw + 6, 24, T.ROOF_BLUE, ridge_frac=0.4,
                seed=404 + li, gold=True)
        ashlar(img, lx, 112, lw, ground - 112, T.MARBLE, seed=405 + li,
               bw=9, bh=5)
        T.shade_band(img, lx, 112, lw, 3, strength=2)
        gold_band(img, lx, 118, lw, 2)
        arch_passage(img, lx + lw // 2, ground - 44, 6, 45, T.MARBLE,
                     gold=True, seed=406 + li)
        plinth(img, lx - 1, ground, lw + 2, 10, T.MARBLE, seed=406 + li)

    # ---- central block ---------------------------------------------------
    bx, bw_ = 52, W - 104
    body_y = 72
    ashlar(img, bx, body_y, bw_, ground - body_y, T.MARBLE, seed=411, bw=9,
           bh=5, quoins=True)
    plinth(img, bx - 3, ground, bw_ + 6, 10, T.MARBLE, seed=412)
    entablature(img, bx - 2, 64, bw_ + 4, 8, T.MARBLE, gold=True)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    balustrade(img, bx, 56, 26, 8, T.MARBLE, gold=True)
    balustrade(img, bx + bw_ - 26, 56, 26, 8, T.MARBLE, gold=True)
    for sx in (61, W - 62):                               # flank lights
        arch_window(img, sx, 82, 3, 18, T.MARBLE, lit=True)
        arch_window(img, sx, 112, 3, 18, T.MARBLE)

    # ---- drum + great dome ----------------------------------------------
    ashlar(img, 76, 38, 40, 26, T.MARBLE, seed=413, bw=8, bh=5)
    T.shade_band(img, 76, 38, 40, 2, strength=2)
    entablature(img, 73, 58, 46, 7, T.MARBLE, gold=True)
    for i in range(3):
        arch_window(img, 84 + i * 12, 42, 3, 13, T.MARBLE, lit=True,
                    sill=False)
    dome(img, cx, 38, 24, 30, T.ROOF_BLUE, ribs=True, gold=True)

    # ---- the grand portico ----------------------------------------------
    p_x0, p_w = 62, 68
    col_y, col_b = 100, ground - 12
    ashlar(img, p_x0, col_y, p_w, col_b - col_y, T.MARBLE, seed=414, bw=9,
           bh=5)
    T.shade_band(img, p_x0, col_y, p_w, col_b - col_y, strength=2)
    T.shade_band(img, p_x0, col_y, p_w, 8, strength=2)
    stone_door(img, cx, col_b - 44, 23, 44, T.MARBLE, gold=True)
    for cxp in (p_x0 + 1, p_x0 + 13, p_x0 + p_w - 21, p_x0 + p_w - 9):
        column(img, cxp, col_y, 8, col_b - col_y, T.MARBLE, gold=True)
    entablature(img, p_x0 - 3, col_y - 8, p_w + 6, 8, T.MARBLE, gold=True)
    pediment(img, cx, col_y - 28, p_w + 10, 20, T.MARBLE, gold=True,
             emblem=CROWN)
    steps(img, cx, ground, 60, 5, T.MARBLE)
    statue(img, 26, ground + 1, 26, T.STONE_GREY)
    statue(img, W - 27, ground + 1, 26, T.STONE_GREY)
    lantern(img, p_x0 - 8, col_b - 30)
    lantern(img, p_x0 + p_w + 3, col_b - 30)
    T.outline(img)
    return img


def _palace_wing(seed, house, mirror=False):
    W, H = 116, 116
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 52)
    ground = H - 6
    bx, bw_ = 6, W - 12
    body_y = 44
    ashlar(img, bx, body_y, bw_, ground - body_y, T.MARBLE, seed=seed, bw=9,
           bh=5, quoins=True)
    plinth(img, bx - 2, ground, bw_ + 4, 6, T.MARBLE, seed=seed + 1)
    string_course(img, bx, body_y + 28, bw_, T.MARBLE)
    scallop(img, 0, 8, W, 38, T.ROOF_BLUE, ridge_frac=0.5, seed=seed + 2,
            gold=True, finial=True)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    for i in range(4):
        arch_window(img, bx + 13 + i * 24, body_y + 5, 4, 18, T.MARBLE,
                    lit=(i == 2))
    # arcaded ground floor
    colonnade(img, bx + 4, body_y + 34, bw_ - 8, ground - body_y - 34, 5,
              T.MARBLE, gold=True, arched=True, seed=seed + 3)
    entablature(img, bx + 2, body_y + 30, bw_ - 4, 5, T.MARBLE, gold=True)
    steps(img, W // 2, ground, 30, 2, T.MARBLE)
    house_banner(img, bx + 4, body_y + 3, 13, 24, house)
    corner_turret(img, W - 22 if not mirror else 3, ground + 5, 19, 108,
                  T.MARBLE, T.ROOF_BLUE, seed=seed + 4, gold=True)
    T.outline(img)
    return T.flip_h(img) if mirror else img


def hoh_palace_wing_l():
    return _palace_wing(421, FALKENRATH, mirror=False)


def hoh_palace_wing_r():
    return T.flip_h(_palace_wing(431, DRACHENSTEIN, mirror=False))


def hoh_throne_hall():
    """A single great hall: one giant order of gilded lights between marble
    pilasters, a crowned porch, and stair turrets at both ends."""
    W, H = 156, 148
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 72)
    ground = H - 8
    cx = W // 2
    bx, bw_ = 22, W - 44
    body_y = 48
    ashlar(img, bx, body_y, bw_, ground - body_y, T.MARBLE, seed=441, bw=9,
           bh=5)
    plinth(img, bx - 4, ground, bw_ + 8, 8, T.MARBLE, seed=442)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    scallop(img, 14, 8, W - 28, 42, T.ROOF_BLUE, ridge_frac=0.60, seed=443,
            gold=True)
    entablature(img, bx - 2, body_y, bw_ + 4, 7, T.MARBLE, gold=True)

    # five marble pilasters carrying the entablature, four bays between them
    bay = (bw_ - 6) / 4.0
    pil = [int(bx + i * bay) for i in range(5)]
    for pxx in pil:
        column(img, pxx, body_y + 5, 6, ground - body_y - 5, T.MARBLE,
               fluted=True, gold=True)
    # the two outer bays hold the hall's great lights
    for i in (0, 3):
        bx0 = pil[i] + 6
        bcx = int(bx0 + (bay - 6) / 2)
        arch_window(img, bcx, body_y + 16, 6, 54, T.MARBLE, lit=True)
        stamp(img, CROWN, bcx - len(CROWN[0]) // 2, body_y + 9, T.GOLD[3],
              shade=T.GOLD[1])
    # inner bays carry the houses' arms
    house_banner(img, int(pil[1] + bay / 2) - 1, body_y + 14, 15, 30,
                 FALKENRATH)
    house_banner(img, int(pil[2] + bay / 2) - 1, body_y + 14, 15, 30,
                 DRACHENSTEIN)

    # crowned porch projecting from the middle of the hall
    p_w = 58
    col_y, col_b = ground - 48, ground - 6
    ashlar(img, cx - p_w // 2, col_y, p_w, col_b - col_y, T.MARBLE, seed=444,
           bw=9, bh=5)
    T.shade_band(img, cx - p_w // 2, col_y, p_w, col_b - col_y, strength=2)
    stone_door(img, cx, col_b - 34, 27, 34, T.MARBLE, gold=True)
    for cxp in (cx - p_w // 2 + 1, cx - p_w // 2 + 11,
                cx + p_w // 2 - 17, cx + p_w // 2 - 7):
        column(img, cxp, col_y, 7, col_b - col_y, T.MARBLE, gold=True)
    entablature(img, cx - p_w // 2 - 3, col_y - 7, p_w + 6, 7, T.MARBLE,
                gold=True)
    pediment(img, cx, col_y - 25, p_w + 8, 18, T.MARBLE, gold=True,
             emblem=CROWN)
    steps(img, cx, ground, 50, 4, T.MARBLE)
    lantern(img, cx - p_w // 2 - 9, col_b - 26)
    lantern(img, cx + p_w // 2 + 4, col_b - 26)

    # stair turrets close the hall at both ends
    corner_turret(img, 2, ground + 5, 19, 132, T.MARBLE, T.ROOF_BLUE,
                  seed=445, gold=True)
    corner_turret(img, W - 21, ground + 5, 19, 132, T.MARBLE, T.ROOF_BLUE,
                  seed=446, gold=True)
    T.outline(img)
    return img


def hoh_cathedral():
    W, H = 132, 180
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 58)
    ground = H - 6
    cx = W // 2
    # ---- twin spires -----------------------------------------------------
    for tx in (10, W - 34):
        cone_roof(img, tx + 12, 4, 44, 12, T.ROOF_BLUE, gold=True, eave=2,
                  seed=451 + tx)
        ashlar(img, tx, 48, 24, ground - 48, T.MARBLE, seed=452 + tx, bw=8,
               bh=5, quoins=True)
        plinth(img, tx - 1, ground, 26, 6, T.MARBLE, seed=453)
        T.shade_band(img, tx, 48, 24, 3, strength=2)
        for k in range(3):
            arch_window(img, tx + 12, 56 + k * 30, 4, 20, T.MARBLE,
                        lit=(k == 0))
        gold_band(img, tx, 52, 24, 2)
    # ---- nave ------------------------------------------------------------
    bx, bw_ = 32, W - 64
    nave_y = 74
    ashlar(img, bx, nave_y, bw_, ground - nave_y, T.MARBLE, seed=454, bw=9,
           bh=5)
    plinth(img, bx - 2, ground, bw_ + 4, 6, T.MARBLE, seed=455)
    gable(img, bx - 6, 44, bw_ + 12, 32, T.ROOF_BLUE, seed=456, gold=True)
    T.hline(img, bx - 7, bx + bw_ + 6, 76, T.GOLD[2])
    T.shade_band(img, bx, nave_y, bw_, 3, strength=2)
    round_window(img, cx, nave_y + 20, 13, T.MARBLE)
    for k in range(-13, 14):                              # gilded rose frame
        half = int(round(math.sqrt(max(0.0, 196 - k * k))))
        T.px(img, cx - half, nave_y + 20 + k, T.GOLD[2])
        T.px(img, cx + half, nave_y + 20 + k, T.GOLD[2])
    stone_door(img, cx, ground - 44, 31, 44, T.MARBLE, gold=True)
    steps(img, cx, ground, 46, 3, T.MARBLE)
    statue(img, bx + 7, ground - 1, 22, T.STONE_GREY)
    statue(img, bx + bw_ - 8, ground - 1, 22, T.STONE_GREY)
    finial(img, cx, 42, T.GOLD, 9)
    T.outline(img)
    return img


def hoh_treasury():
    W, H = 88, 104
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 38)
    ground = H - 7
    cx = W // 2
    bx, bw_ = 8, W - 16
    body_y = 40
    ashlar(img, bx, body_y, bw_, ground - body_y, T.MARBLE, seed=461, bw=11,
           bh=6, quoins=True)
    plinth(img, bx - 2, ground, bw_ + 4, 7, T.MARBLE, seed=462)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    dome(img, cx, 40, 26, 30, T.GOLD, ribs=True, gold=False)
    gold_band(img, cx - 26, 38, 53, 3)
    # barred slit windows only — nothing gets in
    for sx in (bx + 10, bx + bw_ - 11):
        T.rect(img, sx - 4, body_y + 14, 9, 16, T.STONE_DARK[1])
        T.rect(img, sx - 3, body_y + 15, 7, 14, INK)
        for vx in range(sx - 2, sx + 3, 2):
            T.vline(img, vx, body_y + 15, body_y + 28, T.IRON[3])
        T.hline(img, sx - 3, sx + 3, body_y + 21, T.IRON[4])
    # iron-banded vault door
    T.rect(img, cx - 13, ground - 30, 27, 30, T.IRON[1])
    T.rect(img, cx - 11, ground - 28, 23, 28, T.IRON[2])
    for by in (ground - 24, ground - 14, ground - 5):
        T.hline(img, cx - 12, cx + 12, by, T.GOLD[2])
        T.hline(img, cx - 12, cx + 12, by - 1, T.GOLD[4])
    T.vline(img, cx, ground - 28, ground - 1, T.IRON[0])
    for k in (-4, 4):
        T.rect(img, cx + k - 1, ground - 17, 3, 3, T.GOLD[3])
    stamp(img, CROWN, cx - len(CROWN[0]) // 2, body_y + 4, T.GOLD[3],
          shade=T.GOLD[1])
    steps(img, cx, ground, 34, 3, T.MARBLE)
    T.outline(img)
    return img


def hoh_royal_stable():
    W, H = 108, 92
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 48)
    ground = H - 6
    bx, bw_ = 6, W - 12
    body_y = 40
    ashlar(img, bx, body_y, bw_, ground - body_y, T.MARBLE, seed=471, bw=9,
           bh=5, quoins=True)
    plinth(img, bx - 2, ground, bw_ + 4, 6, T.MARBLE, seed=472)
    scallop(img, 0, 4, W, 38, T.ROOF_BLUE, ridge_frac=0.56, seed=473,
            gold=True)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    # three arched stalls, the middle one open
    for i in range(3):
        cxx = bx + 18 + i * ((bw_ - 36) // 2)
        r = 12
        hs = arch_halfs(r, ground - body_y - 14)
        for j, half in enumerate(hs):
            T.hline(img, cxx - half - 2, cxx + half + 2, body_y + 14 + j,
                    T.MARBLE[3])
            T.hline(img, cxx - half, cxx + half, body_y + 14 + j,
                    INK if i == 1 else T.WOOD[1])
        if i != 1:
            for vx in range(cxx - r + 1, cxx + r, 4):
                for j, half in enumerate(hs):
                    if abs(vx - cxx) <= half - 1:
                        T.px(img, vx, body_y + 14 + j, T.WOOD[2])
                        T.px(img, vx + 1, body_y + 14 + j, T.WOOD[3])
            T.hline(img, cxx - r + 1, cxx + r - 1, body_y + 30, T.IRON[2])
            T.hline(img, cxx - r + 1, cxx + r - 1, body_y + 29, T.IRON[4])
        else:                                             # a horse in shadow
            T.rect(img, cxx - 7, ground - 18, 15, 12, T.WOOD[1])
            T.rect(img, cxx + 2, ground - 26, 7, 10, T.WOOD[1])
            T.rect(img, cxx + 6, ground - 27, 5, 4, T.WOOD[2])
            T.rect(img, cxx - 6, ground - 7, 3, 7, T.WOOD[0])
            T.rect(img, cxx + 3, ground - 7, 3, 7, T.WOOD[0])
        gold_band(img, cxx - r - 3, body_y + 10, 2 * r + 7, 2)
    stamp(img, CROWN, W // 2 - len(CROWN[0]) // 2, body_y + 2, T.GOLD[3],
          shade=T.GOLD[1])
    T.outline(img)
    return img


def hoh_court_house():
    W, H = 116, 112
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 52)
    ground = H - 8
    cx = W // 2
    bx, bw_ = 8, W - 16
    body_y = 42
    ashlar(img, bx, body_y, bw_, ground - body_y, T.MARBLE, seed=481, bw=9,
           bh=5, quoins=True)
    plinth(img, bx - 3, ground, bw_ + 6, 8, T.MARBLE, seed=482)
    scallop(img, 0, 6, W, 38, T.ROOF_BLUE, ridge_frac=0.58, seed=483,
            gold=True)
    T.shade_band(img, bx, body_y, bw_, 3, strength=2)
    for sx in (bx + 8, bx + bw_ - 9):
        arch_window(img, sx, body_y + 8, 4, 18, T.MARBLE, lit=True)
    portico(img, cx, ground - 62, 72, 42, n=6, ped_h=16, emblem=SWORDS,
            seed=484)
    stone_door(img, cx, ground - 30, 23, 30, T.MARBLE, gold=True)
    steps(img, cx, ground, 44, 4, T.MARBLE)
    lantern(img, cx - 34, ground - 30)
    lantern(img, cx + 30, ground - 30)
    T.outline(img)
    return img


def _colonnade_piece(seed, W, H, arched, corner=False):
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, W // 2 - 3)
    ground = H - 8
    top = 18
    col_y = top + 9
    colonnade(img, 3, col_y, W - 6, ground - col_y, 4 if not corner else 3,
              T.MARBLE, gold=True, arched=arched, seed=seed)
    entablature(img, 1, top, W - 2, 8, T.MARBLE, gold=True)
    balustrade(img, 0, top - 9, W, 9, T.MARBLE, gold=True)
    plinth(img, 1, ground, W - 2, 8, T.MARBLE, seed=seed + 1)
    steps(img, W // 2, ground, W - 16, 2, T.MARBLE)
    if corner:
        # an end pavilion closes the run: solid bay, blue-gold cap, statue
        ashlar(img, W - 28, top - 4, 26, ground - top + 4, T.MARBLE,
               seed=seed + 2, bw=9, bh=5, quoins=True)
        T.shade_band(img, W - 28, top - 4, 26, 3, strength=2)
        scallop(img, W - 32, top - 30, 32, 26, T.ROOF_BLUE, ridge_frac=0.34,
                seed=seed + 3, gold=True, finial=True)
        arch_window(img, W - 15, top + 6, 4, 20, T.MARBLE, lit=True)
        arch_window(img, W - 15, col_y + 20, 4, 22, T.MARBLE)
        plinth(img, W - 29, ground, 28, 8, T.MARBLE, seed=seed + 4)
        statue(img, 20, ground + 3, 22, T.STONE_GREY)
    else:
        for lx in (6, W - 11):
            lantern(img, lx, col_y + 6)
    T.outline(img)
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
    # canopy on four columns
    colonnade(img, 8, 34, W - 16, ground - 44, 4, T.MARBLE, gold=True,
              arched=True, seed=501)
    entablature(img, 6, 28, W - 12, 6, T.MARBLE, gold=True)
    dome(img, cx, 28, 26, 24, T.ROOF_BLUE, ribs=True, gold=True)
    # octagonal basin
    for j in range(8):
        inset = max(0, 3 - j) if j < 3 else 0
        T.hline(img, 12 + inset, W - 13 - inset, ground - 8 + j,
                T.MARBLE[2] if j % 3 else T.MARBLE[3])
    T.hline(img, 12, W - 13, ground - 8, T.MARBLE[4])
    T.rect(img, 15, ground - 7, W - 30, 4, T.WATER[2])
    for i in range(15, W - 15, 4):
        T.px(img, i, ground - 7, T.WATER[4])
        T.px(img, i + 2, ground - 6, T.WATER[3])
    plinth(img, 10, ground, W - 20, 8, T.MARBLE, seed=502)
    # tiered spout
    T.rect(img, cx - 3, ground - 26, 7, 20, T.MARBLE[3])
    T.rect(img, cx - 8, ground - 20, 17, 3, T.MARBLE[4])
    T.hline(img, cx - 8, cx + 8, ground - 20, T.MARBLE[4])
    T.hline(img, cx - 8, cx + 8, ground - 18, T.MARBLE[1])
    T.px(img, cx, ground - 28, T.GOLD[4])
    for j in range(6):                                    # falling water
        T.px(img, cx - 7 + j % 2, ground - 17 + j, T.WATER[4])
        T.px(img, cx + 7 - j % 2, ground - 17 + j, T.WATER[3])
    T.outline(img)
    return img


def hoh_royal_gate():
    W, H = 132, 128
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 2, 60)
    ground = H - 6
    cx = W // 2
    # ceremonial marble piers
    for px_ in (4, W - 34):
        ashlar(img, px_, 34, 30, ground - 34, T.MARBLE, seed=511 + px_, bw=9,
               bh=5, quoins=True)
        plinth(img, px_ - 2, ground, 34, 6, T.MARBLE, seed=512)
        entablature(img, px_ - 3, 26, 36, 8, T.MARBLE, gold=True)
        cone_roof(img, px_ + 15, 2, 25, 13, T.ROOF_BLUE, gold=True, eave=2,
                  seed=513 + px_)
        T.shade_band(img, px_, 34, 30, 3, strength=2)
        arch_window(img, px_ + 15, 44, 4, 18, T.MARBLE, lit=True)
    # the arch itself
    r = 24
    pa_h = H - 1 - (ground - 62)
    ay = H - 1 - pa_h
    ashlar(img, 30, 40, W - 60, ground - 40, T.MARBLE, seed=514, bw=9, bh=5)
    entablature(img, 28, 32, W - 56, 8, T.MARBLE, gold=True)
    arch_passage(img, cx, ay, r, pa_h, T.MARBLE, gold=True, seed=515)
    pediment(img, cx, 12, 68, 18, T.MARBLE, gold=True, emblem=CROWN)
    house_banner(img, cx - r - 20, 48, 15, 30, FALKENRATH)
    house_banner(img, cx + r + 6, 48, 15, 30, DRACHENSTEIN)
    statue(img, 19, ground - 1, 22, T.STONE_GREY)
    statue(img, W - 20, ground - 1, 22, T.STONE_GREY)
    T.outline(img)
    return img


def hoh_royal_monument():
    """Victory column: a fluted marble shaft on a stepped pedestal, carrying
    a gilded imperial eagle — reads at a glance as a monument, not a spike."""
    W, H = 64, 128
    img = T.canvas(W, H)
    T.drop_shadow(img, W // 2, H - 3, 26)
    ground = H - 6
    cx = W // 2
    steps(img, cx, ground - 8, 28, 4, T.MARBLE)
    ashlar(img, cx - 14, ground - 32, 29, 24, T.MARBLE, seed=521, bw=10, bh=6)
    T.hline(img, cx - 14, cx + 14, ground - 32, T.MARBLE[4])
    T.rect(img, cx - 16, ground - 36, 33, 4, T.MARBLE[3])   # cornice
    T.hline(img, cx - 16, cx + 16, ground - 36, T.MARBLE[4])
    T.hline(img, cx - 16, cx + 16, ground - 33, T.MARBLE[1])
    stamp(img, CROWN, cx - len(CROWN[0]) // 2, ground - 27, T.GOLD[3],
          shade=T.GOLD[1])
    # fluted shaft with a slight entasis
    shaft_top = 34
    for yy in range(shaft_top, ground - 36):
        t = (yy - shaft_top) / float(ground - 36 - shaft_top)
        half = int(round(5 + 2.0 * t))
        for xx in range(cx - half, cx + half + 1):
            rel = (xx - (cx - half)) / float(max(1, 2 * half))
            c = (T.MARBLE[4] if rel < 0.26 else T.MARBLE[3] if rel < 0.5
                 else T.MARBLE[2] if rel < 0.78 else T.MARBLE[1])
            T.px(img, xx, yy, c)
        for fx in range(cx - half + 2, cx + half - 1, 3):   # flutes
            T.px(img, fx, yy, T.MARBLE[1])
    T.rect(img, cx - 9, shaft_top - 5, 19, 5, T.MARBLE[3])  # capital
    T.hline(img, cx - 9, cx + 9, shaft_top - 5, T.MARBLE[4])
    T.hline(img, cx - 9, cx + 9, shaft_top - 1, T.MARBLE[1])
    gold_band(img, cx - 9, shaft_top - 3, 19, 2)
    T.rect(img, cx - 6, shaft_top - 10, 13, 5, T.MARBLE[2])
    T.hline(img, cx - 6, cx + 6, shaft_top - 10, T.MARBLE[4])
    stamp(img, FALCON, cx - len(FALCON[0]) // 2, shaft_top - 22, T.GOLD[3],
          shade=T.GOLD[1])
    T.outline(img)
    return img


# ---------------------------------------------------------------------------

JOBS = [
    # (function, filename, ring, kind)
    (hoh_commons_house_a, "hoh_commons_house_a.png", "commons",
     "timber-and-cobble commons house, red shingle roof"),
    (hoh_commons_house_b, "hoh_commons_house_b.png", "commons",
     "slate-roofed commons house with a lean-to store shed"),
    (hoh_commons_house_c, "hoh_commons_house_c.png", "commons",
     "wide commons house, dormer and twin chimneys"),
    (hoh_commons_house_d, "hoh_commons_house_d.png", "commons",
     "thatched commons cottage with a lean-to shed"),
    (hoh_commons_house_e, "hoh_commons_house_e.png", "commons",
     "brick-and-plank commons house, green roof"),
    (hoh_commons_house_f, "hoh_commons_house_f.png", "commons",
     "tall commons house, two dormers and twin chimneys"),
    (hoh_commons_shop_a, "hoh_commons_shop_a.png", "commons",
     "commons shopfront with awning and hanging sign"),
    (hoh_commons_shop_b, "hoh_commons_shop_b.png", "commons",
     "brick commons shop, striped awning"),
    (hoh_commons_shop_c, "hoh_commons_shop_c.png", "commons",
     "corner commons shop with a store shed"),
    (hoh_commons_inn, "hoh_commons_inn.png", "commons",
     "commons inn: four upper lights, sign, lantern, house banner"),
    (hoh_commons_smithy, "hoh_commons_smithy.png", "commons",
     "smithy with an open forge bay, hearth glow and anvil"),
    (hoh_market_hall, "hoh_market_hall.png", "commons",
     "market hall: open stone arcade under a timber hall and bell cupola"),
    (hoh_market_stall_a, "hoh_market_stall_a.png", "commons",
     "market stall, red-striped awning and crates"),
    (hoh_market_stall_b, "hoh_market_stall_b.png", "commons",
     "market stall, blue-striped awning and hanging wares"),
    (hoh_commons_well, "hoh_commons_well.png", "commons",
     "public well with a shingled canopy and windlass"),
    (hoh_granary, "hoh_granary.png", "commons",
     "granary with hoist beam, loading door and vent slits"),

    (hoh_wall_outer, "hoh_wall_outer.png", "wall",
     "outer ring curtain wall, tileable horizontally"),
    (hoh_wall_middle, "hoh_wall_middle.png", "wall",
     "middle ring ashlar curtain wall, tileable horizontally"),
    (hoh_wall_inner, "hoh_wall_inner.png", "wall",
     "inner ring marble curtain wall with gilding, tileable horizontally"),
    (hoh_tower_outer, "hoh_tower_outer.png", "wall",
     "outer ring round fieldstone wall tower"),
    (hoh_tower_middle, "hoh_tower_middle.png", "wall",
     "middle ring ashlar tower, slate cone and Drachenstein banner"),
    (hoh_tower_inner, "hoh_tower_inner.png", "wall",
     "inner ring marble tower, blue-gold spire and statue niche"),
    (hoh_gate_outer, "hoh_gate_outer.png", "wall",
     "outer ring gatehouse, twin towers and portcullis passage"),
    (hoh_gate_middle, "hoh_gate_middle.png", "wall",
     "middle ring gatehouse, coned towers and both houses' banners"),
    (hoh_gate_inner, "hoh_gate_inner.png", "wall",
     "inner ring gatehouse: marble, gilding, statues, imperial crest"),

    (hoh_manor_a, "hoh_manor_a.png", "noble",
     "noble manor with garden hedges"),
    (hoh_manor_b, "hoh_manor_b.png", "noble",
     "noble manor with a corner turret and dormers"),
    (hoh_manor_c, "hoh_manor_c.png", "noble",
     "older fieldstone manor, green roof"),
    (hoh_manor_d, "hoh_manor_d.png", "noble",
     "great manor: two turrets and flanking statues"),
    (hoh_falkenrath_manor, "hoh_falkenrath_manor.png", "noble",
     "House von Falkenrath seat: crimson-and-gold, falcon arms"),
    (hoh_drachenstein_manor, "hoh_drachenstein_manor.png", "noble",
     "House von Drachenstein seat: deep blue and silver, dragon arms"),
    (hoh_barracks, "hoh_barracks.png", "noble",
     "city barracks: crenellated ashlar block with arms racks"),
    (hoh_stable, "hoh_stable.png", "noble",
     "noble stable with hay loft and three stalls"),
    (hoh_garden_pavilion, "hoh_garden_pavilion.png", "noble",
     "garden pavilion: arcaded marble with a green gilded roof"),
    (hoh_noble_chapel, "hoh_noble_chapel.png", "noble",
     "noble chapel with rose window and bell spire"),
    (hoh_academy, "hoh_academy.png", "noble",
     "imperial academy with an astral dial and observation turret"),
    (hoh_guardhouse, "hoh_guardhouse.png", "noble",
     "quarter guardhouse, battlemented with lanterns"),
    (hoh_noble_gate, "hoh_noble_gate.png", "noble",
     "manor court gate: stone piers and a wrought-iron leaf"),

    (hoh_palace_center, "hoh_palace_center.png", "palace",
     "the imperial palace: gilded dome, grand portico, blue-gold wings"),
    (hoh_palace_wing_l, "hoh_palace_wing_l.png", "palace",
     "palace west wing, arcaded, Falkenrath banner"),
    (hoh_palace_wing_r, "hoh_palace_wing_r.png", "palace",
     "palace east wing, arcaded, Drachenstein banner"),
    (hoh_throne_hall, "hoh_throne_hall.png", "palace",
     "throne hall: forty-foot lights and a crowned portal"),
    (hoh_cathedral, "hoh_cathedral.png", "palace",
     "imperial cathedral: twin gilded spires and a rose window"),
    (hoh_treasury, "hoh_treasury.png", "palace",
     "treasury: gold dome, barred slits, iron-banded vault door"),
    (hoh_royal_stable, "hoh_royal_stable.png", "palace",
     "royal stable: three arched stalls under a blue-gold roof"),
    (hoh_court_house, "hoh_court_house.png", "palace",
     "succession court house with a columned portico"),
    (hoh_colonnade_a, "hoh_colonnade_a.png", "palace",
     "palace ward arcade, arched bay"),
    (hoh_colonnade_b, "hoh_colonnade_b.png", "palace",
     "palace ward colonnade with an end pavilion"),
    (hoh_fountain_house, "hoh_fountain_house.png", "palace",
     "domed fountain house over an octagonal basin"),
    (hoh_royal_gate, "hoh_royal_gate.png", "palace",
     "royal gate into the palace ward, crowned pediment"),
    (hoh_royal_monument, "hoh_royal_monument.png", "palace",
     "gilded imperial obelisk on a stepped plinth"),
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
