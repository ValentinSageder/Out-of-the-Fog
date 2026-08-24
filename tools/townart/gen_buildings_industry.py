"""Generator: town buildings §2a industry family (+ burnt variants).

Writes into art/Towns/generated/ via common.save():
  windmill.png         80x128  stone tower, small door, balcony, NO blades
  windmill_blades.png  64x64   4-blade lattice cross, pivot at (32,32)
  mine_entrance.png    80x72   timber-framed tunnel in a rock face, lantern
  smithy.png           80x80   stone forge house, chimney+smoke, glow window
  dock_house.png       72x72   plank fisher hut on posts, rope coil
  lighthouse.png       48x112  striped marble/red tower, gold lamp room
  <name>_burnt.png for every building except windmill_blades.

Run: python3 gen_buildings_industry.py [--preview <dir>]
"""

from __future__ import annotations

import math
import random
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C
from common import (
    BLACK, GOLD, GOLD_LIGHT, GOLD_DARK, MARBLE, MARBLE_LIGHT, MARBLE_DARK,
    STONE, STONE_LIGHT, STONE_DARK, STONE_BLUE_DARK, THATCH, THATCH_LIGHT,
    THATCH_DARK, ROOF_SLATE, ROOF_SLATE_LIGHT, ROOF_SLATE_DARK,
    ROOF_RED_LIGHT, WOOD, WOOD_LIGHT, WOOD_DARK, WOOD_PLANK, CLOTH_RED,
    CLOTH_RED_DARK, CLOTH_WHITE, CLOTH_GREY, HAIR_GREY, PATH_BROWN, PATH_DARK,
    FIRE_ORANGE, FIRE_YELLOW, EMBER_RED, CHAR_BLACK, STEEL, STEEL_DARK,
    GRASS_DARK, canvas, px, rect, hline, vline, outline, drop_shadow,
    wall_planks, wall_stone, window, door, burnt_variant, save, preview_scale,
)

from PIL import Image


# ---------------------------------------------------------------------------
# Private helpers (common.py must not be edited; common.chimney draws soft
# smoke pixels that would violate the hard-pixel rule in common.save, so the
# chimney + smoke here are local re-implementations)
# ---------------------------------------------------------------------------

