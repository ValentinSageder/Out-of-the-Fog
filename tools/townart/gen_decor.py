"""Ground decor generator (CONTRACTS.md section 2c).

Flat pieces drawn UNDER actors: no black outlines on edges touching grass
(common.outline is never called here), no drop shadows. Tileable pieces
(plaza stone, dock planks, dirt road, red carpet runner) wrap on the edges
noted; the canal edge wraps horizontally.

Run: python3 gen_decor.py
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from common import px, rect, hline, vline
from PIL import Image


# ---------------------------------------------------------------------------
# Private helpers
# ---------------------------------------------------------------------------

def _wpx(img, x, y, c):
    """Plot with wrap-around (for tileable pieces)."""
    img.putpixel((int(x) % img.width, int(y) % img.height), c)


def _ragged_offsets(n, seed, max_off=1):
    """Small per-scanline inset offsets for a gently ragged plot edge."""
    rng = random.Random(seed)
    off, out = 0, []
    for _ in range(n):
        if rng.random() < 0.35:
            off = rng.randint(0, max_off)
        out.append(off)
    return out


# ---------------------------------------------------------------------------
# Fields (64x48): tilled dark-soil rows; wheat / young-sprout variants
# ---------------------------------------------------------------------------

_FIELD_W, _FIELD_H = 64, 48


def _field_base(seed):
    """Tilled soil plot with ragged (outline-free) edges.
    Returns (img, inside) where inside(x, y) -> bool."""
    img = common.canvas(_FIELD_W, _FIELD_H)
    top = _ragged_offsets(_FIELD_W, seed + 1)
    bot = _ragged_offsets(_FIELD_W, seed + 2)
    lef = _ragged_offsets(_FIELD_H, seed + 3)
    rig = _ragged_offsets(_FIELD_H, seed + 4)

    def inside(x, y):
        return (0 <= x < _FIELD_W and 0 <= y < _FIELD_H
                and y >= top[x] and y <= _FIELD_H - 1 - bot[x]
                and x >= lef[y] and x <= _FIELD_W - 1 - rig[y])

    rng = random.Random(seed)
    for y in range(_FIELD_H):
        for x in range(_FIELD_W):
            if not inside(x, y):
                continue
            phase = y % 6                     # 4px ridge + 2px furrow rows
            if phase == 3:
                c = common.WOOD_DARK          # ridge shadow edge
            elif phase in (4, 5):
                c = common.WOOD_DARK          # furrow
                if phase == 4 and rng.random() < 0.35:
                    c = common.HAIR_DARK      # deep furrow flecks
            else:
                c = common.PATH_DARK          # ridge top
                r = rng.random()
                if r < 0.07:
                    c = common.PATH_BROWN     # sun-lit crumb
                elif r < 0.13:
                    c = common.WOOD_DARK      # clod
            px(img, x, y, c)

    # darker rim where soil meets grass (soft edge, never black)
    for y in range(_FIELD_H):
        for x in range(_FIELD_W):
            if not inside(x, y):
                continue
            if (not inside(x - 1, y) or not inside(x + 1, y)
                    or not inside(x, y - 1) or not inside(x, y + 1)):
                px(img, x, y, common.WOOD_DARK)

    # a few grass tufts creeping over the border
    rng2 = random.Random(seed + 9)
    for _ in range(16):
        edge = rng2.randrange(4)
        if edge == 0:
            x, y = rng2.randrange(2, _FIELD_W - 2), top[rng2.randrange(_FIELD_W)]
            y = top[x]
        elif edge == 1:
            x = rng2.randrange(2, _FIELD_W - 2)
            y = _FIELD_H - 1 - bot[x]
        elif edge == 2:
            y = rng2.randrange(2, _FIELD_H - 2)
            x = lef[y]
        else:
            y = rng2.randrange(2, _FIELD_H - 2)
            x = _FIELD_W - 1 - rig[y]
        px(img, x, y, common.GRASS_DARK)
        if rng2.random() < 0.5:
            px(img, x + rng2.choice((-1, 1)), y, common.GRASS_DARK)
    return img, inside


def _tuft_positions(seed):
    """Deterministic wheat/sprout spots on ridge rows, inset from edges.
    Returns (x, y, kind) with jittered spacing and random skips so the
    planting reads organic, not gridded."""
    rng = random.Random(seed)
    spots = []
    for row in range(_FIELD_H // 6):          # one planting line per ridge
        y = row * 6 + 1                        # ridge top area
        if y < 4 or y > _FIELD_H - 4:
            continue
        x = 3 + rng.randrange(6)
        while x < _FIELD_W - 4:
            if rng.random() > 0.22:            # some gaps in the crop
                spots.append((x, y + rng.choice((0, 0, 1)), rng.randrange(3)))
            x += 5 + rng.randrange(5)
    return spots


def gen_field():
    img, inside = _field_base(seed=101)
    for (x, y, kind) in _tuft_positions(202):
        if not inside(x, y):
            continue
        # golden wheat: slim stalk + full clumped head, three variants
        px(img, x, y + 1, common.THATCH_DARK)          # stalk base
        px(img, x, y, common.THATCH)
        if kind == 0:                                  # tall heavy head
            px(img, x, y - 1, common.THATCH_LIGHT)
            px(img, x + 1, y - 1, common.THATCH)
            px(img, x, y - 2, common.GOLD_LIGHT)
            px(img, x + 1, y - 2, common.THATCH_LIGHT)
        elif kind == 1:                                # leaning tuft
            px(img, x, y - 1, common.THATCH_LIGHT)
            px(img, x - 1, y - 1, common.THATCH)
            px(img, x - 1, y - 2, common.GOLD_LIGHT)
            px(img, x, y - 2, common.THATCH_LIGHT)
        else:                                          # short bushy clump
            px(img, x, y - 1, common.GOLD_LIGHT)
            px(img, x + 1, y - 1, common.THATCH_LIGHT)
            px(img, x + 1, y, common.THATCH)
    common.save(img, "decor_field.png", expect_size=(_FIELD_W, _FIELD_H))
    return img


def gen_field_young():
    img, inside = _field_base(seed=101)                # same tilled rows
    rng = random.Random(303)
    for (x, y, kind) in _tuft_positions(202):          # same planting spots
        if not inside(x, y):
            continue
        # small green sprout
        px(img, x, y, common.GRASS_BRIGHT)
        if kind != 2:
            px(img, x, y - 1, common.GRASS_BRIGHT)
        if rng.random() < 0.5:
            px(img, x - 1, y, common.CLOTH_GREEN)
        if rng.random() < 0.5:
            px(img, x + 1, y, common.CLOTH_GREEN)
    common.save(img, "decor_field_young.png", expect_size=(_FIELD_W, _FIELD_H))
    return img


# ---------------------------------------------------------------------------
# Plaza cobblestone 64x64 (tileable both axes)
# ---------------------------------------------------------------------------

def gen_plaza_stone():
    W = H = 64
    img = common.canvas(W, H)
    rect(img, 0, 0, W, H, common.STONE_DARK)           # mortar
    rng = random.Random(404)
    width_patterns = [                                 # squarish cobbles
        [9, 7, 8, 9, 7, 8, 9, 7],
        [8, 8, 9, 7, 8, 8, 7, 9],
        [7, 9, 8, 8, 7, 9, 8, 8],
        [8, 7, 9, 8, 9, 7, 8, 8],
    ]
    bodies = [common.STONE, common.STONE, common.STONE, common.STONE,
              common.STONE, common.STONE, common.STONE_LIGHT]
    row_h = 8
    for r in range(H // row_h):
        y0 = r * row_h
        widths = width_patterns[r % len(width_patterns)]
        offset = (r * 11 + rng.randrange(5)) % W
        x = offset
        for w in widths:
            body = rng.choice(bodies)
            # stone rect inset 1px for mortar gap, corners rounded
            for yy in range(y0 + 1, y0 + row_h):
                for xx in range(x + 1, x + w):
                    _wpx(img, xx, yy, body)
            # gentle top-down look: only some stones catch light
            if body == common.STONE and rng.random() < 0.5:
                for xx in range(x + 2, x + w - 1):
                    _wpx(img, xx, y0 + 1, common.STONE_LIGHT)
            for xx in range(x + 1, x + w):                 # bottom shade
                _wpx(img, xx, y0 + row_h - 1, common.STONE_DARK)
            for yy in range(y0 + 2, y0 + row_h):           # right shade
                _wpx(img, x + w - 1, yy, common.STONE_DARK)
            # rounded corners back to mortar
            for (cx, cy) in ((x + 1, y0 + 1), (x + w - 1, y0 + 1),
                             (x + 1, y0 + row_h - 1), (x + w - 1, y0 + row_h - 1)):
                _wpx(img, cx, cy, common.STONE_DARK)
            # speckle
            for _ in range(max(1, w // 4)):
                sx = x + 2 + rng.randrange(max(1, w - 3))
                sy = y0 + 2 + rng.randrange(row_h - 3)
                _wpx(img, sx, sy, common.STONE_DARK
                     if rng.random() < 0.5 else common.STONE_LIGHT)
            x += w
    common.save(img, "decor_plaza_stone.png", expect_size=(W, H))
    return img


# ---------------------------------------------------------------------------
# Dock planks 64x32 (tileable both axes)
# ---------------------------------------------------------------------------

def gen_dock_planks():
    W, H = 64, 32
    img = common.canvas(W, H)
    rng = random.Random(505)
    row_h = 8
    seg_colors = [common.WOOD_PLANK, common.WOOD, common.WOOD_PLANK,
                  common.WOOD_PLANK]
    for r in range(H // row_h):
        y0 = r * row_h
        # gap between plank rows
        for xx in range(W):
            _wpx(img, xx, y0, common.WOOD_DARK)
        # three segments per row summing to 64, staggered per row
        s = (r * 17 + 6) % W
        seams = [s, (s + 21) % W, (s + 43) % W]
        lengths = [21, 22, 21]
        for i, (sx, ln) in enumerate(zip(seams, lengths)):
            body = seg_colors[(r + i) % len(seg_colors)]
            for k in range(1, ln):
                xx = sx + k
                for yy in range(y0 + 1, y0 + row_h):
                    _wpx(img, xx, yy, body)
                _wpx(img, xx, y0 + 1, common.WOOD_LIGHT)       # top light
                _wpx(img, xx, y0 + row_h - 1, common.WOOD_DARK)  # bottom
            # seam + a pair of bright nail heads at each board end
            for yy in range(y0 + 1, y0 + row_h):
                _wpx(img, sx, yy, common.WOOD_DARK)
            _wpx(img, sx + 2, y0 + 2, common.STEEL)
            _wpx(img, sx + 2, y0 + row_h - 2, common.STEEL_DARK)
            _wpx(img, sx - 2, y0 + 2, common.STEEL_DARK)
        # long grain streaks
        for _ in range(4):
            gx = rng.randrange(W)
            gy = y0 + 2 + rng.randrange(row_h - 3)
            for k in range(3 + rng.randrange(3)):
                _wpx(img, gx + k, gy, common.WOOD_DARK)
        # grain flecks + grey weathering
        for _ in range(10):
            gx, gy = rng.randrange(W), y0 + 2 + rng.randrange(row_h - 3)
            _wpx(img, gx, gy,
                 common.WOOD_DARK if rng.random() < 0.6 else common.WOOD_LIGHT)
        for _ in range(3):
            gx, gy = rng.randrange(W), y0 + 2 + rng.randrange(row_h - 3)
            _wpx(img, gx, gy, common.ASH)
    common.save(img, "decor_dock_planks.png", expect_size=(W, H))
    return img


# ---------------------------------------------------------------------------
# Dirt road 32x32 (tileable, matches PATH_BROWN)
# ---------------------------------------------------------------------------

def gen_road_dirt():
    W = H = 32
    img = common.canvas(W, H)
    rect(img, 0, 0, W, H, common.PATH_BROWN)
    rng = random.Random(606)
    for y in range(H):
        for x in range(W):
            r = rng.random()
            if r < 0.10:
                px(img, x, y, common.PATH_DARK)        # dirt speckle
            elif r < 0.135:
                px(img, x, y, common.SKIN)             # light dust fleck
    # small pebbles / clods
    for _ in range(7):
        x, y = rng.randrange(W), rng.randrange(H)
        _wpx(img, x, y, common.WOOD_DARK)
        _wpx(img, x + 1, y, common.PATH_DARK)
    for _ in range(3):
        x, y = rng.randrange(W), rng.randrange(H)
        _wpx(img, x, y, common.STONE_DARK)
        _wpx(img, x + 1, y, common.STONE)          # 2px so it reads as a pebble
        _wpx(img, x, y + 1, common.PATH_DARK)      # grounding shadow
    # packed-earth clod clusters (non-directional, wraps — the tile is used
    # for roads running any direction, so keep it isotropic)
    for _ in range(5):
        x, y = rng.randrange(W), rng.randrange(H)
        _wpx(img, x, y, common.PATH_DARK)
        _wpx(img, x + 1, y, common.PATH_DARK)
        _wpx(img, x, y + 1, common.PATH_DARK)
        if rng.random() < 0.5:
            _wpx(img, x + 1, y + 1, common.WOOD_DARK)
    # soft trodden patches: sparse 3x3 darker mottles
    for _ in range(3):
        x, y = rng.randrange(W), rng.randrange(H)
        for dy in range(3):
            for dx in range(3):
                if rng.random() < 0.55:
                    _wpx(img, x + dx, y + dy, common.PATH_DARK)
    # a couple of tiny weeds poking through (2px tufts, not lone stray pixels)
    for _ in range(3):
        x, y = rng.randrange(W), rng.randrange(H)
        _wpx(img, x, y, common.GRASS_DARK)
        _wpx(img, x, y - 1, common.GRASS_BRIGHT)
        if rng.random() < 0.5:
            _wpx(img, x + 1, y, common.GRASS_DARK)
    common.save(img, "decor_road_dirt.png", expect_size=(W, H))
    return img


# ---------------------------------------------------------------------------
# Canal edge 64x32 (marble lip over water; tiles horizontally)
# ---------------------------------------------------------------------------

def gen_canal_edge():
    W, H = 64, 32
    img = common.canvas(W, H)
    rng = random.Random(707)
    # --- top: marble walkway surface (y 0..11), two courses of 16px blocks
    rect(img, 0, 0, W, 12, common.MARBLE)
    hline(img, 0, W - 1, 0, common.MARBLE_LIGHT)
    hline(img, 0, W - 1, 6, common.MARBLE_DARK)        # course line
    for x in range(0, W, 16):                          # course 1 seams
        vline(img, x, 1, 5, common.MARBLE_DARK)
    for x in range(8, W, 16):                          # course 2 seams (offset)
        vline(img, x, 7, 11, common.MARBLE_DARK)
    for _ in range(26):                                # polish flecks
        fx, fy = rng.randrange(W), 1 + rng.randrange(10)
        if img.getpixel((fx, fy)) == common.MARBLE:
            px(img, fx, fy, common.MARBLE_LIGHT if rng.random() < 0.7
               else common.MARBLE_DARK)
    # --- lip front face (y 12..14)
    rect(img, 0, 12, W, 3, common.MARBLE_DARK)
    hline(img, 0, W - 1, 12, common.MARBLE)            # caught light on edge
    for x in range(8, W, 16):
        vline(img, x, 13, 14, common.CLOTH_GREY)
    hline(img, 0, W - 1, 14, common.CLOTH_GREY)
    # --- water line + water (y 15..31); interior black line is allowed
    # (it does not touch a canvas border edge) and crisps the lip like the
    # rest of the game's outlined art
    hline(img, 0, W - 1, 15, common.BLACK)
    rect(img, 0, 16, W, 16, common.WATER)
    rect(img, 0, 16, W, 2, common.WATER_DARK)          # wall shadow on water
    for _ in range(10):                                # lapping highlights
        wx, wy = rng.randrange(W), 18 + rng.randrange(3)
        for k in range(3 + rng.randrange(3)):
            _wpx(img, wx + k, wy, common.WATER_LIGHT)
    for _ in range(9):                                 # ripple dashes below
        wx, wy = rng.randrange(W), 22 + rng.randrange(9)
        c = common.WATER_LIGHT if rng.random() < 0.6 else common.WATER_DARK
        for k in range(2 + rng.randrange(4)):
            _wpx(img, wx + k, wy, c)
    common.save(img, "decor_canal_edge.png", expect_size=(W, H))
    return img


# ---------------------------------------------------------------------------
# Scorched ground 48x48 (irregular soft-edged blotch)
# ---------------------------------------------------------------------------

def gen_scorched():
    W = H = 48
    img = common.canvas(W, H)
    cx = cy = (W - 1) / 2.0

    def rmax(theta):
        return (18.5 + 2.2 * math.sin(3 * theta + 1.2)
                + 1.5 * math.sin(5 * theta + 0.4)
                + 0.9 * math.sin(8 * theta + 2.0))

    rng = random.Random(808)
    for y in range(H):
        for x in range(W):
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            t = r / rmax(math.atan2(dy, dx))
            if t >= 1.06:
                continue
            roll = rng.random()
            if t < 0.45:                              # charred core, textured
                if roll < 0.04:
                    c = common.EMBER_RED
                elif roll < 0.055:
                    c = common.FIRE_ORANGE
                elif roll < 0.06:
                    c = common.FIRE_YELLOW
                elif roll < 0.24:
                    c = common.CHAR_GREY
                else:
                    c = common.CHAR_BLACK
                px(img, x, y, c)
            elif t < 0.72:                            # black -> grey gradient
                p_black = 0.85 * (0.72 - t) / 0.27
                if roll < p_black:
                    c = common.CHAR_BLACK
                elif roll < p_black + 0.015:
                    c = common.EMBER_RED
                else:
                    c = common.CHAR_GREY
                px(img, x, y, c)
            elif t < 0.90:                            # grey -> ash gradient
                p_ash = 0.2 + 0.7 * (t - 0.72) / 0.18
                c = common.ASH if roll < p_ash else common.CHAR_GREY
                px(img, x, y, c)
            elif t < 1.0:                             # solid ash rim
                c = common.ASH if roll < 0.85 else common.CHAR_GREY
                px(img, x, y, c)
            else:                                     # tight dithered fade
                fade = (1.06 - t) / 0.06
                if roll < fade * 0.55:
                    px(img, x, y, common.ASH)
    # a few deliberate ember clusters still glowing in the core
    for _ in range(5):
        ang = rng.random() * math.tau
        rr = rng.random() * 6.5
        ex = int(cx + math.cos(ang) * rr)
        ey = int(cy + math.sin(ang) * rr)
        px(img, ex, ey, common.EMBER_RED)
        px(img, ex + 1, ey, common.FIRE_ORANGE)
        if rng.random() < 0.5:
            px(img, ex, ey - 1, common.EMBER_RED)
    common.save(img, "decor_scorched.png", expect_size=(W, H))
    return img


# ---------------------------------------------------------------------------
# Royal red carpet runner 32x32 (tiles vertically; gold borders on long edges)
# ---------------------------------------------------------------------------

def gen_carpet_red():
    W = H = 32
    img = common.canvas(W, H)
    rect(img, 0, 0, W, H, common.CLOTH_RED)
    rng = random.Random(909)
    # subtle weave flecks
    for y in range(H):
        for x in range(6, W - 6):
            if rng.random() < 0.015:
                px(img, x, y, common.CLOTH_RED_DARK)
    # gold borders on the LONG (left/right) edges only — tiles as a runner
    for x0, x1, x2 in ((0, 1, 2), (W - 1, W - 2, W - 3)):
        vline(img, x0, 0, H - 1, common.GOLD_DARK)
        vline(img, x1, 0, H - 1, common.GOLD)
        vline(img, x2, 0, H - 1, common.GOLD_DARK)
        for y in range(0, H, 4):                       # braid dashes
            px(img, x1, y, common.GOLD_LIGHT)
            px(img, x1, y + 1, common.GOLD_LIGHT)
    vline(img, 4, 0, H - 1, common.CLOTH_RED_DARK)     # inner trim lines
    vline(img, W - 5, 0, H - 1, common.CLOTH_RED_DARK)
    # central diamond motifs, period 16 so the tile wraps vertically
    mx = W // 2
    for my in (8, 24):
        for d in range(4):                             # diamond outline r=3
            px(img, mx - 3 + d, my - d, common.CLOTH_RED_DARK)
            px(img, mx - 3 + d, my + d, common.CLOTH_RED_DARK)
            px(img, mx + 3 - d, my - d, common.CLOTH_RED_DARK)
            px(img, mx + 3 - d, my + d, common.CLOTH_RED_DARK)
        px(img, mx, my, common.GOLD)                   # gold center
        px(img, mx - 1, my, common.GOLD_DARK)
        px(img, mx + 1, my, common.GOLD_DARK)
        px(img, mx, my - 1, common.GOLD_DARK)
        px(img, mx, my + 1, common.GOLD_DARK)
    common.save(img, "decor_carpet_red.png", expect_size=(W, H))
    return img


# ---------------------------------------------------------------------------
# Build + preview
# ---------------------------------------------------------------------------

def build_all():
    return {
        "field": gen_field(),
        "field_young": gen_field_young(),
        "plaza": gen_plaza_stone(),
        "planks": gen_dock_planks(),
        "road": gen_road_dirt(),
        "canal": gen_canal_edge(),
        "scorched": gen_scorched(),
        "carpet": gen_carpet_red(),
    }


def _tile(img, nx, ny):
    out = common.canvas(img.width * nx, img.height * ny)
    for j in range(ny):
        for i in range(nx):
            common.paste(out, img, i * img.width, j * img.height)
    return out


def write_preview(imgs, out_path):
    """4x contact sheet on mid-grey; tileables shown as 2x2/2x1 grids."""
    items = [
        imgs["field"], imgs["field_young"], imgs["scorched"],
        _tile(imgs["plaza"], 2, 2), _tile(imgs["planks"], 2, 2),
        _tile(imgs["road"], 2, 2), _tile(imgs["canal"], 2, 1),
        _tile(imgs["carpet"], 1, 2), _tile(imgs["carpet"], 2, 1),
    ]
    pad, cols = 12, 3
    rows = []
    for i in range(0, len(items), cols):
        rows.append(items[i:i + cols])
    width = max(sum(im.width for im in row) + pad * (len(row) + 1)
                for row in rows)
    height = sum(max(im.height for im in row) for row in rows) \
        + pad * (len(rows) + 1)
    sheet = Image.new("RGBA", (width, height), (106, 106, 106, 255))
    y = pad
    for row in rows:
        x = pad
        rh = max(im.height for im in row)
        for im in row:
            sheet.alpha_composite(im, (x, y))
            x += im.width + pad
        y += rh + pad
    common.preview_scale(sheet, 4).save(out_path)
    print(f"wrote preview {out_path}")


if __name__ == "__main__":
    images = build_all()
    prev = os.environ.get("DECOR_PREVIEW")
    if prev:
        write_preview(images, prev)
