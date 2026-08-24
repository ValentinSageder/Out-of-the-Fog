"""Props family A — town props for the town expansion.

prop_hay, prop_scarecrow, prop_cart, prop_orecart, prop_lantern_post,
prop_crates, prop_barrel, prop_sign, prop_town_board, prop_rubble.

All ysort props: bottom = ground contact, drop_shadow drawn first,
C.outline as final pass. Deterministic. Palette strictly from common.py.
"""

from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C  # noqa: E402


# ---------------------------------------------------------------------------
# Local drawing helpers (module-local on purpose; common.py stays untouched)
# ---------------------------------------------------------------------------

def disc(img, cx, cy, r, color):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                C.px(img, x, y, color)


def ring(img, cx, cy, r, color):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            d = math.sqrt((x - cx) ** 2 + (y - cy) ** 2)
            if abs(d - r) <= 0.5:
                C.px(img, x, y, color)


def line(img, x0, y0, x1, y1, color, thick=1, vert_thick=False):
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        x = round(x0 + (x1 - x0) * i / steps)
        y = round(y0 + (y1 - y0) * i / steps)
        for t in range(thick):
            if vert_thick:
                C.px(img, x, y + t, color)
            else:
                C.px(img, x + t, y, color)


def chunk(img, x, y, w, h, base, light, dark):
    """A little faceted rock/ore chunk."""
    C.rect(img, x, y, w, h, base)
    C.hline(img, x, x + w - 2, y, light)
    C.px(img, x + w - 1, y + h - 1, dark)
    C.hline(img, x + 1, x + w - 1, y + h - 1, dark)


# ---------------------------------------------------------------------------
# Props
# ---------------------------------------------------------------------------

def prop_hay():
    img = C.canvas(24, 24)
    C.drop_shadow(img, 12, 22, 11)
    cx, cy, r = 12, 13, 9
    disc(img, cx, cy, r, C.THATCH)
    # shading: dark lower-right, light upper-left
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            d = math.sqrt((x - cx) ** 2 + (y - cy) ** 2)
            if d > r:
                continue
            diag = (x - cx) + (y - cy)
            if d >= 6.2 and diag > 5:
                C.px(img, x, y, C.THATCH_DARK)
            elif d >= 6.0 and diag < -5:
                C.px(img, x, y, C.THATCH_LIGHT)
    # spiral of the rolled bale (concentric rings on the end face)
    ring(img, cx, cy, 6.0, C.THATCH_DARK)
    ring(img, cx, cy, 3.0, C.THATCH_DARK)
    C.px(img, cx, cy, C.THATCH_DARK)
    C.px(img, cx - 1, cy, C.THATCH_DARK)
    C.px(img, cx - 4, cy - 4, C.THATCH_LIGHT)
    C.px(img, cx - 2, cy - 5, C.THATCH_LIGHT)
    # deterministic straw flecks
    rng = random.Random(101)
    for _ in range(26):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(1.0, r - 1.2)
        x = int(cx + math.cos(a) * d)
        y = int(cy + math.sin(a) * d)
        C.px(img, x, y, C.THATCH_LIGHT if rng.random() < 0.55 else C.THATCH_DARK)
    # loose straw at the base, attached to the bale
    for x, y in ((3, 21), (4, 22), (19, 21), (20, 22), (10, 22), (15, 22)):
        C.px(img, x, y, C.THATCH_LIGHT)
    C.outline(img)
    return img


