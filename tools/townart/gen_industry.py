"""Generator: town buildings §2a (industry set) and burnt variants.

Writes into art/Towns/generated/ via common.save():
  mine_entrance.png 80x72   timber-framed tunnel into a rock face  (+ _burnt)
  smithy.png        80x80   forge house, stone chimney, glow window, anvil (+ _burnt)
  dock_house.png    72x72   fisher hut raised on posts, plank porch (+ _burnt)
  lighthouse.png    48x112  red/white striped lighthouse w/ lamp glow (+ _burnt)

Run: python3 gen_industry.py [--preview <dir>]
--preview additionally writes a 4x contact sheet PNG into <dir> for review.
"""

from __future__ import annotations

import random
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from common import (
    BLACK, GRASS, GRASS_BRIGHT, GRASS_DARK, GOLD, GOLD_LIGHT, GOLD_DARK,
    MARBLE_LIGHT, MARBLE_DARK, STONE, STONE_LIGHT, STONE_DARK,
    STONE_BLUE_DARK, THATCH, THATCH_LIGHT, THATCH_DARK, ROOF_RED,
    ROOF_RED_LIGHT, ROOF_RED_DARK, ROOF_SLATE, ROOF_SLATE_LIGHT,
    ROOF_SLATE_DARK, WOOD, WOOD_LIGHT, WOOD_DARK, WOOD_PLANK, PATH_DARK,
    CLOTH_RED, CLOTH_RED_DARK, CLOTH_WHITE, CLOTH_GREY, ASH, CHAR_BLACK,
    FIRE_ORANGE, FIRE_YELLOW, EMBER_RED, STEEL, STEEL_LIGHT, STEEL_DARK,
    canvas, px, rect, hline, vline, outline, drop_shadow, wall_planks,
    wall_stone, door, burnt_variant, save, preview_scale,
)

from PIL import Image

GLASS = (120, 168, 190, 255)     # window glass (same value common.window uses)
GLOW = (250, 214, 120, 255)      # bright lamp glow (same as common.window glow)


# ---------------------------------------------------------------------------
# Private helpers (common.py must not be edited; roof/chimney/door helpers
# mirror the conventions established in gen_houses.py)
# ---------------------------------------------------------------------------

def _hip_roof(img, x, y, w, h, inset_top, base, light, dark, seed=0,
              streaks=False):
    """Front-facing hipped roof trapezoid: narrow ridge widening to
    full-width eaves, shingle courses, dark hip edges."""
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


def _chimney(img, x, y, w=6, h=10, seed=9):
    """Stone chimney WITHOUT the soft smoke pixels of common.chimney
    (those would violate the hard-pixel rule enforced by common.save)."""
    wall_stone(img, x, y, w, h, brick_w=3, brick_h=3, seed=seed)
    hline(img, x - 1, x + w, y, STONE_DARK)       # cap lip
    hline(img, x, x + w - 1, y + 1, STONE_LIGHT)  # lit rim


def _framed_door(img, x, y, w, h):
    """common.door with a 1px black frame so it pops on textured walls."""
    rect(img, x - 1, y - 1, w + 2, h + 1, BLACK)
    door(img, x, y, w=w, h=h)


def _overlay(w, h):
    """Small separate canvas for a pre-outlined foreground component."""
    return canvas(w, h)


def _anvil_overlay():
    """Anvil on a wooden stump, self-outlined (pasted in front of walls)."""
    av = _overlay(18, 18)
    # stump
    rect(av, 4, 9, 10, 7, WOOD)
    vline(av, 4, 9, 15, WOOD_LIGHT)
    vline(av, 13, 9, 15, WOOD_DARK)
    hline(av, 5, 12, 9, WOOD_LIGHT)
    # anvil top block + horn
    rect(av, 2, 3, 14, 3, STEEL)
    hline(av, 2, 15, 3, STEEL_LIGHT)
    px(av, 1, 4, STEEL)
    px(av, 0, 4, STEEL_DARK)
    px(av, 15, 5, STEEL_DARK)
    # waist + foot
    rect(av, 6, 6, 6, 2, STEEL_DARK)
    rect(av, 5, 8, 8, 1, STEEL)
    outline(av)
    return av


