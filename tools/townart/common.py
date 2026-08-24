"""Shared palette + drawing helpers for the town expansion pixel art.

Every generator in tools/townart imports from here so all assets share one
palette and style: 16x16-scale top-down 3/4 view, hard pixels, 1px pure black
outlines, no anti-aliasing. Matches the Mystic Woods base pack of the game.

Conventions:
- All images RGBA. Transparent background (0,0,0,0).
- Only colors from this module's palette (plus BLACK outline and the soft
  SHADOW color, which is the single allowed semi-transparent color).
- Characters: 288x480 sheets, 6 cols x 10 rows of 48x48 cells (Mystic Woods
  layout). Feet baseline at y=38 inside a cell, centered at x=24.
"""

from __future__ import annotations

import os
import random
from PIL import Image, ImageDraw

# ---------------------------------------------------------------------------
# Palette (anchored on colors sampled from art/mystic_woods_free_2)
# ---------------------------------------------------------------------------

BLACK = (0, 0, 0, 255)
SHADOW = (20, 28, 24, 70)          # the only semi-transparent color allowed

GRASS = (80, 155, 102, 255)        # #509b66 base overworld grass
GRASS_BRIGHT = (83, 160, 59, 255)  # #53a03b
GRASS_DARK = (41, 102, 64, 255)    # #296640

PATH_BROWN = (157, 118, 88, 255)   # #9d7658 dirt road
PATH_DARK = (117, 83, 56, 255)     # #755338

WOOD = (110, 78, 48, 255)
WOOD_LIGHT = (146, 106, 66, 255)
WOOD_DARK = (78, 54, 34, 255)
WOOD_PLANK = (129, 92, 58, 255)

STONE = (130, 130, 138, 255)
STONE_LIGHT = (164, 164, 172, 255)
STONE_DARK = (94, 94, 104, 255)
STONE_BLUE = (87, 86, 109, 255)    # dungeon-ish cool stone #57566d
STONE_BLUE_DARK = (63, 63, 83, 255)

THATCH = (196, 158, 82, 255)
THATCH_LIGHT = (222, 188, 108, 255)
THATCH_DARK = (150, 114, 56, 255)

ROOF_RED = (158, 74, 54, 255)
ROOF_RED_LIGHT = (188, 100, 72, 255)
ROOF_RED_DARK = (116, 50, 38, 255)
ROOF_SLATE = (96, 104, 122, 255)
ROOF_SLATE_LIGHT = (126, 134, 152, 255)
ROOF_SLATE_DARK = (66, 72, 90, 255)
ROOF_BLUE = (58, 94, 150, 255)     # royal blue roofs
ROOF_BLUE_LIGHT = (86, 126, 184, 255)
ROOF_BLUE_DARK = (38, 64, 110, 255)

GOLD = (207, 130, 23, 255)         # #cf8217 accent
GOLD_LIGHT = (232, 170, 62, 255)
GOLD_DARK = (158, 94, 16, 255)

MARBLE = (214, 210, 198, 255)      # Venice / royal white stone
MARBLE_LIGHT = (236, 233, 224, 255)
MARBLE_DARK = (178, 172, 158, 255)

WATER = (62, 120, 154, 255)
WATER_LIGHT = (96, 158, 186, 255)
WATER_DARK = (40, 86, 118, 255)

FIRE_ORANGE = (232, 120, 34, 255)
FIRE_YELLOW = (246, 190, 74, 255)
EMBER_RED = (188, 58, 28, 255)
CHAR_BLACK = (34, 30, 30, 255)     # burnt wood
CHAR_GREY = (66, 60, 58, 255)
ASH = (108, 100, 94, 255)

SKIN = (172, 123, 93, 255)         # #ac7b5d (player skin)
SKIN_DARK = (134, 92, 66, 255)
SKIN_TAN = (150, 104, 74, 255)

CLOTH_BLUE = (44, 101, 181, 255)   # #2c65b5 player blue
CLOTH_BLUE_DARK = (29, 67, 138, 255)
CLOTH_RED = (164, 54, 48, 255)
CLOTH_RED_DARK = (118, 36, 34, 255)
CLOTH_GREEN = (64, 118, 62, 255)
CLOTH_GREEN_DARK = (42, 84, 46, 255)
CLOTH_PURPLE = (104, 66, 134, 255)
CLOTH_BROWN = (112, 82, 52, 255)
CLOTH_WHITE = (216, 210, 196, 255)
CLOTH_GREY = (122, 118, 112, 255)