def prop_scarecrow():
    img = C.canvas(24, 40)
    C.drop_shadow(img, 12, 38, 7)
    # pole
    C.rect(img, 11, 12, 2, 27, C.WOOD)
    C.vline(img, 12, 12, 38, C.WOOD_DARK)
    # crossbar
    C.rect(img, 3, 17, 18, 2, C.WOOD)
    C.hline(img, 3, 20, 18, C.WOOD_DARK)
    # sleeves over the crossbar
    C.rect(img, 4, 15, 4, 5, C.CLOTH_RED)
    C.rect(img, 16, 15, 4, 5, C.CLOTH_RED)
    C.hline(img, 4, 7, 19, C.CLOTH_RED_DARK)
    C.hline(img, 16, 19, 19, C.CLOTH_RED_DARK)
    # torso shirt
    C.rect(img, 8, 15, 8, 9, C.CLOTH_RED)
    C.vline(img, 15, 15, 23, C.CLOTH_RED_DARK)
    C.hline(img, 8, 15, 23, C.CLOTH_RED_DARK)
    # patch + stitches
    C.rect(img, 9, 19, 3, 3, C.CLOTH_BROWN)
    C.px(img, 13, 17, C.WOOD_DARK)
    C.px(img, 14, 18, C.WOOD_DARK)
    # straw poking from sleeves and hem
    for x, y in ((3, 16), (2, 17), (3, 18), (20, 16), (21, 17), (20, 18)):
        C.px(img, x, y, C.THATCH_LIGHT)
    for x in (9, 11, 13):
        C.px(img, x, 24, C.THATCH_LIGHT)
    # sack head
    C.rect(img, 8, 8, 8, 6, C.THATCH)
    C.vline(img, 15, 8, 13, C.THATCH_DARK)
    # stitched face
    C.px(img, 10, 10, C.WOOD_DARK)
    C.px(img, 13, 10, C.WOOD_DARK)
    C.hline(img, 10, 13, 12, C.WOOD_DARK)
    C.px(img, 11, 12, C.THATCH)  # break the mouth into stitches
    # straw hat: crown + brim
    C.rect(img, 9, 3, 6, 3, C.THATCH_DARK)
    C.hline(img, 9, 14, 3, C.THATCH)
    C.rect(img, 6, 6, 12, 2, C.THATCH_DARK)
    C.hline(img, 6, 17, 6, C.THATCH)
    C.outline(img)
    return img


def prop_cart():
    img = C.canvas(40, 32)
    C.drop_shadow(img, 21, 30, 16)
    # two parallel pull shafts resting on the ground (down-left)
    line(img, 7, 13, 1, 22, C.WOOD_LIGHT, thick=2, vert_thick=True)
    line(img, 7, 19, 1, 28, C.WOOD_LIGHT, thick=2, vert_thick=True)
    C.px(img, 1, 24, C.WOOD)
    C.px(img, 1, 30, C.WOOD)
    # bed top surface (seen from above-front)
    C.rect(img, 6, 10, 30, 7, C.WOOD_PLANK)
    for yy in (12, 14):
        C.hline(img, 7, 34, yy, C.WOOD)
    C.hline(img, 6, 35, 10, C.WOOD_LIGHT)
    C.vline(img, 6, 10, 16, C.WOOD_LIGHT)
    C.vline(img, 35, 10, 16, C.WOOD_DARK)
    # front face with plank seams
    C.wall_planks(img, 8, 17, 26, 7, base=C.WOOD_PLANK, light=C.WOOD_LIGHT,
                  dark=C.WOOD_DARK, seed=31)
    C.hline(img, 8, 33, 23, C.WOOD_DARK)
    # hay load on the bed
    rng = random.Random(32)
    for x in range(10, 32):
        top = 7 + int(2.5 * math.sin((x - 10) * 0.55)) + rng.randrange(0, 2)
        top = max(4, min(10, top))
        C.vline(img, x, top, 11, C.THATCH)
        if rng.random() < 0.4:
            C.px(img, x, top, C.THATCH_LIGHT)
    for _ in range(14):
        x = rng.randrange(11, 31)
        y = rng.randrange(6, 11)
        C.px(img, x, y, C.THATCH_DARK if rng.random() < 0.5 else C.THATCH_LIGHT)
    # axle between the wheels
    C.hline(img, 13, 28, 26, C.WOOD_DARK)
    # wheels
    for wx in (10, 31):
        disc(img, wx, 25, 5.3, C.WOOD_DARK)
        disc(img, wx, 25, 3.6, C.WOOD)
        C.hline(img, wx - 3, wx + 3, 25, C.WOOD_DARK)
        C.vline(img, wx, 22, 28, C.WOOD_DARK)
        C.px(img, wx - 1, 23, C.WOOD_LIGHT)
        C.px(img, wx, 25, C.STEEL_DARK)
    C.outline(img)
    return img


