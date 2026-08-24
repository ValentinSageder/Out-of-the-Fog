"""Generator: farm-family town buildings §2a (+ burnt variants).

Writes into art/Towns/generated/ via common.save():
  market_stall.png          48x48   striped-canopy stall, goods on counter (+ _burnt)
  well.png                  32x40   stone well w/ little roof + bucket     (+ _burnt)
  barn.png                  96x88   big red-brown barn, double door, hay   (+ _burnt)
  windmill.png              80x128  stone tower, NO blades, hub pin        (+ _burnt)
  windmill_blades.png       64x64   4-blade wheel centered (rotates at runtime)
  windmill_blades_burnt.png 64x64   tattered charred wheel (custom, not
                                    common.burnt_variant — sails burn away,
                                    lattice stays)

Run: python3 gen_farm.py [--preview <dir>]
--preview additionally writes a 4x contact sheet PNG into <dir> for review.
"""

from __future__ import annotations

import random
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from common import (
    BLACK, CLOTH_RED, CLOTH_RED_DARK, CLOTH_WHITE, MARBLE, MARBLE_LIGHT,
    MARBLE_DARK, STONE, STONE_LIGHT, STONE_DARK, THATCH, THATCH_LIGHT,
    THATCH_DARK, ROOF_RED, ROOF_RED_LIGHT, ROOF_RED_DARK, WOOD, WOOD_LIGHT,
    WOOD_DARK, WOOD_PLANK, PATH_BROWN, PATH_DARK, GOLD, GOLD_LIGHT, GOLD_DARK,
    STEEL, STEEL_DARK, WATER, WATER_LIGHT, WATER_DARK, GRASS_BRIGHT,
    CHAR_BLACK, CHAR_GREY, ASH, EMBER_RED, FIRE_ORANGE,
    canvas, px, rect, hline, vline, dither_rect, outline, drop_shadow,
    wall_planks, wall_stone, window, door, burnt_variant, save, preview_scale,
)

from PIL import Image


# ---------------------------------------------------------------------------
# Private helpers (common.py must not be edited)
# ---------------------------------------------------------------------------

