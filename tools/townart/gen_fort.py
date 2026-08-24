#!/usr/bin/env python3
"""Fortress building set (CONTRACTS.md section 2a) + burnt variants.

Writes into art/Towns/generated/:
  fort_keep.png    128x136   stone keep, battlements, arrow slits, red banners
  fort_gate.png     96x80    gatehouse with raised portcullis over a dark arch
  fort_wall_h.png   32x48    horizontally tileable wall segment
  fort_wall_v.png   32x64    vertically tileable wall segment
  fort_tower.png    48x88    corner tower with battlements
plus <name>_burnt.png for each, same sizes.

Cool grey stone (STONE family) with STONE_BLUE accents. Deterministic.
Optional: --preview <dir> also writes a 4x contact sheet for eyeballing.
"""

from __future__ import annotations

import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from common import (
    BLACK, STONE, STONE_LIGHT, STONE_DARK, STONE_BLUE, STONE_BLUE_DARK,
    CLOTH_RED, CLOTH_RED_DARK, GOLD, GOLD_LIGHT, GOLD_DARK,
    WOOD, WOOD_DARK, STEEL, STEEL_DARK, CHAR_BLACK, PATH_BROWN, PATH_DARK,
    canvas, px, rect, hline, vline, outline, drop_shadow, paste,
)


# ---------------------------------------------------------------------------
# Private helpers (this file only — common.py stays untouched)
# ---------------------------------------------------------------------------