def prop_orecart():
    img = C.canvas(32, 28)
    C.drop_shadow(img, 16, 26, 12)
    # bucket: slight trapezoid, wider at the rim; warm plank wood
    for y in range(8, 22):
        inset = (y - 8) * 3 // 13
        C.hline(img, 4 + inset, 27 - inset, y, C.WOOD_PLANK)
    C.hline(img, 4, 27, 8, C.WOOD_LIGHT)
    for sx in (10, 16, 21):
        C.vline(img, sx, 8, 20, C.WOOD_DARK)
    rng = random.Random(41)
    for _ in range(16):
        x = rng.randrange(6, 26)
        y = rng.randrange(9, 21)
        C.px(img, x, y, C.WOOD_LIGHT if rng.random() < 0.5 else C.WOOD)
    C.hline(img, 6, 25, 21, C.WOOD_DARK)
    # iron straps (thin) + corner brackets
    for by in (12, 18):
        inset = (by - 8) * 3 // 13
        C.hline(img, 4 + inset, 27 - inset, by, C.STEEL_DARK)
        C.px(img, 6 + inset, by, C.STEEL)
        C.px(img, 24 - inset, by, C.STEEL)
    C.vline(img, 5, 9, 20, C.STEEL_DARK)
    C.vline(img, 26, 9, 20, C.STEEL_DARK)
    # iron rim
    C.hline(img, 3, 28, 7, C.STEEL_DARK)
    C.hline(img, 3, 28, 6, C.STEEL)
    # ore heap (separated chunks, gold-veined)
    chunk(img, 6, 3, 4, 4, C.STONE_DARK, C.STONE, C.STONE_BLUE_DARK)
    chunk(img, 12, 1, 5, 4, C.STONE, C.STONE_LIGHT, C.STONE_DARK)
    chunk(img, 19, 3, 5, 4, C.STONE_DARK, C.STONE, C.STONE_BLUE_DARK)
    chunk(img, 24, 4, 3, 3, C.STONE, C.STONE_LIGHT, C.STONE_DARK)
    chunk(img, 9, 5, 4, 2, C.STONE, C.STONE_LIGHT, C.STONE_DARK)
    chunk(img, 16, 5, 4, 2, C.STONE_DARK, C.STONE, C.STONE_BLUE_DARK)
    # dark seams so chunks read separately
    C.vline(img, 11, 2, 6, C.STONE_BLUE_DARK)
    C.vline(img, 18, 3, 6, C.STONE_BLUE_DARK)
    C.vline(img, 23, 4, 6, C.STONE_BLUE_DARK)
    # gold glints in the ore
    for x, y in ((8, 4), (14, 2), (21, 4), (25, 5), (11, 6), (17, 6)):
        C.px(img, x, y, C.GOLD)
    for x, y in ((13, 2), (7, 4), (20, 4), (10, 6)):
        C.px(img, x, y, C.GOLD_LIGHT)
    # wheels
    for wx in (9, 22):
        disc(img, wx, 23, 3.4, C.STEEL_DARK)
        C.px(img, wx, 23, C.STEEL)
        C.px(img, wx - 1, 21, C.STEEL)
        C.px(img, wx + 1, 21, C.STEEL)
    C.outline(img)
    return img