def _lantern_overlay():
    """Hanging mine lantern, self-outlined."""
    lan = _overlay(9, 12)
    px(lan, 4, 0, STEEL_DARK)             # hook
    px(lan, 4, 1, STEEL_DARK)
    hline(lan, 2, 6, 2, GOLD_DARK)        # cap
    rect(lan, 2, 3, 5, 6, GOLD_DARK)      # body frame
    rect(lan, 3, 4, 3, 4, FIRE_YELLOW)    # glass
    px(lan, 4, 5, GLOW)                   # hot core
    hline(lan, 3, 5, 9, GOLD_DARK)        # base
    outline(lan)
    return lan


def _buoy_overlay():
    """Red/white fishing buoy on a rope, self-outlined."""
    b = _overlay(7, 12)
    vline(b, 3, 0, 3, WOOD_DARK)          # rope
    rect(b, 1, 4, 5, 6, CLOTH_RED)
    hline(b, 1, 5, 6, CLOTH_WHITE)        # stripe
    px(b, 2, 5, CLOTH_RED_DARK)
    px(b, 4, 8, CLOTH_RED_DARK)
    for cx, cy in ((1, 4), (5, 4), (1, 9), (5, 9)):   # round corners
        b.putpixel((cx, cy), (0, 0, 0, 0))
    outline(b)
    return b


# ---------------------------------------------------------------------------
# Buildings
# ---------------------------------------------------------------------------

