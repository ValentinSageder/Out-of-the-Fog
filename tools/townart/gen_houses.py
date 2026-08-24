"""Houses + town hall (art manifest section 2a subset).

Generates into art/Towns/generated/:
  house_wood_a.png  64x80   timber cottage, thatch roof
  house_wood_b.png  64x80   variant: red shingle roof, door left, shutters
  house_stone_a.png 64x88   stone house, slate roof
  town_hall.png     96x104  half-timber hall with notice-board porch
plus matching <name>_burnt.png at identical canvas sizes.

Run: python3 tools/townart/gen_houses.py
"""

from __future__ import annotations

import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import common
from common import (
    WOOD, WOOD_LIGHT, WOOD_DARK, WOOD_PLANK,
    STONE, STONE_LIGHT, STONE_DARK,
    THATCH, THATCH_LIGHT, THATCH_DARK,
    ROOF_RED, ROOF_RED_LIGHT, ROOF_RED_DARK,
    ROOF_SLATE, ROOF_SLATE_LIGHT, ROOF_SLATE_DARK,
    ROOF_BLUE, ROOF_BLUE_LIGHT, ROOF_BLUE_DARK,
    MARBLE, MARBLE_LIGHT, MARBLE_DARK,
    GOLD, GOLD_LIGHT, GOLD_DARK,
    GRASS_BRIGHT, CLOTH_RED, CLOTH_RED_DARK, CLOTH_GREEN, CLOTH_WHITE,
    CHAR_BLACK, CHAR_GREY, ASH, EMBER_RED, FIRE_ORANGE,
    canvas, px, rect, hline, vline, outline, drop_shadow,
    wall_planks, wall_stone, window, door, banner, burnt_variant, save,
)


# ---------------------------------------------------------------------------
# Private helpers (this file only — common.py stays untouched)
# ---------------------------------------------------------------------------

