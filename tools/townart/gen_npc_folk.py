#!/usr/bin/env python3
"""Commoner and trades NPC sheets, plus the shared NPC toolkit.

Technique
---------
The Mystic Woods player sheet (art/mystic_woods_free_2/sprites/characters/
player.png) is 288x480 = 6x10 cells of 48x48 drawn with exactly 14 opaque
colours plus one translucent contact shadow.  Every NPC here is that sheet
with those colours SUBSTITUTED, so the result keeps the original's
proportions, shading ramps and animation timing -- it is literally the player
style rather than an imitation of it.

The 14 source colours mean, in the artwork:

    C_TUNIC   (193,172,143)  face + hands   (the LIT skin tone)
    C_SKIN    (172,123,93)   shaded skin    (hairline, arms, neck)
    C_SKIN_DARK                deep skin
    C_HAIR / C_HAIR_DARK     hair mass ... AND the boots
    C_STEEL / C_STEEL_DARK   the shirt
    C_PANTS / _DARK / _DEEP  the trousers
    C_DARK                   eyes
    C_BONE                   sword blade      C_WHITE  slash arc

Because hair and boots share a colour, a pre-pass rewrites the boot pixels to
private sentinel colours so a blonde can still wear brown boots.  A second
sentinel channel covers the long hair that falls past the jaw: recolouring it
to cloth turns the player's long hair into a short-haired figure (shoulders)
or into a hanging cloak, which is the cheapest big silhouette change there is.

Identity on top of that comes from per-cell overlays anchored with a head
anchor table measured from the source, so headgear lands correctly on every
frame including the walk bob, the attack lunges and the death row.

Run: python3 gen_npc_folk.py        (gen_npc_martial.py / gen_npc_nobles.py
import this module for the toolkit; each is independently runnable.)
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import townstyle as T  # noqa: E402

CELL = T.CELL
SHEET_SIZE = (T.SHEET_W, T.SHEET_H)
FRAMES = T.FRAMES_PER_ROW
FACING = ["front", "side", "back", "front", "side", "back",
          "front", "side", "back", "death"]

# ---------------------------------------------------------------------------
# Source colour roles (see module docstring)
# ---------------------------------------------------------------------------

SRC_FACE = T.C_TUNIC          # lit skin
SRC_SKIN = T.C_SKIN           # mid skin
SRC_SKIN_DEEP = T.C_SKIN_DARK
SRC_HAIR = T.C_HAIR
SRC_HAIR_DARK = T.C_HAIR_DARK
SRC_SHIRT = T.C_STEEL
SRC_SHIRT_DARK = T.C_STEEL_DARK
SRC_PANTS = T.C_PANTS
SRC_PANTS_DARK = T.C_PANTS_DARK
SRC_PANTS_DEEP = T.C_PANTS_DEEP
SRC_EYE = T.C_DARK
SRC_BLADE = T.C_BONE
SRC_SLASH = T.C_WHITE

# Private sentinel channels carved out of the hair colour by _prepped().
SENT_BOOT = (2, 0, 0, 255)
SENT_BOOT_D = (3, 0, 0, 255)
SENT_HANG = (4, 0, 0, 255)      # hair that falls below the jaw
SENT_HANG_D = (5, 0, 0, 255)

BODY_COLORS = {
    T.C_BLACK, SRC_HAIR, SRC_HAIR_DARK, SRC_FACE, SRC_SKIN, SRC_SKIN_DEEP,
    SRC_SHIRT, SRC_SHIRT_DARK, SRC_PANTS, SRC_PANTS_DARK, SRC_PANTS_DEEP,
    SRC_EYE,
}

# ---------------------------------------------------------------------------
# Cast palette -- deliberately narrow, sampled off the shipped Craftpix ramps
# so NPC cloth sits beside the town buildings.
# ---------------------------------------------------------------------------


def dim(c, f):
    return T.tint(c, f)


def pair(c, f=0.72):
    """(lit, shaded) cloth pair."""
    return (c, T.tint(c, f))


def trio(c, f1=0.74, f2=0.5):
    """(lit, shaded, deep) trouser triple."""
    return (c, T.tint(c, f1), T.tint(c, f2))


# skin: (lit face, mid, deep)
SKIN_PALE = ((236, 208, 182), (206, 168, 140), (168, 124, 98))
SKIN_FAIR = ((222, 190, 158), (190, 148, 116), (152, 110, 84))
SKIN_ROSY = ((232, 190, 166), (200, 148, 122), (162, 108, 88))
SKIN_TAN = ((203, 168, 130), (172, 123, 93), (138, 90, 66))
SKIN_OLIVE = ((196, 160, 118), (162, 124, 84), (126, 92, 60))
SKIN_BROWN = ((172, 126, 90), (136, 94, 64), (100, 66, 44))
SKIN_DEEP = ((140, 98, 70), (104, 68, 48), (72, 44, 32))
SKIN_WEATHERED = ((198, 158, 122), (162, 116, 84), (124, 82, 58))
SKIN_ASHEN = ((206, 190, 176), (170, 152, 140), (132, 116, 106))
SKIN_SOOT = ((176, 148, 124), (138, 110, 90), (100, 78, 62))

HAIR_BLACK = (54, 44, 46)
HAIR_COAL = (40, 34, 38)
HAIR_DARKBROWN = (64, 39, 23)
HAIR_BROWN = (87, 58, 35)
HAIR_CHESTNUT = (110, 68, 38)
HAIR_AUBURN = (124, 60, 32)
HAIR_GINGER = (166, 88, 36)
HAIR_SANDY = (176, 134, 70)
HAIR_BLONDE = (206, 168, 82)
HAIR_FLAX = (226, 200, 132)
HAIR_GREY = (146, 142, 140)
HAIR_SILVER = (188, 186, 186)
HAIR_WHITE = (222, 218, 210)

# cloth
CL_LINEN = (214, 200, 172)
CL_CREAM = (232, 220, 194)
CL_WHITE = (238, 238, 232)
CL_FLAX = (196, 176, 132)
CL_SACK = (168, 148, 112)
CL_BROWN = (132, 92, 58)
CL_UMBER = (104, 72, 46)
CL_LEATHER = (150, 104, 58)
CL_RUST = (158, 78, 46)
CL_RED = (160, 54, 58)
CL_CRIMSON = (128, 34, 44)
CL_ROSE = (198, 116, 128)
CL_ORANGE = (198, 118, 44)
CL_GOLD = (206, 158, 52)
CL_OLIVE = (118, 122, 58)
CL_GREEN = (72, 118, 68)
CL_FOREST = (46, 84, 56)
CL_TEAL = (54, 118, 118)
CL_BLUE = (58, 96, 158)
CL_NAVY = (38, 58, 106)
CL_SKY = (108, 152, 196)
CL_PURPLE = (104, 68, 136)
CL_VIOLET = (140, 96, 168)
CL_PLUM = (86, 52, 78)
CL_GREY = (124, 124, 130)
CL_SLATE = (86, 92, 104)
CL_CHARCOAL = (58, 56, 62)
CL_ASH = (162, 158, 152)

BOOT_BROWN = (96, 62, 40)
BOOT_DARK = (66, 46, 34)
BOOT_BLACK = (48, 42, 44)
BOOT_TAN = (140, 98, 58)

STEEL = (172, 176, 188)
STEEL_DIM = (128, 132, 148)
IRON = (118, 122, 132)
BRONZE = (176, 122, 56)
GOLD = (226, 176, 62)
GOLD_DEEP = (168, 120, 32)
STRAW = (206, 172, 96)
STRAW_DARK = (150, 116, 58)
FUR = (150, 122, 88)
FUR_PALE = (192, 182, 166)      # wolf pelt
FUR_DARK = (108, 86, 62)        # bear pelt
BLOOD = (132, 40, 40)


# ---------------------------------------------------------------------------
# Head anchor table -- measured once from the source sheet
# ---------------------------------------------------------------------------

def _measure_anchors(sheet):
    anchors = {}
    for row in range(T.SHEET_ROWS):
        for col in range(FRAMES[row]):
            cell = sheet.crop((col * CELL, row * CELL,
                               (col + 1) * CELL, (row + 1) * CELL))
            d = cell.load()
            top = None
            for y in range(CELL):
                if any(d[x, y] in BODY_COLORS for x in range(CELL)):
                    top = y
                    break
            if top is None:
                continue
            xs = [x for y in range(top, min(CELL, top + 4))
                  for x in range(CELL) if d[x, y] in BODY_COLORS]
            bottom = max(y for y in range(CELL) for x in range(CELL)
                         if d[x, y] in BODY_COLORS)
            anchors[(row, col)] = {
                "cx": (min(xs) + max(xs)) // 2,
                "top": top,
                "x0": min(xs),
                "x1": max(xs),
                "bottom": bottom,
            }
    return anchors


_PLAYER = None
ANCHORS = None


def player_sheet():
    global _PLAYER, ANCHORS
    if _PLAYER is None:
        _PLAYER = T.load_player_sheet()
        ANCHORS = _measure_anchors(_PLAYER)
    return _PLAYER


# ---------------------------------------------------------------------------
# Structural pre-passes (operate on SOURCE colours, cached)
# ---------------------------------------------------------------------------

def _cell_of(sheet, row, col):
    return sheet.crop((col * CELL, row * CELL, (col + 1) * CELL,
                       (row + 1) * CELL))


def _boot_pass(cell, row, anchor):
    """Rewrite the foot pixels (hair-coloured in the source) to sentinels."""
    d = cell.load()
    body = [(x, y) for y in range(CELL) for x in range(CELL)
            if d[x, y] in BODY_COLORS]
    if not body:
        return
    maxy = max(y for _, y in body)
    legs = [x for x, y in body
            if d[x, y] in (SRC_PANTS, SRC_PANTS_DARK, SRC_PANTS_DEEP)
            and y >= maxy - 4]
    if not legs:
        return
    lo, hi = min(legs) - 2, max(legs) + 2
    y_from = maxy if row == 9 else maxy - 2
    for y in range(y_from, maxy + 1):
        for x in range(lo, hi + 1):
            if not (0 <= x < CELL):
                continue
            c = d[x, y]
            if c == SRC_HAIR:
                d[x, y] = SENT_BOOT
            elif c == SRC_HAIR_DARK:
                d[x, y] = SENT_BOOT_D


def _hang_pass(cell, row, col, anchor):
    """Rewrite hair below the jaw to sentinels (short hair / cloak channel)."""
    if row == 9 and col == 2:
        return                       # fully prone frame: geometry breaks down
    d = cell.load()
    y0 = anchor["top"] + 12
    for y in range(y0, CELL):
        for x in range(CELL):
            c = d[x, y]
            if c == SRC_HAIR:
                d[x, y] = SENT_HANG
            elif c == SRC_HAIR_DARK:
                d[x, y] = SENT_HANG_D


def _drop_rows(cell, rows):
    """Delete the given cell rows, sliding everything above them down."""
    for r in sorted(rows):
        for y in range(r, 0, -1):
            cell.paste(cell.crop((0, y - 1, CELL, y)), (0, y))
        cell.paste(T.canvas(CELL, 1), (0, 0))


def shrink_offsets(amount):
    """Normalise the `shrink` argument to a list of rows-above-the-feet."""
    if isinstance(amount, (list, tuple)):
        return [int(o) for o in amount]
    return [3 + i for i in range(int(amount))]


def _shrink_pass(cell, row, offsets):
    """Delete body rows at the given heights above the feet, keeping the feet
    planted -- shortens a figure without touching its head or its shadow."""
    if row == 9:
        return
    d = cell.load()
    body = [y for y in range(CELL) for x in range(CELL)
            if d[x, y] in BODY_COLORS or d[x, y] in
            (SENT_BOOT, SENT_BOOT_D, SENT_HANG, SENT_HANG_D)]
    if not body:
        return
    maxy = max(body)
    _drop_rows(cell, [maxy - o for o in offsets])


_PREP_CACHE = {}


def _prepped(short_hair, shrink):
    offsets = shrink_offsets(shrink)
    key = (bool(short_hair), tuple(offsets))
    if key in _PREP_CACHE:
        return _PREP_CACHE[key].copy()
    src = player_sheet().copy()
    out = src.copy()
    for row in range(T.SHEET_ROWS):
        for col in range(FRAMES[row]):
            anchor = ANCHORS.get((row, col))
            if anchor is None:
                continue
            cell = _cell_of(out, row, col)
            _boot_pass(cell, row, anchor)
            if short_hair:
                _hang_pass(cell, row, col, anchor)
            if offsets:
                _shrink_pass(cell, row, offsets)
            out.paste(cell, (col * CELL, row * CELL))
    _PREP_CACHE[key] = out
    return out.copy()


# ---------------------------------------------------------------------------
# Overlay drawing helpers
# ---------------------------------------------------------------------------

class Ctx:
    """Per-cell context handed to every overlay op."""

    def __init__(self, cell, row, col, spec, anchor, dy):
        self.cell = cell
        self.row = row
        self.col = col
        self.facing = FACING[row]
        # In the death row the body rotates and collapses, so torso-relative
        # anchors stop meaning anything: body-level overlays skip these cells
        # rather than float free of the corpse.
        self.prone = row == 9
        self.spec = spec
        self.cx = anchor["cx"]
        self.top = anchor["top"] + dy
        self.x0 = anchor["x0"]
        self.x1 = anchor["x1"]
        self.hair = spec["_hair"]
        self.skin = spec["_skin"]
        self.shirt = spec["_shirt"]


def outline_region(cell, x0, y0, x1, y1, color=T.C_BLACK):
    """Black-outline only inside a box, never painting over the soft shadow."""
    ref = cell.copy().load()
    for y in range(max(0, y0), min(CELL, y1 + 1)):
        for x in range(max(0, x0), min(CELL, x1 + 1)):
            if ref[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < CELL and 0 <= ny < CELL:
                    n = ref[nx, ny]
                    if n[3] >= 200 and n[:3] != color[:3]:
                        cell.putpixel((x, y), color)
                        break


def swap_band(cell, y0, y1, src, dst):
    """Recolour `src` -> `dst` pairs inside a row band (shading preserved)."""
    d = cell.load()
    lut = dict(zip(src, dst))
    for y in range(max(0, y0), min(CELL, y1 + 1)):
        for x in range(CELL):
            r = lut.get(d[x, y])
            if r is not None:
                d[x, y] = r


def dome(cell, cx, top, half, height, light, dark, lift=0):
    """Rounded skullcap sitting on the crown; returns its bounding box."""
    y0 = top - lift
    for i in range(height):
        y = y0 + i
        inset = 1 if i == 0 else 0
        x_a, x_b = cx - half + inset, cx + half - inset
        for x in range(x_a, x_b + 1):
            T.px(cell, x, y, light if i == 0 else dark if i == height - 1
                 else light)
    # side shading
    T.vline(cell, cx - half, y0 + 1, y0 + height - 1, dark)
    T.vline(cell, cx + half, y0 + 1, y0 + height - 1, dark)
    return (cx - half - 1, y0 - 1, cx + half + 1, y0 + height)


# ---------------------------------------------------------------------------
# Overlay ops (factories returning fn(ctx))
# ---------------------------------------------------------------------------

def headwrap(light, dark, depth=12, lift=0, rim=True):
    """Recolour the hair mass over the skull into cloth/metal -- hood, coif,
    helmet or headscarf, keeping the source's exact shading structure.

    `rim` darkens the pixels that touch the face, which is what stops a
    recoloured hair mass from reading as oddly-coloured hair.
    """
    def op(ctx):
        swap_band(ctx.cell, ctx.top - lift, ctx.top + depth,
                  (ctx.hair[0], ctx.hair[1]), (light, dark))
        if rim and ctx.facing != "back":
            face_rim(ctx, light, dark, depth)
    return op


def face_rim(ctx, light, dark, depth):
    """Darken headgear pixels that border skin -> a fabric/metal edge."""
    d = ctx.cell.load()
    skin = set(ctx.skin)
    y0 = max(0, ctx.top + 4)
    y1 = min(CELL - 1, ctx.top + depth)
    hits = []
    for y in range(y0, y1 + 1):
        for x in range(CELL):
            if d[x, y] != light:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < CELL and 0 <= ny < CELL and d[nx, ny] in skin:
                    hits.append((x, y))
                    break
    for x, y in hits:
        d[x, y] = dark


def bald(depth=7, tone=None):
    def op(ctx):
        lit, mid, deep = ctx.skin
        a, b = (tone or (mid, deep))
        swap_band(ctx.cell, ctx.top, ctx.top + depth,
                  (ctx.hair[0], ctx.hair[1]), (a, b))
    return op


def brim(width=8, y_off=3, light=STRAW, dark=STRAW_DARK, tilt=0, droop=1):
    """Wide hat brim: lit top edge, dark under-lip, drooping tips, outlined."""
    def op(ctx):
        y = ctx.top + y_off
        x_a, x_b = ctx.cx - width, ctx.cx + width
        if ctx.facing == "side":
            x_a += tilt
            x_b += tilt
        T.hline(ctx.cell, x_a + droop, x_b - droop, y, light)
        T.hline(ctx.cell, x_a + droop, x_b - droop, y + 1, dark)
        for i in range(droop):                       # tips fall away
            T.px(ctx.cell, x_a + i, y + 1, light)
            T.px(ctx.cell, x_b - i, y + 1, light)
            T.px(ctx.cell, x_a + i, y + 2, dark)
            T.px(ctx.cell, x_b - i, y + 2, dark)
        outline_region(ctx.cell, x_a - 2, y - 2, x_b + 2, y + 4)
    return op


def mortarboard(light, dark, half=6):
    """Thin flat academic board over a skullcap."""
    def op(ctx):
        y = ctx.top
        T.hline(ctx.cell, ctx.cx - half, ctx.cx + half, y, light)
        T.hline(ctx.cell, ctx.cx - half + 1, ctx.cx + half - 1, y + 1, dark)
        outline_region(ctx.cell, ctx.cx - half - 2, y - 2,
                       ctx.cx + half + 2, y + 3)
    return op


def crown_cap(light, dark, half=4, height=3, lift=1):
    """Small crown/cap sitting proud of the skull."""
    def op(ctx):
        box = dome(ctx.cell, ctx.cx, ctx.top, half, height, light, dark,
                   lift=lift)
        outline_region(ctx.cell, *box)
    return op


def cone_hat(light, dark, height=6, half=4):
    def op(ctx):
        cx, top = ctx.cx, ctx.top
        for i in range(height):
            w = int(round(half * (i / float(height - 1))))
            y = top - height + 1 + i
            T.hline(ctx.cell, cx - w, cx + w, y, light if i % 2 else dark)
        T.hline(ctx.cell, cx - half - 1, cx + half + 1, top + 1, dark)
        T.hline(ctx.cell, cx - half, cx + half, top, light)
        outline_region(ctx.cell, cx - half - 3, top - height - 1,
                       cx + half + 3, top + 3)
    return op


def plume(color, height=4, back=False):
    def op(ctx):
        cx = ctx.cx + (-3 if (back and ctx.facing == "side") else 0)
        y = ctx.top - 1
        for i in range(height):
            T.px(ctx.cell, cx, y - i, color)
            T.px(ctx.cell, cx + (1 if i < height - 1 else 0), y - i,
                 T.tint(color, 0.7))
        outline_region(ctx.cell, cx - 2, y - height - 1, cx + 3, y + 1)
    return op


def horns(color=(226, 216, 196, 255)):
    def op(ctx):
        cx, top = ctx.cx, ctx.top
        for sgn in (-1, 1):
            x = cx + sgn * 5
            T.px(ctx.cell, x, top + 1, color)
            T.px(ctx.cell, x + sgn, top, color)
            T.px(ctx.cell, x + sgn * 2, top - 1, color)
            T.px(ctx.cell, x + sgn * 2, top - 2, T.tint(color, 0.75))
        outline_region(ctx.cell, cx - 9, top - 4, cx + 9, top + 3)
    return op


def coronet(color=GOLD, deep=GOLD_DEEP, points=3, lift=1):
    def op(ctx):
        cx, top = ctx.cx, ctx.top
        y = top + lift
        T.hline(ctx.cell, cx - 4, cx + 4, y, color)
        T.hline(ctx.cell, cx - 4, cx + 4, y + 1, deep)
        for i, dx in enumerate(range(-4, 5, 4)[:points]):
            T.px(ctx.cell, cx + dx, y - 1, color)
            if i == points // 2:
                T.px(ctx.cell, cx + dx, y - 2, color)
        outline_region(ctx.cell, cx - 6, y - 4, cx + 6, y + 3)
    return op


def beard(color=None, dark=None, length=3, wide=True):
    """Chin beard on front and side views only."""
    def op(ctx):
        if ctx.facing == "back":
            return
        c = color or ctx.hair[0]
        d = dark or ctx.hair[1]
        cx = ctx.cx
        y0 = ctx.top + 10
        if ctx.facing == "side":
            spans = [(cx - 2, cx + 3), (cx - 1, cx + 3), (cx, cx + 2),
                     (cx, cx + 2)]
        else:
            spans = [(cx - 3, cx + 3), (cx - 3, cx + 3), (cx - 2, cx + 2),
                     (cx - 1, cx + 1)]
        for i in range(min(length, len(spans))):
            a, b = spans[i]
            if not wide and i == 0:
                a, b = a + 1, b - 1
            T.hline(ctx.cell, a, b, y0 + i, c if i % 2 == 0 else d)
        T.hline(ctx.cell, spans[0][0], spans[0][1], y0 + min(length, 4) - 1, d)
        outline_region(ctx.cell, cx - 5, y0 - 1, cx + 5, y0 + length + 1)
    return op


def moustache(color=None):
    def op(ctx):
        if ctx.facing == "back":
            return
        c = color or ctx.hair[1]
        y = ctx.top + 10
        if ctx.facing == "side":
            T.hline(ctx.cell, ctx.cx, ctx.cx + 3, y, c)
        else:
            T.hline(ctx.cell, ctx.cx - 3, ctx.cx + 3, y, c)
    return op


def apron(light, dark, top_off=13, depth=4):
    """Recolour the torso block into an apron front (not on back views)."""
    def op(ctx):
        if ctx.prone:
            return
        if ctx.facing == "back":
            return
        s = ctx.spec
        swap_band(ctx.cell, ctx.top + top_off, ctx.top + top_off + depth,
                  (s["_shirt"][0], s["_shirt"][1],
                   s["_pants"][0], s["_pants"][1]),
                  (light, dark, light, dark))
    return op


def sash(color, y_off=15):
    def op(ctx):
        if ctx.prone:
            return
        y = ctx.top + y_off
        T.hline(ctx.cell, ctx.cx - 3, ctx.cx + 3, y, color)
    return op


def stole(light, dark, y_off=13, depth=4):
    """Two vertical bands down the chest -- priestly stole / noble trim."""
    def op(ctx):
        if ctx.prone:
            return
        if ctx.facing == "back":
            return
        for i in range(depth):
            y = ctx.top + y_off + i
            T.px(ctx.cell, ctx.cx - 2, y, light)
            T.px(ctx.cell, ctx.cx + 2, y, dark)
    return op


def facepaint(color, rows=(9, 10)):
    def op(ctx):
        if ctx.prone:
            return
        if ctx.facing == "back":
            return
        for i, r in enumerate(rows):
            y = ctx.top + r
            if ctx.facing == "side":
                T.px(ctx.cell, ctx.cx + 1, y, color)
                T.px(ctx.cell, ctx.cx + 2, y, color)
            else:
                T.px(ctx.cell, ctx.cx - 2 - (i % 2), y, color)
                T.px(ctx.cell, ctx.cx + 2 + (i % 2), y, color)
    return op


def lamp(color=GOLD, glow=(255, 236, 168, 255)):
    """Miner's cap lamp -- sits on the cap band, front and side only."""
    def op(ctx):
        if ctx.facing == "back":
            return
        y = ctx.top + 4
        x = ctx.cx + (3 if ctx.facing == "side" else -1)
        T.hline(ctx.cell, x, x + 1, y, glow)
        T.hline(ctx.cell, x, x + 1, y + 1, color)
        outline_region(ctx.cell, x - 2, y - 2, x + 3, y + 3)
    return op