def prop_lantern_post():
    img = C.canvas(16, 40)
    C.drop_shadow(img, 8, 38, 6)
    # stone plinth
    C.rect(img, 5, 35, 6, 4, C.STONE)
    C.hline(img, 5, 10, 35, C.STONE_LIGHT)
    C.hline(img, 5, 10, 38, C.STONE_DARK)
    C.px(img, 6, 37, C.STONE_DARK)
    # post
    C.rect(img, 7, 14, 3, 21, C.WOOD_DARK)
    C.vline(img, 7, 14, 34, C.WOOD)
    # lantern cap + finial
    C.px(img, 8, 2, C.GOLD_LIGHT)
    C.px(img, 8, 3, C.GOLD)
    C.rect(img, 4, 4, 9, 2, C.GOLD_DARK)
    C.hline(img, 4, 12, 4, C.GOLD)
    # lantern frame + glass
    C.rect(img, 5, 6, 7, 7, C.GOLD)
    C.rect(img, 6, 6, 5, 6, C.FIRE_YELLOW)
    C.px(img, 8, 8, C.GOLD_LIGHT)
    C.hline(img, 6, 10, 11, C.FIRE_ORANGE)
    C.hline(img, 5, 11, 12, C.GOLD_DARK)
    # glow sparks hugging the frame
    C.px(img, 4, 8, C.GOLD_LIGHT)
    C.px(img, 4, 9, C.GOLD_LIGHT)
    C.px(img, 12, 8, C.GOLD_LIGHT)
    C.px(img, 12, 9, C.GOLD_LIGHT)
    C.px(img, 8, 13, C.GOLD_LIGHT)  # connects lantern to post
    C.outline(img)
    return img


def prop_crates():
    img = C.canvas(24, 24)
    C.drop_shadow(img, 12, 22, 10)
    # bottom crate
    C.rect(img, 3, 12, 18, 11, C.WOOD_PLANK)
    for yy in (15, 18):
        C.hline(img, 4, 19, yy, C.WOOD)
    line(img, 4, 21, 19, 14, C.WOOD_LIGHT, thick=2, vert_thick=True)
    C.rect(img, 3, 12, 18, 1, C.WOOD_LIGHT)
    C.vline(img, 3, 12, 22, C.WOOD_DARK)
    C.vline(img, 20, 12, 22, C.WOOD_DARK)
    C.hline(img, 3, 20, 22, C.WOOD_DARK)
    for x, y in ((4, 13), (19, 13), (4, 21), (19, 21)):
        C.px(img, x, y, C.GOLD)
    # top crate (offset right, lid visible)
    C.rect(img, 8, 2, 13, 10, C.WOOD_PLANK)
    C.rect(img, 8, 2, 13, 3, C.WOOD_LIGHT)
    C.hline(img, 9, 19, 3, C.WOOD_PLANK)
    for sx in (12, 16):
        C.vline(img, sx, 5, 11, C.WOOD)
    C.vline(img, 8, 2, 11, C.WOOD_DARK)
    C.vline(img, 20, 2, 11, C.WOOD_DARK)
    C.hline(img, 8, 20, 11, C.WOOD_DARK)
    C.hline(img, 8, 20, 4, C.WOOD_DARK)
    for x, y in ((9, 5), (19, 5), (9, 10), (19, 10)):
        C.px(img, x, y, C.GOLD_DARK)
    # shipping mark on the bottom crate
    C.rect(img, 7, 16, 2, 2, C.GOLD_DARK)
    C.outline(img)
    return img


def prop_barrel():
    img = C.canvas(16, 24)
    C.drop_shadow(img, 8, 22, 7)
    # bulged body: per-row inset
    insets = {7: 1, 8: 1, 9: 0, 10: 0, 11: 0, 12: 0, 13: 0, 14: 0, 15: 0,
              16: 0, 17: 0, 18: 0, 19: 0, 20: 0, 21: 1, 22: 1}
    for y, ins in insets.items():
        C.hline(img, 3 + ins, 12 - ins, y, C.WOOD)
    # staves
    for sx in (6, 9):
        C.vline(img, sx, 7, 22, C.WOOD_DARK)
    C.vline(img, 4, 9, 20, C.WOOD_LIGHT)
    C.vline(img, 12, 9, 20, C.WOOD_DARK)
    # lid (3/4 view top)
    C.hline(img, 5, 10, 5, C.WOOD_LIGHT)
    C.rect(img, 4, 6, 8, 1, C.WOOD_LIGHT)
    C.hline(img, 6, 9, 6, C.WOOD_PLANK)
    C.hline(img, 4, 11, 7, C.WOOD_DARK)
    # iron hoops
    for hy in (10, 18):
        C.hline(img, 3, 12, hy, C.STEEL_DARK)
        C.px(img, 4, hy, C.STEEL)
    C.outline(img)
    return img