def _hip_roof(img, x, y, w, h, inset_top, base, light, dark, seed=0,
              streaks=False):
    """Front-facing hipped roof trapezoid, shingle courses, dark hip edges."""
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
        if x1 - x0 > 4 and 1 < i < h - 2:
            for _ in range((x1 - x0) // 9 + 1):
                fx = rng.randrange(x0 + 1, x1)
                if c == base:
                    px(img, fx, yy, light if rng.random() < 0.55 else dark)
        px(img, x0, yy, dark)
        px(img, x1, yy, dark)
    if streaks:
        for _ in range(w // 3):
            i = rng.randrange(3, h - 3)
            t = i / hmax
            inset = int(round(inset_top * (1.0 - t)))
            sx = rng.randrange(x + inset + 2, x + w - inset - 2)
            vline(img, sx, y + i, y + i + rng.randrange(1, 3), THATCH_DARK)


def _chimney(img, x, y, w=8, h=16):
    """Stone chimney without common.chimney's semi-transparent smoke."""
    wall_stone(img, x, y, w, h, brick_w=3, brick_h=3, seed=9)
    hline(img, x - 1, x + w, y, STONE_DARK)       # cap lip
    hline(img, x, x + w - 1, y + 1, STONE_LIGHT)  # lit rim


def _smoke(img, x, y):
    """Round opaque hard-pixel smoke puffs above a chimney top at (x,y)
    (x = left of chimney)."""
    rect(img, x + 1, y - 3, 5, 3, HAIR_GREY)      # main puff
    hline(img, x + 2, x + 4, y - 4, HAIR_GREY)
    px(img, x, y - 2, HAIR_GREY)
    px(img, x + 6, y - 2, HAIR_GREY)
    hline(img, x + 2, x + 4, y - 1, CLOTH_GREY)   # shaded underside
    rect(img, x + 7, y - 2, 2, 2, CLOTH_GREY)     # small drifting puff


def _step_stones(img, cx, y):
    rect(img, cx - 5, y, 4, 2, STONE_LIGHT)
    rect(img, cx + 1, y, 4, 2, STONE)
    px(img, cx - 4, y + 1, STONE)
    px(img, cx + 2, y, STONE_LIGHT)


def _brace(img, x0, y0, x1, y1, color=WOOD_DARK):
    """2px stepped diagonal timber brace."""
    steps = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(steps + 1):
        bx = x0 + (x1 - x0) * i // steps
        by = y0 + (y1 - y0) * i // steps
        px(img, bx, by, color)
        px(img, bx, by + 1, color)


def _wood_beam_h(img, x, y, w, h=4, seed=3):
    """Horizontal squared timber with lit top edge and shaded bottom."""
    rect(img, x, y, w, h, WOOD)
    hline(img, x, x + w - 1, y, WOOD_LIGHT)
    hline(img, x, x + w - 1, y + h - 1, WOOD_DARK)
    for sx in range(int(x) + 5, int(x + w) - 1, 9):
        vline(img, sx, y + 1, y + h - 2, WOOD_DARK)


def _wood_post(img, x, y, w, h):
    rect(img, x, y, w, h, WOOD)
    vline(img, x, y, y + h - 1, WOOD_LIGHT)
    vline(img, x + w - 1, y, y + h - 1, WOOD_DARK)


def _boulder(img, cx, cy, rx, ry, seed=0):
    """Shaded round rock lump."""
    rng = random.Random(seed)
    for dy in range(-ry, ry + 1):
        span = int(rx * math.sqrt(max(0.0, 1.0 - (dy / ry) ** 2)))
        if dy <= -ry + 2:
            c = STONE_LIGHT
        elif dy >= ry - 2:
            c = STONE_DARK
        else:
            c = STONE
        hline(img, cx - span, cx + span, cy + dy, c)
        px(img, cx + span, cy + dy, STONE_DARK)          # right rim shade
        if rng.random() < 0.5 and span > 3:
            px(img, cx - span + rng.randrange(2 * span),
               cy + dy, STONE_DARK if rng.random() < 0.6 else STONE_LIGHT)


# ---------------------------------------------------------------------------
# Buildings
# ---------------------------------------------------------------------------

def windmill():
    """80x128 stepped stone tower, wooden dome cap, balcony ring, small door.
    NO blades — those are windmill_blades.png rotated at runtime; a wooden
    axle hub on the cap front marks the pivot spot."""
    img = canvas(80, 128)
    cx = 40
    drop_shadow(img, cx, 126, 26)

    # tapered tower as stepped stone drums (top to bottom widths 17->23)
    segs = [(42, 60, 17), (60, 80, 19), (80, 102, 21), (102, 126, 23)]
    for i, (y0, y1, hw) in enumerate(segs):
        wall_stone(img, cx - hw, y0, hw * 2, y1 - y0, seed=51 + i)
        vline(img, cx - hw, y0, y1 - 1, STONE_LIGHT)
        vline(img, cx + hw - 1, y0, y1 - 1, STONE_DARK)
        vline(img, cx + hw - 2, y0, y1 - 1, STONE_DARK)
        if i > 0:
            hline(img, cx - hw, cx + hw - 1, y0, STONE_LIGHT)  # ledge shoulder

    # wooden dome cap with shingle courses (light top, dark eaves)
    for y in range(16, 42):
        hw = int(round(19 * math.sqrt(max(0.0, 1 - ((41 - y) / 26) ** 2))))
        hw = max(2, hw)
        if y < 20:
            c = WOOD_LIGHT
        elif y >= 38:
            c = WOOD_DARK
        elif (y - 16) % 3 == 0:
            c = WOOD_DARK
        else:
            c = WOOD
        hline(img, cx - hw, cx + hw - 1, y, c)
        px(img, cx - hw, y, WOOD_DARK)
        px(img, cx + hw - 1, y, WOOD_DARK)
    # gold finial
    rect(img, 39, 12, 2, 4, GOLD)
    px(img, 39, 12, GOLD_LIGHT)
    px(img, 40, 12, GOLD_LIGHT)

    # axle hub on the cap front (runtime pivot marker for the blade sprite)
    for dy, hw in ((-4, 2), (-3, 3), (-2, 4), (-1, 4), (0, 4), (1, 4),
                   (2, 3), (3, 2)):
        hline(img, 40 - hw, 39 + hw, 37 + dy, WOOD)
        px(img, 40 - hw, 37 + dy, WOOD_DARK)
        px(img, 39 + hw, 37 + dy, WOOD_DARK)
    hline(img, 38, 41, 33, WOOD_DARK)
    hline(img, 38, 41, 40, WOOD_DARK)
    rect(img, 39, 36, 2, 2, GOLD)
    px(img, 39, 36, GOLD_LIGHT)

    # upper window
    window(img, 37, 48, w=6, h=7)

    # balcony ring: railing, deck, angled struts
    hline(img, 14, 65, 70, WOOD)
    hline(img, 14, 65, 71, WOOD_DARK)
    for bx in (14, 26, 39, 52, 64):
        rect(img, bx, 72, 2, 6, WOOD_DARK)
    rect(img, 14, 78, 52, 4, WOOD_PLANK)
    hline(img, 14, 65, 78, WOOD_LIGHT)
    hline(img, 14, 65, 81, WOOD_DARK)
    for sx in range(19, 65, 6):
        vline(img, sx, 79, 80, WOOD_DARK)
    hline(img, 20, 59, 82, STONE_DARK)             # deck shadow on the stone
    _brace(img, 16, 82, 24, 88)
    _brace(img, 63, 82, 55, 88)

    # lower glowing window + door with stone lintel
    window(img, 37, 88, w=6, h=7, glow=True)
    rect(img, 33, 108, 14, 2, STONE_LIGHT)
    door(img, 35, 110, w=10, h=16)
    _step_stones(img, 40, 126)

    # moss at the footing
    for mx, my in ((20, 123), (22, 124), (57, 121), (59, 124), (33, 125)):
        px(img, mx, my, GRASS_DARK)

    outline(img)
    return img


def windmill_blades():
    """64x64 four lattice sails in a pinwheel cross; pivot center (32,32).
    Max radius ~29px so runtime rotation never clips the canvas."""
    img = canvas(64, 64)

    # one blade pointing up, sail on the right of the arm
    blade = canvas(64, 64)
    rect(blade, 31, 2, 2, 30, WOOD_DARK)          # arm (tip pokes past sail)
    vline(blade, 31, 2, 31, WOOD)                 # lit arm edge
    sail_rows = []
    for r in range(5, 26):
        x_end = {5: 37, 6: 38, 7: 39, 8: 40}.get(r, 41)
        sail_rows.append((r, x_end))
    for r, x_end in sail_rows:
        hline(blade, 33, x_end, r, CLOTH_WHITE)
    # frame + tight lattice grid
    for r, x_end in sail_rows:
        px(blade, 33, r, WOOD_DARK)
        px(blade, x_end, r, WOOD_DARK)
    hline(blade, 33, 37, 5, WOOD_DARK)
    hline(blade, 33, 41, 25, WOOD_DARK)
    ends = dict(sail_rows)
    for r in (8, 11, 14, 17, 20, 23):
        hline(blade, 34, ends[r] - 1, r, WOOD)
    vline(blade, 36, 6, 24, WOOD)
    vline(blade, 39, 8, 24, WOOD)

    for _ in range(4):
        img.alpha_composite(blade)
        blade = blade.transpose(Image.ROTATE_90)

    # hub disc
    for dy in range(-5, 5):
        for dx in range(-5, 5):
            d = (dx + 0.5) ** 2 + (dy + 0.5) ** 2
            if d <= 20.5:
                px(img, 32 + dx, 32 + dy, WOOD_DARK if d >= 12 else WOOD)
    rect(img, 31, 31, 2, 2, GOLD)
    px(img, 31, 31, GOLD_LIGHT)

    outline(img)
    return img


def mine_entrance():
    """80x72 dark tunnel mouth cut into a boulder pile, timber frame with
    angled support braces, hanging lantern, cart rails, gold veins."""
    img = canvas(80, 72)
    drop_shadow(img, 40, 70, 34)

    # rock face: base slab with rounded top corners + boulder lumps
    for y in range(40, 70):
        ins = {40: 6, 41: 3, 42: 1}.get(y, 0)
        hline(img, 4 + ins, 75 - ins, y, STONE)
    _boulder(img, 16, 34, 13, 11, seed=61)
    _boulder(img, 62, 36, 12, 10, seed=62)
    _boulder(img, 40, 26, 17, 13, seed=63)
    _boulder(img, 27, 19, 8, 6, seed=64)
    _boulder(img, 54, 21, 7, 5, seed=65)
    # rough texture + bottom shading on the slab
    rng = random.Random(66)
    for y in range(40, 70):
        for x in range(4, 76):
            if img.getpixel((x, y))[:3] == STONE[:3]:
                r = rng.random()
                if y >= 66 or r < 0.08:
                    if r < 0.55:
                        px(img, x, y, STONE_DARK)
                elif r < 0.13:
                    px(img, x, y, STONE_LIGHT)
    # cracks
    for cxx, cyy, ln in ((11, 44, 5), (69, 48, 4), (23, 55, 4), (58, 60, 3)):
        vline(img, cxx, cyy, cyy + ln, STONE_DARK)
        px(img, cxx + 1, cyy + ln, STONE_DARK)

    # gold vein sparkles
    for gx, gy in ((10, 52), (11, 53), (66, 58), (67, 59), (48, 22)):
        px(img, gx, gy, GOLD)
    px(img, 11, 52, GOLD_LIGHT)
    px(img, 67, 58, GOLD_LIGHT)

    # tunnel mouth (arched)
    arch = {35: (36, 43), 36: (33, 46), 37: (31, 48), 38: (30, 49)}
    for y in range(35, 70):
        x0, x1 = arch.get(y, (30, 49))
        hline(img, x0, x1, y, CHAR_BLACK)
    rect(img, 34, 46, 12, 24, BLACK)              # deep interior
    # inner support frame silhouette (depth)
    hline(img, 33, 46, 47, WOOD_DARK)
    vline(img, 33, 48, 69, WOOD_DARK)
    vline(img, 46, 48, 69, WOOD_DARK)
    # cart rails splaying toward the viewer (perspective)
    hline(img, 35, 44, 61, WOOD_DARK)              # sleepers between rails
    hline(img, 34, 45, 65, WOOD_DARK)
    hline(img, 33, 46, 68, WOOD_DARK)
    for i in range(10):
        yy = 60 + i
        off = i // 2
        c = STEEL if i >= 6 else STEEL_DARK        # rails catch light up front
        px(img, 37 - off, yy, c)
        px(img, 42 + off, yy, c)

    # timber A-frame: posts + lintel + angled braces into the rock
    _wood_post(img, 25, 35, 4, 35)
    _wood_post(img, 51, 35, 4, 35)
    _wood_beam_h(img, 21, 30, 38, h=5, seed=4)
    _brace(img, 24, 38, 15, 46)
    _brace(img, 55, 38, 64, 46)

    # hanging lantern under the lintel
    vline(img, 39, 35, 37, STEEL)
    rect(img, 37, 38, 5, 1, GOLD)
    rect(img, 36, 39, 7, 6, GOLD_DARK)
    rect(img, 37, 40, 5, 4, FIRE_YELLOW)
    px(img, 39, 42, FIRE_ORANGE)

    # rubble mounds at the foot
    for bx, by in ((12, 67), (60, 67)):
        rect(img, bx, by, 6, 2, STONE_DARK)
        rect(img, bx + 1, by - 1, 3, 1, STONE)
        px(img, bx + 2, by - 2, STONE_LIGHT)

    outline(img)
    return img


def smithy():
    """80x80 stone forge house: slate hip roof, smoking chimney over the
    forge, glowing orange window, open forge arch with anvil + coals."""
    img = canvas(80, 80)
    drop_shadow(img, 40, 78, 34)

    # stone walls
    wall_stone(img, 8, 44, 64, 34, seed=71)
    for yy in range(48, 76, 4):                    # corner quoins
        px(img, 8, yy, STONE_LIGHT); px(img, 9, yy + 1, STONE_LIGHT)
        px(img, 71, yy, STONE_LIGHT); px(img, 70, yy + 1, STONE_LIGHT)
    hline(img, 8, 71, 77, STONE_DARK)              # ground course

    # open forge arch (right)
    arch = {56: (52, 62), 57: (49, 65), 58: (48, 66)}
    for y in range(56, 78):
        x0, x1 = arch.get(y, (47, 67))
        hline(img, x0, x1, y, CHAR_BLACK)
    # smoke-dark floor grounding the workshop
    rect(img, 47, 75, 21, 3, C.CHAR_GREY)
    hline(img, 47, 67, 75, CHAR_BLACK)
    # anvil on a stump
    rect(img, 53, 70, 4, 5, WOOD_DARK)
    rect(img, 52, 66, 6, 2, STEEL_DARK)
    hline(img, 51, 58, 66, STEEL)
    rect(img, 54, 68, 2, 2, STEEL_DARK)
    # coal bed glow
    rect(img, 60, 72, 6, 4, EMBER_RED)
    rect(img, 61, 73, 4, 2, FIRE_ORANGE)
    px(img, 62, 73, FIRE_YELLOW); px(img, 63, 74, FIRE_YELLOW)
    px(img, 59, 76, FIRE_ORANGE); px(img, 66, 76, EMBER_RED)
    # wood jambs + lintel framing the arch
    _wood_post(img, 45, 56, 2, 22)
    _wood_post(img, 68, 56, 2, 22)
    _wood_beam_h(img, 44, 52, 27, h=4, seed=5)

    # door with stone lintel + gold horseshoe charm
    rect(img, 29, 60, 13, 2, STONE_LIGHT)
    door(img, 30, 62, w=10, h=16)
    _step_stones(img, 35, 78)
    vline(img, 33, 55, 57, GOLD)
    vline(img, 37, 55, 57, GOLD)
    hline(img, 34, 36, 54, GOLD)

    # glowing forge-lit window
    window(img, 14, 56, w=8, h=9, glow=True)
    rect(img, 15, 62, 6, 2, FIRE_ORANGE)
    hline(img, 13, 22, 65, STONE_LIGHT)

    # slate hip roof + chimney over the forge + smoke
    _hip_roof(img, 4, 16, 72, 33, inset_top=16,
              base=ROOF_SLATE, light=ROOF_SLATE_LIGHT, dark=ROOF_SLATE_DARK,
              seed=72)
    _chimney(img, 58, 4, 8, 16)
    _smoke(img, 58, 4)
    hline(img, 8, 71, 49, ROOF_SLATE_DARK)         # eave shadow on wall

    outline(img)
    return img


def dock_house():
    """72x72 plank fisher hut raised on posts over a plank deck, thatch
    roof, ladder down, rope coil on the deck."""
    img = canvas(72, 72)
    drop_shadow(img, 36, 70, 32)

    # stilt posts + joist beam
    for bx in (8, 24, 44, 60):
        _wood_post(img, bx, 53, 4, 17)
    rect(img, 6, 53, 60, 2, WOOD_DARK)
    _brace(img, 12, 66, 23, 57)                    # cross brace

    # deck: plank surface + fascia
    rect(img, 4, 46, 64, 4, WOOD_PLANK)
    hline(img, 4, 67, 46, WOOD_LIGHT)
    for sx in range(9, 67, 6):
        vline(img, sx, 46, 49, WOOD_DARK)
    rect(img, 4, 50, 64, 3, WOOD)
    hline(img, 4, 67, 52, WOOD_DARK)

    # hut walls (light weathered planks so door/window pop) + corner posts
    wall_planks(img, 12, 26, 48, 21, base=WOOD_PLANK, light=WOOD_LIGHT,
                dark=WOOD, seed=81)
    rect(img, 12, 26, 2, 21, WOOD_DARK)
    rect(img, 58, 26, 2, 21, WOOD_DARK)
    door(img, 40, 33, w=10, h=14)
    px(img, 47, 39, GOLD_LIGHT)                    # brighter knob
    window(img, 20, 33, w=7, h=8, glow=True)

    # thatch roof
    _hip_roof(img, 6, 8, 60, 22, inset_top=12,
              base=THATCH, light=THATCH_LIGHT, dark=THATCH_DARK,
              seed=82, streaks=True)
    hline(img, 12, 59, 26, WOOD_DARK)              # eave shadow

    # ladder from deck to ground
    rect(img, 42, 53, 2, 16, WOOD_DARK)
    rect(img, 50, 53, 2, 16, WOOD_DARK)
    for ry in (56, 60, 64):
        hline(img, 44, 49, ry, WOOD)

    # rope coil on the deck (left)
    for dy, hw in ((-3, 2), (-2, 4), (-1, 5), (0, 5), (1, 5), (2, 4), (3, 2)):
        hline(img, 10 - hw, 10 + hw, 45 + dy, PATH_BROWN)
    for dy, hw in ((-2, 1), (-1, 2), (0, 2), (1, 2), (2, 1)):
        px(img, 10 - hw, 45 + dy, PATH_DARK)
        px(img, 10 + hw, 45 + dy, PATH_DARK)
    px(img, 10, 45, WOOD_DARK); px(img, 9, 45, WOOD_DARK)
    px(img, 8, 43, THATCH); px(img, 12, 43, THATCH)
    px(img, 15, 47, PATH_DARK); px(img, 16, 48, PATH_DARK)

    outline(img)
    return img


def lighthouse():
    """48x112 tapered marble/red striped tower on a stone plinth, gallery
    with gold railing, glowing gold lamp room, red cone cap."""
    img = canvas(48, 112)
    cx = 24
    drop_shadow(img, cx, 110, 20)

    # stone plinth + arched door
    wall_stone(img, 6, 96, 36, 14, seed=91)
    hline(img, 6, 41, 109, STONE_DARK)
    rect(img, 5, 93, 38, 3, MARBLE)
    hline(img, 5, 42, 93, MARBLE_LIGHT)
    hline(img, 5, 42, 95, MARBLE_DARK)
    rect(img, 18, 96, 12, 2, STONE_LIGHT)
    door(img, 19, 98, w=10, h=12)

    # tapered striped shaft
    bands = [(36, 45, "red"), (46, 55, "marble"), (56, 65, "red"),
             (66, 75, "marble"), (76, 85, "red"), (86, 92, "marble")]
    for y0, y1, kind in bands:
        for y in range(y0, y1 + 1):
            hw = 11 + int(round(5 * (y - 36) / 56))
            x0, x1 = cx - hw, cx + hw - 1
            base, light, dark = ((CLOTH_RED, ROOF_RED_LIGHT, CLOTH_RED_DARK)
                                 if kind == "red" else
                                 (MARBLE, MARBLE_LIGHT, MARBLE_DARK))
            hline(img, x0, x1, y, base)
            px(img, x0, y, light)
            px(img, x1, y, dark)
            px(img, x1 - 1, y, dark)
            if y == y1:
                hline(img, x0 + 1, x1 - 1, y, dark)

    # slit windows
    for sy in (58, 78):
        rect(img, 22, sy, 4, 7, WOOD_DARK)
        rect(img, 23, sy + 1, 2, 5, STONE_BLUE_DARK)

    # gallery deck with corbels
    rect(img, 9, 32, 30, 4, MARBLE)
    hline(img, 9, 38, 32, MARBLE_LIGHT)
    hline(img, 9, 38, 35, MARBLE_DARK)
    for bx in (11, 36):
        px(img, bx, 36, MARBLE_DARK); px(img, bx, 37, MARBLE_DARK)

    # gold lamp room with glowing beacon
    rect(img, 17, 15, 14, 14, FIRE_YELLOW)
    rect(img, 21, 19, 6, 6, FIRE_ORANGE)
    rect(img, 23, 21, 2, 2, GOLD_LIGHT)
    rect(img, 15, 14, 2, 16, GOLD_DARK)
    rect(img, 31, 14, 2, 16, GOLD_DARK)
    vline(img, 20, 15, 28, GOLD_DARK)
    vline(img, 27, 15, 28, GOLD_DARK)
    rect(img, 14, 13, 20, 2, GOLD)
    rect(img, 13, 29, 22, 3, GOLD_DARK)
    hline(img, 13, 34, 29, GOLD)

    # gallery railing (in front of the lamp base)
    hline(img, 9, 38, 25, GOLD)
    hline(img, 9, 38, 26, GOLD_DARK)
    for bx in (10, 17, 24, 31, 37):
        vline(img, bx, 27, 31, GOLD_DARK)

    # red cone cap + gold finial
    for y in range(4, 14):
        hw = y - 2
        x0, x1 = cx - hw, cx + hw - 1
        hline(img, x0, x1, y, CLOTH_RED)
        px(img, x0, y, ROOF_RED_LIGHT)
        px(img, x1, y, CLOTH_RED_DARK)
        px(img, x1 - 1, y, CLOTH_RED_DARK)
    hline(img, cx - 12, cx + 11, 13, CLOTH_RED_DARK)
    rect(img, 23, 2, 2, 2, GOLD)
    px(img, 23, 1, GOLD_LIGHT); px(img, 24, 1, GOLD_LIGHT)

    outline(img)
    return img


# ---------------------------------------------------------------------------
# Build + save
# ---------------------------------------------------------------------------

BUILDINGS = [
    ("windmill", windmill, (80, 128), 15),
    ("mine_entrance", mine_entrance, (80, 72), 16),
    ("smithy", smithy, (80, 80), 17),
    ("dock_house", dock_house, (72, 72), 18),
    ("lighthouse", lighthouse, (48, 112), 19),
]


def build_all() -> dict:
    """Render every sprite (no saving); returns {filename: Image}."""
    out = {}
    for name, fn, _size, burn_seed in BUILDINGS:
        img = fn()
        out[f"{name}.png"] = img
        out[f"{name}_burnt.png"] = burnt_variant(img, seed=burn_seed)
    out["windmill_blades.png"] = windmill_blades()
    return out


def main() -> int:
    imgs = build_all()
    for name, fn, size, _seed in BUILDINGS:
        save(imgs[f"{name}.png"], f"{name}.png", expect_size=size)
        save(imgs[f"{name}_burnt.png"], f"{name}_burnt.png", expect_size=size)
    save(imgs["windmill_blades.png"], "windmill_blades.png",
         expect_size=(64, 64))

    if "--preview" in sys.argv:
        out_dir = sys.argv[sys.argv.index("--preview") + 1]
        order_top = ["windmill.png", "windmill_blades.png", "lighthouse.png",
                     "smithy.png", "mine_entrance.png", "dock_house.png"]
        order_bot = ["windmill_burnt.png", "lighthouse_burnt.png",
                     "smithy_burnt.png", "mine_entrance_burnt.png",
                     "dock_house_burnt.png"]
        pad, scale = 12, 4
        row_w = max(sum(imgs[n].width for n in order_top),
                    sum(imgs[n].width for n in order_bot)) * scale
        row_h0 = max(imgs[n].height for n in order_top) * scale
        row_h1 = max(imgs[n].height for n in order_bot) * scale
        sheet = Image.new("RGBA",
                          (row_w + pad * (len(order_top) + 1),
                           row_h0 + row_h1 + pad * 3),
                          C.GRASS)
        for row, names, y0 in ((0, order_top, pad),
                               (1, order_bot, row_h0 + pad * 2)):
            x = pad
            for n in names:
                im = preview_scale(imgs[n], scale)
                sheet.alpha_composite(im, (x, y0 + (row_h0 if row == 0 else
                                                    row_h1) - im.height))
                x += im.width + pad
        os.makedirs(out_dir, exist_ok=True)
        p = os.path.join(out_dir, "preview_buildings_industry.png")
        sheet.save(p)
        print(f"wrote preview {p}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