def feather(color=CL_CREAM, side=1, height=3):
    """Small cap feather, rooted on the crown and swept back, not a spike."""
    def op(ctx):
        cx, top = ctx.cx, ctx.top
        x, y = cx + side * 3, top + 2
        for i in range(height):
            T.px(ctx.cell, x + side * (i + 1), y - i, color)
            T.px(ctx.cell, x + side * i, y - i, T.tint(color, 0.7))
        outline_region(ctx.cell, min(x, x + side * (height + 1)) - 1,
                       y - height, max(x, x + side * (height + 1)) + 1, y + 2)
    return op


def knot(color, dark):
    """Headscarf knot at the back of the skull."""
    def op(ctx):
        cx, top = ctx.cx, ctx.top
        y = ctx.top + 7
        x = cx - 6 if ctx.facing != "back" else cx
        if ctx.facing == "back":
            T.rect(ctx.cell, cx - 2, y - 1, 4, 3, color)
            T.hline(ctx.cell, cx - 2, cx + 1, y + 1, dark)
            outline_region(ctx.cell, cx - 4, y - 3, cx + 4, y + 3)
        else:
            T.rect(ctx.cell, x, y - 1, 3, 3, color)
            T.hline(ctx.cell, x, x + 2, y + 1, dark)
            outline_region(ctx.cell, x - 2, y - 3, x + 5, y + 3)
    return op


