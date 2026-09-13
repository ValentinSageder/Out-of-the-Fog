"""Buildings in the user's own style — "House in the forgotten Valley".

The user declared art/House in the forgotten Valley.png the game's new art
style (without the lean-to). Every geometric rule below was measured off that
sheet, and the parts carrying the most hand-drawn character — both ground
windows, the gable window, the door with its arch, step and cast shadow, and
the little roof chimney — are flood-filled out of the sheet pixel-for-pixel, in
all four window states and both door states.

Rules measured from the sheet (main block, 97 x 145):
  - black 1 px silhouette outline on the outermost opaque pixels
  - roof slopes and gable eaves share one hand-set stair rhythm (STEP)
  - roof: one flat colour; a 3 px ridge bar with dark 1 px edges; a 3 px shade
    strip on the LEFT of the ridge only; the ridge ends in a roof-colour row,
    three rows of lighter fascia, and a 5 px dark cap
  - gable: eave chevron starting 3 px out from the ridge end; the ~6 px shade
    band runs under the RIGHT eave only (left side only just under the tip)
  - facade top edge: a shallow chevron stepping down every ~15 px towards both
    sides, with a 2-row cast shadow on the stone beneath it
  - stone facade in 3-row courses: broken mortar runs plus short vertical joints
  - the roof overhangs the facade by 5 px on each side
"""

from __future__ import annotations

import os
import random

from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
SHEET = os.path.join(ROOT, "art", "House in the forgotten Valley.png")

BLACK = (0, 0, 0, 255)
CLEAR = (0, 0, 0, 0)

MAROON = {
    "roof": (0x3d, 0x07, 0x0c, 255),
    "roof_shade": (0x2e, 0x08, 0x08, 255),
    "ridge": (0x54, 0x13, 0x13, 255),
    "deep": (0x1b, 0x02, 0x02, 255),
    "gable": (0x68, 0x1b, 0x1b, 255),
    "gable_shade": (0x5a, 0x12, 0x12, 255),
    "fascia": (0x77, 0x29, 0x29, 255),
}
# Roof palettes beyond the original maroon. Keys mirror MAROON exactly.
SLATE = {"roof": (46, 49, 58, 255), "roof_shade": (36, 38, 45, 255),
         "ridge": (69, 74, 85, 255), "deep": (20, 21, 25, 255),
         "gable": (107, 74, 46, 255), "gable_shade": (90, 61, 37, 255),
         "fascia": (134, 92, 56, 255)}
BROWN = {"roof": (58, 34, 16, 255), "roof_shade": (44, 25, 12, 255),
         "ridge": (85, 51, 24, 255), "deep": (26, 14, 5, 255),
         "gable": (110, 70, 36, 255), "gable_shade": (92, 58, 29, 255),
         "fascia": (130, 86, 46, 255)}
MOSS = {"roof": (31, 51, 30, 255), "roof_shade": (23, 39, 23, 255),
        "ridge": (47, 76, 44, 255), "deep": (12, 21, 11, 255),
        "gable": (104, 74, 44, 255), "gable_shade": (86, 61, 36, 255),
        "fascia": (122, 88, 54, 255)}
ROOFS = {"maroon": MAROON, "slate": SLATE, "brown": BROWN, "moss": MOSS}

STONE = (0x4b, 0x4b, 0x54, 255)
MORTAR = (0x1d, 0x1d, 0x1e, 255)
STONE_DARK = (0x2f, 0x2f, 0x31, 255)
SILL_LIGHT = (0x67, 0x67, 0x69, 255)
MORTAR_ALT = (0x1a, 0x1a, 0x1b, 255)
WALL_COLOURS = {STONE, MORTAR, MORTAR_ALT, STONE_DARK}
# Facade materials; "grey" is the original. Maps original colour -> variant.
WALLS = {
    "grey": {},
    "sand": {STONE: (122, 104, 78, 255), MORTAR: (58, 46, 32, 255),
             MORTAR_ALT: (54, 43, 30, 255), STONE_DARK: (85, 71, 53, 255)},
    "lime": {STONE: (185, 178, 162, 255), MORTAR: (110, 104, 92, 255),
             MORTAR_ALT: (104, 98, 87, 255), STONE_DARK: (143, 136, 121, 255)},
}

