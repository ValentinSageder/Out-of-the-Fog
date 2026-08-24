"""Core town buildings for the town expansion (manifest section 2a, part 1).

Generates: house_wood_a/b, house_stone_a, town_hall, market_stall, well,
barn — each with a *_burnt.png charred variant via C.burnt_variant.

Style: 3/4 top-down like Mystic Woods — front facade visible, hip roof seen
from above-front (roof ~45-55%% of building height), hard pixels, palette
colors from common.py only, 1px black outline as the final pass, ground
shadow (C.drop_shadow) drawn first, bottom edge = ground line with a 2-3px
transparent margin below for the shadow.

Local workaround: C.chimney draws semi-transparent smoke pixels which
C.save rejects ("only SHADOW may be semi-transparent"), so chimneys are
drawn locally without smoke (stone_chimney below). Roofs are drawn as
trapezoids (hip_roof below) instead of C.roof's rectangle so silhouettes
read as roofs seen from above-front; shading logic mirrors C.roof
(light ridge, dark eaves, shingle courses).
"""

from __future__ import annotations

import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import common as C  # noqa: E402

SIZES = {
    "house_wood_a.png": (64, 80),
    "house_wood_b.png": (64, 80),
    "house_stone_a.png": (64, 88),
    "town_hall.png": (96, 104),
    "market_stall.png": (48, 48),
    "well.png": (32, 40),
    "barn.png": (96, 88),
}


# ---------------------------------------------------------------------------
# Local helpers (common.py is read-only; extras live here)
# ---------------------------------------------------------------------------