def prop_sign():
    img = C.canvas(16, 32)
    C.drop_shadow(img, 12, 30, 5)
    # post
    C.rect(img, 12, 3, 2, 28, C.WOOD)
    C.vline(img, 13, 3, 30, C.WOOD_DARK)
    C.hline(img, 11, 14, 2, C.WOOD_DARK)
    # arm + brace
    C.rect(img, 2, 3, 10, 2, C.WOOD)
    C.hline(img, 2, 11, 4, C.WOOD_DARK)
    C.px(img, 2, 3, C.WOOD_LIGHT)
    C.px(img, 11, 5, C.WOOD_DARK)
    C.px(img, 12, 6, C.WOOD_DARK)
    # chains
    C.vline(img, 3, 5, 7, C.STEEL_DARK)
    C.vline(img, 8, 5, 7, C.STEEL_DARK)
    # hanging board
    C.rect(img, 1, 8, 10, 11, C.WOOD_PLANK)
    C.rect(img, 1, 8, 10, 1, C.WOOD_LIGHT)
    C.vline(img, 1, 8, 18, C.WOOD_LIGHT)
    C.vline(img, 10, 8, 18, C.WOOD_DARK)
    C.hline(img, 1, 10, 18, C.WOOD_DARK)
    # gold emblem (guild coin with rim)
    disc(img, 5.5, 13.5, 2.6, C.GOLD_DARK)
    disc(img, 5.5, 13.5, 1.7, C.GOLD)
    C.px(img, 5, 12, C.GOLD_LIGHT)
    C.px(img, 4, 13, C.GOLD_LIGHT)
    C.px(img, 6, 14, C.GOLD_DARK)
    C.outline(img)
    return img


def prop_town_board():
    img = C.canvas(32, 40)
    C.drop_shadow(img, 16, 38, 13)
    # posts
    for px0 in (3, 26):
        C.rect(img, px0, 12, 3, 27, C.WOOD)
        C.vline(img, px0 + 2, 12, 38, C.WOOD_DARK)
    # notice panel
    C.rect(img, 4, 14, 24, 16, C.WOOD_DARK)
    C.wall_planks(img, 5, 15, 22, 14, base=C.WOOD, light=C.WOOD_LIGHT,
                  dark=C.WOOD_DARK, seed=71)
    # pinned papers
    C.rect(img, 7, 17, 5, 6, C.CLOTH_WHITE)
    C.hline(img, 8, 10, 19, C.STONE_DARK)
    C.hline(img, 8, 9, 21, C.STONE_DARK)
    C.px(img, 9, 17, C.CLOTH_RED)
    C.rect(img, 14, 16, 6, 5, C.MARBLE_LIGHT)
    C.hline(img, 15, 18, 18, C.STONE_DARK)
    C.hline(img, 15, 17, 19, C.STONE_DARK)
    C.px(img, 16, 16, C.GOLD)
    C.rect(img, 21, 18, 4, 6, C.CLOTH_WHITE)
    C.hline(img, 22, 23, 20, C.STONE_DARK)
    C.hline(img, 22, 23, 22, C.STONE_DARK)
    C.px(img, 22, 18, C.CLOTH_RED)
    C.rect(img, 12, 23, 5, 5, C.MARBLE)
    C.hline(img, 13, 15, 25, C.STONE_DARK)
    C.px(img, 14, 23, C.GOLD_DARK)
    # cross rail between the posts
    C.rect(img, 5, 32, 22, 2, C.WOOD_PLANK)
    C.hline(img, 5, 26, 33, C.WOOD_DARK)
    # little thatch roof: light ridge courses fading to dark eaves
    row_colors = {3: C.THATCH_LIGHT, 4: C.THATCH_LIGHT, 5: C.THATCH,
                  6: C.THATCH, 7: C.THATCH_DARK, 8: C.THATCH,
                  9: C.THATCH, 10: C.THATCH_DARK, 11: C.THATCH_DARK}
    for y, col in row_colors.items():
        C.hline(img, 1, 30, y, col)
    rng = random.Random(72)
    for _ in range(26):  # straw strand dashes
        x = rng.randrange(2, 30)
        y = rng.randrange(4, 11)
        C.px(img, x, y, C.THATCH_DARK if rng.random() < 0.55 else C.THATCH_LIGHT)
    for x in (4, 9, 14, 19, 24, 28):  # ragged eave fringe
        C.px(img, x, 12, C.THATCH_DARK)
    C.hline(img, 3, 28, 13, C.WOOD_DARK)  # shade under the eaves
    C.outline(img)
    return img