# Facade materials beyond the original stone, drawn in the same flat idiom.
PLANK = (110, 70, 36, 255)
PLANK_DARK = (72, 44, 22, 255)
PLANK_SHADE = (88, 55, 28, 255)
PLANK_LIGHT = (134, 90, 50, 255)
PLASTER = (196, 184, 160, 255)
PLASTER_SHADE = (160, 148, 126, 255)
TIMBER = (74, 46, 24, 255)
HAY = (206, 166, 72, 255)
HAY_DARK = (156, 116, 44, 255)
SIGN_WOOD = (120, 74, 38, 255)
SIGN_LIGHT = (150, 98, 54, 255)
AWNING_RED = (170, 40, 40, 255)
AWNING_CREAM = (225, 215, 190, 255)
SURFACES = {
    "stone": {STONE, MORTAR, STONE_DARK},
    "planks": {PLANK, PLANK_DARK, PLANK_SHADE, PLANK_LIGHT},
    "plaster": {PLASTER, PLASTER_SHADE, TIMBER},
}

# 9x7 shop icons for the board over the door. k = black, others per legend.
ICONS = {
    "bread": ([".........", "..kkkkk..", ".kaabaak.", "kaabaabak", "kaaaaaaak",
               ".kkkkkkk.", "........."], {"a": (212, 160, 86), "b": (160, 104, 46)}),
    "mug": ([".kkkkk...", "kwwwwwk..", "kaaaaakk.", "kaaaaak.k", "kaaaaakk.",
             "kaaaaak..", ".kkkkk..."], {"w": (236, 230, 212), "a": (214, 154, 48)}),
    "anvil": ([".........", "kkkkkkkk.", "kgggggggk", ".kkgggkk.", "..kgggk..",
               ".kgggggk.", ".kkkkkkk."], {"g": (122, 124, 134)}),
    "fish": ([".........", "..kkkk..k", ".kbbbbkkk", "kbwbbbbbk", ".kbbbbkkk",
              "..kkkk..k", "........."], {"b": (96, 146, 184), "w": (236, 236, 236)}),
    "bottle": (["...kkk...", "...kgk...", "..kgggk..", ".kggrggk.", ".kgrrrgk.",
                ".kgggggk.", "..kkkkk.."], {"g": (86, 164, 116), "r": (206, 64, 64)}),
    "scissors": ([".k.....k.", "..k...k..", "...k.k...", "....k....", ".kkk.kkk.",
                  "ks.k.k.sk", ".kkk.kkk."], {"s": (186, 186, 196)}),
    "ham": (["...kkkk..", "..kmmmmk.", ".kmmmmmmk", "kmmmmmmk.", "kwkmmmk..",
             "kwkkkk...", ".k......."], {"m": (184, 74, 70), "w": (232, 222, 204)}),
    "barrel": (["..kkkkk..", ".kbbbbbk.", ".kkkkkkk.", ".kbbbbbk.", ".kkkkkkk.",
                ".kbbbbbk.", "..kkkkk.."], {"b": (148, 96, 48)}),
    "scales": (["....k....", ".kkkkkkk.", ".k..k..k.", "kyk.k.kyk", "kkk.k.kkk",
                "....k....", "..kkkkk.."], {"y": (224, 184, 64)}),
    "coin": (["..kkkkk..", ".kyyyyyk.", "kyykkkyyk", "kyykyyyyk", "kyykkkyyk",
              ".kyyyyyk.", "..kkkkk.."], {"y": (224, 184, 64)}),
    "horseshoe": ([".k.....k.", "kgk...kgk", "kgk...kgk", "kgk...kgk", ".kgk.kgk.",
                   "..kgggk..", "...kkk..."], {"g": (152, 152, 162)}),
    "sword": ([".......k.", "......kgk", ".....kgk.", ".k..kgk..", "..kkgk...",
               "..kbkk...", ".k..k...."], {"g": (186, 190, 204), "b": (120, 74, 38)}),
    "wheat": (["...kyk...", "..kyyyk..", "...kyk...", "..kyyyk..", "...kyk...",
               "....k....", "....k...."], {"y": (222, 182, 78)}),
    "bed": ([".........", "k........", "kwwkkkkkk", "kwwrrrrrk", "kkkkkkkkk",
             "k.......k", "........."], {"w": (236, 230, 212), "r": (170, 48, 48)}),
}
for _name, (_rows, _legend) in ICONS.items():
    assert len(_rows) == 7 and all(len(r) == 9 for r in _rows), _name

