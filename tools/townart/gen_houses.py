"""Generator: town buildings §2a (houses + town hall) and burnt variants.

Writes into art/Towns/generated/ via common.save():
  house_wood_a.png  64x80   timber cottage, thatch roof   (+ _burnt)
  house_wood_b.png  64x80   variant: red tile roof, door right (+ _burnt)
  house_stone_a.png 64x88   stone house, slate roof        (+ _burnt)
  town_hall.png     96x104  half-timber hall, notice-board porch (+ _burnt)

Run: python3 gen_houses.py [--preview <dir>]
--preview additionally writes a 4x contact sheet PNG into <dir> for review.
"""

from __future__ import annotations

import random
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from common import (
    BLACK, GRASS_BRIGHT, GRASS_DARK, GOLD, GOLD_LIGHT, MARBLE, MARBLE_LIGHT,
    MARBLE_DARK, STONE, STONE_LIGHT, STONE_DARK, THATCH, THATCH_LIGHT,
    THATCH_DARK, ROOF_RED, ROOF_RED_LIGHT, ROOF_RED_DARK, ROOF_SLATE,
    ROOF_SLATE_LIGHT, ROOF_SLATE_DARK, ROOF_BLUE, ROOF_BLUE_LIGHT,
    ROOF_BLUE_DARK, WOOD, WOOD_LIGHT, WOOD_DARK, WOOD_PLANK, CLOTH_RED,
    CLOTH_WHITE, canvas, px, rect, hline, vline, outline, drop_shadow,
    wall_planks, wall_stone, window, door, burnt_variant, save, preview_scale,
)

from PIL import Image


# ---------------------------------------------------------------------------
# Private helpers (common.py must not be edited)
# ---------------------------------------------------------------------------

