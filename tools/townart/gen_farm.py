"""Farm-family town buildings: market stall, well, barn, windmill (+blades).

Writes into art/Towns/generated/ via common.save():
  market_stall.png 48x48        + market_stall_burnt.png
  well.png 32x40                + well_burnt.png
  barn.png 96x88                + barn_burnt.png
  windmill.png 80x128 (no blades, hub pin visible) + windmill_burnt.png
  windmill_blades.png 64x64 (4-blade wheel, rotate at runtime)
  windmill_blades_burnt.png 64x64 (tattered)

Deterministic (fixed seeds). python3 runnable.
"""

from __future__ import annotations

import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402


# ---------------------------------------------------------------------------
# Private helpers (common.py must not be edited)
# ---------------------------------------------------------------------------

def _disk(img, cx, cy, r, color):
    """Filled disk centered on pixel-ish coords (cx, cy may be *.5)."""
    for yy in range(int(cy - r) - 1, int(cy + r) + 2):
        for xx in range(int(cx - r) - 1, int(cx + r) + 2):
            if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r:
                common.px(img, xx, yy, color)


def _char_texture(img, seed):
    """Post-pass over common.burnt_variant output: break up the solid
    CHAR_BLACK mass with grey/ash dithering + low smoldering embers."""
    rng = random.Random(seed)
    data = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = data[x, y]
            if a != 255 or (r, g, b) == common.BLACK[:3]:
                continue
            if (r, g, b) == common.CHAR_BLACK[:3]:
                roll = rng.random()
                if roll < 0.15:
                    data[x, y] = common.CHAR_GREY
                elif roll < 0.19:
                    data[x, y] = common.ASH
            elif (r, g, b) == common.CHAR_GREY[:3]:
                if rng.random() < 0.12:
                    data[x, y] = common.ASH
    for _ in range(max(8, w * h // 320)):
        x = rng.randrange(w)
        y = rng.randrange(h // 2, h)
        r, g, b, a = data[x, y]
        if a == 255 and (r, g, b) != common.BLACK[:3]:
            data[x, y] = (common.EMBER_RED if rng.random() < 0.7
                          else common.FIRE_ORANGE)
    return img


def _gable_roof(img, y0, y1, ridge_l, ridge_r, full_l, full_r, base, light,
                dark, flare_rows=None):
    """Front-facing gable roof: ridge line flaring to full width."""
    flare = flare_rows or (y1 - y0)
    for y in range(y0, y1 + 1):
        t = min(1.0, (y - y0) / max(1, flare))
        left = round(ridge_l + (full_l - ridge_l) * t)
        right = round(ridge_r + (full_r - ridge_r) * t)
        i = y - y0
        if i == 0:
            c = light
        elif i % 3 == 0:
            c = dark
        elif i % 3 == 1:
            c = base
        else:
            c = base
        common.hline(img, left, right, y, c)
        # sloped edge shading
        common.px(img, left, y, light)
        common.px(img, right, y, dark)
    common.hline(img, full_l, full_r, y1, dark)


# ---------------------------------------------------------------------------
# Market stall 48x48 — striped canopy, goods on the counter
# ---------------------------------------------------------------------------

def build_market_stall() -> Image.Image:
    img = common.canvas(48, 48)
    common.drop_shadow(img, 24, 43, 21)

    # posts (canopy corners down to the ground)
    for px0 in (3, 43):
        common.rect(img, px0, 16, 2, 27, common.WOOD)
        common.vline(img, px0 + 1, 16, 42, common.WOOD_DARK)

    # counter: top surface + plank front
    common.rect(img, 4, 27, 40, 3, common.WOOD_LIGHT)
    common.hline(img, 4, 43, 29, common.WOOD)
    common.wall_planks(img, 5, 30, 38, 12, seed=31)
    common.hline(img, 4, 43, 42, common.WOOD_DARK)

    # goods on the counter --------------------------------------------------
    # crate of apples (left)
    common.rect(img, 7, 21, 10, 7, common.WOOD_PLANK)
    common.hline(img, 7, 16, 21, common.WOOD_LIGHT)
    common.vline(img, 7, 21, 27, common.WOOD_DARK)
    common.vline(img, 16, 21, 27, common.WOOD_DARK)
    for ax, ay in ((9, 20), (12, 20), (15, 20), (10, 22), (13, 22)):
        common.px(img, ax, ay, common.CLOTH_RED)
        common.px(img, ax + 1, ay, common.CLOTH_RED_DARK)
    # bread / cheese stack (middle)
    common.rect(img, 20, 23, 8, 3, common.GOLD_LIGHT)
    common.rect(img, 21, 21, 6, 2, common.GOLD)
    common.hline(img, 21, 26, 25, common.GOLD_DARK)
    common.px(img, 23, 20, common.GOLD_LIGHT)
    # greens basket (right)
    common.rect(img, 31, 23, 9, 5, common.WOOD)
    common.hline(img, 31, 39, 27, common.WOOD_DARK)
    for gx, gy in ((32, 21), (34, 20), (36, 21), (38, 20), (33, 22), (37, 22)):
        common.px(img, gx, gy, common.GRASS_BRIGHT)
        common.px(img, gx + 1, gy, common.CLOTH_GREEN)
        common.px(img, gx, gy + 1, common.CLOTH_GREEN_DARK)

    # striped canopy (drawn last, on top) -----------------------------------
    full_l, full_r = 1, 46
    stripe_w = 5
    for y in range(4, 17):
        t = min(1.0, (y - 4) / 4.0)
        left = round(6 + (full_l - 6) * t)
        right = round(41 + (full_r - 41) * t)
        for x in range(left, right + 1):
            red = ((x - full_l) // stripe_w) % 2 == 0
            if y < 6:
                c = common.ROOF_RED_LIGHT if red else common.MARBLE_LIGHT
            elif y >= 15:
                c = common.ROOF_RED_DARK if red else common.MARBLE
            else:
                c = common.ROOF_RED if red else common.CLOTH_WHITE
            common.px(img, x, y, c)
    # scalloped hem
    for x in range(full_l, full_r + 1):
        k = (x - full_l) % stripe_w
        red = ((x - full_l) // stripe_w) % 2 == 0
        if 1 <= k <= 3:
            common.px(img, x, 17,
                      common.ROOF_RED_DARK if red else common.MARBLE_DARK)

    common.outline(img)
    return img


# ---------------------------------------------------------------------------
# Well 32x40 — stone ring, little roof, bucket on a rope
# ---------------------------------------------------------------------------

def build_well() -> Image.Image:
    img = common.canvas(32, 40)
    common.drop_shadow(img, 16, 37, 14)

    # stone ring: rim top with water hole, then brick front face
    common.rect(img, 2, 23, 28, 6, common.STONE)
    common.hline(img, 3, 28, 23, common.STONE_LIGHT)
    common.px(img, 2, 23, common.STONE_LIGHT)
    common.px(img, 29, 23, common.STONE_DARK)
    # water hole (rounded ends)
    common.rect(img, 7, 24, 18, 4, common.WATER_DARK)
    common.px(img, 7, 24, common.STONE)
    common.px(img, 24, 24, common.STONE)
    common.px(img, 7, 27, common.STONE)
    common.px(img, 24, 27, common.STONE)
    common.hline(img, 9, 22, 24, common.STONE_DARK)
    common.px(img, 10, 26, common.WATER)
    common.px(img, 11, 26, common.WATER)
    common.px(img, 20, 25, common.WATER)
    # front face
    common.wall_stone(img, 2, 29, 28, 8, seed=17, brick_w=6, brick_h=4)
    common.hline(img, 2, 29, 36, common.STONE_DARK)

    # posts (planted on the rim)
    for px0 in (4, 26):
        common.rect(img, px0, 9, 2, 15, common.WOOD)
        common.vline(img, px0 + 1, 9, 23, common.WOOD_DARK)

    # windlass bar + crank handle
    common.hline(img, 5, 26, 12, common.WOOD)
    common.hline(img, 5, 26, 13, common.WOOD_DARK)
    common.px(img, 28, 12, common.WOOD_DARK)
    common.px(img, 28, 13, common.WOOD_DARK)
    common.px(img, 28, 14, common.WOOD_LIGHT)

    # rope + hanging bucket (clear gap above the rim)
    common.vline(img, 15, 14, 16, common.THATCH_DARK)
    common.rect(img, 12, 17, 7, 5, common.WOOD)
    common.hline(img, 12, 18, 17, common.WOOD_LIGHT)
    common.hline(img, 13, 17, 19, common.WOOD_DARK)
    common.hline(img, 12, 18, 21, common.WOOD_DARK)
    common.vline(img, 18, 17, 21, common.WOOD_DARK)

    # little gable roof
    _gable_roof(img, 2, 9, 12, 19, 0, 31, common.ROOF_RED,
                common.ROOF_RED_LIGHT, common.ROOF_RED_DARK)

    common.outline(img)
    return img


# ---------------------------------------------------------------------------
# Barn 96x88 — red-brown, gambrel roof, huge double door, hay
# ---------------------------------------------------------------------------

def _barn_roof(img):
    rng = random.Random(41)
    # upper (shallow) slope
    for y in range(4, 18):
        t = (y - 4) / 13.0
        left = round(26 + (8 - 26) * t)
        right = round(69 + (87 - 69) * t)
        i = y - 4
        if i == 0:
            c = common.WOOD_LIGHT
        elif i % 3 == 0:
            c = common.WOOD_DARK
        else:
            c = common.WOOD
        common.hline(img, left, right, y, c)
        common.px(img, left, y, common.WOOD_LIGHT)
        common.px(img, right, y, common.WOOD_DARK)
    common.hline(img, 8, 87, 18, common.WOOD_DARK)  # gambrel break
    # lower (steep) slope
    for y in range(19, 36):
        t = (y - 19) / 16.0
        left = round(8 + (2 - 8) * t)
        right = round(87 + (93 - 87) * t)
        i = y - 19
        c = common.WOOD_DARK if i % 3 == 2 else common.WOOD
        common.hline(img, left, right, y, c)
        common.px(img, left, y, common.WOOD_LIGHT)
        common.px(img, right, y, common.WOOD_DARK)
    # shingle flecks (clipped inside the roof slopes)
    def roof_edges(y):
        if y < 18:
            t = (y - 4) / 13.0
            return (round(26 + (8 - 26) * t), round(69 + (87 - 69) * t))
        t = (y - 19) / 16.0
        return (round(8 + (2 - 8) * t), round(87 + (93 - 87) * t))

    for _ in range(60):
        y = rng.randrange(5, 35)
        left, right = roof_edges(y)
        x = left + 1 + rng.randrange(max(1, right - left - 1))
        common.px(img, x, y,
                  common.WOOD_LIGHT if rng.random() < 0.5 else common.WOOD_DARK)
    common.hline(img, 2, 93, 35, common.WOOD_DARK)
    # hay-loft dormer opening on the lower slope
    common.rect(img, 40, 20, 16, 14, common.CLOTH_WHITE)
    common.rect(img, 42, 22, 12, 12, common.WOOD_DARK)
    common.rect(img, 43, 27, 10, 7, common.THATCH)
    rng2 = random.Random(43)
    for _ in range(10):
        common.px(img, 43 + rng2.randrange(10), 27 + rng2.randrange(7),
                  common.THATCH_LIGHT if rng2.random() < 0.6
                  else common.THATCH_DARK)
    common.hline(img, 43, 52, 27, common.THATCH_DARK)
    # hay tuft dangling out of the loft
    common.px(img, 45, 34, common.THATCH)
    common.px(img, 49, 34, common.THATCH_DARK)


def build_barn() -> Image.Image:
    img = common.canvas(96, 88)
    common.drop_shadow(img, 48, 81, 44)

    # walls: red-brown vertical boards
    common.rect(img, 4, 36, 88, 44, common.ROOF_RED)
    for sx in range(6, 92, 5):
        common.vline(img, sx, 37, 79, common.ROOF_RED_DARK)
    rng = random.Random(47)
    for _ in range(90):
        x = 5 + rng.randrange(86)
        y = 38 + rng.randrange(41)
        common.px(img, x, y,
                  common.ROOF_RED_LIGHT if rng.random() < 0.4
                  else common.ROOF_RED_DARK)
    common.hline(img, 4, 91, 36, common.ROOF_RED_DARK)   # eave shadow
    common.hline(img, 4, 91, 37, common.ROOF_RED_DARK)
    common.hline(img, 5, 90, 38, common.ROOF_RED_LIGHT)
    common.hline(img, 4, 91, 79, common.ROOF_RED_DARK)
    # white corner trim
    common.vline(img, 4, 38, 79, common.CLOTH_WHITE)
    common.vline(img, 91, 38, 79, common.CLOTH_WHITE)

    # huge double door with white frame + X braces
    common.rect(img, 31, 50, 34, 30, common.CLOTH_WHITE)
    common.rect(img, 33, 52, 30, 28, common.WOOD_DARK)
    for x0, x1 in ((33, 46), (49, 62)):
        for sx in range(x0 + 1, x1, 3):
            common.vline(img, sx, 52, 79, common.WOOD)
        # X brace
        h = 28
        for i in range(h):
            t = i / (h - 1)
            xa = round(x0 + 1 + (x1 - 2 - (x0 + 1)) * t)
            xb = round(x1 - 2 + ((x0 + 1) - (x1 - 2)) * t)
            common.px(img, xa, 52 + i, common.CLOTH_WHITE)
            common.px(img, xb, 52 + i, common.CLOTH_WHITE)
    # dark gap between the door leaves, hay spilling out at the bottom
    common.rect(img, 47, 52, 2, 28, common.CHAR_BLACK)
    rng3 = random.Random(53)
    for _ in range(26):
        x = 43 + rng3.randrange(10)
        y = 73 + rng3.randrange(7)
        if y > 79:
            continue
        roll = rng3.random()
        c = (common.THATCH_LIGHT if roll < 0.3
             else common.THATCH if roll < 0.75 else common.THATCH_DARK)
        common.px(img, x, y, c)
    common.rect(img, 45, 77, 6, 3, common.THATCH)
    common.px(img, 46, 76, common.THATCH_LIGHT)
    common.px(img, 49, 76, common.THATCH)

    # hay bale left of the door (rounded top, strand texture, twine ties)
    common.hline(img, 11, 22, 63, common.THATCH_LIGHT)
    common.hline(img, 10, 23, 64, common.THATCH_LIGHT)
    common.rect(img, 9, 65, 16, 15, common.THATCH)
    rng4 = random.Random(59)
    for _ in range(34):
        x = 9 + rng4.randrange(16)
        y = 65 + rng4.randrange(14)
        roll = rng4.random()
        c = (common.THATCH_LIGHT if roll < 0.4
             else common.THATCH_DARK if roll < 0.8 else common.GOLD)
        common.px(img, x, y, c)
    for tx in (13, 20):  # twine ties
        common.vline(img, tx, 63 if tx == 13 else 64, 79, common.WOOD_DARK)
    common.hline(img, 9, 24, 79, common.THATCH_DARK)
    common.vline(img, 24, 65, 79, common.THATCH_DARK)
    # loose straw at the bale's foot
    common.px(img, 7, 79, common.THATCH)
    common.px(img, 26, 79, common.THATCH_DARK)

    # window right of the door
    common.rect(img, 70, 54, 12, 12, common.CLOTH_WHITE)
    common.window(img, 72, 56, 8, 8)

    _barn_roof(img)

    common.outline(img)
    return img


# ---------------------------------------------------------------------------
# Windmill 80x128 — tapered stone tower, wooden cap, hub pin (NO blades)
# ---------------------------------------------------------------------------

def _tower_edges(y):
    """Left/right edge of the tapered tower at row y (28..119)."""
    t = (y - 28) / 91.0
    half = 23 + (31 - 23) * t
    return round(40 - half), round(40 + half - 1)


def build_windmill() -> Image.Image:
    img = common.canvas(80, 128)
    common.drop_shadow(img, 40, 120, 33)

    # tapered stone tower ---------------------------------------------------
    for y in range(28, 120):
        left, right = _tower_edges(y)
        common.hline(img, left, right, y, common.STONE)
    # courses + joints, clipped to the taper
    course_h = 5
    for ci, y in enumerate(range(30, 120, course_h)):
        left, right = _tower_edges(y)
        common.hline(img, left, right, y, common.STONE_DARK)
        off = 4 if ci % 2 else 0
        for jx in range(left + 2 + off, right - 1, 8):
            for jy in range(y + 1, min(y + course_h, 120)):
                jl, jr = _tower_edges(jy)
                if jl < jx < jr:
                    common.px(img, jx, jy, common.STONE_DARK)
    rng = random.Random(61)
    for _ in range(170):
        y = 29 + rng.randrange(90)
        left, right = _tower_edges(y)
        x = left + rng.randrange(max(1, right - left))
        common.px(img, x, y,
                  common.STONE_LIGHT if rng.random() < 0.6
                  else common.STONE_DARK)
    # side shading
    for y in range(28, 120):
        left, right = _tower_edges(y)
        common.px(img, left, y, common.STONE_LIGHT)
        common.px(img, left + 1, y, common.STONE_LIGHT)
        common.px(img, right, y, common.STONE_DARK)
        common.px(img, right - 1, y, common.STONE_DARK)
    bot_l, bot_r = _tower_edges(119)
    common.hline(img, bot_l, bot_r, 119, common.STONE_DARK)

    # windows + door
    common.window(img, 37, 62, 6, 8)
    common.window(img, 37, 86, 6, 8, glow=True)
    common.rect(img, 32, 100, 16, 20, common.STONE_DARK)   # door surround
    common.rect(img, 34, 102, 12, 18, common.WOOD_DARK)
    common.hline(img, 35, 44, 102, common.WOOD)
    for sx in range(35, 46, 3):
        common.vline(img, sx, 103, 119, common.WOOD)
    common.px(img, 43, 111, common.GOLD)
    common.hline(img, 33, 46, 119, common.STONE_LIGHT)     # doorstep

    # wooden cap ------------------------------------------------------------
    for y in range(6, 26):
        t = (y - 6) / 19.0
        half = 6 + (22 - 6) * t
        left = round(40 - half)
        right = round(40 + half - 1)
        i = y - 6
        if i < 2:
            c = common.WOOD_LIGHT
        elif i % 3 == 0:
            c = common.WOOD_DARK
        else:
            c = common.WOOD
        common.hline(img, left, right, y, c)
        common.px(img, left, y, common.WOOD_LIGHT)
        common.px(img, right, y, common.WOOD_DARK)
    # cap seams
    for sx in (32, 40, 48):
        for y in range(10, 26):
            t = (y - 6) / 19.0
            half = 6 + (22 - 6) * t
            if 40 - half < sx < 40 + half - 1:
                common.px(img, sx, y, common.WOOD_DARK)
    common.px(img, 39, 4, common.WOOD_DARK)                # finial
    common.px(img, 40, 4, common.WOOD_DARK)
    common.px(img, 39, 5, common.WOOD)
    common.px(img, 40, 5, common.WOOD)
    # brim over the tower top
    common.hline(img, 16, 63, 26, common.WOOD_DARK)
    common.hline(img, 16, 63, 27, common.WOOD)
    common.hline(img, 17, 62, 28, common.WOOD_DARK)

    # hub pin (blade wheel mounts here at runtime) --------------------------
    _disk(img, 40, 43, 6, common.WOOD_DARK)
    _disk(img, 40, 43, 4.2, common.WOOD)
    common.px(img, 37, 41, common.WOOD_LIGHT)
    common.rect(img, 39, 42, 3, 3, common.GOLD)
    common.px(img, 39, 42, common.GOLD_LIGHT)
    common.px(img, 41, 44, common.GOLD_DARK)

    common.outline(img)
    return img


# ---------------------------------------------------------------------------
# Windmill blades 64x64 — 4-blade wheel centered, rotated at runtime
# ---------------------------------------------------------------------------

def _blade_up(seed: int, burnt: bool) -> Image.Image:
    """One blade pointing up on a 64x64 canvas, centered on (31.5, 31.5)."""
    img = common.canvas(64, 64)
    rng = random.Random(seed)
    spar = common.CHAR_BLACK if burnt else common.WOOD
    spar_d = common.CHAR_GREY if burnt else common.WOOD_DARK

    # spar (2px, straddling the rotation center column)
    common.vline(img, 31, 5, 30, spar)
    common.vline(img, 32, 5, 30, spar_d)
    # tip crossbar
    common.hline(img, 30, 41, 5, spar)
    common.hline(img, 30, 41, 6, spar_d)

    # sail lattice to the right of the spar (pinwheel layout)
    def sail_w(y):
        if y < 16:
            return 9
        if y < 22:
            return 7
        return 5

    holes = set()
    if burnt:
        for _ in range(7):
            hx = 33 + rng.randrange(8)
            hy = 8 + rng.randrange(18)
            hw = 2 + rng.randrange(3)
            hh = 2 + rng.randrange(3)
            for yy in range(hy, hy + hh):
                for xx in range(hx, hx + hw):
                    holes.add((xx, yy))

    for y in range(7, 28):
        w = sail_w(y)
        for x in range(33, 33 + w):
            if burnt:
                if (x, y) in holes or rng.random() < 0.18:
                    continue
                roll = rng.random()
                c = (common.EMBER_RED if roll < 0.06
                     else common.ASH if roll < 0.5 else common.CHAR_GREY)
            else:
                edge = x == 32 + w
                grid = (y - 7) % 5 == 4
                c = (common.MARBLE_DARK if (edge or grid)
                     else common.CLOTH_WHITE)
            common.px(img, x, y, c)
    if not burnt:
        # canvas highlight strip near the spar
        common.vline(img, 33, 8, 26, common.MARBLE_LIGHT)
    return img


def build_blades(burnt: bool = False) -> Image.Image:
    img = common.canvas(64, 64)
    for i in range(4):
        blade = _blade_up(seed=71 + i * 13, burnt=burnt)
        for _ in range(i):
            blade = blade.transpose(Image.ROTATE_90)
        common.paste(img, blade, 0, 0)
    # hub (centered on the true rotation center 31.5, 31.5)
    if burnt:
        _disk(img, 31.5, 31.5, 6.2, common.CHAR_BLACK)
        _disk(img, 31.5, 31.5, 4.0, common.CHAR_GREY)
        common.rect(img, 31, 31, 2, 2, common.EMBER_RED)
    else:
        _disk(img, 31.5, 31.5, 6.2, common.WOOD_DARK)
        _disk(img, 31.5, 31.5, 4.0, common.WOOD)
        common.rect(img, 31, 31, 2, 2, common.GOLD)
        common.px(img, 31, 31, common.GOLD_LIGHT)
    common.outline(img)
    return img


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def build_all() -> dict:
    """Build every sprite; returns {filename: Image} after saving."""
    out = {}

    stall = build_market_stall()
    common.save(stall, "market_stall.png", expect_size=(48, 48))
    stall_b = _char_texture(common.burnt_variant(stall, seed=101), 201)
    common.save(stall_b, "market_stall_burnt.png", expect_size=(48, 48))
    out["market_stall.png"] = stall
    out["market_stall_burnt.png"] = stall_b

    well = build_well()
    common.save(well, "well.png", expect_size=(32, 40))
    well_b = _char_texture(common.burnt_variant(well, seed=103), 203)
    common.save(well_b, "well_burnt.png", expect_size=(32, 40))
    out["well.png"] = well
    out["well_burnt.png"] = well_b

    barn = build_barn()
    common.save(barn, "barn.png", expect_size=(96, 88))
    barn_b = _char_texture(common.burnt_variant(barn, seed=107), 207)
    common.save(barn_b, "barn_burnt.png", expect_size=(96, 88))
    out["barn.png"] = barn
    out["barn_burnt.png"] = barn_b

    mill = build_windmill()
    common.save(mill, "windmill.png", expect_size=(80, 128))
    mill_b = _char_texture(common.burnt_variant(mill, seed=109), 209)
    common.save(mill_b, "windmill_burnt.png", expect_size=(80, 128))
    out["windmill.png"] = mill
    out["windmill_burnt.png"] = mill_b

    blades = build_blades(burnt=False)
    common.save(blades, "windmill_blades.png", expect_size=(64, 64))
    blades_b = build_blades(burnt=True)
    common.save(blades_b, "windmill_blades_burnt.png", expect_size=(64, 64))
    out["windmill_blades.png"] = blades
    out["windmill_blades_burnt.png"] = blades_b

    return out


if __name__ == "__main__":
    build_all()