def prop_rubble():
    img = C.canvas(32, 24)
    C.drop_shadow(img, 16, 22, 14)
    rng = random.Random(88)
    # ash ground blotch
    for x in range(3, 29):
        for y in range(17, 23):
            if (x - 16) ** 2 / 160 + (y - 20) ** 2 / 8 <= 1 and rng.random() < 0.85:
                C.px(img, x, y, C.ASH if rng.random() < 0.6 else C.CHAR_GREY)
    # broken wall stub on the left (still-standing masonry corner)
    C.wall_stone(img, 2, 9, 9, 12, seed=89, brick_w=4, brick_h=3)
    # ragged broken top edge
    for x, y in ((2, 9), (3, 9), (7, 9), (8, 9), (9, 9), (10, 9), (5, 8)):
        C.px(img, x, y, (0, 0, 0, 0))
    C.px(img, 4, 8, C.STONE_LIGHT)
    C.px(img, 6, 8, C.STONE)
    C.px(img, 10, 10, (0, 0, 0, 0))
    # tumbled blocks scattered right of the stub
    chunk(img, 13, 14, 7, 6, C.STONE, C.STONE_LIGHT, C.STONE_DARK)
    chunk(img, 21, 16, 6, 5, C.STONE_DARK, C.STONE, C.STONE_BLUE_DARK)
    chunk(img, 25, 12, 5, 6, C.STONE, C.STONE_LIGHT, C.STONE_DARK)
    C.vline(img, 20, 15, 19, C.BLACK)   # seam between the block groups
    C.px(img, 15, 17, C.STONE_DARK)
    C.px(img, 27, 15, C.STONE_DARK)
    # charred roof beams: one leaning on the wall stub, one on the blocks
    line(img, 9, 5, 20, 20, C.CHAR_GREY, thick=2, vert_thick=True)
    line(img, 9, 5, 20, 20, C.CHAR_BLACK, thick=1, vert_thick=True)
    line(img, 28, 10, 21, 20, C.CHAR_GREY, thick=2, vert_thick=True)
    line(img, 29, 10, 22, 20, C.CHAR_BLACK, thick=1, vert_thick=True)
    C.px(img, 9, 4, C.CHAR_BLACK)
    # embers still glowing on the beams
    C.px(img, 12, 9, C.EMBER_RED)
    C.px(img, 13, 10, C.FIRE_ORANGE)
    C.px(img, 26, 13, C.EMBER_RED)
    C.px(img, 17, 16, C.EMBER_RED)
    # small debris at the fringe (attached to the ash blotch)
    for x, y in ((4, 21), (27, 21), (16, 21), (10, 21)):
        C.px(img, x, y, C.STONE_DARK)
    C.outline(img)
    return img


# ---------------------------------------------------------------------------

MANIFEST = [
    (prop_hay, "prop_hay.png", (24, 24)),
    (prop_scarecrow, "prop_scarecrow.png", (24, 40)),
    (prop_cart, "prop_cart.png", (40, 32)),
    (prop_orecart, "prop_orecart.png", (32, 28)),
    (prop_lantern_post, "prop_lantern_post.png", (16, 40)),
    (prop_crates, "prop_crates.png", (24, 24)),
    (prop_barrel, "prop_barrel.png", (16, 24)),
    (prop_sign, "prop_sign.png", (16, 32)),
    (prop_town_board, "prop_town_board.png", (32, 40)),
    (prop_rubble, "prop_rubble.png", (32, 24)),
]


def main():
    for fn, name, size in MANIFEST:
        C.save(fn(), name, expect_size=size)


if __name__ == "__main__":
    main()