def mine_entrance():
    """80x72 timber-framed tunnel into a grassy-topped rock face."""
    img = canvas(80, 72)
    rng = random.Random(101)

    # --- rock mound silhouette, per-row spans with slight jitter ---
    def span(y):
        if y < 10:
            s = (22, 57)
        elif y < 14:
            s = (14, 64)
        elif y < 20:
            s = (8, 69)
        elif y < 26:
            s = (4, 74)
        else:
            s = (1, 78)
        return s

    jit = {y: (rng.choice((-1, 0, 0, 1)), rng.choice((-1, 0, 0, 1)))
           for y in range(6, 26)}
    for y in range(6, 71):
        x0, x1 = span(y)
        if y in jit:
            x0 += jit[y][0]
            x1 += jit[y][1]
        for x in range(x0, x1 + 1):
            if y <= 10:                     # grass plateau on top
                r = rng.random()
                c = GRASS_DARK if r < 0.28 else (
                    GRASS_BRIGHT if r < 0.36 else GRASS)
            elif y <= 31:                   # sun-lit rock top (near flat)
                c = STONE if rng.random() < 0.08 else STONE_LIGHT
            else:                           # front face, darker toward base
                d = 0.10 if y < 55 else 0.22
                c = STONE_DARK if rng.random() < d else STONE
            px(img, x, y, c)

    # chunky rock blotches instead of pixel noise (only inside the mound)
    def _clump(cx, cy, c, cw, ch):
        for yy in range(cy, cy + ch):
            for xx in range(cx, cx + cw):
                if (0 <= xx < 80 and 0 <= yy < 71
                        and img.getpixel((xx, yy))[3] == 255):
                    px(img, xx, yy, c)

    rng2 = random.Random(102)
    for _ in range(26):                     # facets on the sunlit top
        _clump(rng2.randrange(4, 74), rng2.randrange(12, 30), STONE,
               rng2.choice((1, 2, 2)), rng2.choice((1, 2)))
    for _ in range(48):                     # shadowed chips on the face
        cc = STONE_LIGHT if rng2.random() < 0.15 else STONE_DARK
        _clump(rng2.randrange(2, 77), rng2.randrange(33, 69), cc,
               rng2.choice((1, 2, 2)), rng2.choice((1, 2)))
    for _ in range(9):                      # horizontal strata dashes
        sx = rng2.randrange(2, 72)
        sy = rng2.randrange(36, 68)
        _clump(sx, sy, STONE_DARK, rng2.randrange(3, 6), 1)

    # ledge highlights + face crease
    for ly in (14, 20, 26):
        x0, x1 = span(ly)
        hline(img, x0 + 1, x1 - 1, ly, STONE_LIGHT)
    x0, x1 = span(32)
    hline(img, x0, x1, 32, STONE_DARK)
    # grass fringe hanging over the rock lip
    for tx in range(24, 56, 5):
        px(img, tx, 11, GRASS_DARK)
        px(img, tx + 1, 11, GRASS)
        px(img, tx + 2, 12, GRASS_DARK)
    # cracks on the front face
    for cx, cy, ln in ((12, 42, 7), (68, 44, 6), (18, 55, 6), (61, 58, 7)):
        vline(img, cx, cy, cy + ln, STONE_DARK)
        px(img, cx + 1, cy + ln // 2, STONE_DARK)
        px(img, cx - 1, cy + ln, STONE_DARK)

    # --- tunnel opening (stepped arch) ---
    for y in range(40, 71):
        if y == 40:
            x0, x1 = 33, 46
        elif y == 41:
            x0, x1 = 31, 48
        elif y == 42:
            x0, x1 = 30, 49
        else:
            x0, x1 = 29, 50
        for x in range(x0, x1 + 1):
            px(img, x, y, CHAR_BLACK)
    for _ in range(26):                     # faint wall texture inside
        tx = 30 + rng.randrange(20)
        ty = 43 + rng.randrange(18)
        px(img, tx, ty, STONE_BLUE_DARK)
    # dirt floor + inner support frame + rails
    for y in range(62, 71):
        d = 0.55 if y < 65 else 0.22        # floor brightens toward the mouth
        for x in range(30, 50):
            px(img, x, y, CHAR_BLACK if rng.random() < d else PATH_DARK)
    rect(img, 30, 43, 20, 3, WOOD_DARK)     # inner cross beam
    hline(img, 30, 49, 43, WOOD)
    vline(img, 30, 46, 70, WOOD_DARK)       # inner posts
    vline(img, 49, 46, 70, WOOD_DARK)
    sleepers = ((63, 34, 45), (66, 33, 46), (69, 32, 47))
    for ty, xa, xb in sleepers:             # sleepers widen toward the mouth
        hline(img, xa, xb, ty, WOOD)
        hline(img, xa + 1, xb - 1, ty + 1, WOOD_DARK)
        px(img, xa, ty, WOOD_LIGHT)
        px(img, xb, ty, WOOD_LIGHT)
    for top_x, bot_x in ((37, 35), (42, 44)):   # rails splay toward viewer
        for yy in range(58, 71):
            t = (yy - 58) / 12.0
            rx = int(round(top_x + (bot_x - top_x) * t))
            px(img, rx, yy, STEEL_DARK if yy < 63 else STEEL)
        px(img, bot_x, 70, STEEL_LIGHT)

    # --- outer timber frame (black-edged so it pops) ---
    rect(img, 22, 32, 36, 1, BLACK)
    vline(img, 24, 33, 70, BLACK)
    vline(img, 55, 33, 70, BLACK)
    rect(img, 23, 33, 34, 6, WOOD)          # lintel
    hline(img, 23, 56, 33, WOOD_LIGHT)
    hline(img, 23, 56, 38, WOOD_DARK)
    for sx in (31, 39, 47):
        vline(img, sx, 34, 37, WOOD_DARK)
    vline(img, 23, 33, 38, WOOD_DARK)
    vline(img, 56, 33, 38, WOOD_DARK)
    for pxx in (25, 51):                    # posts
        rect(img, pxx, 39, 4, 32, WOOD)
        vline(img, pxx, 39, 70, WOOD_LIGHT)
        vline(img, pxx + 3, 39, 70, WOOD_DARK)

    outline(img)
    common.paste(img, _lantern_overlay(), 31, 38)   # hangs from the lintel
    drop_shadow(img, 40, 70, 38)
    return img


def smithy():
    """80x80 forge house: slate roof, big stone chimney, fire-lit window,
    anvil on a stump by the door."""
    img = canvas(80, 80)

    # walls: timber upper band + stone lower half
    wall_planks(img, 7, 46, 66, 13, base=WOOD_PLANK, light=WOOD_LIGHT,
                dark=WOOD_DARK, seed=61)
    rect(img, 7, 58, 66, 2, WOOD_DARK)      # storey beam
    hline(img, 7, 72, 58, WOOD)
    wall_stone(img, 7, 60, 66, 17, seed=62)
    rect(img, 7, 46, 2, 31, WOOD_DARK)      # corner posts
    rect(img, 71, 46, 2, 31, WOOD_DARK)
    hline(img, 7, 72, 76, WOOD_DARK)        # ground sill

    # forge window (black frame, fire gradient, iron grille)
    rect(img, 13, 52, 14, 16, BLACK)
    rect(img, 14, 53, 12, 14, FIRE_ORANGE)
    rect(img, 16, 55, 8, 10, FIRE_YELLOW)
    rect(img, 17, 57, 6, 6, GLOW)
    vline(img, 19, 53, 66, WOOD_DARK)
    hline(img, 14, 25, 59, WOOD_DARK)
    px(img, 15, 68, EMBER_RED)              # glow spill on the sill
    px(img, 23, 68, EMBER_RED)

    # door (right) + lintel + lucky horseshoe
    rect(img, 51, 58, 14, 2, WOOD_DARK)
    _framed_door(img, 52, 60, 12, 16)
    hline(img, 55, 59, 53, GOLD)            # horseshoe (opens down)
    px(img, 54, 54, GOLD); px(img, 60, 54, GOLD)
    px(img, 54, 55, GOLD_DARK); px(img, 60, 55, GOLD_DARK)

    # roof + chimney with ember mouth and smoke puffs
    _hip_roof(img, 3, 8, 74, 38, inset_top=26,
              base=ROOF_SLATE, light=ROOF_SLATE_LIGHT, dark=ROOF_SLATE_DARK,
              seed=63)
    _chimney(img, 54, 4, 8, 13, seed=64)
    rect(img, 56, 5, 4, 1, CHAR_BLACK)      # mouth
    px(img, 57, 5, FIRE_ORANGE)             # embers glowing in the flue
    px(img, 59, 5, EMBER_RED)
    hline(img, 7, 72, 46, WOOD_DARK)        # eave shadow

    outline(img)
    common.paste(img, _anvil_overlay(), 31, 59)     # in front, by the door
    drop_shadow(img, 40, 77, 39)
    return img


def dock_house():
    """72x72 fisher hut on stilts: thatch roof, porthole, buoy, plank
    porch deck with a ladder down to the ground."""
    img = canvas(72, 72)

    # stilts + cross beam (drawn first, behind the deck)
    rect(img, 3, 61, 66, 2, WOOD_DARK)
    for pxx in (4, 20, 48, 64):
        rect(img, pxx, 56, 4, 15, WOOD)
        vline(img, pxx, 56, 70, WOOD_LIGHT)
        vline(img, pxx + 3, 56, 70, WOOD_DARK)

    # porch deck (wider than the hut)
    rect(img, 2, 50, 68, 4, WOOD_PLANK)
    hline(img, 2, 69, 50, WOOD_LIGHT)
    hline(img, 2, 69, 52, WOOD_DARK)
    for jx in (12, 24, 36, 48, 60):
        px(img, jx, 51, WOOD_DARK)
        px(img, jx + 6, 53, WOOD_DARK)
    rect(img, 2, 54, 68, 3, WOOD)           # facia board
    hline(img, 2, 69, 56, WOOD_DARK)

    # hut walls
    wall_planks(img, 8, 34, 56, 16, base=WOOD_PLANK, light=WOOD_LIGHT,
                dark=WOOD_DARK, seed=71)
    rect(img, 8, 34, 2, 16, WOOD_DARK)      # corner posts
    rect(img, 62, 34, 2, 16, WOOD_DARK)
    _framed_door(img, 14, 36, 10, 14)

    # porthole window
    rect(img, 39, 36, 9, 9, BLACK)
    rect(img, 40, 37, 7, 7, STEEL_DARK)
    rect(img, 41, 38, 5, 5, GLASS)
    px(img, 41, 38, CLOTH_WHITE)
    for cx, cy in ((39, 36), (47, 36), (39, 44), (47, 44)):
        img.putpixel((cx, cy), WOOD)

    # thatch roof
    _hip_roof(img, 2, 6, 68, 28, inset_top=22,
              base=THATCH, light=THATCH_LIGHT, dark=THATCH_DARK,
              seed=72, streaks=True)
    hline(img, 8, 63, 34, WOOD_DARK)        # eave shadow

    # ladder from porch to ground (in front of the deck facia)
    vline(img, 31, 53, 70, WOOD)
    vline(img, 32, 53, 70, WOOD_DARK)
    vline(img, 39, 53, 70, WOOD)
    vline(img, 40, 53, 70, WOOD_DARK)
    for ry in (56, 60, 64, 68):
        hline(img, 33, 38, ry, WOOD_PLANK)
        hline(img, 33, 38, ry + 1, WOOD_DARK)

    outline(img)
    common.paste(img, _buoy_overlay(), 51, 31)      # hangs from the eave
    drop_shadow(img, 36, 70, 33)
    return img


def lighthouse():
    """48x112 red/white striped lighthouse: dome, glowing lamp room,
    railed gallery, tapering striped tower, stone footing."""
    img = canvas(48, 112)

    # finial + dome
    px(img, 24, 1, GOLD_LIGHT)
    vline(img, 24, 2, 3, GOLD)
    dome_rows = [(4, 21, 27), (5, 19, 29), (6, 18, 30), (7, 17, 31),
                 (8, 16, 32), (9, 16, 32), (10, 15, 33), (11, 15, 33),
                 (12, 15, 33)]
    for y, x0, x1 in dome_rows:
        for x in range(x0, x1 + 1):
            if y == 4 or x <= x0 + 2:
                c = ROOF_RED_LIGHT
            elif x >= x1 - 1 or y == 12:
                c = ROOF_RED_DARK
            else:
                c = ROOF_RED
            px(img, x, y, c)
    hline(img, 13, 35, 13, ROOF_RED_DARK)   # dome eave over the lamp room

    # lamp room (bright glow gradient between dark corner posts)
    rect(img, 15, 14, 19, 10, FIRE_ORANGE)
    rect(img, 17, 15, 15, 8, FIRE_YELLOW)
    rect(img, 19, 16, 11, 6, GLOW)
    rect(img, 15, 14, 2, 10, STONE_BLUE_DARK)
    rect(img, 32, 14, 2, 10, STONE_BLUE_DARK)
    px(img, 14, 19, FIRE_YELLOW)            # light leaking past the posts
    px(img, 14, 20, FIRE_YELLOW)
    px(img, 34, 19, FIRE_YELLOW)
    px(img, 34, 20, FIRE_YELLOW)

    # gallery platform + railing (rail crosses in front of the glass)
    rect(img, 10, 24, 29, 5, STONE)
    hline(img, 10, 38, 24, STONE_LIGHT)
    hline(img, 10, 38, 28, STONE_DARK)
    hline(img, 10, 38, 18, STONE_BLUE_DARK)
    vline(img, 10, 18, 23, STONE_BLUE_DARK)
    vline(img, 38, 18, 23, STONE_BLUE_DARK)
    vline(img, 17, 19, 23, STONE_BLUE_DARK)
    vline(img, 31, 19, 23, STONE_BLUE_DARK)

    # tapering striped tower
    for y in range(29, 98):
        t = (y - 29) / 71.0
        hw = int(round(11 + 5 * t))
        x0, x1 = 24 - hw, 24 + hw
        band = (y - 29) // 12
        red = band % 2 == 1
        base = ROOF_RED if red else CLOTH_WHITE
        light = ROOF_RED_LIGHT if red else MARBLE_LIGHT
        dark = ROOF_RED_DARK if red else MARBLE_DARK
        for x in range(x0, x1 + 1):
            if x <= x0 + 1 or x in (x0 + 4, x0 + 5):
                c = light
            elif x >= x1 - 2:
                c = dark
            else:
                c = base
            px(img, x, y, c)
        if (y - 29) % 12 == 0:
            hline(img, x0, x1, y, light)

    # small windows on the white bands
    for wy in (33, 56, 80):
        rect(img, 21, wy, 7, 8, BLACK)
        rect(img, 22, wy + 1, 5, 6, STONE_BLUE_DARK)
        px(img, 22, wy + 1, CLOTH_WHITE)

    # stone footing + door
    wall_stone(img, 5, 98, 38, 7, seed=81, brick_w=6, brick_h=3)
    wall_stone(img, 3, 105, 42, 5, seed=82, brick_w=7, brick_h=3)
    hline(img, 5, 42, 98, STONE_LIGHT)
    hline(img, 3, 44, 105, STONE_LIGHT)
    rect(img, 18, 93, 13, 17, BLACK)
    rect(img, 19, 94, 11, 16, WOOD_DARK)
    for sx in (21, 24, 27):
        vline(img, sx, 95, 108, WOOD)
    hline(img, 19, 29, 94, WOOD)
    px(img, 27, 101, GOLD)

    outline(img)
    drop_shadow(img, 24, 110, 21)
    return img


# ---------------------------------------------------------------------------
# Build + save
# ---------------------------------------------------------------------------

BUILDINGS = [
    ("mine_entrance", mine_entrance, (80, 72), 51),
    ("smithy", smithy, (80, 80), 52),
    ("dock_house", dock_house, (72, 72), 53),
    ("lighthouse", lighthouse, (48, 112), 54),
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
            (sum(cols_w) + pad * (len(made) + 1), sum(row_h) + pad * 3),
            (106, 106, 106, 255))
        x = pad
        for i, (im, b) in enumerate(made):
            sheet.alpha_composite(preview_scale(im, scale), (x, pad))
            sheet.alpha_composite(preview_scale(b, scale),
                                  (x, pad * 2 + row_h[0]))
            x += cols_w[i] + pad
        os.makedirs(out_dir, exist_ok=True)
        p = os.path.join(out_dir, "industry_contact_sheet.png")
        sheet.save(p)
        print(f"wrote preview {p}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