def veil(color, dark, depth=9):
    """Cloth hanging from the back of the head down past the shoulders."""
    def op(ctx):
        if ctx.prone:
            return
        cx, top = ctx.cx, ctx.top
        y0 = ctx.top + 5
        if ctx.facing == "back":
            T.rect(ctx.cell, cx - 5, y0, 11, depth, color)
            T.hline(ctx.cell, cx - 5, cx + 5, y0 + depth - 1, dark)
            T.vline(ctx.cell, cx - 5, y0, y0 + depth - 1, dark)
            outline_region(ctx.cell, cx - 7, y0 - 1, cx + 7, y0 + depth + 1)
        else:
            xs = [cx - 7, cx + 6] if ctx.facing == "front" else [cx - 6]
            for x in xs:
                T.vline(ctx.cell, x, y0, y0 + depth - 1, color)
                T.vline(ctx.cell, x + 1, y0, y0 + depth - 1, dark)
                outline_region(ctx.cell, x - 2, y0 - 1, x + 3, y0 + depth + 1)
    return op


def satchel(color, dark):
    def op(ctx):
        if ctx.prone:
            return
        if ctx.facing == "back":
            return
        y = ctx.top + 15
        x = ctx.cx + (5 if ctx.facing == "side" else 6)
        T.rect(ctx.cell, x, y, 3, 4, color)
        T.hline(ctx.cell, x, x + 2, y + 3, dark)
        outline_region(ctx.cell, x - 2, y - 2, x + 5, y + 6)
    return op