def _hip_roof(img, x, y, w, h, inset_top, base, light, dark, seed=0):
    """Front-facing hipped roof trapezoid: narrow lit ridge widening to
    full-width eaves, shingle course lines, dark sloping hip edges."""
    rng = random.Random(seed)
    hmax = max(1, h - 1)
    for i in range(h):
        yy = y + i
        t = i / hmax
        inset = int(round(inset_top * (1.0 - t)))
        x0, x1 = x + inset, x + w - 1 - inset
        if i < 2:
            c = light
        elif i >= h - 2:
            c = dark
        elif i % 3 == 0:
            c = dark
        else:
            c = base
        hline(img, x0, x1, yy, c)
        if x1 - x0 > 4 and 1 < i < h - 2 and c == base:
            for _ in range((x1 - x0) // 9 + 1):
                px(img, rng.randrange(x0 + 1, x1), yy,
                   light if rng.random() < 0.55 else dark)
        px(img, x0, yy, dark)
        px(img, x1, yy, dark)


def _diag(img, x0, y0, x1, y1, color, thick=2):
    """Stepped diagonal bar (for barn-door X braces)."""
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        bx = x0 + (x1 - x0) * i // steps
        by = y0 + (y1 - y0) * i // steps
        for k in range(thick):
            px(img, bx + k, by, color)


def _ellipse_fill(img, cx, cy, rx, ry, color):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        dy = (y - cy) / ry
        if dy * dy > 1.0:
            continue
        w = int(rx * (1.0 - dy * dy) ** 0.5 + 0.5)
        hline(img, cx - w, cx + w, y, color)


def _sill(img, x0, x1, y):
    hline(img, x0, x1, y, MARBLE)
    px(img, x0, y, MARBLE_DARK)
    px(img, x1, y, MARBLE_DARK)


# ---------------------------------------------------------------------------
# market_stall 48x48 — striped canopy, goods on the counter
# ---------------------------------------------------------------------------

def market_stall():
    img = canvas(48, 48)
    # side posts (behind the counter, holding the canopy)
    for pxx in (3, 43):
        rect(img, pxx, 16, 2, 28, WOOD_DARK)
        vline(img, pxx, 16, 43, WOOD)
    # shaded stall interior behind the goods (keeps outline() from drawing
    # a noisy black band between canopy and counter)
    rect(img, 5, 21, 38, 11, WOOD_DARK)
    hline(img, 5, 42, 21, WOOD)
    # counter: light plank front + countertop strip
    wall_planks(img, 5, 33, 38, 11, base=WOOD_PLANK, light=WOOD_LIGHT,
                dark=WOOD_DARK, seed=51)
    rect(img, 4, 31, 40, 1, WOOD_LIGHT)
    hline(img, 4, 43, 32, WOOD)
    hline(img, 5, 42, 43, WOOD_DARK)          # ground sill
    # goods sitting on the countertop -------------------------------------
    # crate of apples
    rect(img, 7, 25, 10, 6, WOOD_PLANK)
    hline(img, 7, 16, 25, WOOD_LIGHT)
    vline(img, 7, 25, 30, WOOD_DARK)
    vline(img, 16, 25, 30, WOOD_DARK)
    hline(img, 7, 16, 30, WOOD_DARK)
    for ax in (8, 11, 14):
        rect(img, ax, 23, 2, 2, CLOTH_RED)
        px(img, ax + 1, 23, CLOTH_RED_DARK)
    px(img, 9, 22, GRASS_BRIGHT)
    px(img, 15, 22, GRASS_BRIGHT)
    # cheese wheel
    rect(img, 20, 27, 8, 4, GOLD)
    hline(img, 21, 26, 26, GOLD_LIGHT)
    px(img, 20, 30, GOLD_DARK); px(img, 27, 30, GOLD_DARK)
    px(img, 22, 28, GOLD_DARK); px(img, 25, 29, GOLD_DARK)
    px(img, 26, 26, GOLD_DARK)                 # cut notch
    # grain sack with tied neck (pale so it pops on the dark interior)
    rect(img, 33, 22, 3, 2, THATCH)
    hline(img, 33, 35, 23, WOOD_DARK)          # tie
    rect(img, 31, 24, 7, 7, THATCH)
    hline(img, 31, 37, 24, THATCH_LIGHT)
    vline(img, 37, 24, 30, THATCH_DARK)
    hline(img, 31, 37, 30, THATCH_DARK)
    px(img, 33, 26, MARBLE_LIGHT); px(img, 34, 26, MARBLE_LIGHT)  # patch
    # striped canopy (trapezoid, seen from above-front) --------------------
    for i in range(16):
        yy = 4 + i
        t = i / 15.0
        inset = int(round(6 * (1.0 - t)))
        x0, x1 = 2 + inset, 45 - inset
        for x in range(x0, x1 + 1):
            red = ((x - 2) // 4) % 2 == 0
            if i == 0:
                c = ROOF_RED_LIGHT if red else MARBLE_LIGHT
            elif i >= 14:
                c = CLOTH_RED_DARK if red else MARBLE
            else:
                c = CLOTH_RED if red else CLOTH_WHITE
            px(img, x, yy, c)
    # scalloped hanging edge
    for s in range(2, 45, 4):
        red = ((s - 2) // 4) % 2 == 0
        c = CLOTH_RED_DARK if red else MARBLE
        px(img, s + 1, 20, c)
        px(img, s + 2, 20, c)
    outline(img)
    drop_shadow(img, 24, 46, 21)
    return img


# ---------------------------------------------------------------------------
# well 32x40 — stone ring, thatch roof, rope + bucket
# ---------------------------------------------------------------------------

def well():
    img = canvas(32, 40)
    # posts
    for pxx in (5, 25):
        rect(img, pxx, 9, 2, 19, WOOD_DARK)
        vline(img, pxx, 9, 27, WOOD)
    # crossbar + rope drum + crank handle
    rect(img, 5, 12, 22, 2, WOOD)
    hline(img, 5, 26, 13, WOOD_DARK)
    rect(img, 13, 11, 6, 3, WOOD_LIGHT)
    hline(img, 13, 18, 13, WOOD_DARK)
    px(img, 27, 12, STEEL_DARK); px(img, 28, 12, STEEL_DARK)
    px(img, 28, 13, STEEL_DARK); px(img, 28, 14, STEEL_DARK)
    # stone ring: front face, then top rim ellipse + dark mouth
    wall_stone(img, 4, 27, 25, 10, seed=52, brick_w=5, brick_h=4)
    px(img, 4, 36, (0, 0, 0, 0)); px(img, 28, 36, (0, 0, 0, 0))
    _ellipse_fill(img, 16, 26, 13, 4, STONE)
    rng = random.Random(52)
    for _ in range(16):
        fx = 5 + rng.randrange(23)
        fy = 23 + rng.randrange(6)
        px(img, fx, fy, STONE_LIGHT if rng.random() < 0.6 else STONE_DARK)
    hline(img, 11, 21, 22, STONE_LIGHT)        # lit top arc
    px(img, 8, 23, STONE_LIGHT); px(img, 24, 23, STONE_LIGHT)
    _ellipse_fill(img, 16, 26, 9, 2, BLACK)    # mouth
    hline(img, 12, 20, 27, WATER_DARK)
    px(img, 13, 27, WATER); px(img, 14, 27, WATER_LIGHT)
    px(img, 18, 27, WATER)
    # rope + hanging bucket (raised so the dark mouth stays visible)
    vline(img, 16, 14, 15, PATH_DARK)
    rect(img, 13, 16, 6, 1, STEEL_DARK)
    rect(img, 13, 17, 6, 4, WOOD)
    vline(img, 14, 17, 20, WOOD_LIGHT)
    vline(img, 17, 17, 20, WOOD_DARK)
    hline(img, 13, 18, 20, WOOD_DARK)
    # little thatch roof
    for i in range(9):
        yy = 1 + i
        t = i / 8.0
        inset = int(round(11 * (1.0 - t)))
        x0, x1 = 2 + inset, 29 - inset
        if i == 0:
            c = THATCH_LIGHT
        elif i % 3 == 2:
            c = THATCH_DARK
        else:
            c = THATCH
        hline(img, x0, x1, yy, c)
        px(img, x0, yy, THATCH_DARK)
        px(img, x1, yy, THATCH_DARK)
    outline(img)
    drop_shadow(img, 16, 38, 14)
    return img


# ---------------------------------------------------------------------------
# barn 96x88 — red-brown barn, huge white-trim double door, hay peeking
# ---------------------------------------------------------------------------

def barn():
    img = canvas(96, 88)
    # barn-red plank walls
    rect(img, 5, 38, 86, 47, ROOF_RED)
    rng = random.Random(53)
    for sx in range(11, 89, 6):
        vline(img, sx, 39, 83, ROOF_RED_DARK)
    for _ in range(150):
        px(img, 7 + rng.randrange(82), 39 + rng.randrange(45),
           ROOF_RED_LIGHT if rng.random() < 0.45 else ROOF_RED_DARK)
    hline(img, 5, 90, 84, ROOF_RED_DARK)       # ground sill
    # white corner trim
    rect(img, 5, 38, 2, 47, MARBLE)
    vline(img, 6, 38, 84, MARBLE_DARK)
    rect(img, 89, 38, 2, 47, MARBLE)
    vline(img, 89, 38, 84, MARBLE_DARK)
    # hayloft opening w/ hay bulging out
    rect(img, 39, 41, 18, 11, MARBLE)
    rect(img, 40, 42, 16, 9, WOOD_DARK)
    dither_rect(img, 40, 45, 16, 6, THATCH, THATCH_DARK, density=0.35, seed=6)
    px(img, 43, 44, THATCH_LIGHT); px(img, 48, 45, THATCH_LIGHT)
    px(img, 52, 44, THATCH_LIGHT); px(img, 45, 46, THATCH_LIGHT)
    hline(img, 41, 54, 51, THATCH)             # spill over the lip
    px(img, 44, 51, THATCH_LIGHT); px(img, 50, 51, THATCH_LIGHT)
    vline(img, 43, 52, 53, THATCH_DARK)        # hanging strands
    vline(img, 50, 52, 54, THATCH)
    px(img, 47, 52, THATCH_LIGHT)
    # side windows
    window(img, 14, 58, w=7, h=8)
    _sill(img, 13, 21, 66)
    window(img, 75, 58, w=7, h=8, glow=True)
    _sill(img, 74, 82, 66)
    # huge double door with white trim + X braces
    rect(img, 30, 52, 36, 2, MARBLE)
    rect(img, 30, 54, 2, 30, MARBLE)
    rect(img, 64, 54, 2, 30, MARBLE)
    hline(img, 31, 64, 53, MARBLE_DARK)
    for dx in (32, 48):                        # two 16px-wide door leaves
        rect(img, dx, 54, 16, 30, WOOD_PLANK)
        for sx in range(dx + 4, dx + 16, 4):
            vline(img, sx, 55, 82, WOOD_DARK)
        hline(img, dx, dx + 15, 54, WOOD_DARK)
        hline(img, dx, dx + 15, 83, WOOD_DARK)
        vline(img, dx, 54, 83, WOOD_DARK)
        vline(img, dx + 15, 54, 83, WOOD_DARK)
        _diag(img, dx + 1, 56, dx + 13, 81, MARBLE)
        _diag(img, dx + 13, 56, dx + 1, 81, MARBLE)
    px(img, 46, 69, GOLD); px(img, 49, 69, GOLD)   # handles
    for hx, hy in ((32, 57), (32, 79), (63, 57), (63, 79)):
        px(img, hx, hy, STEEL_DARK)            # hinges
    # haystack leaning on the left wall
    for y in range(73, 85):
        t = (y - 73) / 11.0
        half = int(2 + 9 * t)
        c = THATCH_LIGHT if y < 75 else THATCH
        hline(img, 15 - half, 15 + half, y, c)
    for _ in range(26):
        hy = 74 + rng.randrange(10)
        half = int(2 + 9 * ((hy - 73) / 11.0)) - 1
        px(img, 15 - half + rng.randrange(max(1, half * 2)), hy, THATCH_DARK)
    px(img, 13, 72, THATCH); px(img, 17, 72, THATCH_DARK)  # loose tufts
    # roof + weathervane
    _hip_roof(img, 1, 4, 94, 34, inset_top=26,
              base=WOOD, light=WOOD_LIGHT, dark=WOOD_DARK, seed=54)
    vline(img, 47, 0, 3, STEEL_DARK)
    hline(img, 44, 49, 1, STEEL_DARK)
    px(img, 43, 1, STEEL)
    px(img, 47, 0, GOLD)
    hline(img, 5, 90, 38, ROOF_RED_DARK)       # eave shadow on the wall top
    outline(img)
    drop_shadow(img, 48, 86, 45)
    return img


# ---------------------------------------------------------------------------
# windmill 80x128 — tapered stone tower, wooden cap, hub pin (NO blades)
# ---------------------------------------------------------------------------

def windmill():
    img = canvas(80, 128)
    cx = 40
    top_y, base_y = 31, 123

    def half_at(y):
        t = (y - top_y) / float(base_y - top_y)
        return int(round(14 + 12 * t))

    # tapered stone body with coursed bricks clipped to the taper
    for y in range(top_y, base_y + 1):
        half = half_at(y)
        x0, x1 = cx - half, cx + half - 1
        hline(img, x0, x1, y, STONE)
        i = y - top_y
        if i % 5 == 0:
            hline(img, x0, x1, y, STONE_DARK)
        else:
            off = 4 if (i // 5) % 2 else 0
            for sx in range(off, 80, 8):
                if x0 + 1 <= sx <= x1 - 1:
                    px(img, sx, y, STONE_DARK)
        px(img, x0, y, STONE_DARK)
        px(img, x1, y, STONE_DARK)
    rng = random.Random(55)
    for _ in range(240):
        y = top_y + rng.randrange(base_y - top_y + 1)
        half = half_at(y) - 2
        px(img, cx - half + rng.randrange(half * 2), y,
           STONE_LIGHT if rng.random() < 0.6 else STONE_DARK)
    # hub: big round axle mount near the top (blades attach here at runtime)
    for y in range(30, 43):
        for x in range(34, 47):
            d2 = (x - 40) ** 2 + (y - 36) ** 2
            if d2 <= 5.4 ** 2:
                px(img, x, y, BLACK)           # outline ring so the hub pops
            if d2 <= 4.4 ** 2:
                px(img, x, y, STEEL_DARK)
            if d2 <= 2.9 ** 2:
                px(img, x, y, WOOD)
    for bx, by in ((40, 32), (44, 36), (40, 40), (36, 36)):
        px(img, bx, by, STEEL)                 # rim bolts
    rect(img, 39, 35, 3, 3, WOOD_DARK)
    px(img, 40, 36, GOLD)                      # the pin itself
    # windows + arrow slit
    window(img, cx - 3, 50, w=7, h=8, glow=True)
    _sill(img, cx - 4, cx + 4, 58)
    window(img, cx - 3, 76, w=7, h=8)
    _sill(img, cx - 4, cx + 4, 84)
    rect(img, cx - 1, 90, 2, 6, WOOD_DARK)
    hline(img, cx - 2, cx + 1, 89, STONE_LIGHT)
    # door with stone arch lintel
    hline(img, 36, 43, 101, STONE_LIGHT)
    hline(img, 34, 45, 102, STONE_LIGHT)
    hline(img, 33, 46, 103, STONE_LIGHT)
    px(img, 37, 102, STONE_DARK); px(img, 42, 102, STONE_DARK)
    px(img, 35, 103, STONE_DARK); px(img, 44, 103, STONE_DARK)
    door(img, 34, 104, w=12, h=20)
    # wooden ledge ring where the cap sits
    hline(img, cx - 17, cx + 16, 29, WOOD_DARK)
    hline(img, cx - 17, cx + 16, 30, WOOD)
    # wooden cap (dome-ish, overhangs the tower)
    for i in range(23):
        yy = 6 + i
        t = i / 22.0
        half = int(round(4 + 14 * (t ** 0.55)))
        x0, x1 = cx - half, cx + half - 1
        if i < 2:
            c = WOOD_LIGHT
        elif i % 3 == 0:
            c = WOOD_DARK
        else:
            c = WOOD
        hline(img, x0, x1, yy, c)
        if x1 - x0 > 5 and c == WOOD:
            for _ in range((x1 - x0) // 10 + 1):
                px(img, rng.randrange(x0 + 1, x1), yy,
                   WOOD_LIGHT if rng.random() < 0.5 else WOOD_DARK)
        px(img, x0, yy, WOOD_DARK)
        px(img, x1, yy, WOOD_DARK)
    rect(img, 39, 3, 2, 2, GOLD)               # finial
    px(img, 39, 2, GOLD_LIGHT); px(img, 40, 2, GOLD_LIGHT)
    outline(img)
    drop_shadow(img, 40, 125, 28)
    return img


# ---------------------------------------------------------------------------
# windmill_blades 64x64 — 4-blade wheel centered (rotated at runtime)
# ---------------------------------------------------------------------------

def _blade_up(img, charred, seed):
    """One blade pointing up from the center: radial spar with a cloth sail
    on its left side (pinwheel layout). charred=True: sail burnt to rags."""
    rng = random.Random(seed)
    spar_c = CHAR_GREY if charred else WOOD
    spar_d = CHAR_BLACK if charred else WOOD_DARK
    rect(img, 31, 4, 2, 26, spar_c)            # spar y=4..29 -> hub
    vline(img, 32, 4, 29, spar_d)
    hline(img, 31, 32, 4, spar_d)
    if not charred:
        rect(img, 24, 6, 7, 19, CLOTH_WHITE)   # sail x=24..30, y=6..24
        vline(img, 24, 6, 24, MARBLE_DARK)     # outer hem
        vline(img, 30, 6, 24, MARBLE)          # shade toward the spar
        for yy in (11, 16, 21):
            hline(img, 25, 30, yy, MARBLE_DARK)
        hline(img, 24, 30, 24, MARBLE_DARK)
        hline(img, 25, 30, 6, MARBLE_LIGHT)
    else:
        for yy in (8, 13, 18, 23):             # bare lattice crossbars
            hline(img, 25, 30, yy, spar_d)
        for yy in range(6, 25):                # clinging rag remnants
            if rng.random() < 0.45:
                w = rng.randrange(1, 6)
                for x in range(31 - w, 31):
                    if rng.random() < 0.8:
                        px(img, x, yy, ASH if rng.random() < 0.6 else CHAR_GREY)
        px(img, 31, 5, EMBER_RED)
        px(img, 32, rng.randrange(8, 26), EMBER_RED)
        px(img, rng.randrange(26, 31), rng.randrange(7, 24), FIRE_ORANGE)


def windmill_blades(charred=False):
    img = canvas(64, 64)
    for k in range(4):
        layer = canvas(64, 64)
        _blade_up(layer, charred, seed=60 + k)
        for _ in range(k):
            layer = layer.transpose(Image.ROTATE_90)
        img.alpha_composite(layer)
    # hub disc
    hub = CHAR_BLACK if charred else WOOD_DARK
    rim = CHAR_GREY if charred else WOOD
    for y in range(26, 38):
        for x in range(26, 38):
            d2 = (x - 31.5) ** 2 + (y - 31.5) ** 2
            if d2 <= 5.3 ** 2:
                px(img, x, y, hub)
    for y in range(26, 38):
        for x in range(26, 38):
            d2 = (x - 31.5) ** 2 + (y - 31.5) ** 2
            if 4.0 ** 2 <= d2 <= 5.3 ** 2 and (x + y) < 61:
                px(img, x, y, rim)
    rect(img, 30, 30, 4, 4, STEEL_DARK)
    for cxx, cyy in ((30, 30), (33, 30), (30, 33), (33, 33)):
        px(img, cxx, cyy, hub)
    rect(img, 31, 31, 2, 2, EMBER_RED if charred else GOLD)
    outline(img)
    return img       # no drop shadow: the wheel is rotated at runtime


# ---------------------------------------------------------------------------
# Build + save
# ---------------------------------------------------------------------------

BUILDINGS = [
    ("market_stall", market_stall, (48, 48), 15),
    ("well", well, (32, 40), 16),
    ("barn", barn, (96, 88), 17),
    ("windmill", windmill, (80, 128), 18),
]


def main() -> int:
    made = []            # (name, intact, burnt)
    for name, fn, size, burn_seed in BUILDINGS:
        img = fn()
        save(img, f"{name}.png", expect_size=size)
        burnt = burnt_variant(img, seed=burn_seed)
        save(burnt, f"{name}_burnt.png", expect_size=size)
        made.append((name, img, burnt))
    blades = windmill_blades(False)
    save(blades, "windmill_blades.png", expect_size=(64, 64))
    blades_burnt = windmill_blades(True)
    save(blades_burnt, "windmill_blades_burnt.png", expect_size=(64, 64))
    made.append(("windmill_blades", blades, blades_burnt))

    if "--preview" in sys.argv:
        out_dir = sys.argv[sys.argv.index("--preview") + 1]
        pad, scale = 12, 4
        cols_w = [im.width * scale for _, im, _ in made]
        row_h = [max(im.height for _, im, _ in made) * scale,
                 max(b.height for _, _, b in made) * scale]
        sheet = Image.new(
            "RGBA",
            (sum(cols_w) + pad * (len(made) + 1), sum(row_h) + pad * 3),
            (106, 106, 106, 255))
        x = pad
        for i, (_, im, b) in enumerate(made):
            sheet.alpha_composite(preview_scale(im, scale), (x, pad))
            sheet.alpha_composite(preview_scale(b, scale),
                                  (x, pad * 2 + row_h[0]))
            x += cols_w[i] + pad
        os.makedirs(out_dir, exist_ok=True)
        p = os.path.join(out_dir, "farm_contact_sheet.png")
        sheet.save(p)
        print(f"wrote preview {p}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