OVERHANG = 5
# Stair rhythm of the roof slopes, read row by row off the sheet (avg 1.4375).
STEP = [1, 2, 1, 2, 1, 2, 1, 1,  2, 1, 2, 1, 2, 1, 2, 1, 1,
        2, 1, 2, 1, 2, 1, 1,  2, 1, 2, 1, 2, 1, 2, 1]

VARIANTS = {
    ("day", False): (24, 16), ("day", True): (216, 17),
    ("night", False): (24, 202), ("night", True): (214, 202),
    ("grey", False): (25, 465), ("grey", True): (216, 464),
    ("purple", False): (25, 651), ("purple", True): (218, 650),
}
WINDOW_STATES = ("day", "night", "grey", "purple")
MAIN_X = 55                     # main block inside each 152 px wide variant

# Reference geometry of the main block, used to anchor the lifted parts.
REF_CX, REF_RIDGE_END, REF_BOTTOM, REF_HW = 48, 48, 139, 48


def _cum(a, b):
    return sum(STEP[i % len(STEP)] for i in range(a, b))


def _half(y, hw):
    return 2 if y < 2 else min(hw, 2 + _cum(0, y - 1))


def _eave(r):
    """Outer offset of the eave chevron's black line r rows below the ridge end."""
    return 3 + _cum(1, r - 1)


_sheet_cache = None
_part_cache = {}


def _sheet():
    global _sheet_cache
    if _sheet_cache is None:
        _sheet_cache = Image.open(os.path.abspath(SHEET)).convert("RGBA")
    return _sheet_cache


def reference(state="day", door_open=False):
    vx, vy = VARIANTS[(state, door_open)]
    return _sheet().crop((vx + MAIN_X, vy, vx + MAIN_X + 97, vy + 145))


def _flood(img, seed, box, allowed):
    px = img.load()
    x0, y0, x1, y1 = box
    out, stack, seen = {}, [seed], {seed}
    while stack:
        x, y = stack.pop()
        c = px[x, y]
        if not allowed(c, x, y, px):
            continue
        out[(x, y)] = c
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if x0 <= nx <= x1 and y0 <= ny <= y1 and (nx, ny) not in seen:
                seen.add((nx, ny))
                stack.append((nx, ny))
    return out


def _not_wall(c, x, y, px):
    if c[3] == 0:
        return False
    if c == STONE_DARK and y > 0 and px[x, y - 1] == SILL_LIGHT:
        return True                       # dark sill line under the light one
    return c not in WALL_COLOURS


def part(name, state="day", door_open=False):
    """A hand-drawn part as {(dx, dy): rgba} relative to its anchor."""
    key = (name, state, door_open)
    if key in _part_cache:
        return _part_cache[key]
    ref = reference(state, door_open)
    if name == "door":
        def ok(c, x, y, px):
            return c[3] > 0 if y >= REF_BOTTOM else _not_wall(c, x, y, px)
        pts = _flood(ref, (44, 132), (24, 96, 72, 144), ok)   # wide: step side shadows
        anchor = (REF_CX, REF_BOTTOM)
    elif name == "window_left":
        pts = _flood(ref, (17, 121), (12, 104, 32, 134), _not_wall)
        anchor = (REF_CX, REF_BOTTOM)
    elif name == "window_right":
        pts = _flood(ref, (70, 122), (65, 104, 86, 134), _not_wall)
        anchor = (REF_CX, REF_BOTTOM)
    elif name == "gable_window":
        banned = {MAROON["gable"], MAROON["gable_shade"], MAROON["roof"]}
        pts = _flood(ref, (44, 68), (37, 55, 60, 80),
                     lambda c, x, y, px: c[3] > 0 and c not in banned)
        anchor = (REF_CX, REF_RIDGE_END)
    elif name == "chimney":
        pts = _flood(ref, (71, 34), (63, 24, 79, 46),
                     lambda c, x, y, px: c[3] > 0 and c != MAROON["roof"])
        anchor = (REF_CX + 19, 27)
    else:
        raise KeyError(name)
    ax, ay = anchor
    stamp = {(x - ax, y - ay): c for (x, y), c in pts.items()}
    _part_cache[key] = stamp
    return stamp