def _bricks(img, x, y, w, h, brick_w=8, brick_h=4, base=STONE,
            light=STONE_LIGHT, dark=STONE_DARK, accent=STONE_BLUE,
            seed=1, accent_chance=0.07, light_chance=0.12, fleck=0.03):
    """Coursed stone bricks. Seam pattern wraps every brick_w px so a region
    spanning the full canvas width tiles horizontally."""
    rect(img, x, y, w, h, base)
    rng = random.Random(seed)
    row = 0
    yy = y
    while yy < y + h:
        hline(img, x, x + w - 1, yy, dark)
        off = (brick_w // 2) if row % 2 else 0
        sx = x - brick_w + off
        while sx < x + w:
            if sx >= x:
                vline(img, sx, yy + 1, min(yy + brick_h - 1, y + h - 1), dark)
            bx0 = max(sx + 1, x)
            bx1 = min(sx + brick_w, x + w)      # exclusive
            by0 = yy + 1
            by1 = min(yy + brick_h, y + h)      # exclusive
            if bx1 > bx0 and by1 > by0:
                r = rng.random()
                if r < accent_chance:
                    rect(img, bx0, by0, bx1 - bx0, by1 - by0, accent)
                elif r < accent_chance + light_chance:
                    rect(img, bx0, by0, bx1 - bx0, by1 - by0, light)
            sx += brick_w
        yy += brick_h
        row += 1
    for _ in range(int(w * h * fleck)):
        fx = x + rng.randrange(int(w))
        fy = y + rng.randrange(int(h))
        cur = img.getpixel((fx, fy))
        if cur[:3] == base[:3]:
            img.putpixel((fx, fy), light if rng.random() < 0.5 else dark)


def _battlement_h(img, x, y, w, unit=8, merlon=5, top_h=3, face_h=5, phase=0,
                  top=STONE_LIGHT, face=STONE, edge=STONE_DARK,
                  notch=STONE_BLUE_DARK):
    """Horizontal battlement band: raised merlons (light top + stone face)
    separated by crenel notches. notch=None leaves the crenels transparent
    (sky shows through; outline() will frame the teeth).
    Band height = top_h + face_h."""
    h = top_h + face_h
    for xx in range(int(x), int(x + w)):
        pos = (xx - int(x) + phase) % unit
        if pos < merlon:
            shaded = (pos == merlon - 1)
            vline(img, xx, y, y + top_h - 1, face if shaded else top)
            vline(img, xx, y + top_h, y + h - 2, edge if shaded else face)
            px(img, xx, y + h - 1, edge)
        elif notch is not None:
            vline(img, xx, y, y + h - 1, notch)
            px(img, xx, y, edge)


def _sky_teeth_h(img, x, y, w, h, unit=8, tooth=5):
    """Crenellation teeth against open sky for HORIZONTALLY TILEABLE pieces.
    Tooth side outlines are baked as black columns so the pattern is
    identical at tile seams (outline() alone would treat edge gaps
    differently). Gap columns stay transparent."""
    for xx in range(int(x), int(x + w)):
        pos = (xx - int(x)) % unit
        if pos == 0 or pos == tooth - 1:
            vline(img, xx, y, y + h - 1, BLACK)
        elif pos < tooth - 1:
            top_rows = max(2, h // 3)
            vline(img, xx, y, y + top_rows - 1, STONE_LIGHT)
            vline(img, xx, y + top_rows, y + h - 2, STONE)
            px(img, xx, y + h - 1, STONE_DARK)


def _battlement_v(img, x, y, h, side, unit=8, merlon=5, top_w=3, face_w=4,
                  top=STONE_LIGHT, face=STONE, edge=STONE_DARK,
                  notch=STONE_BLUE_DARK):
    """Vertical battlement band for VERTICALLY TILEABLE north-south walls.
    side: left|right (outer = light merlon tops). Crenel gaps are open to
    the sky on the outer half, with baked black edges so tiling stays
    seamless; the inner half shows the shadowed parapet back."""
    bw = top_w + face_w
    for yy in range(int(y), int(y + h)):
        pos = (yy - int(y)) % unit
        if side == "left":
            ox0, ox1 = x, x + top_w - 1                # outer (sky) half
            ix0, ix1 = x + top_w, x + bw - 1           # inner half
        else:
            ox0, ox1 = x + face_w, x + bw - 1
            ix0, ix1 = x, x + face_w - 1
        if pos < merlon:
            shaded = (pos == merlon - 1)
            hline(img, ox0, ox1, yy, face if shaded else top)
            hline(img, ix0, ix1, yy, edge if shaded else face)
            px(img, ix1 if side == "left" else ix0, yy, edge)
        else:
            hline(img, ix0, ix1, yy, notch)
            if pos == merlon or pos == unit - 1:       # baked tooth edges
                hline(img, ox0, ox1, yy, BLACK)


def _corbel_band(img, x, y, w):
    """3-row machicolation overhang with support teeth."""
    rect(img, x, y, w, 3, STONE_BLUE_DARK)
    for cx_ in range(int(x) + 1, int(x + w) - 1, 4):
        rect(img, cx_, y, 2, 2, STONE_DARK)


def _crown(img, x, y, w, seed=5, unit=7, merlon=4):
    """Battlemented tower top seen from above-front, castellated against the
    sky. 16 rows tall: teeth(3) + roof(3) + merlon band(7) + corbels(3)."""
    for xx in range(int(x), int(x + w)):               # back teeth vs sky
        pos = (xx - int(x)) % unit
        if pos < merlon:
            px(img, xx, y, STONE_LIGHT)
            px(img, xx, y + 1, STONE_LIGHT)
            px(img, xx, y + 2, STONE)
    rect(img, x, y + 3, w, 3, STONE_BLUE_DARK)         # roof walkway
    rng = random.Random(seed)
    for _ in range(max(4, w // 3)):
        fx = x + rng.randrange(int(w))
        fy = y + 3 + rng.randrange(3)
        img.putpixel((fx, fy), STONE_BLUE)
    _battlement_h(img, x, y + 6, w, unit=unit, merlon=merlon,
                  top_h=2, face_h=5)
    _corbel_band(img, x, y + 13, w)


_DARKEN = {
    STONE[:3]: STONE_DARK,
    STONE_LIGHT[:3]: STONE,
    STONE_DARK[:3]: STONE_BLUE_DARK,
    STONE_BLUE[:3]: STONE_BLUE_DARK,
}


def _darken_region(img, x, y, w, h):
    """Cylindrical shading: shift stone colors one step darker."""
    for yy in range(int(y), int(y + h)):
        for xx in range(int(x), int(x + w)):
            c = img.getpixel((xx, yy))
            if c[3] == 255 and c[:3] in _DARKEN:
                img.putpixel((xx, yy), _DARKEN[c[:3]])


def _slit(img, x, y, h=9, cross=False):
    """Arrow slit, 2px wide, with lintel and sill."""
    hline(img, x - 1, x + 2, y - 1, STONE_DARK)
    vline(img, x, y, y + h - 1, BLACK)
    vline(img, x + 1, y, y + h - 1, STONE_BLUE_DARK)
    if cross:
        hline(img, x - 1, x + 2, y + 2, BLACK)
    hline(img, x - 1, x + 2, y + h, STONE_LIGHT)


def _accent_course(img, x, y, w, brick_w=8, off=0, h=3):
    """Decorative STONE_BLUE string course."""
    rect(img, x, y, w, h, STONE_BLUE)
    hline(img, x, x + w - 1, y, STONE_BLUE_DARK)
    hline(img, x, x + w - 1, y + h - 1, STONE_BLUE_DARK)
    for sx in range(int(x) + off, int(x + w), brick_w):
        vline(img, sx, y, y + h - 1, STONE_BLUE_DARK)


def _foundation(img, x, y, w, h):
    rect(img, x, y, w, h, STONE_DARK)
    hline(img, x, x + w - 1, y, STONE_BLUE_DARK)
    for sx in range(int(x) + 5, int(x + w), 10):
        vline(img, sx, y + 1, y + h - 1, STONE_BLUE_DARK)


def _hang_banner(img, x, y, w, h, tail=4, emblem="diamond"):
    """Hanging red wall banner with swallow tails and gold emblem."""
    hline(img, x - 1, x + w, y - 1, WOOD_DARK)
    px(img, x - 1, y - 1, GOLD)
    px(img, x + w, y - 1, GOLD)
    rect(img, x, y, w, h, CLOTH_RED)
    vline(img, x, y, y + h - 1, CLOTH_RED_DARK)
    vline(img, x + w - 1, y, y + h - 1, CLOTH_RED_DARK)
    hline(img, x + 1, x + w - 2, y, GOLD_DARK)
    tw = max(3, w // 3)
    rect(img, x, y + h, tw, tail, CLOTH_RED)
    rect(img, x + w - tw, y + h, tw, tail, CLOTH_RED)
    hline(img, x, x + tw - 1, y + h + tail - 1, CLOTH_RED_DARK)
    hline(img, x + w - tw, x + w - 1, y + h + tail - 1, CLOTH_RED_DARK)
    cx_, cy_ = x + w // 2, y + h // 2
    if emblem == "diamond":
        for dx, dy in ((0, -2), (-1, -1), (0, -1), (1, -1), (-2, 0), (-1, 0),
                       (1, 0), (2, 0), (-1, 1), (0, 1), (1, 1), (0, 2)):
            px(img, cx_ + dx, cy_ + dy, GOLD)
        px(img, cx_, cy_, GOLD_LIGHT)
    elif emblem == "dot":
        for dx, dy in ((0, -1), (-1, 0), (0, 0), (1, 0), (0, 1)):
            px(img, cx_ + dx, cy_ + dy, GOLD)


def _roof_flags(img, x, y, w, h, seed, dark_tile=STONE_BLUE_DARK,
                chip_from=STONE_DARK, chip_to=STONE):
    """Sparse flagstone tiles + light chips on a walkway surface."""
    rng = random.Random(seed)
    for _ in range(int(w * h * 0.02)):
        fx = x + rng.randrange(int(w) - 1)
        fy = y + rng.randrange(int(h) - 1)
        rect(img, fx, fy, 2, 2, dark_tile)
    for _ in range(int(w * h * 0.02)):
        fx = x + rng.randrange(int(w))
        fy = y + rng.randrange(int(h))
        if img.getpixel((fx, fy))[:3] == chip_from[:3]:
            img.putpixel((fx, fy), chip_to)


def _blue_roof(img, x, y, w, h, seed):
    """Dark blue keep-roof walkway with sparse blue flecks."""
    rect(img, x, y, w, h, STONE_BLUE_DARK)
    rng = random.Random(seed)
    for _ in range(int(w * h * 0.05)):
        fx = x + rng.randrange(int(w))
        fy = y + rng.randrange(int(h))
        img.putpixel((fx, fy), STONE_BLUE)
    for _ in range(int(w * h * 0.012)):
        fx = x + rng.randrange(int(w) - 1)
        fy = y + rng.randrange(int(h))
        hline(img, fx, fx + 1, fy, STONE_DARK)


# ---------------------------------------------------------------------------
# fort_wall_h — 32x48, tiles horizontally (all patterns have period 8 | 32)
# ---------------------------------------------------------------------------

def build_wall_h():
    img = canvas(32, 48)
    # back parapet vs sky (y=1..8), castellated silhouette
    _sky_teeth_h(img, 0, 1, 32, 8, unit=8, tooth=5)
    # walkway (y=9..19) with a flagstone grid that wraps every 8 px
    rect(img, 0, 9, 32, 11, STONE)
    hline(img, 0, 31, 9, STONE_DARK)
    hline(img, 0, 31, 14, STONE_DARK)
    for sx in (3, 11, 19, 27):
        vline(img, sx, 10, 13, STONE_DARK)
    for sx in (7, 15, 23, 31):
        vline(img, sx, 15, 18, STONE_DARK)
    rect(img, 5, 11, 2, 2, STONE_BLUE)
    rect(img, 17, 16, 2, 2, STONE_BLUE)
    rect(img, 25, 11, 2, 2, STONE_LIGHT)
    hline(img, 0, 31, 19, STONE_DARK)
    # front parapet (y=20..27), crenels show the shadowed walkway behind
    _battlement_h(img, 0, 20, 32, unit=8, merlon=5, top_h=3, face_h=5)
    # front face (y=28..44) + base courses
    _bricks(img, 0, 28, 32, 17, seed=11)
    rect(img, 0, 45, 32, 1, STONE_DARK)
    rect(img, 0, 46, 32, 1, STONE_BLUE_DARK)
    outline(img)
    return img


# ---------------------------------------------------------------------------
# fort_wall_v — 32x64, tiles vertically (patterns have period 8 | 64)
# ---------------------------------------------------------------------------

def build_wall_v():
    img = canvas(32, 64)
    _battlement_v(img, 1, 0, 64, "left")
    # walkway (x=8..23)
    rect(img, 8, 0, 16, 64, STONE)
    vline(img, 8, 0, 63, STONE_DARK)
    vline(img, 23, 0, 63, STONE_DARK)
    vline(img, 15, 0, 63, STONE_DARK)
    for yy in range(0, 64, 8):
        hline(img, 9, 22, yy, STONE_DARK)
    rect(img, 11, 3, 2, 2, STONE_BLUE)
    rect(img, 17, 13, 2, 2, STONE_LIGHT)
    rect(img, 12, 27, 2, 2, STONE_BLUE)
    rect(img, 18, 37, 2, 2, STONE_LIGHT)
    rect(img, 11, 51, 2, 2, STONE_BLUE)
    rect(img, 17, 59, 2, 2, STONE_BLUE)
    _battlement_v(img, 24, 0, 64, "right")
    outline(img)
    return img


# ---------------------------------------------------------------------------
# fort_tower — 48x88 corner tower
# ---------------------------------------------------------------------------

def build_tower():
    img = canvas(48, 88)
    _crown(img, 3, 1, 42, seed=21, unit=7, merlon=4)      # y=1..16
    _bricks(img, 7, 17, 34, 63, seed=22)                  # body y=17..79
    _accent_course(img, 7, 44, 34, off=3, h=4)
    _darken_region(img, 7, 17, 3, 63)
    _darken_region(img, 38, 17, 3, 63)
    _slit(img, 23, 28, 9, cross=True)
    _slit(img, 23, 58, 8)
    _foundation(img, 5, 80, 38, 4)                        # y=80..83
    outline(img)
    return img


# ---------------------------------------------------------------------------
# fort_gate — 96x80 gatehouse with raised portcullis
# ---------------------------------------------------------------------------

GATE_ARCH = {38: (44, 51), 39: (42, 53), 40: (40, 55), 41: (38, 57),
             42: (37, 58)}
for _y in range(43, 76):
    GATE_ARCH[_y] = (36, 59)


def _in_gate_arch(xx, yy):
    ext = GATE_ARCH.get(yy)
    return ext is not None and ext[0] <= xx <= ext[1]


def build_gate():
    img = canvas(96, 80)
    # central span, castellated against the sky
    _battlement_h(img, 18, 12, 60, unit=8, merlon=4, top_h=2, face_h=5,
                  notch=None)
    rect(img, 18, 19, 60, 6, STONE_DARK)                  # walkway y=19..24
    hline(img, 18, 77, 19, STONE_BLUE_DARK)
    _roof_flags(img, 19, 20, 58, 5, seed=36)
    _bricks(img, 18, 25, 60, 51, seed=31)                 # face y=25..75
    _accent_course(img, 18, 29, 60, off=2)
    _foundation(img, 18, 71, 60, 5)
    # arch: voussoir cap + ring (drawn light, interior carved after)
    hline(img, 44, 51, 36, STONE_LIGHT)
    hline(img, 44, 51, 37, STONE_LIGHT)
    hline(img, 42, 43, 37, STONE_LIGHT)
    hline(img, 52, 53, 37, STONE_LIGHT)
    for yy, (x0, x1) in list(GATE_ARCH.items())[:5]:
        rect(img, x0 - 2, yy, (x1 + 2) - (x0 - 2) + 1, 1, STONE_LIGHT)
    for jx in (34, 60):                                   # jamb stones
        rect(img, jx, 43, 2, 33, STONE_LIGHT)
        for yy in range(43, 76, 6):
            hline(img, jx, jx + 1, yy, STONE)
    # dark passage interior
    for yy, (x0, x1) in GATE_ARCH.items():
        for xx in range(x0, x1 + 1):
            if yy >= 73:
                c = PATH_BROWN if (xx + yy) % 3 == 0 else PATH_DARK
            elif yy >= 50:
                c = CHAR_BLACK
            else:
                c = BLACK
            img.putpixel((xx, yy), c)
    # keystone
    rect(img, 46, 35, 4, 4, STONE_BLUE)
    hline(img, 46, 49, 35, STONE_BLUE_DARK)
    # raised portcullis (steel grid across the top of the opening)
    for bx in range(38, 59, 3):
        for yy in range(38, 49):
            if _in_gate_arch(bx, yy):
                img.putpixel((bx, yy), STEEL_DARK)
        if _in_gate_arch(bx, 49):
            img.putpixel((bx, 49), STEEL_DARK)            # pointed tips
    for hy, c in ((40, STEEL), (44, STEEL_DARK), (48, STEEL_DARK)):
        for xx in range(37, 59):
            if _in_gate_arch(xx, hy):
                img.putpixel((xx, hy), c)
    # small banners flanking the arch
    _hang_banner(img, 26, 28, 6, 11, tail=3, emblem="dot")
    _hang_banner(img, 64, 28, 6, 11, tail=3, emblem="dot")
    # flanking towers (drawn last, in front)
    _crown(img, 1, 1, 22, seed=32, unit=6, merlon=4)
    _bricks(img, 3, 17, 18, 59, seed=33)                  # y=17..75
    _darken_region(img, 3, 17, 2, 59)
    _darken_region(img, 19, 17, 2, 59)
    _slit(img, 11, 30, 8, cross=True)
    _slit(img, 11, 52, 7)
    _foundation(img, 2, 71, 20, 5)
    _crown(img, 73, 1, 22, seed=34, unit=6, merlon=4)
    _bricks(img, 75, 17, 18, 59, seed=35)
    _darken_region(img, 75, 17, 2, 59)
    _darken_region(img, 91, 17, 2, 59)
    _slit(img, 83, 30, 8, cross=True)
    _slit(img, 83, 52, 7)
    _foundation(img, 74, 71, 20, 5)
    outline(img)
    return img


# ---------------------------------------------------------------------------
# fort_keep — 128x136 stone keep
# ---------------------------------------------------------------------------

KEEP_DOOR = {100: (60, 67), 101: (58, 69), 102: (56, 71), 103: (55, 72),
             104: (54, 73)}
for _y in range(105, 130):
    KEEP_DOOR[_y] = (54, 73)


def build_keep():
    img = canvas(128, 136)
    # ---- main block top, crown-style: teeth -> roof -> merlons -> corbels
    for xx in range(13, 115):                             # back teeth y=20..21
        if (xx - 13) % 8 < 5:
            px(img, xx, 20, STONE_LIGHT)
            px(img, xx, 21, STONE)
    _blue_roof(img, 13, 22, 102, 10, seed=47)             # roof y=22..31
    _battlement_h(img, 13, 32, 102, unit=8, merlon=5, top_h=2, face_h=5)
    _corbel_band(img, 13, 39, 102)                        # y=39..41
    # ---- face y=42..129
    _bricks(img, 13, 42, 102, 88, seed=41)
    _accent_course(img, 13, 43, 102, off=4)
    _accent_course(img, 13, 92, 102, off=0)
    _foundation(img, 13, 124, 102, 6)
    # ---- central turret on the roof, carrying the flag
    _crown(img, 46, 10, 36, seed=48, unit=6, merlon=4)    # y=10..25
    vline(img, 63, 2, 13, STEEL_DARK)                     # flag pole
    px(img, 63, 1, GOLD)
    rect(img, 64, 2, 14, 7, CLOTH_RED)                    # flag y=2..8
    hline(img, 64, 77, 8, CLOTH_RED_DARK)
    vline(img, 64, 2, 8, CLOTH_RED_DARK)
    for exx, eyy in ((77, 4), (77, 5), (77, 6), (76, 5)):  # swallowtail
        img.putpixel((exx, eyy), (0, 0, 0, 0))
    for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
        px(img, 68 + dx, 5 + dy, GOLD)
    px(img, 68, 5, GOLD_LIGHT)
    # ---- arched double door with voussoir frame
    hline(img, 60, 67, 98, STONE_LIGHT)
    hline(img, 58, 69, 99, STONE_LIGHT)
    for yy, (x0, x1) in list(KEEP_DOOR.items())[:5]:
        rect(img, x0 - 2, yy, (x1 + 2) - (x0 - 2) + 1, 1, STONE_LIGHT)
    for jx in (52, 74):
        rect(img, jx, 105, 2, 25, STONE_LIGHT)
        for yy in range(105, 130, 6):
            hline(img, jx, jx + 1, yy, STONE)
    door_top = {}
    for yy in sorted(KEEP_DOOR):
        x0, x1 = KEEP_DOOR[yy]
        for xx in range(x0, x1 + 1):
            door_top.setdefault(xx, yy)
    for xx, ty in door_top.items():                       # door wood
        for yy in range(ty, 130):
            img.putpixel((xx, yy), WOOD_DARK)
    for pxx in (56, 59, 66, 69, 72):                      # planks
        vline(img, pxx, door_top[pxx], 129, WOOD)
    vline(img, 63, door_top[63], 129, BLACK)              # double-door seam
    for hx, hy in ((59, 110), (59, 120), (68, 110), (68, 120)):
        px(img, hx, hy, GOLD)
    px(img, 61, 115, GOLD_LIGHT)
    px(img, 66, 115, GOLD_LIGHT)
    rect(img, 62, 96, 4, 4, STONE_BLUE)                   # keystone
    hline(img, 62, 65, 96, STONE_BLUE_DARK)
    rect(img, 51, 127, 26, 3, STONE)                      # threshold step
    hline(img, 51, 76, 127, STONE_LIGHT)
    # ---- wall banners + arrow slits on the face
    _hang_banner(img, 36, 53, 9, 25, tail=4)
    _hang_banner(img, 83, 53, 9, 25, tail=4)
    _slit(img, 48, 55, 9, cross=True)
    _slit(img, 78, 55, 9, cross=True)
    _slit(img, 48, 82, 8)
    _slit(img, 78, 82, 8)
    # ---- corner towers (in front of the main block)
    _crown(img, 1, 14, 30, seed=43, unit=6, merlon=4)
    _bricks(img, 3, 30, 26, 100, seed=44)                 # y=30..129
    _accent_course(img, 3, 64, 26, off=1)
    _darken_region(img, 3, 30, 3, 100)
    _darken_region(img, 26, 30, 3, 100)
    _slit(img, 15, 46, 9, cross=True)
    _slit(img, 15, 78, 9)
    _slit(img, 15, 106, 7)
    _foundation(img, 2, 124, 28, 6)
    _crown(img, 97, 14, 30, seed=45, unit=6, merlon=4)
    _bricks(img, 99, 30, 26, 100, seed=46)
    _accent_course(img, 99, 64, 26, off=3)
    _darken_region(img, 99, 30, 3, 100)
    _darken_region(img, 122, 30, 3, 100)
    _slit(img, 111, 46, 9, cross=True)
    _slit(img, 111, 78, 9)
    _slit(img, 111, 106, 7)
    _foundation(img, 98, 124, 28, 6)
    outline(img)
    return img


# ---------------------------------------------------------------------------
# build + save
# ---------------------------------------------------------------------------

SPECS = [
    # (name, builder, size, shadow (cx, base_y, half_w) or None, burnt seed)
    ("fort_keep", build_keep, (128, 136), (64, 131, 57), 71),
    ("fort_gate", build_gate, (96, 80), (48, 77, 44), 72),
    ("fort_tower", build_tower, (48, 88), (24, 85, 21), 73),
    ("fort_wall_h", build_wall_h, (32, 48), None, 74),
    ("fort_wall_v", build_wall_v, (32, 64), None, 75),
]


def main():
    images = {}
    for name, builder, size, shadow, bseed in SPECS:
        base = builder()
        burnt = common.burnt_variant(base, seed=bseed)
        if shadow is not None:
            drop_shadow(base, *shadow)
            drop_shadow(burnt, *shadow)
        common.save(base, name + ".png", expect_size=size)
        common.save(burnt, name + "_burnt.png", expect_size=size)
        images[name] = base
        images[name + "_burnt"] = burnt

    if "--preview" in sys.argv:
        out_dir = sys.argv[sys.argv.index("--preview") + 1]
        _write_preview(images, out_dir)
    return 0


def _write_preview(images, out_dir):
    from PIL import Image
    sheet = Image.new("RGBA", (448, 420), (106, 106, 106, 255))
    for row, suffix in ((0, ""), (1, "_burnt")):
        oy = 8 + row * 204
        paste(sheet, images["fort_keep" + suffix], 8, oy)
        paste(sheet, images["fort_gate" + suffix], 144, oy)
        paste(sheet, images["fort_tower" + suffix], 248, oy)
        wh = images["fort_wall_h" + suffix]
        for i in range(3):                    # 3 adjacent: horiz tiling check
            paste(sheet, wh, 304 + i * 32, oy)
        wv = images["fort_wall_v" + suffix]
        for i in range(3):                    # 3 stacked: vert tiling check
            paste(sheet, wv, 408, oy + i * 64)
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, "fort_contact_sheet.png")
    common.preview_scale(sheet, 4).save(path)
    print(f"wrote {os.path.abspath(path)}")


if __name__ == "__main__":
    sys.exit(main())