def hip_roof(img, x0, x1, y_top, h, inset, base, light, dark,
             style="shingle", seed=5):
    """Trapezoidal hip roof seen from above-front. Light ridge rows, dark
    eave rows, shingle course lines or thatch streaks in between."""
    rng = random.Random(seed)
    for t in range(h):
        f = t / max(1, h - 1)
        cur = int(round(inset * (1.0 - f)))
        xa, xb = x0 + cur, x1 - cur
        y = y_top + t
        if t == 0:
            c = light
        elif t == 1:
            c = light if style == "shingle" else base
        elif t >= h - 2:
            c = dark
        else:
            c = base
        C.hline(img, xa, xb, y, c)
        if style == "shingle" and 1 < t < h - 2 and t % 3 == 0:
            C.hline(img, xa, xb, y, dark)
            for xx in range(xa + 2, xb - 1, 6):  # broken course = shingles
                C.px(img, xx, y, base)
        if style == "thatch" and 1 < t < h - 2:
            if t % 3 == 2:
                for xx in range(xa, xb + 1):
                    if (xx * 3 + t * 5) % 7 < 3:
                        C.px(img, xx, y, dark)
            else:
                for xx in range(xa, xb + 1):
                    if (xx * 5 + t * 3) % 11 == 0:
                        C.px(img, xx, y, light)
        # hip edges read darker
        C.px(img, xa, y, dark)
        C.px(img, xb, y, dark)
    if style == "shingle":
        for _ in range((x1 - x0) * h // 45):
            t = rng.randrange(2, max(3, h // 2))
            f = t / max(1, h - 1)
            cur = int(round(inset * (1.0 - f)))
            if x0 + cur + 1 < x1 - cur - 1:
                C.px(img, rng.randrange(x0 + cur + 1, x1 - cur), y_top + t,
                     light)


def stone_chimney(img, x, y, w, h):
    """Chimney without C.chimney's semi-transparent smoke pixels."""
    C.wall_stone(img, x, y, w, h, brick_w=3, brick_h=3, seed=9)
    C.hline(img, x - 1, x + w, y - 1, C.STONE_LIGHT)   # cap
    C.hline(img, x - 1, x + w, y, C.STONE_DARK)
    C.rect(img, x + 1, y + 1, w - 2, 2, C.CHAR_BLACK)  # flue opening


def cross_brace(img, x, y, w, h, color, thick=1):
    """X brace across a rectangular panel (half-timber / barn doors)."""
    for i in range(w):
        t = round(i * (h - 1) / max(1, w - 1))
        for k in range(thick):
            C.px(img, x + i, y + t + k, color)
            C.px(img, x + i, y + h - 1 - t + k, color)


def lantern(img, x, y):
    """Tiny wall lantern with a gold glow — gold accent for the palette."""
    C.px(img, x, y - 1, C.WOOD_DARK)
    C.rect(img, x - 1, y, 3, 3, C.GOLD_DARK)
    C.px(img, x, y + 1, C.GOLD_LIGHT)


def framed_door(img, x, y, w, h):
    """C.door with a light jamb so it reads against brown plank walls."""
    C.rect(img, x - 1, y - 1, w + 2, h + 1, C.WOOD_LIGHT)
    C.door(img, x, y, w, h)
    C.hline(img, x, x + w - 1, y, C.WOOD_DARK)
    C.hline(img, x - 1, x + w, y - 2, C.WOOD_DARK)   # lintel


# ---------------------------------------------------------------------------
# Buildings
# ---------------------------------------------------------------------------

def house_wood_a():
    """Timber cottage with a thatch hip roof."""
    W, H = SIZES["house_wood_a.png"]
    img = C.canvas(W, H)
    g = H - 3
    C.drop_shadow(img, W // 2, g, 30)

    stone_chimney(img, 40, 6, 6, 12)                 # behind the roof ridge

    C.wall_planks(img, 8, 45, 48, g - 45, seed=11)   # walls y45..76
    C.vline(img, 8, 45, g - 1, C.WOOD_DARK)
    C.vline(img, 55, 45, g - 1, C.WOOD_DARK)

    framed_door(img, 16, g - 14, 10, 14)
    C.window(img, 38, 55, 8, 8)
    C.hline(img, 37, 46, 63, C.WOOD_LIGHT)           # sill
    lantern(img, 30, g - 12)

    hip_roof(img, 3, 60, 12, 37, 15,
             C.THATCH, C.THATCH_LIGHT, C.THATCH_DARK, style="thatch", seed=21)
    C.hline(img, 9, 54, 49, C.WOOD_DARK)             # eaves shadow on wall

    C.outline(img)
    return img


def house_wood_b():
    """Timber cottage variant: slate roof, door on the right, two windows."""
    W, H = SIZES["house_wood_b.png"]
    img = C.canvas(W, H)
    g = H - 3
    C.drop_shadow(img, W // 2, g, 30)

    stone_chimney(img, 18, 4, 6, 12)                 # chimney on the left

    C.wall_planks(img, 7, 44, 50, g - 44, seed=31)
    C.vline(img, 7, 44, g - 1, C.WOOD_DARK)
    C.vline(img, 56, 44, g - 1, C.WOOD_DARK)
    C.hline(img, 7, 56, 51, C.WOOD_DARK)             # beam under the eaves

    C.window(img, 12, 54, 7, 8)
    C.window(img, 24, 54, 7, 8)
    C.hline(img, 11, 19, 62, C.WOOD_LIGHT)
    C.hline(img, 23, 31, 62, C.WOOD_LIGHT)
    framed_door(img, 40, g - 14, 10, 14)
    lantern(img, 36, g - 12)

    hip_roof(img, 2, 61, 10, 38, 16,
             C.ROOF_SLATE, C.ROOF_SLATE_LIGHT, C.ROOF_SLATE_DARK,
             style="shingle", seed=32)
    C.hline(img, 8, 55, 48, C.WOOD_DARK)

    C.outline(img)
    return img


def house_stone_a():
    """Taller stone house with slate roof and a glowing window."""
    W, H = SIZES["house_stone_a.png"]
    img = C.canvas(W, H)
    g = H - 3
    C.drop_shadow(img, W // 2, g, 30)

    stone_chimney(img, 42, 3, 7, 14)

    C.wall_stone(img, 7, 48, 50, g - 48, seed=41)    # walls y48..84
    framed_door(img, 26, g - 15, 11, 15)
    C.hline(img, 24, 38, g - 18, C.STONE_LIGHT)      # stone lintel
    C.window(img, 13, 58, 8, 9, glow=True)
    C.window(img, 42, 58, 8, 9)
    C.hline(img, 12, 21, 67, C.STONE_LIGHT)
    C.hline(img, 41, 50, 67, C.STONE_LIGHT)

    hip_roof(img, 2, 61, 8, 42, 16,
             C.ROOF_SLATE, C.ROOF_SLATE_LIGHT, C.ROOF_SLATE_DARK,
             style="shingle", seed=42)
    C.hline(img, 8, 55, 50, C.STONE_DARK)

    C.outline(img)
    return img


def town_hall():
    """Half-timber hall: stone ground floor, timber-cross upper floor with
    a jetty overhang, red roof, porch and a notice board."""
    W, H = SIZES["town_hall.png"]
    img = C.canvas(W, H)
    g = H - 3
    cx = W // 2
    C.drop_shadow(img, cx, g, 45)

    # y=2 keeps the cap row (drawn at y-1) at y=1 so the outline pass can
    # close it at y=0 inside the canvas (art-director fix: no open top edge)
    stone_chimney(img, 68, 2, 7, 14)

    # ground floor: stone (x8..87, y74..100)
    C.wall_stone(img, 8, 74, 80, g - 74, seed=51)

    # upper floor: plaster + timber (jetty: x5..90, y50..73)
    C.rect(img, 5, 50, 86, 24, C.MARBLE)
    C.dither_rect(img, 6, 55, 84, 16, C.MARBLE, C.MARBLE_DARK,
                  density=0.06, seed=52)
    C.hline(img, 5, 90, 73, C.MARBLE_DARK)
    # vertical beams (2px) -> three panels
    for bx in (5, 29, 59, 89):
        C.rect(img, bx, 53, 2, 21, C.WOOD_DARK)
    C.rect(img, 5, 71, 86, 3, C.WOOD_DARK)           # bottom beam / jetty sill
    C.hline(img, 5, 90, 71, C.WOOD)                  # beam highlight
    # X braces in the outer panels
    cross_brace(img, 8, 55, 20, 15, C.WOOD_DARK)
    cross_brace(img, 62, 55, 20, 15, C.WOOD_DARK)
    # windows in the center panel
    C.window(img, 34, 56, 8, 9)
    C.window(img, 49, 56, 8, 9)
    C.hline(img, 33, 42, 65, C.WOOD_LIGHT)
    C.hline(img, 48, 57, 65, C.WOOD_LIGHT)
    # jetty support brackets
    for dx in range(3):
        C.px(img, 7 + dx, 74 + dx, C.WOOD_DARK)
        C.px(img, 88 - dx, 74 + dx, C.WOOD_DARK)

    # roof: red hip with gold finial
    hip_roof(img, 1, 94, 6, 47, 22,
             C.ROOF_RED, C.ROOF_RED_LIGHT, C.ROOF_RED_DARK,
             style="shingle", seed=53)
    C.rect(img, cx - 1, 4, 2, 2, C.GOLD)
    C.px(img, cx - 1, 3, C.GOLD_LIGHT)
    C.hline(img, 5, 90, 53, C.WOOD_DARK)             # eave shadow / top beam

    # porch: plank roof over the door + posts
    C.door(img, 42, g - 16, 12, 16)
    C.hline(img, 38, 57, 79, C.WOOD_LIGHT)
    C.rect(img, 37, 80, 22, 4, C.WOOD_PLANK)
    for sx in range(38, 59, 4):
        C.vline(img, sx, 80, 83, C.WOOD)
    C.hline(img, 36, 59, 84, C.WOOD_DARK)
    C.rect(img, 36, 85, 2, g - 85, C.WOOD)           # posts
    C.rect(img, 58, 85, 2, g - 85, C.WOOD)
    C.vline(img, 37, 85, g - 1, C.WOOD_DARK)
    C.vline(img, 59, 85, g - 1, C.WOOD_DARK)

    # notice board (left of porch)
    C.rect(img, 14, 82, 17, 12, C.WOOD)
    C.rect(img, 15, 83, 15, 10, C.WOOD_DARK)
    C.rect(img, 16, 84, 4, 5, C.CLOTH_WHITE)
    C.rect(img, 22, 85, 5, 6, C.CLOTH_WHITE)
    C.px(img, 23, 86, C.WOOD_DARK); C.px(img, 25, 88, C.WOOD_DARK)
    C.px(img, 17, 85, C.WOOD_DARK)
    C.px(img, 28, 84, C.GOLD)
    C.vline(img, 16, 94, g - 1, C.WOOD_DARK)         # board legs
    C.vline(img, 28, 94, g - 1, C.WOOD_DARK)

    # window + lantern right of porch
    C.window(img, 68, 80, 8, 9)
    C.hline(img, 67, 76, 89, C.STONE_LIGHT)
    lantern(img, 63, 88)

    # banners on the upper floor edges
    C.banner(img, 9, 54, 12, C.CLOTH_RED, C.CLOTH_RED_DARK, emblem=C.GOLD)
    C.banner(img, 82, 54, 12, C.CLOTH_RED, C.CLOTH_RED_DARK, emblem=C.GOLD)

    C.outline(img)
    return img


def market_stall():
    """Wooden counter under a red/white striped canopy."""
    W, H = SIZES["market_stall.png"]
    img = C.canvas(W, H)
    g = H - 3
    cx = W // 2
    C.drop_shadow(img, cx, g, 21)

    # posts (drawn first, behind the counter)
    C.rect(img, 5, 16, 2, 16, C.WOOD)
    C.rect(img, 41, 16, 2, 16, C.WOOD)
    C.vline(img, 6, 16, 31, C.WOOD_DARK)
    C.vline(img, 42, 16, 31, C.WOOD_DARK)

    # counter (x5..42, y30..44)
    C.wall_planks(img, 5, 32, 38, g - 32, seed=61)
    C.rect(img, 4, 30, 40, 2, C.WOOD_LIGHT)
    C.hline(img, 4, 43, 31, C.WOOD)

    # goods on the counter top
    C.rect(img, 9, 27, 5, 3, C.GOLD)                 # bread loaves
    C.px(img, 10, 27, C.GOLD_LIGHT); C.px(img, 12, 28, C.GOLD_DARK)
    C.rect(img, 19, 28, 6, 2, C.CLOTH_RED)           # apples
    C.px(img, 20, 27, C.CLOTH_RED); C.px(img, 23, 27, C.CLOTH_RED)
    C.px(img, 21, 28, C.CLOTH_RED_DARK)
    C.rect(img, 30, 28, 6, 2, C.CLOTH_GREEN)         # greens
    C.px(img, 31, 27, C.CLOTH_GREEN); C.px(img, 34, 27, C.CLOTH_GREEN)
    C.px(img, 33, 28, C.CLOTH_GREEN_DARK)

    # canopy: sloped top (rows 6..13) + hanging valance (rows 14..17)
    def stripe(x, dark):
        red = ((x - 2) // 4) % 2 == 0
        if dark:
            return C.CLOTH_RED_DARK if red else C.MARBLE_DARK
        return C.CLOTH_RED if red else C.CLOTH_WHITE

    for t in range(8):
        cur = int(round(8 * (1.0 - t / 7.0)))
        for x in range(2 + cur, 46 - cur):
            C.px(img, x, 6 + t, stripe(x, dark=False))
    for y in (14, 15, 16):
        for x in range(2, 46):
            C.px(img, x, y, stripe(x, dark=True))
    for x in range(2, 46):                            # scalloped hem
        if (x - 2) % 4 in (1, 2):
            C.px(img, x, 17, stripe(x, dark=True))

    # tiny hanging lantern under the canopy
    C.vline(img, 34, 18, 19, C.WOOD_DARK)
    C.px(img, 34, 20, C.GOLD)

    C.outline(img)
    return img


def well():
    """Stone well ring, wooden posts, small wooden roof, rope + bucket."""
    W, H = SIZES["well.png"]
    img = C.canvas(W, H)
    g = H - 3
    cx = W // 2
    C.drop_shadow(img, cx, g, 14)

    # posts (anchored in the stone ring)
    C.rect(img, 4, 12, 2, 12, C.WOOD)
    C.rect(img, 26, 12, 2, 12, C.WOOD)
    C.vline(img, 5, 12, 23, C.WOOD_DARK)
    C.vline(img, 27, 12, 23, C.WOOD_DARK)

    # thatch mini roof
    hip_roof(img, 1, 30, 3, 10, 9,
             C.THATCH, C.THATCH_LIGHT, C.THATCH_DARK, style="thatch", seed=63)

    # windlass crossbar with crank handle
    C.hline(img, 6, 26, 13, C.WOOD)
    C.hline(img, 6, 26, 14, C.WOOD_DARK)
    C.vline(img, 28, 14, 16, C.WOOD_DARK)            # crank
    C.px(img, 29, 16, C.WOOD_DARK)

    # rope dropping into the mouth
    C.vline(img, cx, 15, 24, C.THATCH_DARK)

    # stone ring: light top face around a dark mouth, then front face
    C.rect(img, 3, 23, 26, 6, C.STONE_LIGHT)
    C.dither_rect(img, 3, 23, 26, 6, C.STONE_LIGHT, C.STONE,
                  density=0.25, seed=64)
    C.rect(img, 8, 24, 16, 4, C.CHAR_BLACK)          # well mouth
    C.px(img, 11, 27, C.WATER_DARK); C.px(img, 17, 27, C.WATER_DARK)
    C.px(img, 14, 27, C.WATER)

    # bucket resting on the rim, right of the rope
    C.rect(img, 19, 19, 5, 5, C.WOOD)
    C.hline(img, 19, 23, 19, C.WOOD_LIGHT)           # rim
    C.hline(img, 19, 23, 21, C.STEEL_DARK)           # metal band
    C.vline(img, 23, 19, 23, C.WOOD_DARK)

    # ring front face
    C.wall_stone(img, 3, 29, 26, g - 29, brick_w=6, brick_h=4, seed=65)
    C.hline(img, 3, 28, 29, C.STONE_DARK)            # lip under top face

    C.outline(img)
    return img


def barn():
    """Big red-brown barn: brown plank walls, red roof, ROOF_RED sliding
    doors with white X braces, hayloft opening with hay."""
    W, H = SIZES["barn.png"]
    img = C.canvas(W, H)
    g = H - 3
    cx = W // 2
    C.drop_shadow(img, cx, g, 45)

    # walls (x6..89, y44..84)
    C.wall_planks(img, 6, 44, 84, g - 44, seed=71)
    C.vline(img, 6, 44, g - 1, C.WOOD_DARK)
    C.vline(img, 89, 44, g - 1, C.WOOD_DARK)

    # roof: red hip
    hip_roof(img, 1, 94, 6, 42, 24,
             C.ROOF_RED, C.ROOF_RED_LIGHT, C.ROOF_RED_DARK,
             style="shingle", seed=72)
    C.hline(img, 7, 88, 48, C.WOOD_DARK)             # eaves shadow

    # hayloft opening with hay poking out
    C.rect(img, 40, 50, 16, 11, C.WOOD_LIGHT)        # frame
    C.rect(img, 41, 51, 14, 9, C.CHAR_BLACK)         # dark interior
    C.dither_rect(img, 41, 56, 14, 4, C.THATCH, C.THATCH_DARK,
                  density=0.35, seed=73)
    C.px(img, 43, 60, C.THATCH); C.px(img, 48, 60, C.THATCH_DARK)
    C.px(img, 52, 60, C.THATCH)

    # sliding doors: rail + two ROOF_RED leaves with white X braces
    C.rect(img, 32, 62, 32, 2, C.WOOD_LIGHT)
    C.hline(img, 32, 63, 63, C.WOOD_DARK)
    C.rect(img, 33, 64, 30, g - 64, C.WOOD_DARK)     # frame
    for lx in (35, 49):
        C.rect(img, lx, 65, 12, g - 66, C.ROOF_RED)
        C.vline(img, lx + 11, 65, g - 2, C.ROOF_RED_DARK)
        C.hline(img, lx, lx + 11, g - 2, C.ROOF_RED_DARK)
        cross_brace(img, lx + 1, 67, 10, g - 70, C.CLOTH_WHITE)
        C.hline(img, lx, lx + 11, 65, C.ROOF_RED_LIGHT)

    # side windows
    C.window(img, 14, 54, 8, 8)
    C.window(img, 74, 54, 8, 8)
    C.hline(img, 13, 22, 62, C.WOOD_LIGHT)
    C.hline(img, 73, 82, 62, C.WOOD_LIGHT)
    lantern(img, 29, 68)

    # hay pile against the right wall
    spans = [(82, 86), (81, 87), (80, 88), (79, 88), (79, 88), (79, 88)]
    for i, (xa, xb) in enumerate(spans):
        y = 79 + i
        if y >= g:
            break
        C.hline(img, xa, xb, y, C.THATCH)
    C.dither_rect(img, 80, 80, 8, 4, C.THATCH, C.THATCH_DARK,
                  density=0.3, seed=74)
    C.px(img, 82, 79, C.THATCH_LIGHT); C.px(img, 85, 80, C.THATCH_LIGHT)

    C.outline(img)
    return img


# ---------------------------------------------------------------------------
# Build + save
# ---------------------------------------------------------------------------

BUILDERS = {
    "house_wood_a.png": house_wood_a,
    "house_wood_b.png": house_wood_b,
    "house_stone_a.png": house_stone_a,
    "town_hall.png": town_hall,
    "market_stall.png": market_stall,
    "well.png": well,
    "barn.png": barn,
}


def build_all():
    """Return {filename: Image} for every sprite incl. burnt variants."""
    imgs = {}
    for i, (name, fn) in enumerate(BUILDERS.items()):
        img = fn()
        imgs[name] = img
        imgs[name[:-4] + "_burnt.png"] = C.burnt_variant(img, seed=101 + i)
    return imgs


def main():
    imgs = build_all()
    for name, img in imgs.items():
        base = name.replace("_burnt.png", ".png") if name.endswith(
            "_burnt.png") else name
        C.save(img, name, expect_size=SIZES[base])


if __name__ == "__main__":
    main()