def _paint(img, stamp, ox, oy, only_on=None, recolour=None):
    """Paint a lifted part. Refuses the whole part if any pixel would fall off
    the image or onto a surface outside `only_on`. Returns the placed pixel
    coordinates, or an empty list when refused."""
    px = img.load()
    placed = []
    for (dx, dy), c in stamp.items():
        x, y = ox + dx, oy + dy
        if not (0 <= x < img.width and 0 <= y < img.height):
            return []
        if only_on is not None and px[x, y] not in only_on:
            return []
        placed.append((x, y, recolour.get(c, c) if recolour else c))
    for x, y, c in placed:
        if c[3] == 255 or px[x, y][3] == 0:
            px[x, y] = c
        else:
            img.alpha_composite(Image.new("RGBA", (1, 1), c), (x, y))
    return [(x, y) for x, y, _ in placed]


def _facade_px(material, x, y, by, cx, fhw, mortar):
    """Colour of one facade pixel inside the outline, for each material."""
    if material == "planks":
        if y <= by + 2:
            return PLANK_DARK
        if (x - (cx - fhw)) % 6 == 0:
            return PLANK_DARK
        if (x * 13 + y * 7) % 97 == 0:
            return PLANK_SHADE
        return PLANK_LIGHT if (x * 31 + y * 17) % 23 == 0 else PLANK
    if material == "plaster":
        if y <= by + 2:
            return PLASTER_SHADE
        if abs(x - cx) >= fhw - 2:
            return TIMBER
        return PLASTER_SHADE if (x * 29 + y * 11) % 53 == 0 else PLASTER
    c = MORTAR if (x, y) in mortar else STONE
    return STONE_DARK if c == STONE and y <= by + 2 else c


def _put(px, protected, x, y, c, w, h):
    if 0 <= x < w and 0 <= y < h:
        px[x, y] = c
        protected.add((x, y))


def _double_door(px, protected, w, h, cx, bottom, dw, dh, state, door_open):
    x0 = cx - dw // 2
    x1 = x0 + dw - 1
    y0 = bottom - dh
    for yy in range(y0, bottom):
        for xx in range(x0, x1 + 1):
            if xx in (x0, x1) or yy == y0:
                c = BLACK
            elif door_open:
                c = (214, 118, 40, 255) if state == "night" else (46, 30, 18, 255)
            elif xx == cx:
                c = BLACK
            else:
                c = PLANK_DARK if (xx - x0) % 4 == 0 else PLANK
            _put(px, protected, xx, yy, c, w, h)
    if door_open:
        return
    for lx0, lx1 in ((x0 + 1, cx - 1), (cx + 1, x1 - 1)):
        for xx in range(lx0, lx1 + 1):
            _put(px, protected, xx, y0 + 3, PLANK_SHADE, w, h)
            _put(px, protected, xx, bottom - 3, PLANK_SHADE, w, h)
        span = max(1, (bottom - 4) - (y0 + 4))
        for i in range(span + 1):
            bx = lx0 + int(round(i * (lx1 - lx0) / span))
            _put(px, protected, bx, bottom - 4 - i, PLANK_SHADE, w, h)


def _hay_loft(px, protected, w, h, cx, top):
    x0, y0, lw, lh = cx - 6, top, 13, 12
    for yy in range(y0, y0 + lh):
        for xx in range(x0, x0 + lw):
            if xx in (x0, x0 + lw - 1) or yy in (y0, y0 + lh - 1):
                c = BLACK
            elif yy < y0 + 4:
                c = (30, 20, 12, 255)
            else:
                c = HAY_DARK if (xx * 5 + yy * 3) % 7 == 0 else HAY
            _put(px, protected, xx, yy, c, w, h)


def _sign_board(px, protected, w, h, cx, top, icon):
    rows, legend = ICONS[icon]
    x0 = cx - 6
    for yy in range(top, top + 11):
        for xx in range(x0, x0 + 13):
            if xx in (x0, x0 + 12) or yy in (top, top + 10):
                c = BLACK
            elif yy == top + 1:
                c = SIGN_LIGHT
            else:
                c = SIGN_WOOD
            _put(px, protected, xx, yy, c, w, h)
    for dy, row in enumerate(rows):
        for dx, ch in enumerate(row):
            if ch == ".":
                continue
            c = BLACK if ch == "k" else legend[ch] + (255,)
            _put(px, protected, x0 + 2 + dx, top + 2 + dy, c, w, h)