def pack(color, dark):
    """Bundle on the back -- visible from behind and in profile."""
    def op(ctx):
        if ctx.prone:
            return
        if ctx.facing == "front":
            return
        y = ctx.top + 13
        if ctx.facing == "back":
            T.rect(ctx.cell, ctx.cx - 4, y, 9, 6, color)
            T.hline(ctx.cell, ctx.cx - 4, ctx.cx + 4, y + 5, dark)
            outline_region(ctx.cell, ctx.cx - 6, y - 1, ctx.cx + 6, y + 7)
        else:
            T.rect(ctx.cell, ctx.cx - 6, y, 4, 6, color)
            T.hline(ctx.cell, ctx.cx - 6, ctx.cx - 3, y + 5, dark)
            outline_region(ctx.cell, ctx.cx - 8, y - 1, ctx.cx - 1, y + 7)
    return op


def collar(light, dark, depth=1):
    def op(ctx):
        if ctx.prone:
            return
        y = ctx.top + 12
        for i in range(depth):
            T.hline(ctx.cell, ctx.cx - 3, ctx.cx + 3, y + i,
                    light if i == 0 else dark)
    return op


def hairline(color, dark, depth=2):
    """Restore a fringe of hair under a cap so it does not read as bald."""
    def op(ctx):
        y = ctx.top + 6
        for i in range(depth):
            T.hline(ctx.cell, ctx.x0 + 2, ctx.x1 - 2, y + i,
                    color if i == 0 else dark)
    return op


