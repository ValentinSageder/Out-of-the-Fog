"""Craftpix-calibrated pixel-art library for the town expansion.

Every colour here was sampled from art already shipping in the game, so
generated structures sit beside them without reading as foreign:

  art/Forge/PNG/Exterior_house.png          -> roof/wood/plaster/cobble ramps
  art/Forge/PNG/Walls_street.png            -> street stone + brick
  art/Forge/PNG/Doors_windows_animations.png-> door/window conventions
  art/mystic_woods_free_2/.../player.png    -> the 14-colour character palette

Two rendering conventions, taken from those sources and NOT interchangeable:

  STRUCTURES outline in OUTLINE (#34211f, a warm near-black brown) and use
  5-step tonal ramps with a light top edge and a dark bottom lip per course.
  CHARACTERS outline in pure black and stay inside CHAR_PALETTE, because the
  Mystic Woods sheet they must match uses exactly 14 colours.

Canvas rules: RGBA, transparent background, hard pixels only. SHADOW is the
one semi-transparent colour permitted (ground contact shadow).
"""

from __future__ import annotations

import os
import random

from PIL import Image

# ---------------------------------------------------------------------------
# Sampled palette — structures
# ---------------------------------------------------------------------------

OUTLINE = (52, 33, 31, 255)          # #34211f  warm near-black, NOT pure black
SHADOW = (32, 24, 26, 70)            # only allowed semi-transparent colour

# Ramps run darkest -> lightest. Index conventions used by the helpers:
#   [0] deep shade / bottom lip   [1] shade   [2] base   [3] light   [4] highlight
ROOF_RED = [(74, 30, 46, 255), (91, 36, 50, 255), (117, 44, 56, 255),
            (154, 54, 61, 255), (170, 57, 62, 255)]
ROOF_SLATE = [(38, 42, 54, 255), (52, 58, 72, 255), (72, 80, 96, 255),
              (98, 107, 124, 255), (126, 135, 152, 255)]
ROOF_BLUE = [(28, 44, 78, 255), (38, 64, 110, 255), (58, 94, 150, 255),
             (86, 126, 184, 255), (118, 158, 210, 255)]
ROOF_GREEN = [(30, 52, 40, 255), (42, 72, 52, 255), (58, 96, 68, 255),
              (80, 124, 88, 255), (108, 152, 112, 255)]
THATCH = [(112, 82, 40, 255), (140, 104, 52, 255), (172, 134, 70, 255),
          (200, 164, 92, 255), (224, 192, 118, 255)]

WOOD = [(77, 44, 39, 255), (99, 58, 46, 255), (133, 79, 57, 255),
        (153, 102, 67, 255), (165, 116, 70, 255)]
WOOD_PALE = [(99, 58, 46, 255), (133, 79, 57, 255), (165, 116, 70, 255),
             (190, 148, 104, 255), (212, 176, 136, 255)]

COBBLE = [(85, 49, 42, 255), (97, 82, 80, 255), (117, 98, 94, 255),
          (141, 119, 110, 255), (162, 140, 140, 255)]
STONE_GREY = [(58, 56, 60, 255), (84, 82, 88, 255), (112, 110, 118, 255),
              (142, 140, 148, 255), (172, 170, 178, 255)]
STONE_DARK = [(28, 30, 38, 255), (44, 48, 60, 255), (62, 68, 84, 255),
              (86, 94, 112, 255), (112, 120, 140, 255)]
MARBLE = [(150, 142, 132, 255), (178, 172, 158, 255), (203, 189, 170, 255),
          (224, 216, 202, 255), (240, 235, 226, 255)]

PLASTER = (203, 189, 170, 255)
PLASTER_SHADE = (176, 161, 146, 255)
PLASTER_DARK = (146, 132, 120, 255)

GLASS = (123, 133, 195, 255)         # #7b85c3 sampled window blue
GLASS_DARK = (78, 88, 148, 255)
GLASS_LIT = (238, 198, 120, 255)     # warm interior light

GOLD = [(110, 68, 16, 255), (158, 94, 16, 255), (207, 130, 23, 255),
        (232, 170, 62, 255), (248, 208, 120, 255)]
IRON = [(36, 38, 44, 255), (58, 62, 70, 255), (86, 92, 102, 255),
        (120, 126, 138, 255), (158, 164, 176, 255)]

GRASS = [(28, 62, 40, 255), (41, 102, 64, 255), (60, 124, 74, 255),
         (80, 155, 102, 255), (110, 178, 118, 255)]
DIRT = [(74, 52, 36, 255), (98, 70, 48, 255), (128, 96, 68, 255),
        (157, 118, 88, 255), (182, 146, 114, 255)]
WATER = [(28, 62, 92, 255), (40, 86, 118, 255), (62, 120, 154, 255),
         (96, 158, 186, 255), (138, 196, 214, 255)]

FIRE = [(126, 28, 16, 255), (188, 58, 28, 255), (232, 120, 34, 255),
        (246, 190, 74, 255), (255, 232, 150, 255)]
CHARRED = [(24, 20, 20, 255), (38, 33, 32, 255), (58, 51, 49, 255),
           (84, 76, 72, 255), (112, 104, 98, 255)]

# ---------------------------------------------------------------------------
# Sampled palette — characters (Mystic Woods player.png, 14 colours)
# ---------------------------------------------------------------------------

C_BLACK = (0, 0, 0, 255)
C_WHITE = (255, 255, 255, 255)
C_HAIR = (87, 58, 35, 255)
C_HAIR_DARK = (64, 39, 23, 255)
C_SKIN = (172, 123, 93, 255)
C_SKIN_DARK = (154, 92, 66, 255)
C_TUNIC = (193, 172, 143, 255)
C_TUNIC_DARK = (168, 146, 118, 255)
C_PANTS = (44, 101, 181, 255)
C_PANTS_DARK = (29, 67, 138, 255)
C_PANTS_DEEP = (13, 32, 94, 255)
C_STEEL = (164, 168, 181, 255)
C_STEEL_DARK = (120, 126, 151, 255)
C_DARK = (33, 17, 13, 255)
C_BONE = (219, 210, 199, 255)

# Character sheet geometry — must match the Mystic Woods sheet exactly.
CELL = 48
SHEET_COLS, SHEET_ROWS = 6, 10
SHEET_W, SHEET_H = CELL * SHEET_COLS, CELL * SHEET_ROWS
ROW_NAMES = ["front_idle", "side_idle", "back_idle", "front_walk", "side_walk",
             "back_walk", "front_attack", "side_attack", "back_attack", "death"]
FRAMES_PER_ROW = [6, 6, 6, 6, 6, 6, 4, 4, 4, 3]

PLAYER_SHEET = os.path.join(
    os.path.dirname(__file__), "..", "..", "art", "mystic_woods_free_2",
    "sprites", "characters", "player.png")

ART_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "art", "Towns",
                       "generated")


# ---------------------------------------------------------------------------
# Core raster helpers
# ---------------------------------------------------------------------------

def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (int(w), int(h)), (0, 0, 0, 0))


def px(img, x, y, color) -> None:
    x, y = int(x), int(y)
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), color)


def rect(img, x, y, w, h, color) -> None:
    for yy in range(int(y), int(y + h)):
        for xx in range(int(x), int(x + w)):
            px(img, xx, yy, color)


def hline(img, x0, x1, y, color) -> None:
    for x in range(int(min(x0, x1)), int(max(x0, x1)) + 1):
        px(img, x, y, color)