def _awning(px, protected, w, h, x0, top, width=19):
    for dx in range(width):
        x = x0 + dx
        _put(px, protected, x, top, BLACK, w, h)
        stripe = AWNING_RED if (dx // 3) % 2 == 0 else AWNING_CREAM
        edge = dx in (0, width - 1)
        for yy in range(top + 1, top + 4):
            _put(px, protected, x, yy, BLACK if edge else stripe, w, h)
        if dx % 3 != 2 and not edge:
            _put(px, protected, x, top + 4, stripe, w, h)
            _put(px, protected, x, top + 5, BLACK, w, h)
        else:
            _put(px, protected, x, top + 4, BLACK, w, h)


def _stilts(px, protected, w, h, cx, fhw, bottom):
    for yy in range(bottom + 1, h):                 # clear the stone step
        for xx in range(cx - fhw - 2, cx + fhw + 3):
            if 0 <= xx < w:
                px[xx, yy] = CLEAR
    deck = bottom + 1
    for yy in range(deck, deck + 3):
        for xx in range(cx - fhw - 2, cx + fhw + 3):
            edge = yy in (deck, deck + 2) or xx in (cx - fhw - 2, cx + fhw + 2)
            _put(px, protected, xx, yy, BLACK if edge else PLANK_LIGHT, w, h)
    for post in (cx - fhw + 2, cx - fhw // 3, cx + fhw // 3, cx + fhw - 2):
        for yy in range(deck + 3, h):
            for xx in (post - 1, post, post + 1):
                _put(px, protected, xx, yy, PLANK_DARK if xx == post else BLACK, w, h)
        for xx in (post - 1, post, post + 1):
            _put(px, protected, xx, h - 1, BLACK, w, h)


def facade_top_room(ridge_end, facade_top):
    """Rows of gable between the ridge end and the facade top."""
    return facade_top - ridge_end


def building(facade_w=87, facade_h=59, *, state="day", door_open=False,
             palette=MAROON, walls="grey", windows=2, upper_windows=0,
             gable_window=True, chimney=True, seed=3, facade="stone",
             door="arch", door_size=(26, 30), sign=None, awning=None,
             loft=False, posts=0):
    """A building in the user's style. building() reproduces the reference house."""
    P = palette
    fhw = facade_w // 2
    hw = fhw + OVERHANG
    w = 2 * hw + 1
    cx = hw
    full = next(y for y in range(2, 10 * hw) if _half(y, hw) >= hw)
    ya = max(REF_RIDGE_END, full + 15)          # ridge end; 48 on the reference
    r = 2
    while _eave(r) < hw - 1:
        r += 1
    b0 = ya + r                                  # facade-top chevron apex row
    bottom = b0 + facade_h
    H = bottom + 6 + posts
    left_steps = [int(k * 14.5 + 0.5) for k in range(1, 60)]
    right_steps = [15 * k for k in range(1, 60)]

    def boundary(dx):
        steps = left_steps if dx < 0 else right_steps
        # The facade top only steps down across the facade itself; under the
        # roof overhang it holds its last level (sheet: dx 45..47 stay level).
        return b0 + sum(1 for t in steps if t <= fhw and abs(dx) >= t)

    img = Image.new("RGBA", (w, H), CLEAR)
    px = img.load()
    rng = random.Random(seed)
    mortar = set()
    for my in range(b0 + 2, bottom, 3):
        x = cx - fhw + 1 + rng.randint(0, 4)
        while x < cx + fhw:
            run = rng.randint(7, 14)
            for xx in range(x, min(cx + fhw, x + run)):
                mortar.add((xx, my))
            x += run + rng.randint(2, 7)
        for _ in range(max(1, facade_w // 17)):
            jx = rng.randint(cx - fhw + 1, cx + fhw - 1)
            mortar.update({(jx, my + 1), (jx, my + 2)})

    for y in range(H):
        for x in range(w):
            dx = x - cx
            a = abs(dx)
            if y > bottom:
                continue
            by = boundary(dx)
            c = None
            if y < ya + 2:
                if a <= _half(y, hw):
                    c = P["roof"]
            else:
                rr = y - ya
                outer = _eave(rr)
                prev = _eave(rr - 1) if rr >= 3 else outer - 1
                if a <= _half(y, hw) and a > outer and y < by:
                    c = P["roof"]
                elif prev < a <= outer and a <= hw and y <= by:
                    c = BLACK
                elif a <= outer and y < by:
                    band = outer - a
                    if dx > 0 and band <= 6:
                        c = P["gable_shade"]
                    elif dx < 0 and rr <= 5 and band <= 3:
                        c = P["gable_shade"]
                    else:
                        c = P["gable"]
                elif y == by and a <= hw - 1:
                    c = BLACK
                elif y > by and a <= fhw:
                    if a == fhw or y == bottom:
                        c = BLACK
                    else:
                        c = _facade_px(facade, x, y, by, cx, fhw, mortar)
            if c:
                px[x, y] = c

    # ridge bar, its shade strip, and the ridge's front end
    for y in range(0, ya + 5):
        if y == 0:
            for d in range(-2, 3):
                px[cx + d, 0] = BLACK
            continue
        if y <= ya + 3:
            px[cx - 2, y] = BLACK if y == 1 else P["deep"]
            px[cx + 2, y] = BLACK if y == 1 else P["deep"]
            fill = P["ridge"] if y < ya else (P["roof"] if y == ya else P["fascia"])
            for d in (-1, 0, 1):
                px[cx + d, y] = fill
        else:
            for d in range(-2, 3):
                px[cx + d, y] = P["deep"]
    for y in range(3, H):
        for d in (-5, -4, -3):
            if px[cx + d, y] == P["roof"]:
                px[cx + d, y] = P["roof_shade"]

    # silhouette outline
    snap = img.copy().load()
    for y in range(H):
        for x in range(w):
            if snap[x, y][3] == 255:
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if not (0 <= nx < w and 0 <= ny < H) or snap[nx, ny][3] == 0:
                        px[x, y] = BLACK
                        break

    # hand-drawn parts; roof-borne parts follow the roof palette
    roof_map = {} if P is MAROON else {MAROON[k]: P[k] for k in MAROON}
    protected = set()
    if gable_window and not loft:
        protected.update(_paint(img, part("gable_window", state), cx, ya,
                                only_on={P["gable"], P["gable_shade"], BLACK},
                                recolour=roof_map))
    if chimney:
        cxe = cx + int(round(19 * hw / REF_HW))
        cye = int(round(27 * ya / REF_RIDGE_END))
        protected.update(_paint(img, part("chimney", state), cxe, cye,
                                only_on={P["roof"], P["roof_shade"]},
                                recolour=roof_map))
    wall_surface = SURFACES[facade]
    wl, wr = part("window_left", state), part("window_right", state)
    for k in range((max(2, windows) + 1) // 2):
        shift = 53 * k
        for row in range(upper_windows + 1):
            oy = bottom - 30 * row
            if row and oy - 28 <= b0 + 4:
                continue
            if windows > 2 * k:
                protected.update(_paint(img, wl, cx - shift, oy, only_on=wall_surface))
            if windows > 2 * k + 1:
                protected.update(_paint(img, wr, cx + shift, oy, only_on=wall_surface))
    if door == "arch":
        protected.update(_paint(img, part("door", state, door_open), cx, bottom))
    elif door == "double":
        _double_door(px, protected, w, H, cx, bottom, door_size[0], door_size[1],
                     state, door_open)
    if loft and facade_top_room(ya, b0) >= 14:
        _hay_loft(px, protected, w, H, cx, ya + 10)
    sign_top = bottom - 49
    if sign and sign_top - 1 > b0 + 3:
        _sign_board(px, protected, w, H, cx, sign_top, sign)
    elif sign:
        building.skipped_signs = getattr(building, "skipped_signs", []) + [(facade_w, facade_h, sign)]
    if awning in ("left", "both"):
        _awning(px, protected, w, H, cx - 35, bottom - 34)
    if awning in ("right", "both"):
        _awning(px, protected, w, H, cx + 17, bottom - 34)
    if posts:
        _stilts(px, protected, w, H, cx, fhw, bottom)

    wall_map = WALLS[walls] if isinstance(walls, str) else (walls or {})
    if wall_map:
        for y in range(H):
            for x in range(w):
                if (x, y) not in protected and px[x, y] in wall_map:
                    px[x, y] = wall_map[px[x, y]]
    img.info["geom"] = {"w": w, "h": H, "facade_w": 2 * fhw + 1,
                        "facade_top": b0, "facade_bottom": bottom,
                        "ridge_end": ya, "posts": posts}
    return img


def all_states(facade_w=87, facade_h=59, **kw):
    return {(s, o): building(facade_w, facade_h, state=s, door_open=o, **kw)
            for s in WINDOW_STATES for o in (False, True)}