# ---------------------------------------------------------------------------
# Builder
# ---------------------------------------------------------------------------

def make(hair, skin, shirt, pants, *, boots=BOOT_BROWN, long_hair=False,
         hang=None, shrink=0, eye=(38, 24, 22), blade=T.C_BONE,
         slash=T.C_WHITE, ops=()):
    """Assemble one 288x480 NPC sheet.

    hair/shirt/boots are single colours (their shade is derived); skin is a
    (lit, mid, deep) triple; pants a single colour.

    The player's hair falls past the jaw and covers the whole back.  That
    mass is the sheet's biggest silhouette lever:
      long_hair=True             keep it as hair (a long-haired figure)
      long_hair=False            fold it into the shirt (short hair)
      long_hair=False, hang=X    paint it X -- a cloak/robe/mantle hanging
                                 from the shoulders, which from behind
                                 covers the whole back exactly as a cloak
                                 should.
    """
    short_hair = (not long_hair) or hang is not None
    hair_l = tuple(hair) + (255,) if len(hair) == 3 else hair
    hair_d = T.tint(hair_l, 0.68)
    shirt_l = tuple(shirt) + (255,) if len(shirt) == 3 else shirt
    shirt_d = T.tint(shirt_l, 0.72)
    pants_l = tuple(pants) + (255,) if len(pants) == 3 else pants
    boots_l = tuple(boots) + (255,) if len(boots) == 3 else boots
    skin3 = tuple((c + (255,)) if len(c) == 3 else c for c in skin)
    if hang is None:
        hang_l, hang_d = shirt_l, shirt_d
    else:
        hang_l = tuple(hang) + (255,) if len(hang) == 3 else hang
        hang_d = T.tint(hang_l, 0.7)

    spec = {
        "_hair": (hair_l, hair_d),
        "_skin": skin3,
        "_shirt": (shirt_l, shirt_d),
        "_pants": (pants_l, T.tint(pants_l, 0.74)),
    }

    base = _prepped(short_hair, shrink)
    mapping = {
        SRC_HAIR: hair_l,
        SRC_HAIR_DARK: hair_d,
        SRC_FACE: skin3[0],
        SRC_SKIN: skin3[1],
        SRC_SKIN_DEEP: skin3[2],
        SRC_SHIRT: shirt_l,
        SRC_SHIRT_DARK: shirt_d,
        SRC_PANTS: pants_l,
        SRC_PANTS_DARK: T.tint(pants_l, 0.74),
        SRC_PANTS_DEEP: T.tint(pants_l, 0.5),
        SRC_EYE: tuple(eye) + (255,) if len(eye) == 3 else eye,
        SRC_BLADE: blade,
        SRC_SLASH: slash,
        SENT_BOOT: boots_l,
        SENT_BOOT_D: T.tint(boots_l, 0.68),
        SENT_HANG: hang_l,
        SENT_HANG_D: hang_d,
    }
    img = T.recolor_sheet(mapping, base)

    if ops:
        def run(cell, row, col):
            anchor = ANCHORS.get((row, col))
            if anchor is None:
                return cell
            dy = len(shrink_offsets(shrink)) if row != 9 else 0
            ctx = Ctx(cell, row, col, spec, anchor, dy)
            for op in ops:
                op(ctx)
            return cell
        img = T.for_each_cell(img, run)
    return img