def vline(img, x, y0, y1, color) -> None:
    for y in range(int(min(y0, y1)), int(max(y0, y1)) + 1):
        px(img, x, y, color)


def paste(dst, src, x, y) -> None:
    dst.alpha_composite(src, (int(x), int(y)))


def flip_h(img):
    return img.transpose(Image.FLIP_LEFT_RIGHT)


def rounded_rect(img, x, y, w, h, color, r=1) -> None:
    """Filled rect with r-pixel corners knocked off — the pebble/prop shape."""
    for yy in range(int(h)):
        for xx in range(int(w)):
            if (xx < r and yy < r) or (xx >= w - r and yy < r) \
               or (xx < r and yy >= h - r) or (xx >= w - r and yy >= h - r):
                continue
            px(img, x + xx, y + yy, color)


def outline(img, color=OUTLINE) -> None:
    """1px outline drawn on transparent pixels adjacent to opaque ones."""
    data = img.copy().load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if data[x, y][3] >= 200:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h:
                    n = data[nx, ny]
                    if n[3] >= 200 and n[:3] != color[:3]:
                        img.putpixel((x, y), color)
                        break


def drop_shadow(img, cx, base_y, half_w) -> None:
    """Soft ground contact shadow. Call BEFORE drawing the object."""
    for dy in range(2):
        span = int(half_w - dy * (half_w / 3.0 + 1))
        for dx in range(-span, span + 1):
            x, y = int(cx + dx), int(base_y + dy)
            if 0 <= x < img.width and 0 <= y < img.height:
                if img.getpixel((x, y))[3] == 0:
                    img.putpixel((x, y), SHADOW)


def shade_band(img, x, y, w, h, strength=1) -> None:
    """Darken an existing region — ambient occlusion under eaves/arches."""
    for yy in range(int(y), int(y + h)):
        for xx in range(int(x), int(x + w)):
            if 0 <= xx < img.width and 0 <= yy < img.height:
                r, g, b, a = img.getpixel((xx, yy))
                if a < 200:
                    continue
                f = 0.72 if strength == 1 else 0.55
                img.putpixel((xx, yy), (int(r * f), int(g * f), int(b * f), 255))


# ---------------------------------------------------------------------------
# Structure primitives — calibrated to Forge/Exterior_house.png
# ---------------------------------------------------------------------------

def _scale_tile(img, x, y, w, h, ramp, tone, x0, x1) -> None:
    """One fish-scale shingle: flat top, rounded/tapered bottom, dark rim.

    Clipped horizontally to [x0, x1] so scales at a course's ends are cut
    rather than sticking out past the roof edge.
    """
    for j in range(h):
        # taper the last two rows inward -> the rounded bottom of a roof tile
        inset = 0
        if j == h - 1:
            inset = 2
        elif j == h - 2:
            inset = 1
        for i in range(inset, w - inset):
            xx, yy = x + i, y + j
            if xx < x0 or xx > x1:
                continue
            c = tone
            if j == 0:
                c = ramp[3]                      # lit top edge of the scale
            elif j >= h - 2:
                c = ramp[0]                      # shaded underside
            px(img, xx, yy, c)
    # dark seam down the left of each scale so the courses read individually
    if x0 <= x <= x1:
        vline(img, x, y, y + h - 3, ramp[1])