def _hip_roof(img, x, y, w, h, inset_top, base, light, dark, seed=0,
              streaks=False):
    """Front-facing hipped roof trapezoid: narrow ridge on top widening to
    full-width eaves, shingle courses, dark hip edges. streaks=True adds
    short vertical thatch straws."""
    rng = random.Random(seed)
    hmax = max(1, h - 1)
    for i in range(h):
        yy = y + i
        t = i / hmax
        inset = int(round(inset_top * (1.0 - t)))
        x0, x1 = x + inset, x + w - 1 - inset
        if i < 2:
            c = light                       # sun-hit ridge cap
        elif i >= h - 2:
            c = dark                        # eave underside
        elif i % 3 == 0:
            c = dark                        # course line
        else:
            c = base
        hline(img, x0, x1, yy, c)
        # texture flecks inside the row
        if x1 - x0 > 4 and 1 < i < h - 2:
            for _ in range((x1 - x0) // 9 + 1):
                fx = rng.randrange(x0 + 1, x1)
                if c == base:
                    px(img, fx, yy, light if rng.random() < 0.55 else dark)
        # dark sloping hip edges
        px(img, x0, yy, dark)
        px(img, x1, yy, dark)
    if streaks:  # thatch straw strands hanging down the courses
        for _ in range(w // 3):
            i = rng.randrange(3, h - 3)
            t = i / hmax
            inset = int(round(inset_top * (1.0 - t)))
            sx = rng.randrange(x + inset + 2, x + w - inset - 2)
            vline(img, sx, y + i, y + i + rng.randrange(1, 3), THATCH_DARK)


def _chimney(img, x, y, w=6, h=10):
    """Stone chimney WITHOUT the soft smoke pixels of common.chimney
    (those would violate the hard-pixel rule enforced by common.save)."""
    wall_stone(img, x, y, w, h, brick_w=3, brick_h=3, seed=9)
    hline(img, x - 1, x + w, y, STONE_DARK)      # cap lip
    hline(img, x, x + w - 1, y + 1, STONE_LIGHT)  # lit rim


def _flower_box(img, x, y, w):
    """Wooden box with flowers on top; y = top row of the box."""
    rect(img, x, y, w, 3, WOOD_DARK)
    hline(img, x, x + w - 1, y, WOOD)
    for i, fx in enumerate(range(x + 1, x + w - 1, 2)):
        px(img, fx, y - 1, (CLOTH_RED, GOLD_LIGHT, MARBLE_LIGHT)[i % 3])
        px(img, fx + 1, y - 1, GRASS_BRIGHT)
        if i % 2 == 0:
            px(img, fx, y - 2, GRASS_DARK)


def _step_stones(img, cx, y):
    """Flat stone doorstep slab centered under a door bottom at row y."""
    rect(img, cx - 6, y, 12, 2, STONE)
    hline(img, cx - 6, cx + 5, y, STONE_LIGHT)
    px(img, cx - 3, y + 1, STONE_DARK)
    px(img, cx + 2, y + 1, STONE_DARK)


def _framed_door(img, x, y, w, h):
    """common.door with a 1px black frame so it pops on wooden walls."""
    rect(img, x - 1, y - 1, w + 2, h + 1, BLACK)
    door(img, x, y, w=w, h=h)


def _beam_h(img, x0, x1, y):
    rect(img, x0, y, x1 - x0 + 1, 2, WOOD_DARK)
    hline(img, x0, x1, y, WOOD)


def _beam_v(img, x, y0, y1):
    rect(img, x, y0, 2, y1 - y0 + 1, WOOD_DARK)
    vline(img, x, y0, y1, WOOD)


def _brace(img, x0, y0, x1, y1):
    """1px stepped diagonal timber brace between two points."""
    steps = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(steps + 1):
        bx = x0 + (x1 - x0) * i // steps
        by = y0 + (y1 - y0) * i // steps
        px(img, bx, by, WOOD_DARK)
        px(img, bx, by + 1, WOOD_DARK)


# ---------------------------------------------------------------------------
# Buildings
# ---------------------------------------------------------------------------

def house_wood_a():
    """64x80 timber cottage with hipped thatch roof, door left."""
    img = canvas(64, 80)
    # walls (lighter planks so the dark door pops)
    wall_planks(img, 7, 46, 50, 31, base=WOOD_PLANK, light=WOOD_LIGHT,
                dark=WOOD_DARK, seed=21)
    rect(img, 7, 46, 2, 31, WOOD_DARK)    # corner posts
    rect(img, 55, 46, 2, 31, WOOD_DARK)
    hline(img, 7, 56, 76, WOOD_DARK)      # ground sill
    # windows + details
    window(img, 30, 55, w=7, h=8)
    _flower_box(img, 29, 64, 9)
    window(img, 44, 55, w=7, h=8, glow=True)
    _framed_door(img, 15, 62, 10, 15)
    _step_stones(img, 20, 77)
    # roof over walls
    _hip_roof(img, 3, 10, 58, 36, inset_top=14,
              base=THATCH, light=THATCH_LIGHT, dark=THATCH_DARK,
              seed=31, streaks=True)
    _chimney(img, 42, 3, 6, 10)
    hline(img, 7, 56, 46, WOOD_DARK)      # eave shadow beam on wall top
    outline(img)
    drop_shadow(img, 32, 78, 29)
    return img


def house_wood_b():
    """64x80 variant: red tile roof, door on the right."""
    img = canvas(64, 80)
    wall_planks(img, 7, 46, 50, 31, base=WOOD_PLANK, light=WOOD_LIGHT,
                dark=WOOD_DARK, seed=22)
    rect(img, 7, 46, 2, 31, WOOD_DARK)
    rect(img, 55, 46, 2, 31, WOOD_DARK)
    rect(img, 31, 46, 2, 31, WOOD_DARK)   # mid post
    hline(img, 7, 56, 76, WOOD_DARK)
    window(img, 12, 55, w=7, h=8)
    _flower_box(img, 11, 64, 9)
    window(img, 23, 55, w=7, h=8, glow=True)
    _framed_door(img, 38, 62, 10, 15)
    _step_stones(img, 43, 77)
    _hip_roof(img, 3, 10, 58, 36, inset_top=8,
              base=ROOF_RED, light=ROOF_RED_LIGHT, dark=ROOF_RED_DARK,
              seed=32)
    _chimney(img, 14, 3, 6, 10)
    hline(img, 7, 56, 46, WOOD_DARK)
    outline(img)
    drop_shadow(img, 32, 78, 29)
    return img


def house_stone_a():
    """64x88 stone house with steep slate roof."""
    img = canvas(64, 88)
    wall_stone(img, 6, 50, 52, 35, seed=23)
    # corner quoins
    for yy in range(50, 84, 4):
        px(img, 6, yy, STONE_LIGHT); px(img, 7, yy + 1, STONE_LIGHT)
        px(img, 57, yy, STONE_LIGHT); px(img, 56, yy + 1, STONE_LIGHT)
    hline(img, 6, 57, 84, STONE_DARK)     # ground course
    # door with lintel
    rect(img, 15, 68, 12, 2, STONE_LIGHT)
    door(img, 16, 70, w=10, h=15, wood=WOOD_DARK, wood_light=WOOD)
    _step_stones(img, 21, 85)
    # windows: glowing one + shuttered one w/ flower box
    window(img, 36, 60, w=7, h=8, glow=True)
    hline(img, 35, 43, 68, STONE_LIGHT)   # sill
    window(img, 47, 60, w=7, h=8)
    _flower_box(img, 46, 69, 9)
    _hip_roof(img, 2, 8, 60, 42, inset_top=18,
              base=ROOF_SLATE, light=ROOF_SLATE_LIGHT, dark=ROOF_SLATE_DARK,
              seed=33)
    _chimney(img, 45, 2, 6, 10)
    hline(img, 6, 57, 50, ROOF_SLATE_DARK)  # eave shadow
    outline(img)
    drop_shadow(img, 32, 86, 29)
    return img


def town_hall():
    """96x104 half-timber hall: dark beam grid over light plaster,
    blue hipped roof with a small ridge turret, notice-board porch."""
    img = canvas(96, 104)
    # plaster wall
    rect(img, 6, 52, 84, 48, MARBLE)
    rng = random.Random(41)
    for _ in range(90):
        px(img, 6 + rng.randrange(84), 52 + rng.randrange(48), MARBLE_DARK)
    # half-timber beam grid
    _beam_h(img, 6, 89, 52)               # eaves beam
    _beam_h(img, 6, 89, 70)               # storey divider
    rect(img, 6, 98, 84, 2, WOOD_DARK)    # ground sill
    for bx in (6, 30, 62, 88):            # posts
        _beam_v(img, bx, 52, 99)
    # chevron braces flanking the upper side windows (clear of the glass)
    _brace(img, 9, 56, 12, 60); _brace(img, 9, 66, 12, 62)
    _brace(img, 86, 56, 83, 60); _brace(img, 86, 66, 83, 62)
    # short corner braces where interior posts meet the storey beam
    _brace(img, 29, 69, 26, 67); _brace(img, 33, 69, 36, 67)
    _brace(img, 61, 69, 58, 67); _brace(img, 65, 69, 68, 67)
    # lower-left panel brace under the window
    _brace(img, 24, 92, 28, 88)
    # upper-storey windows (middle one glowing)
    window(img, 36, 58, w=7, h=8)
    window(img, 45, 58, w=7, h=8, glow=True)
    window(img, 70, 58, w=7, h=8)
    window(img, 14, 58, w=7, h=8)
    # lower storey: double door w/ lintel beam, left window + flower box
    _beam_h(img, 38, 57, 74)
    door(img, 40, 76, w=8, h=22)
    door(img, 48, 76, w=8, h=22)
    px(img, 45, 87, GOLD)                 # shared knobs centered
    px(img, 50, 87, GOLD)
    _step_stones(img, 48, 100)
    window(img, 14, 78, w=7, h=8)
    _flower_box(img, 13, 87, 9)
    # ---- notice-board porch (right, protrudes toward viewer) ----
    # porch roof: slanted wood shingles over the wall
    for i in range(7):
        yy = 76 + i
        c = WOOD_LIGHT if i == 0 else (WOOD_DARK if i in (3, 6) else WOOD_PLANK)
        hline(img, 60 + (0 if i > 1 else 2 - i), 91 - (0 if i > 1 else 2 - i),
              yy, c)
    _beam_v(img, 62, 83, 99)              # porch posts
    _beam_v(img, 86, 83, 99)
    # notice board with pinned papers
    rect(img, 65, 85, 20, 12, WOOD)
    rect(img, 66, 86, 18, 10, WOOD_PLANK)
    hline(img, 65, 84, 85, WOOD_LIGHT)
    rect(img, 68, 88, 4, 6, CLOTH_WHITE)
    rect(img, 74, 87, 4, 5, MARBLE_LIGHT)
    rect(img, 79, 88, 3, 6, CLOTH_WHITE)
    px(img, 69, 88, GOLD); px(img, 75, 87, CLOTH_RED); px(img, 80, 88, GOLD)
    hline(img, 69, 70, 91, MARBLE_DARK)   # writing scribbles
    hline(img, 75, 76, 90, MARBLE_DARK)
    # ---- roof ----
    _hip_roof(img, 2, 10, 92, 42, inset_top=20,
              base=ROOF_BLUE, light=ROOF_BLUE_LIGHT, dark=ROOF_BLUE_DARK,
              seed=34)
    # small ridge turret with gold finial
    rect(img, 42, 4, 12, 7, MARBLE)
    rect(img, 46, 6, 4, 5, WOOD_DARK)     # louvre opening
    rect(img, 41, 2, 14, 2, ROOF_BLUE_DARK)
    hline(img, 42, 53, 2, ROOF_BLUE_LIGHT)
    px(img, 47, 1, GOLD); px(img, 48, 1, GOLD); px(img, 47, 0, GOLD_LIGHT)
    _chimney(img, 72, 4, 6, 10)
    hline(img, 6, 89, 52, WOOD_DARK)      # eave shadow
    outline(img)
    drop_shadow(img, 48, 101, 44)
    return img


# ---------------------------------------------------------------------------
# Build + save
# ---------------------------------------------------------------------------

BUILDINGS = [
    ("house_wood_a", house_wood_a, (64, 80), 11),
    ("house_wood_b", house_wood_b, (64, 80), 12),
    ("house_stone_a", house_stone_a, (64, 88), 13),
    ("town_hall", town_hall, (96, 104), 14),
]


def main() -> int:
    made = []
    for name, fn, size, burn_seed in BUILDINGS:
        img = fn()
        save(img, f"{name}.png", expect_size=size)
        burnt = burnt_variant(img, seed=burn_seed)
        save(burnt, f"{name}_burnt.png", expect_size=size)
        made.append((img, burnt))

    if "--preview" in sys.argv:
        out_dir = sys.argv[sys.argv.index("--preview") + 1]
        pad, scale = 12, 4
        cols_w = [im.width * scale for im, _ in made]
        row_h = [max(im.height for im, _ in made) * scale,
                 max(b.height for _, b in made) * scale]
        sheet = Image.new(
            "RGBA",
            (sum(cols_w) + pad * (len(made) + 1),
             sum(row_h) + pad * 3),
            (106, 106, 106, 255))
        x = pad
        for i, (im, b) in enumerate(made):
            sheet.alpha_composite(preview_scale(im, scale), (x, pad))
            sheet.alpha_composite(preview_scale(b, scale),
                                  (x, pad * 2 + row_h[0]))
            x += cols_w[i] + pad
        os.makedirs(out_dir, exist_ok=True)
        p = os.path.join(out_dir, "houses_contact_sheet.png")
        sheet.save(p)
        print(f"wrote preview {p}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