STEEL = (176, 184, 196, 255)
STEEL_LIGHT = (214, 220, 230, 255)
STEEL_DARK = (118, 126, 142, 255)

HAIR_BROWN = (87, 58, 35, 255)     # #573a23
HAIR_DARK = (48, 34, 24, 255)
HAIR_BLONDE = (198, 160, 92, 255)
HAIR_GREY = (168, 164, 156, 255)
HAIR_RED = (150, 74, 40, 255)

# Character sheet geometry (Mystic Woods layout) -----------------------------

CELL = 48
SHEET_COLS = 6
SHEET_ROWS = 10
SHEET_W = CELL * SHEET_COLS   # 288
SHEET_H = CELL * SHEET_ROWS   # 480
FEET_Y = 38                    # feet baseline inside a cell
CENTER_X = 24

ROW_FRONT_IDLE, ROW_SIDE_IDLE, ROW_BACK_IDLE = 0, 1, 2
ROW_FRONT_WALK, ROW_SIDE_WALK, ROW_BACK_WALK = 3, 4, 5
ROW_FRONT_ATTACK, ROW_SIDE_ATTACK, ROW_BACK_ATTACK = 6, 7, 8
ROW_DEATH = 9
FRAMES_PER_ROW = {0: 6, 1: 6, 2: 6, 3: 6, 4: 6, 5: 6, 6: 4, 7: 4, 8: 4, 9: 3}


# ---------------------------------------------------------------------------
# Core helpers
# ---------------------------------------------------------------------------

def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def px(img: Image.Image, x: int, y: int, color) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((int(x), int(y)), color)


def rect(img: Image.Image, x: int, y: int, w: int, h: int, color) -> None:
    """Filled rectangle of hard pixels (clipped)."""
    for yy in range(int(y), int(y + h)):
        for xx in range(int(x), int(x + w)):
            px(img, xx, yy, color)


def hline(img, x0, x1, y, color):
    for x in range(int(min(x0, x1)), int(max(x0, x1)) + 1):
        px(img, x, y, color)


def vline(img, x, y0, y1, color):
    for y in range(int(min(y0, y1)), int(max(y0, y1)) + 1):
        px(img, x, y, color)


def dither_rect(img, x, y, w, h, a, b, density=0.5, seed=0):
    """Fill rect with color a, sprinkle color b deterministically."""
    rng = random.Random((seed, x, y, w, h))
    for yy in range(int(y), int(y + h)):
        for xx in range(int(x), int(x + w)):
            px(img, xx, yy, b if rng.random() < density else a)