def scallop_roof(img, x, y, w, h, ramp, ridge_frac=0.5, course_h=5,
                 scale_w=7, seed=0) -> None:
    """Trapezoidal shingled roof — narrow ridge on top widening to the eaves,
    covered in staggered fish-scale tiles. This is the reference roof.

    Returns nothing; draws in place. The widest (bottom) course spans the
    full `w`, so callers should make the roof wider than the wall body to
    get the reference's characteristic overhang.
    """
    rng = random.Random(seed)
    courses = max(2, int(h // course_h))
    ridge_w = max(6, int(w * ridge_frac))
    for c in range(courses):
        t = c / float(max(1, courses - 1))
        cur_w = int(round(ridge_w + (w - ridge_w) * t))
        x0 = int(x + (w - cur_w) // 2)
        x1 = x0 + cur_w - 1
        yy = int(y + c * course_h)
        off = (scale_w // 2) if c % 2 else 0
        for sx in range(x0 - off, x1 + 1, scale_w):
            tone = ramp[rng.choice([2, 2, 2, 3, 1])]
            _scale_tile(img, sx, yy, scale_w, course_h + 1, ramp, tone, x0, x1)
        px(img, x0, yy, ramp[0])                 # crisp roof edges
        px(img, x1, yy, ramp[0])
    # ridge cap
    rx0 = int(x + (w - ridge_w) // 2)
    hline(img, rx0, rx0 + ridge_w - 1, int(y), ramp[0])
    hline(img, rx0, rx0 + ridge_w - 1, int(y) + 1, ramp[4])
    # eave lip along the bottom course
    hline(img, int(x), int(x + w) - 1, int(y + h) - 1, ramp[0])


def gable_roof(img, x, y, w, h, ramp, seed=0) -> None:
    """Triangular gable end (peak centred) with shingle courses."""
    cx = x + w / 2.0
    for row, yy in enumerate(range(int(y), int(y + h))):
        t = (yy - y) / float(max(1, h - 1))
        half = t * (w / 2.0)
        x0, x1 = int(round(cx - half)), int(round(cx + half))
        if x1 < x0:
            continue
        course = (yy - int(y)) // 4
        base = ramp[2] if course % 2 == 0 else ramp[1]
        hline(img, x0, x1, yy, base)
        if (yy - int(y)) % 4 == 0:
            hline(img, x0, x1, yy, ramp[3])
        if (yy - int(y)) % 4 == 3:
            hline(img, x0, x1, yy, ramp[0])
        px(img, x0, yy, ramp[0])
        px(img, x1, yy, ramp[0])


def cobble_wall(img, x, y, w, h, ramp=COBBLE, seed=0) -> None:
    """Rounded fieldstone masonry — the reference house's stone base."""
    rng = random.Random(seed)
    rect(img, x, y, w, h, ramp[0])                          # mortar
    yy = int(y)
    row = 0
    while yy < y + h:
        ph = rng.choice([3, 4, 4, 5])
        ph = min(ph, int(y + h) - yy)
        if ph <= 0:
            break
        xx = int(x) + (2 if row % 2 else 0)
        while xx < x + w:
            pw = rng.choice([4, 5, 5, 6, 7])
            pw = min(pw, int(x + w) - xx)
            if pw <= 1:
                break
            tone = ramp[rng.choice([2, 2, 3, 3, 4])]
            rounded_rect(img, xx, yy, pw, ph, tone, r=1)
            hline(img, xx + 1, xx + pw - 2, yy, ramp[4])    # lit top
            hline(img, xx + 1, xx + pw - 2, yy + ph - 1, ramp[1])
            xx += pw + 1
        yy += ph + 1
        row += 1


def brick_wall(img, x, y, w, h, ramp=DIRT, seed=0, bw=6, bh=3) -> None:
    rng = random.Random(seed)
    rect(img, x, y, w, h, ramp[1])
    for row, yy in enumerate(range(int(y), int(y + h), bh)):
        off = (bw // 2) if row % 2 else 0
        for bx in range(int(x) - off, int(x + w), bw):
            tone = ramp[rng.choice([2, 3, 3, 4])]
            x0 = max(int(x), bx)
            x1 = min(int(x + w) - 1, bx + bw - 2)
            if x1 >= x0:
                for yyy in range(yy, min(yy + bh - 1, int(y + h))):
                    hline(img, x0, x1, yyy, tone)
                hline(img, x0, x1, yy, ramp[4])


def plank_wall(img, x, y, w, h, ramp=WOOD, seed=0, plank_w=5) -> None:
    rng = random.Random(seed)
    rect(img, x, y, w, h, ramp[2])
    for sx in range(int(x), int(x + w), plank_w):
        tone = ramp[rng.choice([2, 2, 3])]
        for xx in range(sx, min(sx + plank_w - 1, int(x + w))):
            vline(img, xx, y, y + h - 1, tone)
        vline(img, sx, y, y + h - 1, ramp[0])               # seam
        for _ in range(max(1, int(h // 6))):                # grain
            px(img, rng.randint(sx + 1, max(sx + 1, sx + plank_w - 2)),
               rng.randint(int(y), int(y + h) - 1), ramp[1])
    hline(img, x, x + w - 1, y, ramp[4])


def timber_wall(img, x, y, w, h, seed=0, ramp=WOOD_PALE, posts=True) -> None:
    """The reference upper storey: warm HORIZONTAL boards held between dark
    vertical timber posts at the corners and midspan."""
    rng = random.Random(seed)
    rect(img, x, y, w, h, ramp[2])
    for row, yy in enumerate(range(int(y), int(y + h), 4)):     # board courses
        tone = ramp[2] if row % 2 == 0 else ramp[3]
        for yyy in range(yy, min(yy + 4, int(y + h))):
            hline(img, x, x + w - 1, yyy, tone)
        hline(img, x, x + w - 1, yy, ramp[4])                   # lit board top
        gap = min(yy + 3, int(y + h) - 1)
        hline(img, x, x + w - 1, gap, ramp[1])                  # board shadow
        for _ in range(max(1, int(w // 14))):                   # grain flecks
            px(img, rng.randrange(int(x), int(x + w)),
               rng.randrange(yy, gap + 1), ramp[1])
    beam, beam_lit, beam_dark = WOOD[1], WOOD[3], WOOD[0]
    hline(img, x, x + w - 1, y, beam_dark)                      # top plate
    hline(img, x, x + w - 1, y + 1, beam)
    hline(img, x, x + w - 1, y + h - 2, beam)
    hline(img, x, x + w - 1, y + h - 1, beam_dark)              # sill plate
    if posts:
        step = max(14, int(w // 3))
        xs = list(range(int(x), int(x + w) - 2, step)) + [int(x + w) - 2]
        for sx in xs:
            vline(img, sx, y, y + h - 1, beam)
            vline(img, sx + 1, y, y + h - 1, beam_lit)


def plaster_wall(img, x, y, w, h, seed=0) -> None:
    """Cream plaster panel framed by dark timber, with diagonal braces."""
    rng = random.Random(seed)
    rect(img, x, y, w, h, PLASTER)
    for _ in range(int(w * h * 0.05)):
        px(img, rng.randrange(int(x), int(x + w)),
           rng.randrange(int(y), int(y + h)), PLASTER_SHADE)
    beam, beam_lit = WOOD[1], WOOD[3]
    hline(img, x, x + w - 1, y, beam)
    hline(img, x, x + w - 1, y + 1, beam_lit)
    hline(img, x, x + w - 1, y + h - 1, beam)
    step = max(12, int(w // 3))
    for sx in range(int(x), int(x + w), step):
        vline(img, sx, y, y + h - 1, beam)
        vline(img, sx + 1, y, y + h - 1, beam_lit)
    vline(img, int(x + w) - 1, y, y + h - 1, beam)
    if h >= 16:                                                 # corner braces
        for i in range(min(step - 4, h - 6)):
            px(img, int(x) + 2 + i, y + h - 3 - i, beam)
            px(img, int(x + w) - 3 - i, y + h - 3 - i, beam)


def foundation_ledge(img, x, y, w, ramp=MARBLE) -> None:
    """Pale dressed-stone plinth along a building's footing — the light band
    the reference houses sit on, which visually seats them on the ground."""
    hline(img, x, x + w - 1, y, ramp[4])
    hline(img, x, x + w - 1, y + 1, ramp[2])
    for sx in range(int(x) + 3, int(x + w) - 1, 8):             # block joints
        px(img, sx, y, ramp[1])
        px(img, sx, y + 1, ramp[1])


def window(img, x, y, w=8, h=9, lit=False, arched=False) -> None:
    """Framed window with the sampled blue glass and a cross mullion."""
    frame, frame_lit = WOOD_PALE[1], WOOD_PALE[4]
    rect(img, x, y, w, h, frame)
    g = GLASS_LIT if lit else GLASS
    gd = (200, 160, 90, 255) if lit else GLASS_DARK
    rect(img, x + 1, y + 1, w - 2, h - 2, g)
    for yy in range(y + 1, y + h - 1):                      # glass gradient
        if (yy - y) % 3 == 0:
            hline(img, x + 1, x + w - 2, yy, gd)
    vline(img, x + w // 2, y + 1, y + h - 2, frame)         # mullion
    hline(img, x + 1, x + w - 2, y + h // 2, frame)
    if arched:
        px(img, x, y, (0, 0, 0, 0))
        px(img, x + w - 1, y, (0, 0, 0, 0))
        px(img, x + 1, y, frame)
        px(img, x + w - 2, y, frame)
    hline(img, x, x + w - 1, y + h - 1, frame_lit)          # sill
    px(img, x - 1, y + h - 1, frame_lit)
    px(img, x + w, y + h - 1, frame_lit)


def door(img, x, y, w=10, h=14, arched=True, ramp=WOOD) -> None:
    rect(img, x, y, w, h, ramp[1])
    for sx in range(x + 1, x + w - 1, 3):                   # planks
        vline(img, sx, y + 1, y + h - 1, ramp[2])
        vline(img, sx + 1, y + 1, y + h - 1, ramp[3])
    if arched:
        px(img, x, y, (0, 0, 0, 0))
        px(img, x + w - 1, y, (0, 0, 0, 0))
        hline(img, x + 1, x + w - 2, y, ramp[0])
    hline(img, x, x + w - 1, y + 2, ramp[0])                # lintel band
    px(img, x + w - 3, y + h // 2, GOLD[3])                 # handle
    px(img, x + w - 3, y + h // 2 + 1, GOLD[1])


def chimney(img, x, y, w=7, h=12, ramp=COBBLE, seed=3) -> None:
    cobble_wall(img, x, y, w, h, ramp, seed=seed)
    rect(img, x - 1, y, w + 2, 2, ramp[3])                  # cap
    hline(img, x - 1, x + w, y, ramp[4])


def dormer(img, x, y, w, h, ramp) -> None:
    """Roof dormer: gable cap over a small round window."""
    gable_roof(img, x, y, w, h - 4, ramp)
    rect(img, x + 2, y + h - 5, w - 4, 5, PLASTER)
    cx = x + w // 2
    rect(img, cx - 2, y + h - 4, 4, 3, GLASS)               # round-ish window
    px(img, cx - 2, y + h - 4, WOOD[1])
    px(img, cx + 1, y + h - 4, WOOD[1])


def awning(img, x, y, w, h=6, a=ROOF_RED, b=MARBLE) -> None:
    """Striped market awning with a scalloped lower edge."""
    for i in range(int(w)):
        stripe = a[2] if (i // 4) % 2 == 0 else b[3]
        vline(img, x + i, y, y + h - 2, stripe)
        px(img, x + i, y, a[0] if (i // 4) % 2 == 0 else b[1])
        if i % 4 in (1, 2):                                 # scallop
            px(img, x + i, y + h - 1, stripe)


def banner(img, x, y, w, h, ramp, emblem=None) -> None:
    rect(img, x, y, w, h, ramp[2])
    vline(img, x, y, y + h - 1, ramp[1])
    vline(img, x + w - 1, y, y + h - 1, ramp[1])
    hline(img, x, x + w - 1, y, ramp[4])
    for i in range(w // 2):                                 # swallow tail
        px(img, x + i, y + h - 1 - i, (0, 0, 0, 0))
        px(img, x + w - 1 - i, y + h - 1 - i, (0, 0, 0, 0))
    if emblem:
        cx, cy = x + w // 2, y + h // 3
        px(img, cx, cy, emblem)
        px(img, cx - 1, cy + 1, emblem)
        px(img, cx + 1, cy + 1, emblem)
        px(img, cx, cy + 2, emblem)


def sign_board(img, x, y, w=14, h=9, text_color=GOLD[3]) -> None:
    rect(img, x, y, w, h, WOOD[1])
    rect(img, x + 1, y + 1, w - 2, h - 2, WOOD[2])
    hline(img, x + 1, x + w - 2, y + 1, WOOD[3])
    for i in range(2, w - 2, 3):                            # glyph suggestion
        px(img, x + i, y + h // 2, text_color)


# ---------------------------------------------------------------------------
# Composite building builder
# ---------------------------------------------------------------------------

def building(w, h, *, roof=ROOF_RED, upper="timber", lower="cobble",
             roof_frac=0.42, lower_frac=0.34, windows_upper=2,
             windows_lower=2, lit_window=True, door_w=11, chimneys=1,
             dormers=0, seed=0, ridge_frac=0.5, overhang=0, ledge=True,
             sign=False, awning_front=False, upper_ramp=WOOD_PALE,
             banner_ramp=None):
    """Assemble a front-facing 3/4 structure in the reference idiom:

        trapezoidal scalloped roof, overhanging the body
        warm timber upper storey with windows
        masonry ground floor with door + windows
        pale dressed-stone footing ledge

    Returns the finished RGBA image, outlined and ground-shadowed.
    """
    img = canvas(w, h)
    roof_h = max(10, int(h * roof_frac))
    inset = max(3, (w - int(w * 0.80)) // 2) + overhang
    body_x, body_w = inset, w - inset * 2
    wall_y = roof_h
    ledge_h = 2 if ledge else 0
    body_h = h - roof_h - 1 - ledge_h
    lower_h = max(10, int(body_h * lower_frac))
    upper_h = body_h - lower_h

    drop_shadow(img, w // 2, h - 2, body_w // 2 + 2)

    # --- ground floor masonry --------------------------------------------
    low_y = wall_y + upper_h
    low_ramp = {"cobble": COBBLE, "stone": STONE_GREY, "dark": STONE_DARK,
                "marble": MARBLE, "brick": DIRT}.get(lower, COBBLE)
    if lower == "brick":
        brick_wall(img, body_x, low_y, body_w, lower_h, low_ramp, seed=seed + 5)
    elif lower == "marble":
        brick_wall(img, body_x, low_y, body_w, lower_h, low_ramp, seed=seed + 5,
                   bw=9, bh=5)
    elif lower == "plank":
        plank_wall(img, body_x, low_y, body_w, lower_h, WOOD, seed=seed + 5)
    else:
        cobble_wall(img, body_x, low_y, body_w, lower_h, low_ramp, seed=seed + 5)

    # --- upper storey -----------------------------------------------------
    if upper_h > 4:
        if upper == "timber":
            timber_wall(img, body_x, wall_y, body_w, upper_h, seed=seed + 1,
                        ramp=upper_ramp)
        elif upper == "plaster":
            plaster_wall(img, body_x, wall_y, body_w, upper_h, seed=seed + 1)
        elif upper == "plank":
            plank_wall(img, body_x, wall_y, body_w, upper_h, WOOD, seed=seed + 1)
        elif upper == "cobble":
            cobble_wall(img, body_x, wall_y, body_w, upper_h, COBBLE, seed=seed + 1)
        elif upper == "stone":
            cobble_wall(img, body_x, wall_y, body_w, upper_h, STONE_GREY,
                        seed=seed + 1)
        elif upper == "dark":
            cobble_wall(img, body_x, wall_y, body_w, upper_h, STONE_DARK,
                        seed=seed + 1)
        elif upper == "marble":
            brick_wall(img, body_x, wall_y, body_w, upper_h, MARBLE,
                       seed=seed + 1, bw=9, bh=5)

    # --- footing ledge ----------------------------------------------------
    if ledge:
        foundation_ledge(img, body_x - 1, h - 1 - ledge_h, body_w + 2)

    # --- roof (drawn last so it overhangs the walls) ----------------------
    scallop_roof(img, 0, 0, w, roof_h, roof, ridge_frac=ridge_frac,
                 seed=seed + 2)
    shade_band(img, body_x, wall_y, body_w, 3, strength=2)  # AO under eaves

    # --- openings ---------------------------------------------------------
    dx = door_w
    door_x = w // 2 - dx // 2
    door_h = min(lower_h - 1, 16)
    if dx > 0 and door_h >= 8:
        door(img, door_x, h - 1 - ledge_h - door_h, dx, door_h)

    def place_windows(count, y0, wh, lit_first):
        if count <= 0 or wh < 7:
            return
        ww = 9
        span = body_w - 6
        if count == 1:
            xs = [body_x + (body_w - ww) // 2]
        else:
            gap = (span - count * ww) / float(max(1, count - 1))
            xs = [int(body_x + 3 + i * (ww + gap)) for i in range(count)]
        for i, wx in enumerate(xs):
            if body_x <= wx and wx + ww <= body_x + body_w:
                window(img, wx, y0, ww, wh, lit=(lit_first and i == 0))

    place_windows(windows_upper, wall_y + max(3, (upper_h - 10) // 2),
                  min(10, upper_h - 4), lit_window)
    # ground-floor windows flank the door
    if windows_lower > 0 and lower_h >= 12:
        wy = low_y + max(2, (lower_h - 9) // 2)
        ww = 9
        left_room = door_x - body_x - 4
        right_room = (body_x + body_w) - (door_x + dx) - 4
        if left_room >= ww:
            window(img, body_x + 3, wy, ww, 9, lit=False)
        if right_room >= ww and windows_lower > 1:
            window(img, body_x + body_w - 3 - ww, wy, ww, 9, lit=False)

    # --- roof furniture ---------------------------------------------------
    for i in range(dormers):
        dw = 18
        dxp = int(w * (0.5 if dormers == 1 else 0.3 + 0.4 * i))
        dormer(img, dxp - dw // 2, max(1, roof_h // 4), dw, roof_h - roof_h // 4,
               roof)
    for i in range(chimneys):
        cx = int(w * (0.8 if i == 0 else 0.14))
        chimney(img, cx, 1, 7, max(10, roof_h // 2), seed=seed + 7)

    if awning_front:
        awning(img, body_x, low_y - 3, body_w, 7)
    if sign:
        sign_board(img, max(1, body_x - 4), wall_y + 4)
    if banner_ramp:
        banner(img, body_x + 3, wall_y + 3, 7, min(22, upper_h - 2),
               banner_ramp, GOLD[3])

    outline(img)
    return img


# ---------------------------------------------------------------------------
# Burnt variants
# ---------------------------------------------------------------------------

def burnt_variant(img, seed=7):
    """Charred ruin that still reads as the same building: ash-grey walls,
    blackened roof, collapsed holes with ember rims, smouldering base."""
    out = img.copy()
    w, h = out.size
    rng = random.Random(seed)
    data = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = data[x, y]
            if a < 200 or (r, g, b) == OUTLINE[:3]:
                continue
            lum = (r * 3 + g * 6 + b) // 10
            depth = y / float(h)                    # roof darker than base
            if lum > 165:
                idx = 4 if depth > 0.5 else 3
            elif lum > 110:
                idx = 3 if depth > 0.55 else 2
            elif lum > 60:
                idx = 2 if depth > 0.6 else 1
            else:
                idx = 0
            data[x, y] = CHARRED[idx]

    # collapsed roof holes with ember rims
    for _ in range(max(2, w * h // 1400)):
        hx = rng.randrange(3, max(4, w - 9))
        hy = rng.randrange(2, max(3, int(h * 0.42)))
        hw, hh = rng.randrange(4, 9), rng.randrange(3, 6)
        for yy in range(hy, min(h, hy + hh)):
            for xx in range(hx, min(w, hx + hw)):
                data[xx, yy] = (0, 0, 0, 0)
        for xx in range(max(0, hx - 1), min(w, hx + hw + 1)):
            yy = min(h - 1, hy + hh)
            if data[xx, yy][3] >= 200:
                data[xx, yy] = FIRE[1] if rng.random() < 0.5 else CHARRED[0]

    # exposed rafters through the burnt roof
    for rx in range(2, w - 2, 7):
        for ry in range(int(h * 0.12), int(h * 0.4)):
            if data[rx, ry][3] >= 200 and rng.random() < 0.5:
                data[rx, ry] = CHARRED[3]

    # smouldering embers and ash at the base
    for _ in range(max(8, w * h // 320)):
        x, y = rng.randrange(w), rng.randrange(int(h * 0.45), h)
        if data[x, y][3] >= 200 and data[x, y][:3] != OUTLINE[:3]:
            roll = rng.random()
            if roll < 0.16:
                data[x, y] = FIRE[1]
            elif roll < 0.22:
                data[x, y] = FIRE[2]
            elif roll < 0.42:
                data[x, y] = CHARRED[4]
    outline(out)
    return out


# ---------------------------------------------------------------------------
# Character sheets — recoloured from the Mystic Woods player sheet
# ---------------------------------------------------------------------------

def load_player_sheet():
    return Image.open(os.path.abspath(PLAYER_SHEET)).convert("RGBA")


# Source colours in player.png that a recolour maps from.
SRC_HAIR, SRC_HAIR_DARK = C_HAIR, C_HAIR_DARK
SRC_SKIN, SRC_SKIN_DARK = C_SKIN, C_SKIN_DARK
SRC_TUNIC = C_TUNIC
SRC_PANTS, SRC_PANTS_DARK, SRC_PANTS_DEEP = C_PANTS, C_PANTS_DARK, C_PANTS_DEEP
SRC_STEEL, SRC_STEEL_DARK = C_STEEL, C_STEEL_DARK


def recolor_sheet(mapping, sheet=None):
    """Return the player sheet with exact colour substitutions applied.

    Because the source has only 14 colours, swapping them yields a new
    character that keeps the original's proportions, shading and animation
    timing — i.e. genuinely "the player style", not an imitation of it.
    """
    src = (sheet or load_player_sheet()).copy()
    data = src.load()
    w, h = src.size
    lut = {k[:3]: v for k, v in mapping.items()}
    for y in range(h):
        for x in range(w):
            r, g, b, a = data[x, y]
            if a == 0:
                continue
            repl = lut.get((r, g, b))
            if repl is not None:
                data[x, y] = repl
    return src


def tint(color, factor):
    """Scale a colour's brightness, staying in 0..255 and keeping alpha."""
    r, g, b = color[:3]
    return (max(0, min(255, int(r * factor))),
            max(0, min(255, int(g * factor))),
            max(0, min(255, int(b * factor))), 255)


def outfit(hair, skin=C_SKIN, shirt=C_TUNIC, pants=C_PANTS, metal=C_STEEL):
    """Build a full 14-colour mapping from four character-defining colours."""
    return {
        SRC_HAIR: hair,
        SRC_HAIR_DARK: tint(hair, 0.68),
        SRC_SKIN: skin,
        SRC_SKIN_DARK: tint(skin, 0.8),
        SRC_TUNIC: shirt,
        SRC_PANTS: pants,
        SRC_PANTS_DARK: tint(pants, 0.74),
        SRC_PANTS_DEEP: tint(pants, 0.5),
        SRC_STEEL: metal,
        SRC_STEEL_DARK: tint(metal, 0.72),
    }


def for_each_cell(sheet, fn):
    """Call fn(cell_img, row, col) for every populated cell and paste back."""
    out = sheet.copy()
    for row in range(SHEET_ROWS):
        for col in range(FRAMES_PER_ROW[row]):
            box = (col * CELL, row * CELL, (col + 1) * CELL, (row + 1) * CELL)
            cell = out.crop(box)
            res = fn(cell, row, col)
            if res is not None:
                out.paste(res, box)
    return out


def head_top(cell):
    """Locate the top-centre of the character's head in a 48x48 cell.

    Returns (cx, top_y) or None for an empty cell — used to anchor hats,
    helmets and other headgear on every frame regardless of the bob offset.
    """
    data = cell.load()
    top_y = None
    xs = []
    for y in range(CELL):
        row = [x for x in range(CELL) if data[x, y][3] > 0]
        if row:
            top_y = y
            xs = row
            break
    if top_y is None:
        return None
    return (sum(xs) // len(xs), top_y)


# ---------------------------------------------------------------------------
# Saving / validation
# ---------------------------------------------------------------------------

def save(img, filename, expect_size=None, allow_soft=False) -> str:
    if expect_size is not None:
        assert img.size == tuple(expect_size), \
            f"{filename}: size {img.size} != expected {tuple(expect_size)}"
    assert img.mode == "RGBA", f"{filename}: mode {img.mode} != RGBA"
    if not allow_soft:
        data = img.load()
        for y in range(img.height):
            for x in range(img.width):
                a = data[x, y][3]
                if a not in (0, 255) and data[x, y] != SHADOW:
                    raise AssertionError(
                        f"{filename}: soft pixel {data[x, y]} at {(x, y)} — "
                        "only SHADOW may be semi-transparent")
    os.makedirs(ART_DIR, exist_ok=True)
    path = os.path.abspath(os.path.join(ART_DIR, filename))
    img.save(path)
    print(f"wrote {filename} ({img.width}x{img.height})")
    return path


def preview_scale(img, factor=4):
    return img.resize((img.width * factor, img.height * factor), Image.NEAREST)


def contact_sheet(images, labels=None, scale=3, bg=(106, 106, 106, 255),
                  pad=8, cols=None):
    """Lay out images on a grid for visual review."""
    n = len(images)
    cols = cols or max(1, min(n, 6))
    rows = (n + cols - 1) // cols
    cw = max(i.width for i in images) * scale + pad
    ch = max(i.height for i in images) * scale + pad + (12 if labels else 0)
    out = Image.new("RGBA", (cols * cw + pad, rows * ch + pad), bg)
    for i, im in enumerate(images):
        up = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
        x = pad + (i % cols) * cw
        y = pad + (i // cols) * ch
        out.alpha_composite(up, (x, y + (ch - pad - up.height -
                                         (12 if labels else 0))))
    return out


# ---------------------------------------------------------------------------
# Top-down (3/4 overhead) forms — the correct projection for this game
# ---------------------------------------------------------------------------
# The game is a 16x16 top-down Zelda-like: the camera looks DOWN at the world,
# so a building shows mostly ROOF, foreshortened, with only a short strip of
# front wall beneath the eave. A hipped roof seen from above reads through
# three things: a short ridge near the top, two hip lines running diagonally
# out to the front corners, and the three roof faces shaded differently.

def hip_roof_topdown(img, x, y, w, h, ramp, ridge_frac=0.64, course_h=5,
                     scale_w=7, seed=0) -> None:
    """Hipped roof viewed from above-front: ridge, two hip lines, three faces."""
    scallop_roof(img, x, y, w, h, ramp, ridge_frac=ridge_frac,
                 course_h=course_h, scale_w=scale_w, seed=seed)

    x, y, w, h = int(x), int(y), int(w), int(h)
    ridge_w = max(6, int(w * ridge_frac))
    rx0 = x + (w - ridge_w) // 2
    rx1 = rx0 + ridge_w - 1

    # Shade the two side faces so the roof reads as a solid, not a flat panel.
    # Light comes from the upper right, so the left face takes the deeper shade.
    for row in range(h):
        t = row / float(max(1, h - 1))
        lhip = rx0 + (x - rx0) * t                  # ridge end -> front corner
        rhip = rx1 + (x + w - 1 - rx1) * t
        yy = y + row
        for xx in range(x, x + w):
            if img.getpixel((xx, yy))[3] < 200:
                continue
            if xx < lhip:
                f = 0.62
            elif xx > rhip:
                f = 0.82
            else:
                continue
            r, g, b, a = img.getpixel((xx, yy))
            img.putpixel((xx, yy), (int(r * f), int(g * f), int(b * f), 255))

    # Hip lines and ridge, drawn over the shading so the geometry is explicit.
    for row in range(h):
        t = row / float(max(1, h - 1))
        yy = y + row
        for hx in (rx0 + (x - rx0) * t, rx1 + (x + w - 1 - rx1) * t):
            hx = int(round(hx))
            if 0 <= hx < img.width and img.getpixel((hx, yy))[3] >= 200:
                px(img, hx, yy, ramp[0])
    hline(img, rx0, rx1, y, ramp[0])
    hline(img, rx0, rx1, y + 1, ramp[4])


def building_topdown(w, h, *, roof=ROOF_RED, wall="timber", lower="cobble",
                     roof_frac=0.66, windows=2, lit_window=True, door_w=12,
                     chimneys=1, seed=0, ridge_frac=0.64, ledge=True,
                     awning_front=False, sign=False, banner_ramp=None,
                     wall_ramp=WOOD_PALE):
    """A structure drawn for a top-down camera: dominant hipped roof over a
    short front wall. Same canvas conventions as `building()` so the two are
    drop-in interchangeable at identical sizes."""
    img = canvas(w, h)
    roof_h = max(12, int(h * roof_frac))
    inset = max(3, (w - int(w * 0.84)) // 2)
    body_x, body_w = inset, w - inset * 2
    ledge_h = 2 if ledge else 0
    wall_y = roof_h
    wall_h = h - roof_h - ledge_h - 1

    drop_shadow(img, w // 2, h - 2, body_w // 2 + 2)

    # --- front wall strip -------------------------------------------------
    if wall_h > 3:
        low_ramp = {"cobble": COBBLE, "stone": STONE_GREY, "dark": STONE_DARK,
                    "marble": MARBLE, "brick": DIRT}.get(lower, COBBLE)
        if wall == "timber":
            timber_wall(img, body_x, wall_y, body_w, wall_h, seed=seed + 1,
                        ramp=wall_ramp)
        elif wall == "plaster":
            plaster_wall(img, body_x, wall_y, body_w, wall_h, seed=seed + 1)
        elif wall == "plank":
            plank_wall(img, body_x, wall_y, body_w, wall_h, WOOD, seed=seed + 1)
        elif wall == "marble":
            brick_wall(img, body_x, wall_y, body_w, wall_h, MARBLE,
                       seed=seed + 1, bw=9, bh=5)
        else:
            cobble_wall(img, body_x, wall_y, body_w, wall_h, low_ramp,
                        seed=seed + 1)

    if ledge:
        foundation_ledge(img, body_x - 1, h - 1 - ledge_h, body_w + 2)

    # --- roof (drawn last so its eave overhangs the wall) -----------------
    hip_roof_topdown(img, 0, 0, w, roof_h, roof, ridge_frac=ridge_frac,
                     seed=seed + 2)
    shade_band(img, body_x, wall_y, body_w, 2, strength=2)   # under-eave AO

    # --- door and windows on the visible wall strip -----------------------
    door_h = min(wall_h - 1, 14)
    if door_w > 0 and door_h >= 7:
        dx = w // 2 - door_w // 2
        door(img, dx, h - 1 - ledge_h - door_h, door_w, door_h)
        if windows > 0 and wall_h >= 10:
            wwd = 7
            wy = wall_y + max(2, (wall_h - 8) // 2)
            if dx - body_x - 4 >= wwd:
                window(img, body_x + 3, wy, wwd, 8, lit=lit_window)
            if (body_x + body_w) - (dx + door_w) - 4 >= wwd and windows > 1:
                window(img, body_x + body_w - 3 - wwd, wy, wwd, 8, lit=False)

    for i in range(chimneys):
        cx = int(w * (0.76 if i == 0 else 0.18))
        chimney(img, cx, 1, 7, max(9, roof_h // 3), seed=seed + 7)
    if awning_front:
        awning(img, body_x, wall_y - 2, body_w, 6)
    if sign:
        sign_board(img, max(1, body_x - 4), wall_y + 2)
    if banner_ramp and wall_h > 8:
        banner(img, body_x + 2, wall_y + 2, 6, wall_h - 4, banner_ramp, GOLD[3])

    outline(img)
    return img


# ---------------------------------------------------------------------------
# Spitzdach — steep pointed roofs
# ---------------------------------------------------------------------------
# A Spitzdach reads through a sharp apex and a steep pitch, so the roof must
# take most of the sprite's height and come to an actual point rather than a
# broad flat ridge. Two forms are provided: a front-facing gable (the apex
# points at the camera, strongest "pointed" read) and a steep side ridge.

def spitz_roof(img, x, y, w, h, ramp, seed=0, course_h=4, scale_w=6,
               eaves=2) -> None:
    """Front-facing steep gable: apex at top centre, two slopes to the eaves.

    `eaves` widens the bottom courses outward so the roof visibly overhangs
    the wall beneath it, the way a steep village roof does.
    """
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    cx = x + w // 2

    for row in range(h):
        t = row / float(max(1, h - 1))
        half = t * (w / 2.0)
        if row >= h - eaves:                      # flared eave at the bottom
            half += (row - (h - eaves - 1)) * 1.5
        x0 = int(round(cx - half))
        x1 = int(round(cx + half))
        if x1 < x0:
            x0 = x1 = cx
        yy = y + row
        course = row // course_h
        base = ramp[2] if course % 2 == 0 else ramp[1]
        hline(img, x0, x1, yy, base)
        if row % course_h == 0:                   # lit top of each course
            hline(img, x0, x1, yy, ramp[3])
        if row % course_h == course_h - 1:        # shingle lip
            hline(img, x0, x1, yy, ramp[0])
        off = (scale_w // 2) if course % 2 else 0
        for sx in range(x0 + off, x1, scale_w):   # staggered shingle seams
            if row % course_h == course_h - 1:
                continue                          # lip row stays unbroken
            px(img, sx, yy, ramp[0])
            if sx + 1 <= x1:
                px(img, sx + 1, yy, ramp[3])
        px(img, x0, yy, ramp[0])                  # crisp slope edges
        px(img, x1, yy, ramp[0])
        if x1 - x0 > 3:                           # highlight just inside them
            px(img, x0 + 1, yy, ramp[3] if row % course_h else ramp[4])

    # Deepen the left slope so the roof reads as a solid volume, lit from the
    # upper right. Split on the apex line, not the canvas centre.
    for row in range(h):
        t = row / float(max(1, h - 1))
        half = t * (w / 2.0)
        if row >= h - eaves:
            half += (row - (h - eaves - 1)) * 1.5
        yy = y + row
        for xx in range(int(round(cx - half)), cx):
            if 0 <= xx < img.width and img.getpixel((xx, yy))[3] >= 200:
                r, g, b, a = img.getpixel((xx, yy))
                img.putpixel((xx, yy), (int(r * 0.82), int(g * 0.82),
                                        int(b * 0.82), 255))
    # apex ridge line, brightest pixel in the sprite
    vline(img, cx, y, y + min(h - 1, 3), ramp[4])
    px(img, cx, y, ramp[0])


def building_spitz(w, h, *, roof=ROOF_RED, wall="timber", lower="cobble",
                   roof_frac=0.68, windows=2, lit_window=True, door_w=12,
                   chimneys=1, seed=0, ledge=True, gable_window=True,
                   awning_front=False, sign=False, banner_ramp=None,
                   wall_ramp=WOOD_PALE):
    """Top-down village house with a steep pointed roof (Spitzdach).

    Same canvas conventions as `building()` / `building_topdown()`, so all
    three are interchangeable at identical sizes.
    """
    img = canvas(w, h)
    roof_h = max(14, int(h * roof_frac))
    inset = max(3, (w - int(w * 0.78)) // 2)
    body_x, body_w = inset, w - inset * 2
    ledge_h = 2 if ledge else 0
    wall_y = roof_h
    wall_h = h - roof_h - ledge_h - 1

    drop_shadow(img, w // 2, h - 2, body_w // 2 + 2)

    if wall_h > 3:
        low_ramp = {"cobble": COBBLE, "stone": STONE_GREY, "dark": STONE_DARK,
                    "marble": MARBLE, "brick": DIRT}.get(lower, COBBLE)
        if wall == "timber":
            timber_wall(img, body_x, wall_y, body_w, wall_h, seed=seed + 1,
                        ramp=wall_ramp)
        elif wall == "plaster":
            plaster_wall(img, body_x, wall_y, body_w, wall_h, seed=seed + 1)
        elif wall == "plank":
            plank_wall(img, body_x, wall_y, body_w, wall_h, WOOD, seed=seed + 1)
        elif wall == "marble":
            brick_wall(img, body_x, wall_y, body_w, wall_h, MARBLE,
                       seed=seed + 1, bw=9, bh=5)
        else:
            cobble_wall(img, body_x, wall_y, body_w, wall_h, low_ramp,
                        seed=seed + 1)

    if ledge:
        foundation_ledge(img, body_x - 1, h - 1 - ledge_h, body_w + 2)

    spitz_roof(img, 0, 0, w, roof_h, roof, seed=seed + 2)
    shade_band(img, body_x, wall_y, body_w, 2, strength=2)

    # A small window up in the gable is the signature detail of these roofs.
    if gable_window and roof_h > 26:
        gw, gh = 7, 7
        gx = w // 2 - gw // 2
        gy = roof_h - gh - max(4, roof_h // 6)
        window(img, gx, gy, gw, gh, lit=lit_window)

    door_h = min(wall_h - 1, 14)
    if door_w > 0 and door_h >= 7:
        dx = w // 2 - door_w // 2
        door(img, dx, h - 1 - ledge_h - door_h, door_w, door_h)
        if windows > 0 and wall_h >= 10:
            wwd = 7
            wy = wall_y + max(2, (wall_h - 8) // 2)
            if dx - body_x - 4 >= wwd:
                window(img, body_x + 3, wy, wwd, 8, lit=False)
            if (body_x + body_w) - (dx + door_w) - 4 >= wwd and windows > 1:
                window(img, body_x + body_w - 3 - wwd, wy, wwd, 8, lit=False)

    for i in range(chimneys):
        # Sit the stack on the slope: at height t the gable spans only
        # cx +/- t*w/2, so anchor it inside that span or it floats in the air.
        t = 0.66
        cw = 6
        span = t * (w / 2.0)
        side = 1 if i == 0 else -1
        cx = int(w // 2 + side * span * 0.62) - cw // 2
        cy = max(1, int(roof_h * t) - max(8, roof_h // 3))
        chimney(img, cx, cy, cw, max(8, roof_h // 3), seed=seed + 7)
    if awning_front:
        awning(img, body_x, wall_y - 2, body_w, 6)
    if sign:
        sign_board(img, max(1, body_x - 4), wall_y + 2)
    if banner_ramp and wall_h > 8:
        banner(img, body_x + 2, wall_y + 2, 6, wall_h - 4, banner_ramp, GOLD[3])

    outline(img)
    return img


# ---------------------------------------------------------------------------
# Ridge-toward-camera houses (the reference village style)
# ---------------------------------------------------------------------------
# In the reference art the roof ridge runs FRONT-TO-BACK, so the camera sees
# two roof planes meeting along a vertical ridge, and the near end of the roof
# closes in a gable that points up. The roof silhouette is therefore a hexagon:
# a short far eave along the top, sides flaring out with perspective, and a
# chevron bottom edge where the gable projects toward the viewer. Beneath that
# chevron sits the gable wall, then the facade, then the stone footing.

# Muted slate/timber palette matching the reference village.
SLATE = [(58, 54, 48, 255), (78, 73, 64, 255), (104, 98, 86, 255),
         (128, 121, 107, 255), (152, 145, 129, 255)]
SLATE_WARM = [(62, 52, 42, 255), (86, 71, 56, 255), (112, 94, 74, 255),
              (138, 118, 94, 255), (162, 142, 116, 255)]
TIMBER = [(74, 50, 30, 255), (104, 72, 44, 255), (140, 100, 62, 255),
          (172, 128, 84, 255), (200, 160, 112, 255)]
FIELDSTONE = [(74, 74, 68, 255), (100, 100, 93, 255), (126, 126, 118, 255),
              (150, 150, 142, 255), (174, 174, 165, 255)]
PLASTER_WARM = (222, 214, 190, 255)
SOFT_OUTLINE = (46, 38, 30, 255)


def slate_field(img, pts, ramp, seed=0, tw=7, th=5, dim=1.0) -> None:
    """Chunky staggered roof tiles over an arbitrary set of (x, y) pixels."""
    rng = random.Random(seed)
    by_row = {}
    for (x, y) in pts:
        by_row.setdefault(y, []).append(x)
    for y, xs in by_row.items():
        row = y // th
        off = (tw // 2) if row % 2 else 0
        for x in xs:
            k = (x + off) // tw
            tone = ramp[[2, 3, 2, 1, 3, 2, 4, 1][(k * 7 + row * 13 + seed) % 8]]
            if y % th == 0:
                tone = ramp[4] if (k + row) % 3 == 0 else ramp[3]
            elif y % th == th - 1:
                tone = ramp[0]
            if (x + off) % tw == 0:
                tone = ramp[0]
            if dim != 1.0:
                tone = (int(tone[0] * dim), int(tone[1] * dim),
                        int(tone[2] * dim), 255)
            px(img, x, y, tone)


def gable_house(w, h, *, roof=SLATE, roof_frac=0.58, wall="timber",
                base="stone", seed=0, top_half=0.40, bot_half=0.49,
                gable_rise=0.34, body_half=0.37, base_frac=0.26,
                chimney_side=-1, windows=2, lit=True, door=True,
                gable_window=True, ledge=True, fill="slate"):
    """House drawn with the ridge running toward the camera.

    roof_frac    share of the canvas the roof occupies
    top_half     half-width of the far eave, as a fraction of w
    bot_half     half-width at the near eave corners
    gable_rise   how far the gable chevron lifts above those corners
    body_half    half-width of the wall body below the roof
    """
    img = canvas(w, h)
    cx = w // 2
    roof_h = max(14, int(h * roof_frac))
    th_ = top_half * w
    bh_ = bot_half * w
    rise = gable_rise * roof_h
    bod = body_half * w
    apex_y = int(roof_h - rise)
    base_h = max(8, int(h * base_frac))
    wall_y = roof_h - 2
    body_bot = h - 1
    stone_top = body_bot - base_h

    drop_shadow(img, cx, h - 2, int(bod) + 3)

    # --- wall body: gable triangle, then facade, then footing -------------
    for y in range(apex_y, wall_y):
        # follow the roof's chevron underside, inset slightly so the roof
        # still visibly overhangs, and never wider than the facade below
        d = 1.0 - (roof_h - y) / float(max(1.0, rise))
        half = int(min(bod, max(0.0, d) * bh_ * 0.94))
        if half > 0:
            # horizontal boarding, like the reference gable
            band = (y - apex_y) // 3
            tone = TIMBER[2] if band % 2 == 0 else TIMBER[3]
            hline(img, cx - half, cx + half, y, tone)
            if (y - apex_y) % 3 == 2:
                hline(img, cx - half, cx + half, y, TIMBER[1])
            for vx in range(cx - half + 3, cx + half, 9):   # board seams
                px(img, vx, y, TIMBER[1])
            px(img, cx - half, y, TIMBER[0])
            px(img, cx + half, y, TIMBER[0])
            if y < apex_y + 3:
                hline(img, cx - half, cx + half, y, TIMBER[0])
    if wall_y < stone_top:
        if wall == "timber":
            timber_wall(img, cx - int(bod), wall_y, int(bod) * 2,
                        stone_top - wall_y, seed=seed + 1, ramp=TIMBER)
        elif wall == "plaster":
            plaster_wall(img, cx - int(bod), wall_y, int(bod) * 2,
                         stone_top - wall_y, seed=seed + 1)
        else:
            plank_wall(img, cx - int(bod), wall_y, int(bod) * 2,
                       stone_top - wall_y, TIMBER, seed=seed + 1)
    cobble_wall(img, cx - int(bod), stone_top, int(bod) * 2,
                body_bot - stone_top, FIELDSTONE, seed=seed + 3)
    if ledge:
        foundation_ledge(img, cx - int(bod) - 1, body_bot - 1, int(bod) * 2 + 2,
                         FIELDSTONE)

    # --- roof: hexagon split by a vertical ridge --------------------------
    left, right = [], []
    for y in range(roof_h):
        t = y / float(max(1, roof_h - 1))
        half = th_ + (bh_ - th_) * t
        for x in range(int(cx - half), int(cx + half) + 1):
            d = abs(x - cx) / float(max(1.0, bh_))
            if y <= roof_h - rise * (1.0 - d):
                (left if x < cx else right).append((x, y))
    lay = thatch_field if fill == "thatch" else slate_field
    lay(img, left, roof, seed=seed + 5, dim=0.80)
    lay(img, right, roof, seed=seed + 6, dim=1.0)
    vline(img, cx, 0, apex_y, roof[0])              # ridge
    vline(img, cx - 1, 0, apex_y, roof[3])
    px(img, cx, apex_y, roof[4])

    # --- openings ---------------------------------------------------------
    if gable_window and wall_y - apex_y > 12:
        gw = 7
        window(img, cx - gw // 2, apex_y + 6, gw, 7, lit=lit)
    if wall_y < stone_top and windows:
        ww = 8
        wy = wall_y + max(2, (stone_top - wall_y - 9) // 2)
        if windows >= 1:
            window(img, cx - int(bod) + 4, wy, ww, 9, lit=lit)
        if windows >= 2:
            window(img, cx + int(bod) - 4 - ww, wy, ww, 9, lit=False)
    if door:
        dw = min(12, int(bod))
        dh = min(base_h - 2, 13)
        if dh >= 7:
            globals()["door"](img, cx - dw // 2, body_bot - 1 - dh, dw, dh,
                              ramp=TIMBER)

    if chimney_side:
        chx = int(cx + chimney_side * bh_ * 0.52)
        chimney(img, chx - 3, int(roof_h * 0.06), 7, max(10, roof_h // 3),
                FIELDSTONE, seed=seed + 9)

    outline(img, SOFT_OUTLINE)
    return img


def thatch_field(img, pts, ramp, seed=0, comb=3, dim=1.0) -> None:
    """Combed straw fill for the gable_house roof hexagon.

    slate_field lays rectangular courses, which read as stone however warm
    the ramp is. Thatch instead wants long vertical straw combing, a soft
    ragged bottom edge and no hard tile seams.
    """
    rng = random.Random(seed)
    by_col = {}
    for (x, y) in pts:
        by_col.setdefault(x, []).append(y)
    for x, ys in by_col.items():
        ys.sort()
        streak = ramp[[2, 3, 2, 1, 3, 4, 2, 1][(x * 5 + seed) % 8]]
        for y in ys:
            t = (y - ys[0]) / float(max(1, ys[-1] - ys[0]))
            tone = streak
            if (x + y // comb) % 7 == 0:          # straw strand shadow
                tone = ramp[1]
            elif (x * 3 + y) % 11 == 0:
                tone = ramp[4]
            if t > 0.86:                          # darker, denser at the eave
                tone = ramp[1] if (x + y) % 3 else ramp[0]
            if dim != 1.0:
                tone = (int(tone[0] * dim), int(tone[1] * dim),
                        int(tone[2] * dim), 255)
            px(img, x, y, tone)
        # ragged straw ends hanging past the eave
        if rng.random() < 0.45:
            for k in range(rng.randint(1, 2)):
                px(img, x, ys[-1] + 1 + k, ramp[0])


STRAW = [(112, 82, 38, 255), (146, 110, 54, 255), (182, 146, 78, 255),
         (212, 178, 106, 255), (236, 208, 142, 255)]