def _hip_roof(img, x, y, w, h, base, light, dark, inset_top, style, seed):
    """Front-facing hip roof: trapezoid with straight diagonal sides,
    shingle/thatch/plain texture, light ridge and dark eaves."""
    rng = random.Random(seed)

    def ins(i):
        t = (h - 1 - i) / max(1, (h - 1))
        return int(round(inset_top * t))

    for i in range(h):
        x0, x1 = x + ins(i), x + w - 1 - ins(i)
        if i <= 1:
            c = light
        elif i == h - 1 or (i % 3 == 0):
            c = dark
        else:
            c = base
        hline(img, x0, x1, y + i, c)
    # hip edge shading
    for i in range(2, h):
        px(img, x + ins(i), y + i, dark)
        px(img, x + w - 1 - ins(i), y + i, dark)

    if style == "thatch":
        for _ in range((w * h) // 12):
            i = rng.randrange(3, h - 1)
            x0, x1 = x + ins(i) + 1, x + w - 2 - ins(i)
            if x1 <= x0:
                continue
            xx = rng.randrange(x0, x1)
            c = light if rng.random() < (0.65 if i < h // 2 else 0.3) else dark
            px(img, xx, y + i, c)
            if xx + 1 <= x1:
                px(img, xx + 1, y + i, c)
        # a few vertical straw streaks
        for _ in range(w // 6):
            i = rng.randrange(4, h - 5)
            x0, x1 = x + ins(i) + 1, x + w - 2 - ins(i)
            if x1 <= x0:
                continue
            xx = rng.randrange(x0, x1)
            vline(img, xx, y + i, y + i + 2, dark)
        # ragged overhang below the eaves
        for xx in range(x + 3, x + w - 3, 4):
            if rng.random() < 0.85:
                px(img, xx, y + h, THATCH_DARK)
    elif style == "shingle":
        for i in range(3, h - 3, 3):
            off = 3 if (i // 3) % 2 else 0
            bound = ins(i + 2)
            for xx in range(x + bound + 2 + off, x + w - 2 - bound, 6):
                vline(img, xx, y + i + 1, y + i + 2, dark)


def _chimney(img, x, y, w, h):
    """Stone chimney stack (no soft smoke pixels — hard-pixel rule)."""
    rect(img, x - 1, y, w + 2, 2, STONE_LIGHT)
    hline(img, x - 1, x + w, y + 1, STONE_DARK)
    wall_stone(img, x, y + 2, w, h - 2, brick_w=3, brick_h=3, seed=9)


def _flower_box(img, x, y, w, seed):
    rng = random.Random(seed)
    for xx in range(x + 1, x + w - 1):
        if rng.random() < 0.85:
            px(img, xx, y - 1, GRASS_BRIGHT)
    i = 0
    for xx in range(x + 1, x + w - 1, 2):
        px(img, xx, y - 2, CLOTH_RED if i % 2 == 0 else GOLD_LIGHT)
        i += 1
    rect(img, x, y, w, 2, WOOD)
    hline(img, x, x + w - 1, y + 1, WOOD_DARK)


def _step_stones(img, cx, y):
    rect(img, cx - 4, y, 5, 2, STONE_LIGHT)
    px(img, cx - 4, y, STONE)
    px(img, cx, y + 1, STONE)
    rect(img, cx + 2, y + 1, 4, 2, STONE)
    px(img, cx + 5, y + 1, STONE_LIGHT)


def _woodpile(img, x, base_y):
    for lx, ly in ((x, base_y - 3), (x + 4, base_y - 3), (x + 8, base_y - 3),
                   (x + 2, base_y - 6), (x + 6, base_y - 6)):
        rect(img, lx, ly, 4, 3, WOOD_DARK)
        px(img, lx + 1, ly + 1, WOOD_LIGHT)
        px(img, lx + 2, ly + 1, WOOD_LIGHT)


def _plaster_wall(img, x, y, w, h, seed):
    rect(img, x, y, w, h, MARBLE)
    rng = random.Random(seed)
    for _ in range(int(w * h * 0.05)):
        xx, yy = x + rng.randrange(w), y + rng.randrange(h)
        px(img, xx, yy, MARBLE_DARK if rng.random() < 0.7 else MARBLE_LIGHT)


def _timber_grid(img, x, y, w, h, vxs, hys):
    for hy in hys:
        rect(img, x, hy, w, 2, WOOD_DARK)
    for vx in vxs:
        rect(img, vx, y, 2, h, WOOD_DARK)


def _line(img, x0, y0, x1, y1, c, thick=1):
    dx, dy = abs(x1 - x0), abs(y1 - y0)
    sx, sy = (1 if x1 >= x0 else -1), (1 if y1 >= y0 else -1)
    err, x, y = dx - dy, x0, y0
    while True:
        for t in range(thick):
            px(img, x + t, y, c)
        if x == x1 and y == y1:
            break
        e2 = 2 * err
        if e2 > -dy:
            err -= dy
            x += sx
        if e2 < dx:
            err += dx
            y += sy


def _notice_board(img, x, y, w, h):
    rect(img, x, y, w, h, WOOD_DARK)
    rect(img, x + 1, y + 1, w - 2, h - 2, WOOD)
    hline(img, x + 1, x + w - 2, y + 1, WOOD_LIGHT)
    for pxx, pyy, pw, ph in ((x + 3, y + 3, 4, 6), (x + 9, y + 4, 5, 5),
                             (x + 16, y + 3, 3, 6)):
        rect(img, pxx, pyy, pw, ph, CLOTH_WHITE)
        for k in range(1, ph - 1, 2):
            hline(img, pxx + 1, pxx + pw - 2, pyy + k, STONE_DARK)
    px(img, x + 11, y + 4, GOLD)  # wax seal on the middle notice


# ---------------------------------------------------------------------------
# Buildings
# ---------------------------------------------------------------------------

def build_house_wood_a():
    """Timber cottage with thatch roof. 64x80."""
    img = canvas(64, 80)
    drop_shadow(img, 32, 76, 28)

    wx, wy, ww, wh = 8, 42, 48, 34            # walls y 42..75
    wall_planks(img, wx, wy, ww, wh, base=WOOD_LIGHT, light=THATCH,
                dark=WOOD, seed=11)
    rect(img, wx, wy + wh - 2, ww, 2, WOOD_DARK)      # foundation
    rng = random.Random(111)
    for _ in range(8):
        px(img, wx + rng.randrange(ww), wy + wh - 1, STONE_DARK)
    rect(img, wx, wy, 2, wh, WOOD_DARK)               # corner posts
    rect(img, wx + ww - 2, wy, 2, wh, WOOD_DARK)
    hline(img, wx, wx + ww - 1, 54, WOOD_DARK)        # mid timber beam
    hline(img, wx + 2, wx + ww - 3, 44, WOOD_DARK)    # eaves shadow

    _hip_roof(img, 4, 6, 56, 38, THATCH, THATCH_LIGHT, THATCH_DARK,
              inset_top=15, style="thatch", seed=11)
    _chimney(img, 38, 10, 6, 10)

    rect(img, 25, 58, 14, 2, WOOD_DARK)               # door lintel + frame
    vline(img, 25, 60, 75, WOOD_DARK)
    vline(img, 38, 60, 75, WOOD_DARK)
    door(img, 26, 60, 12, 16)                         # centered door
    window(img, 14, 55, 6, 7, glow=True)
    window(img, 44, 55, 6, 7)
    _flower_box(img, 43, 64, 8, seed=11)
    _step_stones(img, 32, 76)

    outline(img)
    return img


def build_house_wood_b():
    """Timber cottage variant: red shingle roof, door on the left. 64x80."""
    img = canvas(64, 80)
    drop_shadow(img, 32, 76, 28)

    wx, wy, ww, wh = 8, 44, 48, 32            # walls y 44..75
    wall_planks(img, wx, wy, ww, wh, base=WOOD_PLANK, light=WOOD_LIGHT,
                dark=WOOD, seed=22)
    rect(img, wx, wy + wh - 2, ww, 2, WOOD_DARK)
    rect(img, wx, wy, 2, wh, WOOD_DARK)
    rect(img, wx + ww - 2, wy, 2, wh, WOOD_DARK)
    hline(img, wx, wx + ww - 1, 58, WOOD_DARK)
    hline(img, wx + 2, wx + ww - 3, 46, WOOD_DARK)    # eaves shadow

    _hip_roof(img, 4, 6, 56, 40, ROOF_RED, ROOF_RED_LIGHT, ROOF_RED_DARK,
              inset_top=10, style="shingle", seed=22)
    _chimney(img, 17, 10, 6, 10)

    rect(img, 11, 58, 14, 2, WOOD_DARK)               # door lintel + frame
    vline(img, 11, 60, 75, WOOD_DARK)
    vline(img, 24, 60, 75, WOOD_DARK)
    door(img, 12, 60, 12, 16)                         # door on the LEFT
    window(img, 30, 51, 6, 7)
    rect(img, 28, 51, 2, 7, CLOTH_GREEN)              # shutters
    rect(img, 36, 51, 2, 7, CLOTH_GREEN)
    window(img, 44, 51, 6, 7, glow=True)
    _flower_box(img, 29, 60, 8, seed=22)
    _woodpile(img, 44, 76)
    _step_stones(img, 18, 76)

    outline(img)
    return img


def build_house_stone_a():
    """Stone house with slate roof. 64x88."""
    img = canvas(64, 88)
    drop_shadow(img, 32, 84, 28)

    wx, wy, ww, wh = 8, 46, 48, 38            # walls y 46..83
    wall_stone(img, wx, wy, ww, wh, seed=33)
    rect(img, wx, wy + wh - 2, ww, 2, STONE_DARK)     # foundation
    hline(img, wx + 2, wx + ww - 3, 48, STONE_DARK)   # eaves shadow

    _hip_roof(img, 4, 6, 56, 42, ROOF_SLATE, ROOF_SLATE_LIGHT,
              ROOF_SLATE_DARK, inset_top=16, style="shingle", seed=33)
    _chimney(img, 20, 9, 7, 11)

    # stone-framed door
    rect(img, 27, 66, 16, 2, STONE_LIGHT)             # lintel
    vline(img, 28, 68, 83, STONE_LIGHT)
    vline(img, 41, 68, 83, STONE_LIGHT)
    door(img, 29, 68, 12, 16)
    window(img, 14, 58, 6, 7, glow=True)
    window(img, 44, 58, 6, 7)
    _flower_box(img, 43, 67, 8, seed=33)
    _step_stones(img, 34, 84)

    outline(img)
    return img


def build_town_hall():
    """Half-timber hall with notice-board porch. 96x104."""
    img = canvas(96, 104)
    drop_shadow(img, 48, 98, 42)

    wx, wy, ww, wh = 7, 52, 82, 46            # walls y 52..97
    _plaster_wall(img, wx, wy, ww, wh, seed=44)
    rect(img, wx, wy + wh - 2, ww, 2, WOOD_DARK)      # foundation beam
    _timber_grid(img, wx, wy, ww, wh - 2,
                 vxs=[7, 20, 33, 46, 59, 72, 87], hys=[52, 66, 80])
    # diagonal braces in the middle band (left panels)
    _line(img, 10, 78, 18, 68, WOOD_DARK, thick=2)
    _line(img, 23, 68, 31, 78, WOOD_DARK, thick=2)

    _hip_roof(img, 3, 6, 90, 47, ROOF_BLUE, ROOF_BLUE_LIGHT, ROOF_BLUE_DARK,
              inset_top=22, style="shingle", seed=44)
    rect(img, 46, 3, 4, 3, GOLD)                      # ridge finial
    px(img, 46, 3, GOLD_LIGHT)
    px(img, 47, 3, GOLD_LIGHT)
    _chimney(img, 62, 10, 7, 10)

    # upper story windows (one glowing, above the door)
    for wx2 in (11, 24, 37, 50, 63, 77):
        window(img, wx2, 56, 7, 8, glow=(wx2 == 50))
    # town banner on a beam
    banner(img, 18, 68, 12, CLOTH_RED, CLOTH_RED_DARK, emblem=GOLD)
    # gold crest above the door
    rect(img, 42, 70, 8, 7, GOLD_DARK)
    rect(img, 43, 71, 6, 5, GOLD)
    rect(img, 45, 72, 2, 2, CLOTH_RED)
    px(img, 45, 77, GOLD_DARK)
    px(img, 46, 77, GOLD_DARK)

    # lower story: windows + wide double door
    window(img, 11, 84, 7, 8)
    window(img, 24, 84, 7, 8)
    door(img, 38, 80, 16, 18)
    px(img, 51, 89, WOOD_DARK)                        # drop default knob
    vline(img, 46, 81, 97, WOOD_DARK)                 # double-door seam
    px(img, 43, 89, GOLD)
    px(img, 48, 89, GOLD)

    # notice-board porch (awning + posts + board), right of the door
    _hip_roof(img, 56, 72, 33, 7, ROOF_SLATE, ROOF_SLATE_LIGHT,
              ROOF_SLATE_DARK, inset_top=2, style="plain", seed=44)
    rect(img, 57, 79, 2, 17, WOOD_DARK)
    vline(img, 57, 79, 95, WOOD)
    rect(img, 85, 79, 2, 17, WOOD_DARK)
    vline(img, 85, 79, 95, WOOD)
    _notice_board(img, 62, 82, 21, 12)

    _step_stones(img, 45, 98)

    outline(img)
    return img


# ---------------------------------------------------------------------------
# Structured burnt variant for the small houses
# ---------------------------------------------------------------------------

_DOOR_HOLE = (16, 14, 14, 255)


def _char_house(base, seed, roof, wall, door_r, windows):
    """Burnt house that still reads as the same house: ash-grey wall mass
    under a charred-black roof with exposed rafters and collapsed holes,
    a black burnt-out door hole, window-frame remnants, ember accents.

    roof = (x, y, w, h, inset_top) of the hip-roof trapezoid,
    wall = (x, y, w, h), door_r = (x, y, w, h), windows = [(x, y, w, h)].
    """
    img = burnt_variant(base, seed=seed)
    rng = random.Random(seed * 31 + 5)
    data = img.load()
    W, H = img.size
    rx, ry, rw, rh, inset_top = roof
    wx, wy, ww, wh = wall

    def ins(i):  # same trapezoid inset as _hip_roof
        t = (rh - 1 - i) / max(1, (rh - 1))
        return int(round(inset_top * t))

    # 1. lift the wall mass to smoke-grey so the black roof reads as a roof
    for yy in range(max(0, ry + rh), min(H, wy + wh)):
        for xx in range(wx, min(W, wx + ww)):
            r, g, b, a = data[xx, yy]
            if a >= 200 and (r, g, b) == CHAR_BLACK[:3]:
                roll = rng.random()
                if roll < 0.55:
                    data[xx, yy] = CHAR_GREY
                elif roll < 0.63:
                    data[xx, yy] = ASH

    # 2. exposed rafters on the roof: vertical grey beams inside the trapezoid
    n_rafters = max(3, rw // 14)
    for k in range(n_rafters):
        fx = rx + 3 + (rw - 6) * k // max(1, n_rafters - 1)
        for i in range(2, rh - 1):
            x0, x1 = rx + ins(i), rx + rw - 1 - ins(i)
            if x0 + 1 <= fx <= x1 - 1 and data[fx, ry + i][3] >= 200:
                data[fx, ry + i] = CHAR_GREY if (i + k) % 5 else ASH
    # ridge remnant
    for xx in range(rx + ins(0), rx + rw - ins(0)):
        if 0 <= xx < W and data[xx, ry + 1][3] >= 200:
            data[xx, ry + 1] = CHAR_GREY

    # 3. two big collapsed holes between rafters (transparent, ragged edges)
    holes = []
    for _ in range(2):
        hw = rng.randrange(6, 10)
        hh = rng.randrange(4, 7)
        hy = ry + rng.randrange(4, max(5, rh - hh - 4))
        lo = rx + ins(hy - ry) + 2
        hi = rx + rw - 2 - ins(hy - ry) - hw
        if hi <= lo:
            continue
        hx = rng.randrange(lo, hi)
        holes.append((hx, hy, hw, hh))
        for yy in range(hy, hy + hh):
            jag = rng.randrange(0, 2)
            for xx in range(hx + jag, hx + hw - rng.randrange(0, 2)):
                if 0 <= xx < W and 0 <= yy < H:
                    data[xx, yy] = (0, 0, 0, 0)

    # 4. burnt-out doorway: black hole with charred jambs
    dx, dy, dw, dh = door_r
    rect(img, dx, dy, dw, dh, _DOOR_HOLE)
    vline(img, dx, dy, dy + dh - 1, CHAR_GREY)
    vline(img, dx + dw - 1, dy, dy + dh - 1, CHAR_GREY)
    hline(img, dx, dx + dw - 1, dy, CHAR_GREY)
    px(img, dx + dw // 2, dy, ASH)                    # cracked lintel

    # 5. window remnants: charred frames, dark interiors
    for (vx, vy, vw, vh) in windows:
        rect(img, vx, vy, vw, vh, _DOOR_HOLE)
        hline(img, vx, vx + vw - 1, vy, CHAR_GREY)
        hline(img, vx, vx + vw - 1, vy + vh - 1, CHAR_GREY)
        vline(img, vx, vy, vy + vh - 1, CHAR_GREY)
        vline(img, vx + vw - 1, vy, vy + vh - 1, CHAR_GREY)

    # 6. embers: glowing rims on the roof holes + smoulder at the wall base
    for (hx, hy, hw, hh) in holes:
        for _ in range(3):
            ex = hx + rng.randrange(-1, hw + 1)
            ey = hy + hh + rng.randrange(0, 2)
            if 0 <= ex < W and 0 <= ey < H and data[ex, ey][3] >= 200:
                data[ex, ey] = EMBER_RED if rng.random() < 0.7 else FIRE_ORANGE
    for _ in range(8):
        ex = wx + rng.randrange(ww)
        ey = wy + wh - 1 - rng.randrange(4)
        if 0 <= ex < W and 0 <= ey < H and data[ex, ey][3] >= 200:
            data[ex, ey] = EMBER_RED if rng.random() < 0.6 else ASH

    outline(img)
    return img


# ---------------------------------------------------------------------------

def main():
    # (name, builder, size, burn_seed, roof(x,y,w,h,inset_top),
    #  wall(x,y,w,h), door(x,y,w,h), windows[(x,y,w,h)])
    houses = [
        ("house_wood_a", build_house_wood_a, (64, 80), 21,
         (4, 6, 56, 38, 15), (8, 42, 48, 34), (26, 60, 12, 16),
         [(14, 55, 6, 7), (44, 55, 6, 7)]),
        ("house_wood_b", build_house_wood_b, (64, 80), 22,
         (4, 6, 56, 40, 10), (8, 44, 48, 32), (12, 60, 12, 16),
         [(30, 51, 6, 7), (44, 51, 6, 7)]),
        ("house_stone_a", build_house_stone_a, (64, 88), 23,
         (4, 6, 56, 42, 16), (8, 46, 48, 38), (29, 68, 12, 16),
         [(14, 58, 6, 7), (44, 58, 6, 7)]),
    ]
    for name, fn, size, burn_seed, roof, wall, door_r, windows in houses:
        img = fn()
        save(img, name + ".png", expect_size=size)
        save(_char_house(img, burn_seed, roof, wall, door_r, windows),
             name + "_burnt.png", expect_size=size)

    img = build_town_hall()
    save(img, "town_hall.png", expect_size=(96, 104))
    save(burnt_variant(img, seed=24), "town_hall_burnt.png",
         expect_size=(96, 104))


if __name__ == "__main__":
    main()