# ---------------------------------------------------------------------------
# The folk roster
# ---------------------------------------------------------------------------

def roster():
    R = []

    def add(name, kind, img):
        R.append((name, kind, img))

    add("char_farmer_m", "straw-hatted field hand in green", make(
        HAIR_DARKBROWN, SKIN_WEATHERED, CL_GREEN, CL_UMBER, boots=BOOT_BROWN,
        blade=(150, 104, 58, 255),
        ops=[headwrap(STRAW, STRAW_DARK, depth=5), brim(7, 4),
             hairline(HAIR_DARKBROWN, dim(HAIR_DARKBROWN, 0.7))]))

    add("char_farmer_f", "blonde farm wife, red kerchief and apron", make(
        HAIR_BLONDE, SKIN_FAIR, CL_RUST, CL_UMBER, boots=BOOT_BROWN,
        long_hair=True,
        ops=[headwrap(CL_RED, dim(CL_RED, 0.66), depth=6),
             knot(CL_RED, dim(CL_RED, 0.66)),
             apron(CL_CREAM, dim(CL_CREAM, 0.74))]))

    add("char_miner_m", "sooty pit miner with a cap lamp", make(
        HAIR_COAL, SKIN_SOOT, CL_SLATE, CL_CHARCOAL, boots=BOOT_BLACK,
        blade=IRON + (255,),
        ops=[headwrap(CL_UMBER, dim(CL_UMBER, 0.7), depth=6), lamp(),
             facepaint(dim(SKIN_SOOT[2] + (255,), 0.7), rows=(11, 12))]))

    add("char_fisher_f", "teal oilskin hood and cape", make(
        HAIR_CHESTNUT, SKIN_ROSY, CL_LINEN, CL_NAVY, boots=BOOT_DARK,
        hang=CL_TEAL,
        ops=[headwrap(CL_TEAL, dim(CL_TEAL, 0.62), depth=12, lift=1)]))

    add("char_villager_elder", "white-bearded elder in a brown robe", make(
        HAIR_WHITE, SKIN_ASHEN, CL_SACK, CL_UMBER, boots=BOOT_DARK,
        hang=CL_BROWN, blade=(150, 104, 58, 255),
        ops=[bald(depth=5), beard(HAIR_WHITE + (255,),
                                  dim(HAIR_WHITE + (255,), 0.72), length=4),
             sash(CL_UMBER + (255,))]))

    add("char_baker", "flour-white cap and apron over flax", make(
        HAIR_SANDY, SKIN_ROSY, CL_FLAX, CL_UMBER, boots=BOOT_TAN,
        ops=[headwrap(CL_WHITE, dim(CL_WHITE, 0.74), depth=5),
             hairline(HAIR_SANDY, dim(HAIR_SANDY, 0.7)),
             apron(CL_WHITE, dim(CL_WHITE, 0.74))]))

    add("char_butcher", "bald butcher, bloodied apron", make(
        HAIR_BLACK, SKIN_ROSY, CL_CRIMSON, CL_CHARCOAL, boots=BOOT_BLACK,
        ops=[bald(depth=6), moustache(), apron(CL_LINEN, dim(CL_LINEN, 0.72)),
             facepaint(BLOOD + (255,), rows=(14, 16))]))

    add("char_innkeeper", "portly innkeeper, sackcloth apron", make(
        HAIR_GREY, SKIN_TAN, CL_GREEN, CL_UMBER, boots=BOOT_BROWN,
        ops=[bald(depth=5), beard(HAIR_GREY + (255,),
                                  dim(HAIR_GREY + (255,), 0.66), length=2),
             apron(CL_SACK, dim(CL_SACK, 0.7))]))

    add("char_tailor", "violet tailor in a fitted cap", make(
        HAIR_DARKBROWN, SKIN_OLIVE, CL_VIOLET, CL_PLUM, boots=BOOT_DARK,
        ops=[headwrap(CL_PURPLE, dim(CL_PURPLE, 0.6), depth=6),
             hairline(HAIR_DARKBROWN, dim(HAIR_DARKBROWN, 0.7)),
             collar(CL_CREAM + (255,), dim(CL_CREAM + (255,), 0.76))]))

    add("char_apothecary", "hooded apothecary in forest green", make(
        HAIR_GREY, SKIN_PALE, CL_OLIVE, CL_UMBER, boots=BOOT_DARK,
        hang=CL_FOREST,
        ops=[headwrap(CL_FOREST, dim(CL_FOREST, 0.58), depth=12, lift=1),
             satchel(CL_LEATHER + (255,), dim(CL_LEATHER + (255,), 0.7))]))

    add("char_priest", "tonsured priest, cream robe and gold stole", make(
        HAIR_GREY, SKIN_PALE, CL_CREAM, CL_LINEN, boots=BOOT_DARK,
        hang=CL_UMBER,
        ops=[bald(depth=4), stole(GOLD + (255,), GOLD_DEEP + (255,)),
             sash(GOLD_DEEP + (255,))]))

    add("char_scholar", "silver scholar under a flat academic cap", make(
        HAIR_SILVER, SKIN_FAIR, CL_SLATE, CL_CHARCOAL, boots=BOOT_BLACK,
        hang=CL_NAVY,
        ops=[headwrap(CL_CHARCOAL, dim(CL_CHARCOAL, 0.6), depth=4),
             mortarboard(CL_CHARCOAL + (255,), dim(CL_CHARCOAL + (255,), 0.6),
                         half=5),
             beard(HAIR_SILVER + (255,), dim(HAIR_SILVER + (255,), 0.72),
                   length=3)]))

    add("char_herbalist", "auburn herbalist crowned with leaves", make(
        HAIR_AUBURN, SKIN_BROWN, CL_GREEN, CL_OLIVE, boots=BOOT_TAN,
        long_hair=True,
        ops=[coronet(color=(122, 168, 92, 255), deep=(62, 104, 56, 255),
                     points=3),
             satchel(CL_FLAX + (255,), dim(CL_FLAX + (255,), 0.74))]))

    add("char_stablehand", "ginger stablehand in a flat cap", make(
        HAIR_GINGER, SKIN_FAIR, CL_LEATHER, CL_UMBER, boots=BOOT_BROWN,
        ops=[headwrap(CL_UMBER, dim(CL_UMBER, 0.62), depth=5),
             brim(5, 3, light=CL_UMBER, dark=dim(CL_UMBER, 0.6), tilt=2,
                  droop=0),
             hairline(HAIR_GINGER, dim(HAIR_GINGER, 0.7))]))

    add("char_child", "small child in a bright smock", make(
        HAIR_GINGER, SKIN_PALE, CL_GOLD, CL_TEAL, boots=BOOT_TAN, shrink=2,
        ops=[]))

    add("char_beggar", "ragged beggar under a grey hood", make(
        HAIR_GREY, SKIN_WEATHERED, CL_SACK, CL_UMBER, boots=BOOT_DARK,
        hang=CL_GREY,
        ops=[headwrap(CL_GREY, dim(CL_GREY, 0.6), depth=12, lift=1),
             beard(HAIR_GREY + (255,), dim(HAIR_GREY + (255,), 0.66),
                   length=3)]))

    add("char_bard", "bard in crimson and gold with a plumed cap", make(
        HAIR_CHESTNUT, SKIN_FAIR, CL_RED, CL_GOLD, boots=BOOT_TAN,
        ops=[headwrap(CL_CRIMSON, dim(CL_CRIMSON, 0.6), depth=5),
             feather(CL_WHITE + (255,)),
             hairline(HAIR_CHESTNUT, dim(HAIR_CHESTNUT, 0.7)),
             pack(CL_LEATHER + (255,), dim(CL_LEATHER + (255,), 0.7))]))

    add("char_sailor", "dark-skinned sailor in a blue knit cap", make(
        HAIR_BLACK, SKIN_BROWN, CL_SKY, CL_NAVY, boots=BOOT_DARK,
        ops=[headwrap(CL_BLUE, dim(CL_BLUE, 0.6), depth=5),
             hairline(HAIR_BLACK, dim(HAIR_BLACK, 0.7)),
             sash(CL_RED + (255,))]))

    add("char_fishwife", "fishwife in a blue kerchief and apron", make(
        HAIR_GREY, SKIN_WEATHERED, CL_TEAL, CL_NAVY, boots=BOOT_DARK,
        long_hair=True,
        ops=[headwrap(CL_ROSE, dim(CL_ROSE, 0.62), depth=6),
             knot(CL_ROSE + (255,), dim(CL_ROSE + (255,), 0.62)),
             apron(CL_SACK, dim(CL_SACK, 0.7))]))

    return R


MANIFEST = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                        "manifest_npcs.json")


def write_manifest(folk):
    """Rebuild manifest_npcs.json from all three NPC rosters.

    Imported lazily: gen_npc_martial / gen_npc_nobles import this module for
    the toolkit, so a module-level import here would be circular.
    """
    import json

    import gen_npc_martial
    import gen_npc_nobles

    entries = [{"file": n + ".png", "kind": k, "role": "folk"}
               for n, k in folk]
    entries += [{"file": n + ".png", "kind": k, "role": "martial"}
                for n, k, _ in gen_npc_martial.roster()]
    entries += [{"file": n + ".png", "kind": k, "role": "noble"}
                for n, k, _ in gen_npc_nobles.roster()]
    with open(MANIFEST, "w") as fh:
        json.dump(entries, fh, indent=2)
        fh.write("\n")
    print(f"wrote manifest_npcs.json ({len(entries)} sheets)")
    return entries


def main():
    built = []
    for name, kind, img in roster():
        T.save(img, name + ".png", expect_size=SHEET_SIZE, allow_soft=True)
        built.append((name, kind))
    write_manifest(built)
    return built


if __name__ == "__main__":
    main()