def checker_rect(img, x, y, w, h, a, b, size=1):
    for yy in range(int(y), int(y + h)):
        for xx in range(int(x), int(x + w)):
            c = a if ((xx // size) + (yy // size)) % 2 == 0 else b
            px(img, xx, yy, c)


def outline(img: Image.Image, color=BLACK) -> None:
    """1px outline around every opaque region (drawn on transparent
    neighbours), skipping the semi-transparent SHADOW pixels."""
    src = img.copy()
    w, h = img.size
    data = src.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = data[x, y]
            if a >= 200:
                continue
            solid_neigh = False
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h:
                    na = data[nx, ny][3]
                    nc = data[nx, ny]
                    if na >= 200 and nc[:3] != color[:3]:
                        solid_neigh = True
                        break
            if solid_neigh:
                img.putpixel((x, y), color)


def drop_shadow(img: Image.Image, cx: int, base_y: int, half_w: int) -> None:
    """Soft elliptical ground shadow under a sprite (drawn first!)."""
    for dy in range(2):
        span = half_w - dy * (half_w // 3 + 1)
        for dx in range(-span, span + 1):
            x, y = cx + dx, base_y + dy
            if 0 <= x < img.width and 0 <= y < img.height:
                if img.getpixel((x, y))[3] == 0:
                    img.putpixel((x, y), SHADOW)


def paste(dst: Image.Image, src: Image.Image, x: int, y: int) -> None:
    dst.alpha_composite(src, (int(x), int(y)))


def flip_h(img: Image.Image) -> Image.Image:
    return img.transpose(Image.FLIP_LEFT_RIGHT)


# ---------------------------------------------------------------------------
# Building-part helpers
# ---------------------------------------------------------------------------

def wall_planks(img, x, y, w, h, base=WOOD, light=WOOD_LIGHT, dark=WOOD_DARK,
                seed=1):
    """Vertical plank wall with seams and grain flecks."""
    rect(img, x, y, w, h, base)
    rng = random.Random(seed)
    for sx in range(int(x), int(x + w), 5):
        vline(img, sx, y, y + h - 1, dark)
    for _ in range(int(w * h * 0.06)):
        px(img, x + rng.randrange(int(w)), y + rng.randrange(int(h)),
           light if rng.random() < 0.5 else dark)
    hline(img, x, x + w - 1, y, light)


def wall_stone(img, x, y, w, h, base=STONE, light=STONE_LIGHT, dark=STONE_DARK,
               seed=2, brick_w=6, brick_h=4):
    """Coursed stone/brick wall."""
    rect(img, x, y, w, h, base)
    rng = random.Random(seed)
    row = 0
    for yy in range(int(y), int(y + h), brick_h):
        hline(img, x, x + w - 1, yy, dark)
        off = (brick_w // 2) if row % 2 else 0
        for xx in range(int(x) + off, int(x + w), brick_w):
            vline(img, xx, yy, min(yy + brick_h - 1, y + h - 1), dark)
        row += 1
    for _ in range(int(w * h * 0.05)):
        px(img, x + rng.randrange(int(w)), y + rng.randrange(int(h)),
           light if rng.random() < 0.6 else dark)


def roof(img, x, y, w, h, base, light, dark, ridge=True, stripes=False,
         stripe_color=None):
    """Front-facing sloped roof block: light top courses, dark eaves.
    Draws horizontal shingle courses every 3px."""
    rect(img, x, y, w, h, base)
    for i, yy in enumerate(range(int(y), int(y + h), 3)):
        c = light if i < 2 else (base if i % 2 == 0 else dark)
        hline(img, x, x + w - 1, yy, c)
    if stripes and stripe_color is not None:
        for xx in range(int(x), int(x + w), 6):
            for yy in range(int(y), int(y + h)):
                for k in range(3):
                    px(img, xx + k, yy, stripe_color)
    if ridge:
        hline(img, x, x + w - 1, y, light)
        hline(img, x, x + w - 1, y + h - 1, dark)


def window(img, x, y, w=6, h=7, frame=WOOD_DARK, glass=(120, 168, 190, 255),
           glow=False):
    rect(img, x, y, w, h, frame)
    rect(img, x + 1, y + 1, w - 2, h - 2,
         (250, 214, 120, 255) if glow else glass)
    px(img, x + w // 2, y + 1, frame)
    hline(img, x + 1, x + w - 2, y + h // 2, frame)


def door(img, x, y, w=8, h=11, wood=WOOD_DARK, wood_light=WOOD, knob=GOLD):
    rect(img, x, y, w, h, wood)
    for sx in range(int(x) + 1, int(x + w) - 1, 3):
        vline(img, sx, y + 1, y + h - 1, wood_light)
    hline(img, x, x + w - 1, y, wood_light)
    px(img, x + w - 3, y + h // 2, knob)


def chimney(img, x, y, w=6, h=10):
    wall_stone(img, x, y, w, h, brick_w=3, brick_h=3, seed=9)
    hline(img, x - 1, x + w, y, STONE_DARK)
    px(img, x + 1, y - 2, (190, 190, 190, 140))
    px(img, x + 3, y - 4, (190, 190, 190, 110))


def banner(img, x, y, h, color, color_dark, emblem=None):
    rect(img, x, y, 5, h, color)
    vline(img, x, y, y + h - 1, color_dark)
    px(img, x, y + h - 1, (0, 0, 0, 0)); px(img, x + 4, y + h - 1, (0, 0, 0, 0))
    px(img, x + 2, y + h - 1, color)
    if emblem:
        px(img, x + 2, y + h // 2, emblem)
        px(img, x + 1, y + h // 2 - 1, emblem)
        px(img, x + 3, y + h // 2 - 1, emblem)


# ---------------------------------------------------------------------------
# Character rig
# ---------------------------------------------------------------------------
# A character is described by a dict of colors/props; the rig draws every
# frame of the 10-row sheet. Per-sheet generators tweak the spec + can
# post-process cells.

def default_spec() -> dict:
    return {
        "skin": SKIN, "skin_dark": SKIN_DARK,
        "hair": HAIR_BROWN, "hair_dark": HAIR_DARK,
        "hair_style": "short",      # short|long|bald|hood|helmet|crown|cap|horned
        "hat_color": None, "hat_dark": None,
        "shirt": CLOTH_GREEN, "shirt_dark": CLOTH_GREEN_DARK,
        "sleeves": None,             # defaults to shirt
        "pants": CLOTH_BROWN, "pants_dark": WOOD_DARK,
        "boots": WOOD_DARK,
        "belt": None,
        "apron": None,               # front apron color
        "cape": None, "cape_dark": None,
        "weapon": None,              # none|sword|axe|hammer|staff|halberd|pitchfork|pickaxe|rod|knife
        "weapon_color": STEEL, "weapon_dark": STEEL_DARK,
        "handle_color": WOOD,
        "pack": None,                # backpack color (merchant)
        "beard": None,               # beard color
        "broad": False,              # wider body (barbarians/dwarves)
        "short": False,              # shorter body (dwarves)
        "female": False,             # slight silhouette change + longer hair default
    }


def _body_metrics(spec):
    bw = 12 if spec["broad"] else 10          # torso width
    torso_h = 6 if spec["short"] else 7
    leg_h = 4 if spec["short"] else 5
    head_w = 10
    head_h = 8
    return bw, torso_h, leg_h, head_w, head_h


def _draw_head(img, cx, top_y, spec, facing):
    bw, torso_h, leg_h, head_w, head_h = _body_metrics(spec)
    hx = cx - head_w // 2
    rect(img, hx, top_y, head_w, head_h, spec["skin"])
    hair, hd = spec["hair"], spec["hair_dark"]
    style = spec["hair_style"]
    if style == "bald":
        hline(img, hx + 1, hx + head_w - 2, top_y, spec["skin_dark"])
    elif style == "helmet":
        c = spec["hat_color"] or STEEL
        d = spec["hat_dark"] or STEEL_DARK
        rect(img, hx, top_y, head_w, 4, c)
        hline(img, hx, hx + head_w - 1, top_y + 3, d)
        vline(img, hx, top_y, top_y + head_h - 2, c)
        vline(img, hx + head_w - 1, top_y, top_y + head_h - 2, c)
        if facing == "front":
            rect(img, cx - 1, top_y + 2, 2, 5, d)  # nose guard
    elif style == "horned":
        c = spec["hat_color"] or STEEL_DARK
        rect(img, hx, top_y, head_w, 4, c)
        px(img, hx - 1, top_y, CLOTH_WHITE); px(img, hx - 1, top_y - 1, CLOTH_WHITE)
        px(img, hx + head_w, top_y, CLOTH_WHITE); px(img, hx + head_w, top_y - 1, CLOTH_WHITE)
    elif style == "hood":
        c = spec["hat_color"] or CLOTH_BROWN
        d = spec["hat_dark"] or WOOD_DARK
        rect(img, hx - 1, top_y - 1, head_w + 2, 5, c)
        vline(img, hx - 1, top_y - 1, top_y + head_h - 1, c)
        vline(img, hx + head_w, top_y - 1, top_y + head_h - 1, c)
        hline(img, hx, hx + head_w - 1, top_y + 3, d)
    elif style == "crown":
        rect(img, hx + 1, top_y, head_w - 2, 2, GOLD)
        for xx in range(hx + 1, hx + head_w - 1, 3):
            px(img, xx, top_y - 1, GOLD_LIGHT)
        rect(img, hx + 1, top_y + 2, head_w - 2, 1, hair)
    elif style == "cap":
        c = spec["hat_color"] or CLOTH_RED
        rect(img, hx, top_y, head_w, 3, c)
        hline(img, hx - 1, hx + head_w, top_y + 2, spec["hat_dark"] or CLOTH_RED_DARK)
    elif style == "long":
        rect(img, hx, top_y, head_w, 3, hair)
        vline(img, hx, top_y, top_y + head_h + 1, hair)
        vline(img, hx + head_w - 1, top_y, top_y + head_h + 1, hair)
        px(img, hx, top_y + head_h + 1, hd)
        px(img, hx + head_w - 1, top_y + head_h + 1, hd)
    else:  # short
        rect(img, hx, top_y, head_w, 3, hair)
        px(img, hx, top_y + 3, hair)
        px(img, hx + head_w - 1, top_y + 3, hair)
        hline(img, hx + 1, hx + head_w - 2, top_y + 2, hd)

    if facing == "front":
        ey = top_y + 4
        px(img, cx - 2, ey, HAIR_DARK)
        px(img, cx + 2, ey, HAIR_DARK)
        if spec["beard"]:
            rect(img, hx + 1, top_y + 6, head_w - 2, 3, spec["beard"])
            rect(img, cx - 1, top_y + 9, 3, 2, spec["beard"])
    elif facing == "side":
        if style in ("short", "long", "cap", "crown", "bald"):
            # back-of-head hair coverage (facing right; back = left side)
            back_c = spec["skin_dark"] if style == "bald" else hair
            rect(img, hx, top_y + 2, 3, head_h - 3, back_c)
            if style == "long":
                rect(img, hx - 1, top_y + 2, 2, head_h + 2, hair)
                px(img, hx - 1, top_y + head_h + 3, hd)
        px(img, cx + 2, top_y + 4, HAIR_DARK)
        if spec["beard"]:
            rect(img, cx, top_y + 6, head_w // 2 + 1, 3, spec["beard"])
    else:  # back: hair covers all
        if spec["hair_style"] not in ("helmet", "hood", "horned", "crown", "cap", "bald"):
            rect(img, hx, top_y, head_w, head_h - 2, hair)
            hline(img, hx, hx + head_w - 1, top_y + head_h - 2, hd)


def _draw_torso(img, cx, top_y, spec, facing, arm_pose="down", walk_phase=0):
    bw, torso_h, leg_h, head_w, head_h = _body_metrics(spec)
    tx = cx - bw // 2
    ty = top_y + head_h
    shirt, sd = spec["shirt"], spec["shirt_dark"]
    rect(img, tx, ty, bw, torso_h, shirt)
    vline(img, tx + bw - 1, ty, ty + torso_h - 1, sd)
    hline(img, tx, tx + bw - 1, ty + torso_h - 1, sd)
    if spec["apron"]:
        rect(img, cx - 2, ty + 1, 5 if spec["broad"] else 4, torso_h - 1, spec["apron"])
    if spec["belt"]:
        hline(img, tx, tx + bw - 1, ty + torso_h - 2, spec["belt"])
        px(img, cx, ty + torso_h - 2, GOLD)
    if spec["cape"] and facing == "back":
        rect(img, tx - 1, ty - 1, bw + 2, torso_h + 3, spec["cape"])
        hline(img, tx - 1, tx + bw, ty + torso_h + 2, spec["cape_dark"] or sd)
    if spec["pack"] and facing != "front":
        pxx = tx - 4 if facing == "side" else tx + 1
        rect(img, pxx, ty - 1, 5, torso_h, spec["pack"])
        hline(img, pxx, pxx + 4, ty + 1, WOOD_DARK)
    sleeves = spec["sleeves"] or shirt
    arm_y = ty + 1
    if facing in ("front", "back"):
        bob = -1 if arm_pose == "up" else 0
        for side in (-1, 1):
            ax = tx - 2 if side < 0 else tx + bw
            swing = 0
            if arm_pose == "walk":
                swing = (1 if walk_phase % 2 == 0 else -1) * side
            rect(img, ax, arm_y + bob + max(0, swing), 2, 4, sleeves)
            px(img, ax, arm_y + bob + max(0, swing) + 4, spec["skin"])
    else:
        swing = 0
        if arm_pose == "walk":
            swing = 1 if walk_phase % 2 == 0 else -1
        rect(img, cx + bw // 2 - 2 + swing, arm_y, 2, 4, sleeves)
        px(img, cx + bw // 2 - 2 + swing, arm_y + 4, spec["skin"])
    return ty + torso_h


def _draw_legs(img, cx, legs_y, spec, facing, pose="stand", phase=0):
    bw, torso_h, leg_h, head_w, head_h = _body_metrics(spec)
    pants, pd, boots = spec["pants"], spec["pants_dark"], spec["boots"]
    if facing in ("front", "back"):
        lx, rx = cx - 3, cx + 1
        if spec["broad"]:
            lx, rx = cx - 4, cx + 2
        if pose == "walk":
            lift = [0, 1, 0, 0, 1, 0][phase % 6]
            l_h = leg_h - (lift if phase % 2 == 0 else 0)
            r_h = leg_h - (lift if phase % 2 == 1 else 0)
        else:
            l_h = r_h = leg_h
        for x0, h0 in ((lx, l_h), (rx, r_h)):
            rect(img, x0, legs_y, 2 if not spec["broad"] else 3, h0 - 1, pants)
            rect(img, x0, legs_y + h0 - 1, 2 if not spec["broad"] else 3, 1, boots)
        vline(img, rx + (1 if not spec["broad"] else 2), legs_y,
              legs_y + r_h - 1, pd)
    else:
        stride = 0
        if pose == "walk":
            stride = [0, 2, 0, 0, -2, 0][phase % 6]
        rect(img, cx - 2 + min(0, stride), legs_y, 2, leg_h - 1, pants)
        rect(img, cx + max(0, stride), legs_y, 2, leg_h - 1, pants)
        rect(img, cx - 2 + min(0, stride), legs_y + leg_h - 1, 2, 1, boots)
        rect(img, cx + max(0, stride), legs_y + leg_h - 1, 2, 1, boots)


def _draw_weapon(img, cx, cy, spec, facing, frame):
    """Attack weapon overlay. frame 0..3: windup, raise, strike, follow."""
    kind = spec["weapon"]
    if not kind:
        return
    wc, wd, hc = spec["weapon_color"], spec["weapon_dark"], spec["handle_color"]

    def blade(x, y, dx, dy, length):
        # 2px-thick blade so swings read at game scale
        for i in range(length):
            bx, by = x + dx * i, y + dy * i
            px(img, bx, by, wc)
            if dx != 0 and dy != 0:
                px(img, bx + 1, by, wc)          # diagonal: widen horizontally
            elif dx != 0:
                px(img, bx, by - 1, wd)          # horizontal: dark upper edge
            else:
                px(img, bx + 1, by, wd)          # vertical: dark right edge
        px(img, x + dx * length, y + dy * length, CLOTH_WHITE)

    if facing == "side":
        hand_x, hand_y = cx + 6, cy + 12
        if frame == 0:
            vline(img, hand_x - 2, hand_y - 8, hand_y, hc)
            blade(hand_x - 2, hand_y - 9, 0, -1, 4)
        elif frame == 1:
            blade(hand_x, hand_y - 6, 1, -1, 5)
            px(img, hand_x, hand_y - 5, hc)
        elif frame == 2:
            blade(hand_x + 1, hand_y - 1, 1, 0, 6)
            px(img, hand_x, hand_y, hc)
            px(img, hand_x + 4, hand_y - 3, CLOTH_WHITE)
            px(img, hand_x + 6, hand_y - 2, CLOTH_WHITE)
        else:
            blade(hand_x + 1, hand_y + 1, 1, 1, 4)
            px(img, hand_x, hand_y, hc)
    else:
        sgn = 1 if facing == "front" else -1
        hand_x = cx + 7
        hand_y = cy + 11
        if frame == 0:
            vline(img, hand_x, hand_y - 6, hand_y, hc)
            blade(hand_x, hand_y - 7, 0, -1, 3)
        elif frame == 1:
            blade(hand_x + 1, hand_y - 5, 1, -1, 4)
            px(img, hand_x, hand_y - 4, hc)
        elif frame == 2:
            blade(hand_x - 1, hand_y + 2 * sgn, -1, 0, 8)
            px(img, hand_x, hand_y + 2 * sgn, hc)
            px(img, hand_x - 4, hand_y + 3 * sgn, CLOTH_WHITE)
        else:
            blade(hand_x - 2, hand_y + 3 * sgn, -1, 1 * sgn, 4)

    if kind in ("axe", "hammer", "pickaxe"):
        # add a head blob near the blade tip on strike frames
        tip = {(0): (cx + 5, cy + 2), (1): (cx + 9, cy + 4),
               (2): (cx + 11, cy + 10), (3): (cx + 8, cy + 14)}[frame]
        headc = wc if kind != "hammer" else STONE_DARK
        rect(img, tip[0], tip[1], 3, 3 if kind != "pickaxe" else 2, headc)
        px(img, tip[0] + 1, tip[1] + 1, wd)
    if kind in ("staff", "halberd", "pitchfork", "rod"):
        # long haft always visible
        vline(img, cx + 7, cy + 2, cy + 16, hc)
        if kind == "halberd":
            rect(img, cx + 6, cy + 1, 3, 4, wc)
        elif kind == "pitchfork":
            for k in (-1, 0, 1):
                px(img, cx + 6 + k, cy + 2, wc)
                px(img, cx + 6 + k, cy + 1, wc)
        elif kind == "staff":
            px(img, cx + 7, cy + 1, GOLD)
        elif kind == "rod":
            px(img, cx + 8, cy + 0, CLOTH_WHITE)


def draw_character_cell(spec, facing, pose, frame) -> Image.Image:
    """Render one 48x48 cell. facing: front|side|back;
    pose: idle|walk|attack|death; frame index within the row."""
    cell = canvas(CELL, CELL)
    bw, torso_h, leg_h, head_w, head_h = _body_metrics(spec)
    total_h = head_h + torso_h + leg_h
    top_y = FEET_Y - total_h
    cx = CENTER_X

    if pose == "death":
        drop_shadow(cell, cx, FEET_Y, 8)
        if frame == 0:  # kneel
            _draw_head(cell, cx, top_y + 4, spec, "front")
            _draw_torso(cell, cx, top_y + 4, spec, "front")
            rect(cell, cx - 4, FEET_Y - 2, 8, 2, spec["pants"])
        elif frame == 1:  # fallen sideways: head right, legs left
            rect(cell, cx - 9, FEET_Y - 8, 12, 5, spec["shirt"])
            hline(cell, cx - 9, cx + 2, FEET_Y - 4, spec["shirt_dark"])
            rect(cell, cx - 9, FEET_Y - 3, 8, 2, spec["pants"])
            rect(cell, cx - 11, FEET_Y - 3, 2, 2, spec["boots"])
            rect(cell, cx + 3, FEET_Y - 9, 6, 6, spec["skin"])
            rect(cell, cx + 3, FEET_Y - 9, 6, 2, spec["hair"])
            rect(cell, cx + 1, FEET_Y - 7, 2, 3, spec["skin"])  # outflung arm
        else:  # flat + faded
            rect(cell, cx - 9, FEET_Y - 4, 18, 3, spec["shirt_dark"])
            rect(cell, cx - 9, FEET_Y - 2, 18, 1, spec["pants_dark"])
            rect(cell, cx + 6, FEET_Y - 5, 4, 3, spec["skin_dark"])
        outline(cell)
        return cell

    bob = 0
    if pose == "idle":
        bob = [0, 0, 1, 1, 0, 0][frame % 6]
    elif pose == "walk":
        bob = [0, 1, 0, 0, 1, 0][frame % 6]

    drop_shadow(cell, cx, FEET_Y, 7 if not spec["broad"] else 8)

    arm_pose = "down"
    if pose == "walk":
        arm_pose = "walk"
    if pose == "attack":
        arm_pose = "up" if frame < 2 else "down"

    if pose == "attack" and facing != "side":
        _draw_weapon(cell, cx, top_y + bob, spec, facing, frame)

    _draw_head(cell, cx, top_y + bob, spec, facing)
    legs_y = _draw_torso(cell, cx, top_y + bob, spec, facing, arm_pose,
                         walk_phase=frame)
    _draw_legs(cell, cx, legs_y, spec, facing,
               "walk" if pose == "walk" else "stand", frame)

    if pose == "attack" and facing == "side":
        _draw_weapon(cell, cx, top_y + bob, spec, facing, frame)
    elif spec["weapon"] and pose != "attack":
        # carried weapon at rest (small, at hip) for armed characters
        vline(cell, cx + bw // 2 + 2, legs_y - 3, legs_y + 1,
              spec["handle_color"])
        px(cell, cx + bw // 2 + 2, legs_y - 4, spec["weapon_color"])

    outline(cell)
    return cell


def build_sheet(spec, post=None) -> Image.Image:
    """Render the full 288x480 sheet for a character spec.
    post: optional callable(cell_img, row, frame) -> cell_img."""
    sheet = canvas(SHEET_W, SHEET_H)
    plan = [
        (ROW_FRONT_IDLE, "front", "idle"), (ROW_SIDE_IDLE, "side", "idle"),
        (ROW_BACK_IDLE, "back", "idle"), (ROW_FRONT_WALK, "front", "walk"),
        (ROW_SIDE_WALK, "side", "walk"), (ROW_BACK_WALK, "back", "walk"),
        (ROW_FRONT_ATTACK, "front", "attack"), (ROW_SIDE_ATTACK, "side", "attack"),
        (ROW_BACK_ATTACK, "back", "attack"), (ROW_DEATH, "front", "death"),
    ]
    for row, facing, pose in plan:
        for f in range(FRAMES_PER_ROW[row]):
            cell = draw_character_cell(spec, facing, pose, f)
            if post:
                cell = post(cell, row, f) or cell
            paste(sheet, cell, f * CELL, row * CELL)
    return sheet


# ---------------------------------------------------------------------------
# Burnt-variant helper
# ---------------------------------------------------------------------------

def burnt_variant(img: Image.Image, seed=7) -> Image.Image:
    """Charred version of a building sprite: darken to char tones, knock
    holes in the top third (collapsed roof), sprinkle embers/ash."""
    out = img.copy()
    w, h = out.size
    rng = random.Random(seed)
    data = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = data[x, y]
            if a < 200:
                continue
            if (r, g, b) == BLACK[:3]:
                continue
            lum = (r + g + b) // 3
            if lum > 150:
                data[x, y] = CHAR_GREY
            elif lum > 90:
                data[x, y] = (CHAR_GREY if rng.random() < 0.3 else CHAR_BLACK)
            else:
                data[x, y] = CHAR_BLACK
    # collapsed roof holes
    for _ in range(max(3, w * h // 900)):
        hx = rng.randrange(4, max(5, w - 8))
        hy = rng.randrange(2, max(3, h // 3))
        hw = rng.randrange(3, 7)
        hh = rng.randrange(2, 5)
        for yy in range(hy, min(h, hy + hh)):
            for xx in range(hx, min(w, hx + hw)):
                data[xx, yy] = (0, 0, 0, 0)
    # embers + ash
    for _ in range(max(6, w * h // 250)):
        x = rng.randrange(w); y = rng.randrange(h)
        if data[x, y][3] >= 200 and data[x, y][:3] != BLACK[:3]:
            roll = rng.random()
            if roll < 0.25:
                data[x, y] = EMBER_RED
            elif roll < 0.32:
                data[x, y] = FIRE_ORANGE
            elif roll < 0.5:
                data[x, y] = ASH
    outline(out)
    return out


# ---------------------------------------------------------------------------
# Saving / validation
# ---------------------------------------------------------------------------

ART_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "art", "Towns",
                       "generated")


def save(img: Image.Image, filename: str, expect_size=None) -> str:
    if expect_size is not None:
        assert img.size == tuple(expect_size), (
            f"{filename}: size {img.size} != expected {tuple(expect_size)}")
    assert img.mode == "RGBA", f"{filename}: mode {img.mode} != RGBA"
    # style check: no semi-transparent pixels except SHADOW
    data = img.load()
    for y in range(img.height):
        for x in range(img.width):
            a = data[x, y][3]
            if a not in (0, 255) and data[x, y] != SHADOW:
                raise AssertionError(
                    f"{filename}: soft pixel {data[x,y]} at {(x,y)} — "
                    "only SHADOW may be semi-transparent")
    os.makedirs(ART_DIR, exist_ok=True)
    path = os.path.abspath(os.path.join(ART_DIR, filename))
    img.save(path)
    print(f"wrote {path} ({img.width}x{img.height})")
    return path


def preview_scale(img: Image.Image, factor=4) -> Image.Image:
    return img.resize((img.width * factor, img.height * factor),
                      Image.NEAREST)
