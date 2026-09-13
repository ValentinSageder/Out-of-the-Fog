"""Special structures in the user's "forgotten Valley" style.

The structures that are not plain houses -- well, market_stall, mine_entrance,
windmill (plus the separately rotating windmill_blades), lighthouse,
chapel_small, temple and bathhouse -- drawn in the rendering language measured
off art/House in the forgotten Valley.png (see valleystyle.py):

  - pure black 1 px silhouette outline; flat colour fields, no gradients,
    no dithering, no anti-aliasing
  - the user's palette: maroon/slate/brown/moss roof families, grey stone with
    broken mortar courses (or its lime/sand maps), plank and plaster timber
  - every roof in the user's form (Roof below is valleystyle.building()'s roof
    geometry, generalised to any width, ridge run and pitch): ridge toward the
    camera, two flat planes, a ridge bar with a shade strip on its LEFT, the
    gable's eave chevron with the shade band under the RIGHT eave, and a 2-row
    cast shadow on the wall under the eaves
  - light from the upper right: shade strips and cast shadows fall LEFT
  - the only semi-transparent colour is the user's ground shadow, #1a1c1d at
    alpha 147 (the lean-to shade, the barrel and door-step shadows)

chapel_small, temple and bathhouse are valleystyle.building() bodies and ship
all eight window x door states exactly like gen_valley_town.py. Every structure
also gets a burnt twin. windmill_blades is a square, odd-sized sprite whose hub
pixel sits exactly in the centre; the windmill entry reports that hub point.

    python3 tools/townart/gen_valley_special.py --preview DIR   # sheets only
    python3 tools/townart/gen_valley_special.py --out DIR       # art + manifest
    python3 tools/townart/gen_valley_special.py                 # art/Towns/valley, manifest in tools/townart
"""

from __future__ import annotations

import argparse
import json
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from PIL import Image, ImageDraw  # noqa: E402

import valleystyle as V  # noqa: E402
from gen_valley_town import STATES, burnt as town_burnt  # noqa: E402

OUT_DIR = os.path.abspath(os.path.join(HERE, "..", "..", "art", "Towns", "valley"))
MANIFEST_NAME = "manifest_valley_special.json"

BLACK, CLEAR = V.BLACK, V.CLEAR
SHADOW = (0x1a, 0x1c, 0x1d, 147)
GROUND = (64, 77, 38, 255)

# Colours lifted from the user's sheet (door, step, chimney, windows, barrel).
FRAME = (27, 2, 2, 255)                 # window and door frames
DOOR_OUTER = (61, 7, 12, 255)
DOOR_PANEL = (84, 19, 19, 255)
STEP_LIGHT = (126, 126, 143, 255)       # door step / chimney lit stone
STEP_DARK = (15, 16, 17, 255)
PIT = (9, 9, 9, 255)                    # chimney mouth
RIM_DARK = (26, 26, 27, 255)            # barrel rim
BARREL = (174, 173, 173, 255)           # barrel body
BARREL_MARK = (51, 51, 56, 255)
WATER = (68, 141, 214, 255)
WATER_LIGHT = (77, 166, 255, 255)
WATER_DEEP = (55, 107, 158, 255)
LEAN_FASCIA = (119, 41, 41, 255)        # lean-to front edge, light
POST_RED = (92, 19, 19, 255)            # lean-to post

STONE, MORTAR, STONE_DARK = V.STONE, V.MORTAR, V.STONE_DARK
SILL_LIGHT, MORTAR_ALT = V.SILL_LIGHT, V.MORTAR_ALT
PLANK, PLANK_DARK, PLANK_SHADE, PLANK_LIGHT = V.PLANK, V.PLANK_DARK, V.PLANK_SHADE, V.PLANK_LIGHT
PLASTER, PLASTER_SHADE, TIMBER = V.PLASTER, V.PLASTER_SHADE, V.TIMBER
AWNING_RED, AWNING_CREAM = V.AWNING_RED, V.AWNING_CREAM

LEFT_STEPS = [int(k * 14.5 + 0.5) for k in range(1, 60)]
RIGHT_STEPS = [15 * k for k in range(1, 60)]


# ---------------------------------------------------------------------------
# pixel helpers
# ---------------------------------------------------------------------------

def canvas(w, h):
    return Image.new("RGBA", (w, h), CLEAR)


def put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.load()[x, y] = c


def rect(img, x0, y0, w, h, c):
    px = img.load()
    for y in range(max(0, y0), min(img.height, y0 + h)):
        for x in range(max(0, x0), min(img.width, x0 + w)):
            px[x, y] = c


def boxed(img, x0, y0, w, h, fill, edge=BLACK):
    """Filled rectangle with a 1 px edge."""
    rect(img, x0, y0, w, h, edge)
    if w > 2 and h > 2:
        rect(img, x0 + 1, y0 + 1, w - 2, h - 2, fill)


def stamp(img, pts, ox, oy, only_clear=False):
    px = img.load()
    for (dx, dy), c in pts.items():
        x, y = ox + dx, oy + dy
        if 0 <= x < img.width and 0 <= y < img.height:
            if only_clear and px[x, y][3] != 0:
                continue
            if c[3] == 255 or px[x, y][3] == 0:
                px[x, y] = c


def outline(img, keep=None):
    """The sheet's silhouette rule: every opaque pixel touching transparency
    (or the canvas edge) turns black. `keep` pixels are left untouched."""
    W, H = img.size
    snap = img.copy().load()
    px = img.load()
    for y in range(H):
        for x in range(W):
            if snap[x, y][3] != 255 or (keep and (x, y) in keep):
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if not (0 <= nx < W and 0 <= ny < H) or snap[nx, ny][3] == 0:
                    px[x, y] = BLACK
                    break


def shadow(img, pts):
    """Ground shadow, only on empty canvas (never over the outline)."""
    px = img.load()
    for x, y in pts:
        if 0 <= x < img.width and 0 <= y < img.height and px[x, y][3] == 0:
            px[x, y] = SHADOW


def cast_left(img, x0, x1, y_base, rows):
    """A low shadow falling left off a solid base, like the barrel's:
    `rows` is a list of (dy, left_extent, right_extent) offsets from the base."""
    pts = []
    for dy, left, right in rows:
        for x in range(x0 - left, x1 + right + 1):
            pts.append((x, y_base + dy))
    shadow(img, pts)


# ---------------------------------------------------------------------------
# the user's roof, at any size
# ---------------------------------------------------------------------------

class Roof:
    """valleystyle.building()'s roof and gable, generalised.

    fhw: half width of the wall under the roof (the facade), hw = fhw + overhang.
    ridge_run: rows the roof keeps full width before the ridge's front end
    (building() uses 15, or more to reach its 48 px minimum).
    rhythm: stair rhythm of the slopes and eave chevron (the sheet's STEP by
    default; smaller steps give a steeper roof).
    Pixels are keyed (dx, y): dx from the ridge centre, y from the roof tip.
    """

    def __init__(self, fhw, P=V.MAROON, *, overhang=V.OVERHANG, ridge_run=15,
                 rhythm=None, band_right=6, band_left=3, band_left_rows=5,
                 min_ridge_end=0):
        self.fhw, self.P = fhw, P
        self.rhythm = rhythm or V.STEP
        self.hw = hw = fhw + overhang
        self.full = next(y for y in range(2, 60 * hw) if self.half(y) >= hw)
        self.ya = max(min_ridge_end, self.full + ridge_run)
        r = 2
        while self.eave(r) < hw - 1:
            r += 1
        self.b0 = self.ya + r
        self.band_right, self.band_left, self.band_left_rows = band_right, band_left, band_left_rows
        self.low = max(self.boundary(-hw), self.boundary(hw))

    def cum(self, a, b):
        n = len(self.rhythm)
        return sum(self.rhythm[i % n] for i in range(a, b))

    def half(self, y):
        return 2 if y < 2 else min(self.hw, 2 + self.cum(0, y - 1))

    def eave(self, r):
        return 3 + self.cum(1, r - 1)

    def boundary(self, dx):
        steps = LEFT_STEPS if dx < 0 else RIGHT_STEPS
        return self.b0 + sum(1 for t in steps if t <= self.fhw and abs(dx) >= t)

    def pixels(self, ridge_bar=True):
        hw, P, ya = self.hw, self.P, self.ya
        out = {}
        for y in range(self.low + 1):
            for dx in range(-hw, hw + 1):
                a = abs(dx)
                by = self.boundary(dx)
                c = None
                if y < ya + 2:
                    if a <= self.half(y):
                        c = P["roof"]
                else:
                    rr = y - ya
                    outer = self.eave(rr)
                    prev = self.eave(rr - 1) if rr >= 3 else outer - 1
                    lo = min(prev, outer - 1)         # steep rhythms: never a gap
                    if a <= self.half(y) and a > outer and y < by:
                        c = P["roof"]
                    elif lo < a <= outer and a <= hw and y <= by:
                        c = BLACK
                    elif a <= outer and y < by:
                        band = outer - a
                        if dx > 0 and band <= self.band_right:
                            c = P["gable_shade"]
                        elif dx < 0 and rr <= self.band_left_rows and band <= self.band_left:
                            c = P["gable_shade"]
                        else:
                            c = P["gable"]
                    elif y == by and a <= hw - 1:
                        c = BLACK
                if c:
                    out[(dx, y)] = c
        if ridge_bar:
            for y in range(0, ya + 5):
                if y == 0:
                    for d in range(-2, 3):
                        out[(d, 0)] = BLACK
                    continue
                if y <= ya + 3:
                    out[(-2, y)] = BLACK if y == 1 else P["deep"]
                    out[(2, y)] = BLACK if y == 1 else P["deep"]
                    fill = P["ridge"] if y < ya else (P["roof"] if y == ya else P["fascia"])
                    for d in (-1, 0, 1):
                        out[(d, y)] = fill
                else:
                    for d in range(-2, 3):
                        out[(d, y)] = P["deep"]
        for (dx, y), c in list(out.items()):
            if y >= 3 and -5 <= dx <= -3 and c == P["roof"]:
                out[(dx, y)] = P["roof_shade"]
        return out


def mortar_courses(rng, x0, x1, top, bottom, joints):
    """building()'s broken mortar runs: a course every 3 rows from top + 2,
    runs of 7..14 px with 2..7 px gaps, plus short vertical joints.
    x0..x1 are the inclusive interior columns."""
    m = set()
    for my in range(top + 2, bottom, 3):
        x = x0 + rng.randint(0, 4)
        while x < x1 + 1:
            run = rng.randint(7, 14)
            for xx in range(x, min(x1 + 1, x + run)):
                m.add((xx, my))
            x += run + rng.randint(2, 7)
        for _ in range(joints):
            jx = rng.randint(x0, x1)
            m.update({(jx, my + 1), (jx, my + 2)})
    return m


def stone_colour(x, y, by, mortar, walls="grey"):
    c = MORTAR if (x, y) in mortar else STONE
    if c == STONE and y <= by + 2:
        c = STONE_DARK
    return V.WALLS[walls].get(c, c)


def roofed_block(fw, fh, P=V.MAROON, *, seed=3, walls="grey", ridge_run=15,
                 min_ridge_end=0, rhythm=None, overhang=V.OVERHANG, pad_bottom=6,
                 band_right=6, band_left=3):
    """Roof + stone facade in exactly building()'s construction (no parts, no
    outline yet). Returns (img, geom)."""
    fhw = fw // 2
    roof = Roof(fhw, P, overhang=overhang, ridge_run=ridge_run, rhythm=rhythm,
                min_ridge_end=min_ridge_end, band_right=band_right, band_left=band_left)
    w, cx = 2 * roof.hw + 1, roof.hw
    bottom = roof.b0 + fh
    img = canvas(w, bottom + pad_bottom)
    rng = random.Random(seed)
    mortar = mortar_courses(rng, cx - fhw + 1, cx + fhw - 1, roof.b0, bottom,
                            max(1, (2 * fhw + 1) // 17))
    stamp(img, roof.pixels(), cx, 0)
    px = img.load()
    for y in range(roof.b0, bottom + 1):
        for x in range(cx - fhw, cx + fhw + 1):
            by = roof.boundary(x - cx)
            if y <= by:
                continue
            if abs(x - cx) == fhw or y == bottom:
                px[x, y] = BLACK
            else:
                px[x, y] = stone_colour(x, y, by, mortar, walls)
    geom = {"w": w, "h": img.height, "cx": cx, "facade_w": 2 * fhw + 1,
            "facade_top": roof.b0, "facade_bottom": bottom, "ridge_end": roof.ya,
            "roof": roof}
    return img, geom


def roof_parity():
    """Proof the port is faithful: roof + facade must equal building() with
    every part switched off, pixel for pixel."""
    report = []
    for fw, fh, seed, P in ((87, 59, 3, V.MAROON), (71, 49, 15, V.BROWN),
                            (129, 89, 25, V.SLATE)):
        ref = V.building(fw, fh, palette=P, seed=seed, windows=0, door=None,
                         gable_window=False, chimney=False)
        mine, _ = roofed_block(fw, fh, P, seed=seed,
                               min_ridge_end=V.REF_RIDGE_END)
        outline(mine)
        diff = sum(1 for a, b in zip(ref.getdata(), mine.getdata()) if a != b)
        report.append((fw, fh, ref.size == mine.size, diff))
    return report


# ---------------------------------------------------------------------------
# small drawing idioms
# ---------------------------------------------------------------------------

def pattern(img, rows, legend, x, y):
    """Stamp a character pattern: '.' clear, 'k' black, others per legend."""
    px = img.load()
    for dy, row in enumerate(rows):
        for dx, ch in enumerate(row):
            if ch == ".":
                continue
            c = BLACK if ch == "k" else legend[ch]
            if len(c) == 3:
                c = c + (255,)
            xx, yy = x + dx, y + dy
            if 0 <= xx < img.width and 0 <= yy < img.height:
                px[xx, yy] = c


def drop_shadow(img, x0, x1, y0, y1, sx=-4, sy=2):
    """The barrel's shadow: the base band (x0..x1, y0..y1 opaque pixels)
    smeared down-left onto empty canvas."""
    src = img.copy().load()
    pts = []
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= x < img.width and 0 <= y < img.height and src[x, y][3] == 255:
                for s in range(0, -sx + 1):
                    for t in range(0, sy + 1):
                        pts.append((x - s, y + t))
    shadow(img, pts)


_barrel_cache = None


def barrel():
    """The user's water barrel, lifted from the sheet (x 77..84, y 138..155);
    its right outline is the house wall's outline there."""
    global _barrel_cache
    if _barrel_cache is None:
        sh = V._sheet()
        pts = {}
        for y in range(138, 156):
            for x in range(77, 85):
                c = sh.getpixel((x, y))
                if c[3] == 255:
                    pts[(x - 77, y - 138)] = c
        _barrel_cache = pts
    return _barrel_cache


def post(img, x, y0, y1, core=POST_RED):
    """The lean-to post: a 1 px core between black sides."""
    for y in range(y0, y1 + 1):
        put(img, x - 1, y, BLACK)
        put(img, x, y, core)
        put(img, x + 1, y, BLACK)


# ---------------------------------------------------------------------------
# well
# ---------------------------------------------------------------------------

BUCKET = [
    "..kkkkk..",
    ".k.....k.",
    "kkkkkkkkk",
    "krwwwwwrk",
    "kkkkkkkkk",
    "kppppplpk",
    "kppppplpk",
    "kkkkkkkkk",
    ".kpppplk.",
    ".kkkkkkk.",
]
BUCKET_LEGEND = {"r": RIM_DARK, "w": WATER, "p": PLANK, "l": PLANK_LIGHT}


def well():
    roof = Roof(16, V.MAROON, ridge_run=4)
    hw = roof.hw
    W, cx = 2 * hw + 1, hw
    rx, ry, face_h = 17, 5, 10
    post_top = roof.low + 1
    yt = post_top + 19                     # rim centre row; posts stand on the rim
    ring_bottom = yt + face_h + ry
    H = ring_bottom + 4
    img = canvas(W, H)
    px = img.load()

    def in_top(dx, y):
        return (dx / (rx + 0.5)) ** 2 + ((y - yt) / (ry + 0.5)) ** 2 <= 1

    def in_hole(dx, y):
        return (dx / (rx - 3.5)) ** 2 + ((y - yt) / (ry - 1.5)) ** 2 <= 1

    def face_low(dx):
        return yt + face_h + int(round(ry * math.sqrt(max(0.0, 1 - (dx / (rx + 0.5)) ** 2))))

    rng = random.Random(21)
    mortar = mortar_courses(rng, cx - rx + 1, cx + rx - 1, yt, ring_bottom, 2)
    for y in range(yt - ry - 1, ring_bottom + 1):
        for x in range(cx - rx, cx + rx + 1):
            dx = x - cx
            if in_top(dx, y):
                if in_hole(dx, y):
                    if not (in_hole(dx - 1, y) and in_hole(dx + 1, y)
                            and in_hole(dx, y - 1) and in_hole(dx, y + 1)):
                        c = BLACK
                    elif y < yt:
                        c = STONE_DARK
                    elif dx <= -rx + 7:
                        c = WATER_DEEP
                    elif dx >= rx - 8 and y == yt:
                        c = WATER_LIGHT
                    else:
                        c = WATER
                else:
                    c = STEP_LIGHT
            elif yt <= y <= face_low(dx):
                if in_top(dx, y - 1):
                    c = BLACK                  # the rim's front edge
                elif in_top(dx, y - 2):
                    c = STONE_DARK             # the rim's cast shadow
                else:
                    c = MORTAR if (x, y) in mortar else STONE
            else:
                continue
            px[x, y] = c
    for dx in (-11, -4, 5, 12):                # joints in the rim's front arc
        for y in range(yt, yt + ry + 1):
            if in_top(dx, y) and not in_hole(dx, y) and px[cx + dx, y] == STEP_LIGHT:
                px[cx + dx, y] = STONE
                break

    for side in (-1, 1):
        post(img, cx + side * 14, post_top, yt)
    wy = post_top + 4                          # windlass log
    for x in range(cx - 13, cx + 14):
        put(img, x, wy, BLACK)
        put(img, x, wy + 1, PLANK_LIGHT)
        put(img, x, wy + 2, PLANK)
        put(img, x, wy + 3, BLACK)
    for y in range(wy + 4, wy + 7):            # rope
        put(img, cx, y, BLACK)
    pattern(img, BUCKET, BUCKET_LEGEND, cx - 4, wy + 7)
    stamp(img, roof.pixels(), cx, 0)
    outline(img)
    drop_shadow(img, cx - rx, cx + rx, ring_bottom - 4, ring_bottom, sx=-4, sy=2)
    img.info["geom"] = {"ridge_end": roof.ya, "base": ring_bottom, "base_w": 2 * rx + 1,
                        "depth": 2 * ry + 2}
    return img


# ---------------------------------------------------------------------------
# market stall
# ---------------------------------------------------------------------------

AWNING_RED_SHADE = (138, 32, 32, 255)
AWNING_CREAM_SHADE = (190, 180, 156, 255)
GOODS = {
    "basket": (["..kk.kk..", ".krrkrrk.", "kkrrkrrkk", "kpppppppk", ".kpdpdpk.", ".kkkkkkk."],
               {"r": (184, 52, 44), "p": PLANK_LIGHT, "d": PLANK_DARK}),
    "cabbages": ([".kkk.kkk.", "kgjgkgjgk", "kgggkgggk", ".kkk.kkk."],
                 {"g": (98, 150, 70), "j": (70, 112, 50)}),
}
# Hung from the awning's hem, string included.
HANGING = {
    "sausages": ([".k.", ".k.", "kbk", "kbk", ".k.", "kbk", "kbk", ".k.", "kbk", "kbk", ".k."],
                 {"b": (150, 70, 50)}),
    "herbs": (["..k..", "..k..", ".kkk.", ".kpk.", "kgggk", "kgjgk", "kgggk", ".kgk.", "..k.."],
              {"p": PLANK_DARK, "g": (98, 150, 70), "j": (70, 112, 50)}),
    "garlic": (["..k..", "..k..", ".kwk.", "kwwwk", ".kwk.", "kwwwk", ".kwk.", "kwwwk", ".kkk."],
               {"w": AWNING_CREAM}),
}


def market_stall():
    W, H = 65, 54
    img = canvas(W, H)
    px = img.load()
    ax0, ax1 = 1, W - 2                        # awning extent
    plane_top, v0 = 0, 11                      # canopy top edge, valance line
    ground = H - 5                             # bottom outline row of counter and posts
    lp, rp = 5, W - 6                          # post core columns
    ct = ground - 12                           # counter top back edge
    # canopy plane, receding up-screen; stripes run front to back
    for y in range(plane_top, v0):
        for x in range(ax0, ax1 + 1):
            red = ((x - ax0) // 6) % 2 == 0
            px[x, y] = AWNING_RED_SHADE if red else AWNING_CREAM_SHADE
    # valance: black top line, three stripe rows, scalloped hem
    for x in range(ax0, ax1 + 1):
        i = (x - ax0) % 6
        red = ((x - ax0) // 6) % 2 == 0
        c = AWNING_RED if red else AWNING_CREAM
        px[x, v0] = BLACK
        for y in (v0 + 1, v0 + 2, v0 + 3):
            px[x, y] = c
        if i in (1, 2, 3, 4):
            px[x, v0 + 4] = c
            px[x, v0 + 5] = BLACK
        else:
            px[x, v0 + 4] = BLACK
    # shade under the awning, between the posts (the lean-to's idiom)
    shade = [(x, y) for y in range(v0 + 4, ct) for x in range(lp + 2, rp - 1)]
    # counter: top boards and a planked front
    for y in range(ct, ground + 1):
        for x in range(lp - 1, rp + 2):
            if y in (ct, ct + 3, ground):
                c = BLACK
            elif y < ct + 3:
                c = PLANK_LIGHT
            elif (x - lp) % 7 == 3:
                c = PLANK_DARK
            elif y == ct + 4:
                c = PLANK_SHADE                # under the counter lip
            else:
                c = PLANK
            px[x, y] = c
    # the user's barrel stands behind the counter, peeking over it
    b = barrel()
    stamp(img, b, rp - 13, ground - 17)
    rect(img, lp - 1, ct, rp - lp + 3, ground - ct + 1, BLACK)
    for y in range(ct + 1, ground):
        for x in range(lp, rp + 1):
            if y == ct + 3:
                c = BLACK
            elif y < ct + 3:
                c = PLANK_LIGHT
            elif (x - lp) % 7 == 3:
                c = PLANK_DARK
            elif y == ct + 4:
                c = PLANK_SHADE
            else:
                c = PLANK
            px[x, y] = c
    # hung from the hem: sausages, a herb bunch, a garlic braid
    for name, dx in (("sausages", 9), ("herbs", 23), ("garlic", 39)):
        rows, legend = HANGING[name]
        pattern(img, rows, legend, lp + dx - len(rows[0]) // 2, v0 + 5)
    # goods on the counter: a basket of apples, loaves, cabbages, fish
    pattern(img, *GOODS["basket"], lp + 2, ct - 4)
    bread_rows, bread_leg = V.ICONS["bread"]
    pattern(img, bread_rows[1:6], bread_leg, lp + 12, ct - 3)
    pattern(img, *GOODS["cabbages"], lp + 22, ct - 2)
    fish_rows, fish_leg = V.ICONS["fish"]
    pattern(img, fish_rows[1:6], fish_leg, lp + 32, ct - 3)
    # posts, full height, over the counter ends
    for x in (lp, rp):
        post(img, x, v0 + 5, ground, core=PLANK)
        put(img, x, ground, BLACK)
    outline(img)
    shadow(img, shade)
    drop_shadow(img, lp - 1, rp + 1, ground - 3, ground, sx=-4, sy=2)
    img.info["geom"] = {"ridge_end": v0, "base": ground, "base_w": rp - lp + 3, "depth": 14}
    return img


# ---------------------------------------------------------------------------
# the user's arched window, at any size
# ---------------------------------------------------------------------------

# Half-widths of the arch rows, top down; 7 is the sheet's own window.
ARCH_PROFILES = {3: [1, 2, 3], 4: [2, 3, 4], 5: [2, 4, 5], 6: [2, 4, 5, 6],
                 7: [2, 4, 5, 5, 6, 7, 7], 8: [2, 4, 6, 7, 7, 8]}
_glass_cache = {}


def glass_colours(state):
    """(glass, glass shade) of the user's windows in a window state."""
    if state not in _glass_cache:
        from collections import Counter
        cnt = Counter(c for c in V.part("window_left", state).values()
                      if c not in (FRAME, SILL_LIGHT, STONE_DARK))
        _glass_cache[state] = tuple(c for c, _ in cnt.most_common(2))
    return _glass_cache[state]


def arch_opening(img, cx, top, half, frame_rows, *, fill, shade, transoms=(),
                 mullion=True, sill=STONE_DARK, frame=FRAME):
    """The sheet's arched window drawn at any size: frame outline, fill with its
    shade column on the right (two columns under the arch), a centre mullion,
    transom rows and a light + dark sill. Returns the painted pixel set."""
    prof = ARCH_PROFILES[half]
    done = set()
    prev = -1
    for r in range(frame_rows):
        in_arch = r < len(prof)
        hr = prof[r] if in_arch else half
        inner = min(hr - 1, prev) if in_arch and r > 0 else hr - 1
        y = top + r
        for dx in range(-hr, hr + 1):
            a = abs(dx)
            if r == 0 or r == frame_rows - 1 or r in transoms or a == hr or (in_arch and a > prev):
                c = frame
            elif dx == 0 and mullion:
                c = frame
            elif dx == inner or (r <= 2 and dx == inner - 1 and dx > 0):
                c = shade
            else:
                c = fill
            put(img, cx + dx, y, c)
            done.add((cx + dx, y))
        prev = hr
    if sill:
        for dx in range(-half, half + 1):
            put(img, cx + dx, top + frame_rows, SILL_LIGHT)
            put(img, cx + dx, top + frame_rows + 1, sill)
            done.update({(cx + dx, top + frame_rows), (cx + dx, top + frame_rows + 1)})
    return done


def arch_parity():
    """The generator at half=7 must redraw the sheet's window exactly."""
    ref = V.part("window_left")
    img = canvas(15, 21)
    g, s = glass_colours("day")
    arch_opening(img, 7, 0, 7, 19, fill=g, shade=s, transoms=(7, 13))
    mine = {(x, y): img.getpixel((x, y)) for y in range(21) for x in range(15)
            if img.getpixel((x, y))[3]}
    ref = {(dx + 33, dy + 28): c for (dx, dy), c in ref.items()}
    return sum(1 for k in set(ref) | set(mine) if ref.get(k) != mine.get(k))


# ---------------------------------------------------------------------------
# windmill and its sails
# ---------------------------------------------------------------------------

def windmill():
    P = V.MAROON
    ft, fb, th = 18, 26, 116                  # top / base half-width, tower height
    roof = Roof(ft, P, ridge_run=6)
    hwmax = max(roof.hw, fb, 24)
    W, cx = 2 * hwmax + 1, hwmax
    top, bottom = roof.b0, roof.b0 + th
    H = bottom + 6
    img = canvas(W, H)
    px = img.load()

    def half_at(y):
        return int(ft + (fb - ft) * (y - top) / th + 0.5)

    rng = random.Random(81)
    mortar = mortar_courses(rng, cx - fb + 1, cx + fb - 1, top, bottom, 3)
    for y in range(top, bottom + 1):
        hwy = half_at(y)
        for x in range(cx - hwy, cx + hwy + 1):
            by = roof.boundary(x - cx)
            if y <= by:
                continue
            px[x, y] = BLACK if abs(x - cx) == hwy or y == bottom else stone_colour(x, y, by, mortar)
    stamp(img, roof.pixels(), cx, 0)
    g, s = glass_colours("day")
    arch_opening(img, cx, bottom - 66, 4, 11, fill=g, shade=s, transoms=(4,))
    arch_opening(img, cx, bottom - 98, 4, 11, fill=g, shade=s, transoms=(4,))
    stamp(img, V.part("door"), cx, bottom)
    hub_y = roof.ya + (roof.b0 - roof.ya) // 2
    for dy in range(-3, 4):                    # windshaft stub on the cap's gable
        for dx in range(-3, 4):
            d2 = dx * dx + dy * dy
            if d2 <= 12:
                put(img, cx + dx, hub_y + dy, BLACK if d2 > 5 else (PLANK_DARK if d2 > 1 else STONE))
    outline(img)
    img.info["geom"] = {"ridge_end": roof.ya, "base": bottom, "base_w": 2 * fb + 1,
                        "depth": 20, "hub_px": (cx, hub_y)}
    return img


BLADE_R = 47


def windmill_blades(broken=False):
    """Four plank-and-lattice sails on a square, odd canvas; the hub pixel is
    the exact centre. Built as one arm and rotated in 90 degree steps, so the
    set is 4-fold symmetric about the centre (the broken set is not)."""
    R = BLADE_R
    S = 2 * R + 1
    img = canvas(S, S)
    lv0, lv1 = -12, -3                         # lattice on the trailing side
    u0, u1 = 11, R - 1                         # bars every 5 -> seven 4 px cells

    def arm(k):
        """Pixels of arm k drawn pointing up: (v across, u outward)."""
        lattice, stock = {}, {}
        end = 29 if broken and k == 2 else R          # snapped stock
        lat_end = 26 if broken and k == 1 else min(u1, end)
        for u in range(u0, lat_end + 1):
            for v in range(lv0, lv1 + 1):
                edge = u in (u0, lat_end) or v in (lv0, lv1)
                bar = (u - u0) % 5 == 0 or v == (lv0 + lv1) // 2
                cloth = not (edge or bar)
                if cloth and broken and (k == 0 or (k == 3 and u > 26) or (k == 2 and u > 16)):
                    continue                              # cloth burnt off the lattice
                lattice[(v, u)] = BLACK if edge else (PLANK_DARK if bar else AWNING_CREAM)
        if not (broken and k == 1):
            b_end = min(u1, end)
            for u in range(u0 + 4, b_end + 1):            # leading board
                for v in (3, 4, 5):
                    lattice[(v, u)] = BLACK if v == 5 or u in (u0 + 4, b_end) else PLANK_LIGHT
        for u in range(0, end + 1):
            for v in (-2, -1, 0, 1, 2):
                if broken and k == 2 and u == end and v > 0:
                    continue                              # jagged break
                stock[(v, u)] = BLACK if abs(v) == 2 or u == end else (
                    PLANK_DARK if u % 8 == 0 and u > 6 else PLANK)
        return lattice, stock

    def rot(k, v, u):
        return [(v, -u), (u, v), (-v, u), (-u, -v)][k]

    arms = [arm(k) for k in range(4)]
    px = img.load()
    for layer in (0, 1):
        for k in range(4):
            for (v, u), c in arms[k][layer].items():
                dx, dy = rot(k, v, u)
                px[R + dx, R + dy] = c
    for dy in range(-6, 7):
        for dx in range(-6, 7):
            d2 = dx * dx + dy * dy
            if d2 <= 40:
                px[R + dx, R + dy] = BLACK if d2 > 26 else (
                    PLANK_DARK if d2 > 8 else (STONE if d2 > 1 else STEP_LIGHT))
    outline(img)
    return img


def with_blades(mill, blades, angle=0.0):
    """Composite the sails on the mill the way the game does (sprite centre on
    the hub). Returns a padded canvas."""
    hx, hy = mill.info["geom"]["hub_px"]
    R = blades.width // 2
    pad = R
    out = canvas(mill.width + 2 * pad, mill.height + pad)
    out.alpha_composite(mill, (pad, pad))
    rb = blades.rotate(-angle, resample=Image.NEAREST) if angle else blades
    out.alpha_composite(rb, (pad + hx - R, pad + hy - R))
    return out


# ---------------------------------------------------------------------------
# mine entrance
# ---------------------------------------------------------------------------

ROCK, ROCK_LIGHT, ROCK_DARK = STONE, SILL_LIGHT, STONE_DARK
ORE_COPPER = (170, 96, 52, 255)
ORE_GOLD = (224, 184, 64, 255)
# Rock outcrops, back to front: (dx, half width, height).
ROCKS = [(0, 31, 58), (-27, 21, 35), (28, 20, 31), (-40, 8, 13), (41, 7, 9)]


def rock(img, cx, base, half, height, seed):
    """An outcrop in the user's flat idiom: a stair-stepped silhouette, a lit
    band along its top edge, a dark strip down its left side, broken crack
    courses on the face (the facade's mortar idiom) and its own black outline,
    so rocks in front draw their edge over the rocks behind."""
    rng = random.Random(seed)
    tops = {}
    d = -half
    while d <= half:
        run = rng.randint(3, 6)
        jit = rng.choice((-2, -1, 0, 0, 1))
        for dd in range(d, min(half, d + run - 1) + 1):
            t = abs(dd) / (half + 1)
            prof = min(1.0, (1.0 - t * t) * 1.25)      # a rounded dome with a short crown
            tops[dd] = base - max(2, int(round(height * prof)) + (jit if prof > 0.8 else 0))
        d += run

    def inside(x, y):
        return (x - cx) in tops and tops[x - cx] <= y <= base

    cracks = set()
    for yy in range(base - height + 9, base - 1, 5):
        x = cx - half + rng.randint(1, 5)
        while x < cx + half:
            run = rng.randint(3, 8)
            for i in range(run):
                cracks.add((x + i, yy + (1 if i > run // 2 and run > 5 else 0)))
            x += run + rng.randint(4, 9)
    px = img.load()
    for dd, ty in tops.items():
        x = cx + dd
        if not 0 <= x < img.width:
            continue
        slope = abs(tops.get(dd - 1, ty) - ty) + abs(tops.get(dd + 1, ty) - ty)
        lit = 2 if slope > 2 else 4
        for y in range(ty, base + 1):
            if y == base or not (inside(x - 1, y) and inside(x + 1, y)
                                 and inside(x, y - 1) and inside(x, y + 1)):
                c = BLACK
            elif y <= ty + lit:
                c = ROCK_LIGHT
            elif dd < -half * 0.55:
                c = ROCK_DARK
            elif (x, y) in cracks:
                c = MORTAR
            else:
                c = ROCK
            px[x, y] = c


def mine_entrance():
    W, cx = 99, 49
    base = 70                                   # bottom outline row of the mound
    H = base + 6
    img = canvas(W, H)
    px = img.load()
    for i, (dx, half, height) in enumerate(ROCKS):
        rock(img, cx + dx, base, half, height, 214 + i)

    otop = base - 29                                # tunnel opening, 29 px wide
    rect(img, cx - 14, otop, 29, base - otop, RIM_DARK)
    for y in range(otop + 5, base - 3):             # inner frame: depth
        px[cx - 10, y] = PLANK_DARK
        px[cx + 10, y] = PLANK_DARK
    for x in range(cx - 10, cx + 11):
        px[x, otop + 5] = PLANK_DARK
    rect(img, cx - 9, otop + 6, 19, base - 4 - (otop + 6), PIT)
    for i, y in enumerate(range(base - 4, base)):   # tunnel floor with rails
        for x in range(cx - 14, cx + 15):
            px[x, y] = RIM_DARK
        if i % 2 == 1:
            for x in range(cx - 8, cx + 9):
                px[x, y] = PLANK_DARK
        spread = 5 + (i >= 2)
        px[cx - spread, y] = ROCK_LIGHT
        px[cx + spread, y] = ROCK_LIGHT
    for x0 in (cx - 19, cx + 15):                   # posts
        for y in range(otop, base + 1):
            for i, c in enumerate((BLACK, PLANK_DARK, PLANK, PLANK, BLACK)):
                px[x0 + i, y] = c
    for i, c in enumerate((BLACK, PLANK_LIGHT, PLANK, PLANK, PLANK_DARK, BLACK)):
        for x in range(cx - 23, cx + 24):           # lintel
            px[x, otop - 6 + i] = c
    for x in range(cx - 19, cx + 20):
        px[x, base] = BLACK
    # rails running out onto the ground over a sleeper, splaying toward the camera
    for x in range(cx - 11, cx + 12):
        for y, c in ((base + 2, BLACK), (base + 3, PLANK), (base + 4, BLACK)):
            px[x, y] = BLACK if x in (cx - 11, cx + 11) else c
    for i, y in enumerate(range(base + 1, base + 5)):
        off = 6 + (i + 1) // 2
        for side in (-1, 1):
            for j, c in enumerate((BLACK, ROCK_LIGHT, ROCK_DARK, BLACK)):
                px[cx + side * (off + j - 1), y] = c
    # ore cart standing a little way inside the mouth, on the tunnel rails
    cb = base - 5                                   # wheel bottom row
    for y in range(cb - 10, cb - 2):
        top = y == cb - 10
        half = 8 if y < cb - 4 else 7
        for dx in range(-half, half + 1):
            if top or abs(dx) == half or y == cb - 3:
                c = BLACK
            elif y == cb - 9:
                c = STEP_LIGHT
            elif abs(dx) == 4:
                c = MORTAR
            else:
                c = STONE
            px[cx + dx, y] = c
    for wx in (-5, 5):
        for dy, row in enumerate(("kkk", "ksk", "kkk")):
            for i, ch in enumerate(row):
                px[cx + wx - 1 + i, cb - 2 + dy] = BLACK if ch == "k" else STONE
    ore = {-6: (1, ROCK_LIGHT), -5: (2, ROCK_LIGHT), -4: (2, ORE_COPPER), -3: (3, ORE_COPPER),
           -2: (3, ORE_COPPER), -1: (4, ROCK), 0: (4, ORE_GOLD), 1: (4, ROCK), 2: (3, ROCK_LIGHT),
           3: (3, ORE_COPPER), 4: (2, ORE_COPPER), 5: (2, ROCK), 6: (1, ROCK)}
    for dx, (hgt, c) in ore.items():
        for k in range(hgt):
            px[cx + dx, cb - 11 - k] = c
    outline(img)
    drop_shadow(img, cx - 11, cx + 11, base + 1, base + 4, sx=-3, sy=1)
    img.info["geom"] = {"ridge_end": base - 58, "base": base, "base_w": 81, "depth": 26}
    return img


# ---------------------------------------------------------------------------
# lighthouse
# ---------------------------------------------------------------------------

LH_WHITE, LH_WHITE_SHADE = PLASTER, PLASTER_SHADE
LH_RED, LH_RED_SHADE = V.MAROON["gable"], V.MAROON["gable_shade"]
LAMP, LAMP_SHADE = glass_colours("night")


def lighthouse():
    roof = Roof(11, V.MAROON, ridge_run=3)
    W, cx = 49, 24
    lamp_top = roof.low + 1
    lamp_bot = lamp_top + 17                     # the lamp room's bottom outline row
    rail = lamp_bot - 5
    floor = lamp_bot + 1
    tower_top = floor + 6
    th, t_top, t_bot = 130, 13, 20
    bottom = tower_top + th
    H = bottom + 6
    img = canvas(W, H)
    px = img.load()
    stamp(img, roof.pixels(), cx, 0)
    # lamp room: glass panes, black mullions, the lamp lit inside
    for y in range(lamp_top, lamp_bot + 1):
        for dx in range(-11, 12):
            a = abs(dx)
            if a == 11 or y == lamp_bot or dx in (-4, 4):
                c = BLACK
            elif y < lamp_top + 2:
                c = GLASS_SHADE_DAY
            elif dx in (-5, 3, 10):
                c = GLASS_SHADE_DAY
            else:
                c = GLASS_DAY
            px[cx + dx, y] = c
    for dy, row in enumerate(["..kkk..", ".kyyok.", "kyyyyok", "kyyyyok", ".kyyok.",
                              "..kok..", ".kkkkk.", "kssssk.", "kkkkkkk"]):
        for i, ch in enumerate(row):
            if ch != ".":
                px[cx - 3 + i, lamp_top + 4 + dy] = {"k": BLACK, "y": LAMP, "o": LAMP_SHADE,
                                                     "s": STONE}[ch]
    # gallery: railing, lit floor, slab edge
    for dx in range(-17, 18):
        px[cx + dx, rail] = BLACK
        if (dx + 17) % 4 == 0 or abs(dx) == 17:
            for y in range(rail + 1, floor):
                px[cx + dx, y] = BLACK
    for dx in range(-17, 18):
        edge = abs(dx) == 17
        px[cx + dx, floor] = BLACK if edge else STEP_LIGHT
        px[cx + dx, floor + 1] = BLACK if edge else STEP_LIGHT
        px[cx + dx, floor + 2] = BLACK
        px[cx + dx, floor + 3] = BLACK if edge else STONE
        px[cx + dx, floor + 4] = BLACK if edge else STONE
        px[cx + dx, floor + 5] = BLACK
    # striped tower, shade strip on the left, 2-row cast shadow under the slab
    for y in range(tower_top, bottom + 1):
        hwy = int(t_top + (t_bot - t_top) * (y - tower_top) / th + 0.5)
        red = ((y - tower_top) // 18) % 2 == 1
        for dx in range(-hwy, hwy + 1):
            if abs(dx) == hwy or y == bottom:
                c = BLACK
            elif y < tower_top + 2 or dx <= -hwy + 3:
                c = LH_RED_SHADE if red else LH_WHITE_SHADE
            else:
                c = LH_RED if red else LH_WHITE
            px[cx + dx, y] = c
    for wy in (tower_top + 40, tower_top + 76):
        arch_opening(img, cx + 1, wy, 3, 9, fill=GLASS_DAY, shade=GLASS_SHADE_DAY,
                     transoms=(3,), sill=LH_WHITE_SHADE)
    door_stamp(img, cx, bottom, t_bot)
    outline(img)
    img.info["geom"] = {"ridge_end": roof.ya, "base": bottom, "base_w": 2 * t_bot + 1, "depth": 18}
    return img


GLASS_DAY, GLASS_SHADE_DAY = glass_colours("day")


def door_stamp(img, cx, bottom, facade_half, state="day", door_open=False):
    """The user's door with its step, cast shadow and threshold line, clipped
    so its bottom outline never runs past a narrow facade."""
    pts = {k: c for k, c in V.part("door", state, door_open).items()
           if not (k[1] == 0 and abs(k[0]) > facade_half)}
    stamp(img, pts, cx, bottom)


# ---------------------------------------------------------------------------
# chapel, temple, bathhouse: building() bodies in all eight states
# ---------------------------------------------------------------------------

LIME = V.WALLS["lime"]
SAND = V.WALLS["sand"]
CREAM = AWNING_CREAM
BELL = (206, 156, 62, 255)
BELL_SHADE = (150, 104, 40, 255)
BELFRY = (30, 20, 12, 255)                  # the hay loft's dark, as an open belfry
BELFRY_SHADE = (20, 13, 8, 255)
BELL_PATTERN = ["...kkk...", "..kbbbk..", ".ksbbbbk.", ".ksbbbbk.", ".ksbbbbk.",
                "kssbbbbbk", "kkkkkkkkk", "...kbk...", "....k...."]
STEEP = [1, 0]                              # a steep cap: one px out every two rows


def tower_block(img, tcx, bottom, facade_top, tf, P, *, walls="lime", seed=7,
                rhythm=STEEP, ridge_run=2):
    """A narrow stone tower under a steep cap in the user's roof form.
    facade_top is where the cap's boundary apex lands in image rows."""
    roof = Roof(tf, P, ridge_run=ridge_run, rhythm=rhythm, band_right=3, band_left=2)
    oy = facade_top - roof.b0
    px = img.load()
    rng = random.Random(seed)
    mortar = mortar_courses(rng, tcx - tf + 1, tcx + tf - 1, facade_top, bottom, 1)
    for y in range(max(0, facade_top), min(img.height, bottom + 1)):
        for x in range(tcx - tf, tcx + tf + 1):
            by = oy + roof.boundary(x - tcx)
            if y <= by:
                continue
            px[x, y] = BLACK if abs(x - tcx) == tf or y == bottom else stone_colour(x, y, by, mortar, walls)
    stamp(img, roof.pixels(), tcx, oy)
    return roof


def chapel_small(state="day", door_open=False):
    """A building() body in lime stone with a bell tower standing at its left
    corner on the same ground line, sharing the facade's left outline. The
    canvas stays symmetric about the body so the door keeps x = 0."""
    body = V.building(71, 69, state=state, door_open=door_open, palette=V.MAROON, walls="lime",
                      windows=2, chimney=False, seed=208)
    g = body.info["geom"]
    fhw, bottom = g["facade_w"] // 2, g["facade_bottom"]
    tf, ftop = 12, 26                           # tower half width; cap apex row in body rows
    probe = Roof(tf, V.MAROON, ridge_run=2, rhythm=STEEP)
    top_ext = max(0, probe.b0 - ftop)
    dxt = -(fhw + tf)
    half = max(body.width // 2, -dxt + probe.hw)
    img = canvas(2 * half + 1, body.height + top_ext)
    cx = half
    img.alpha_composite(body, (cx - body.width // 2, top_ext))
    tcx, ft = cx + dxt, ftop + top_ext
    tower_block(img, tcx, bottom + top_ext, ft, tf, V.MAROON, walls="lime", seed=209)
    arch_opening(img, tcx, ft + 5, 5, 16, fill=BELFRY, shade=BELFRY_SHADE, mullion=False,
                 sill=LIME[STONE_DARK])
    pattern(img, BELL_PATTERN, {"b": BELL, "s": BELL_SHADE}, tcx - 4, ft + 9)
    gl, sh = glass_colours(state)
    for wy in (ft + 46, ft + 80):
        arch_opening(img, tcx, wy, 3, 9, fill=gl, shade=sh, transoms=(3,), sill=LIME[STONE_DARK])
    outline(img)
    img.info["geom"] = {"ridge_end": g["ridge_end"] + top_ext, "facade_bottom": bottom + top_ext,
                        "fp": (tcx - tf - cx, fhw)}
    return img


def temple(state="day", door_open=False):
    body = V.building(117, 79, state=state, door_open=door_open, palette=V.SLATE, walls="lime",
                      windows=0, chimney=False, seed=503)
    g = body.info["geom"]
    fhw, bottom = g["facade_w"] // 2, g["facade_bottom"]
    W = body.width
    cx = W // 2
    img = canvas(W, bottom + 7)
    img.alpha_composite(body.crop((0, 0, W, bottom + 1)), (0, 0))
    px = img.load()
    LS, LD = LIME[STONE], LIME[STONE_DARK]
    ent_bot = bottom - 50                        # entablature's bottom outline row
    for y in (ent_bot + 1, ent_bot + 2):         # the portico's cast shadow on the wall
        for x in range(cx - fhw + 1, cx + fhw):
            if px[x, y] == LS:
                px[x, y] = LD
    for c in (-53, -34, -15, 15, 34, 53):        # columns with capital and base
        x0 = cx + c
        for y in range(ent_bot + 1, bottom):
            for dx in range(-3, 4):
                px[x0 + dx, y] = BLACK if abs(dx) == 3 else (LD if dx == -2 else LS)
        for y, col in ((ent_bot + 1, CREAM), (ent_bot + 2, LS), (ent_bot + 3, BLACK),
                       (bottom - 3, BLACK), (bottom - 2, CREAM), (bottom - 1, LS)):
            for dx in range(-4, 5):
                px[x0 + dx, y] = BLACK if abs(dx) == 4 else col
    eh = fhw + 2
    for i, col in enumerate((BLACK, CREAM, LS, LS, LD, BLACK)):   # entablature
        for dx in range(-eh, eh + 1):
            px[cx + dx, ent_bot - 5 + i] = BLACK if abs(dx) == eh else col
    base_row, k, prev = ent_bot - 5, 0, eh       # pediment: the gable idiom, flatter
    while prev > 0:
        k += 1
        outer = eh - 4 * k
        for dx in range(-prev, prev + 1):
            a = abs(dx)
            if outer <= 0 or a > outer:
                col = BLACK
            elif dx > 0 and outer - a <= 5:
                col = LD
            elif dx < 0 and outer <= 12 and outer - a <= 2:
                col = LD
            else:
                col = LS
            px[cx + dx, base_row - k] = col
        prev = outer
    coin_rows, coin_leg = V.ICONS["coin"]
    pattern(img, coin_rows, coin_leg, cx - 4, base_row - 11)
    for i, (hh, col) in enumerate(((fhw, STEP_LIGHT), (fhw, STONE), (fhw + 3, BLACK),
                                   (fhw + 3, STEP_LIGHT), (fhw + 3, STONE), (fhw + 3, BLACK))):
        for dx in range(-hh, hh + 1):             # two wide steps
            c = BLACK if abs(dx) == hh else col
            if col == STEP_LIGHT and abs(dx) < hh and (dx * 7 + i * 3) % 11 == 0:
                c = STONE
            px[cx + dx, bottom + 1 + i] = c
    outline(img)
    shadow(img, [(cx - fhw - 3 - s, bottom + 1 + t) for t in range(6) for s in range(1, 6 - t // 2)])
    img.info["geom"] = {"ridge_end": g["ridge_end"], "facade_bottom": bottom, "fp": (-fhw, fhw)}
    return img


BATH_INTERIOR = {"day": ((46, 30, 18, 255), (30, 20, 12, 255)),
                 "night": ((214, 118, 40, 255), (170, 84, 30, 255)),
                 "grey": ((46, 30, 18, 255), (30, 20, 12, 255)),
                 "purple": ((50, 41, 71, 255), (36, 30, 52, 255))}
STEAM, STEAM_SHADE = (226, 226, 226, 255), (158, 158, 160, 255)
# 9x7 icon for the board over the bathhouse door: a steaming tub.
BATH_ICON = (["..s.s.s..", ".s.s.s...", "kkkkkkkkk", "kbbbbbbbk", "kwwwwwwwk", ".kwwwwwk.",
              ".k.....k."], {"s": STEAM, "b": WATER_LIGHT, "w": CREAM})
PUFF_BIG = [".www.", "wwwww", "swwww", ".sss."]
PUFF_MID = [".ww.", "swww", ".ss."]
PUFF_SMALL = [".w.", "sww"]


def sign_board(img, cx, top, icon):
    """valleystyle's shop board (13x11, light top plank) with any 9x7 icon."""
    rows, legend = icon
    x0 = cx - 6
    for yy in range(top, top + 11):
        for xx in range(x0, x0 + 13):
            if xx in (x0, x0 + 12) or yy in (top, top + 10):
                c = BLACK
            elif yy == top + 1:
                c = V.SIGN_LIGHT
            else:
                c = V.SIGN_WOOD
            put(img, xx, yy, c)
    pattern(img, rows, legend, x0 + 2, top + 2)


def bathhouse(state="day", door_open=False, steam=True):
    body = V.building(101, 59, state=state, door_open=door_open, palette=V.MOSS, walls="sand",
                      windows=0, chimney=True, seed=505)
    img = body.copy()
    g = body.info["geom"]
    fhw, bottom = g["facade_w"] // 2, g["facade_bottom"]
    cx = img.width // 2
    px = img.load()
    fill, shade = BATH_INTERIOR[state]
    for dx in (-40, -22, 20):                    # arched bath-hall openings
        arch_opening(img, cx + dx, bottom - 29, 6, 20, fill=fill, shade=shade, mullion=False,
                     sill=SAND[STONE_DARK])
    sign_board(img, cx, bottom - 49, BATH_ICON)
    x0, x1, top = cx + 27, cx + 49, bottom - 12  # steaming pool against the wall
    for y in range(top, bottom + 1):
        r = y - top
        for x in range(x0, x1 + 1):
            if r == 0 and x in (x0, x1):
                continue
            inner = x0 + 2 <= x <= x1 - 2 and 2 <= r <= 7
            if x in (x0, x1) or r in (0, 9, 12):
                c = BLACK
            elif inner and (x in (x0 + 2, x1 - 2) or r in (2, 7)):
                c = BLACK
            elif inner:
                c = WATER_DEEP if x <= x0 + 4 else (WATER_LIGHT if x >= x1 - 7 and r == 3 else WATER)
            elif r <= 8:
                c = STEP_LIGHT
            else:
                c = SAND[MORTAR] if r == 10 and (x - x0) % 7 == 3 else SAND[STONE]
            px[x, y] = c
    legend = {"w": STEAM, "s": STEAM_SHADE}
    for bx, lift in ((x0 + 6, 0), (x0 + 15, 3)) if steam else ():   # puffs rising and thinning
        pattern(img, PUFF_BIG, legend, bx - 2, top - 5 + lift)
        pattern(img, PUFF_MID, legend, bx, top - 11 + lift)
        pattern(img, PUFF_SMALL, legend, bx - 1, top - 16 + lift)
    img.info["geom"] = {"ridge_end": g["ridge_end"], "facade_bottom": bottom, "fp": (-fhw, fhw)}
    return img


# ---------------------------------------------------------------------------
# burnt twins
# ---------------------------------------------------------------------------

def burnt(img, seed, roof_bottom=None):
    """gen_valley_town.burnt(), with the user's ground shadow kept exactly
    (burnt() chars every non-black colour, the shadow included)."""
    src = img.copy()
    if roof_bottom is not None:
        src.info["geom"] = {"ridge_end": roof_bottom}
    elif "geom" in img.info:
        src.info["geom"] = {"ridge_end": img.info["geom"].get("ridge_end", int(img.height * 0.42))}
    out = town_burnt(src, seed)
    px = out.load()
    spx = img.load()
    for y in range(out.height):
        for x in range(out.width):
            if 0 < px[x, y][3] < 255:
                px[x, y] = SHADOW
            elif spx[x, y] == STEP_DARK and px[x, y][3] == 255:
                px[x, y] = STEP_DARK           # the door's outline pixel stays outline
    return out


# ---------------------------------------------------------------------------
# preview sheets
# ---------------------------------------------------------------------------

def sheet(items, scale, cols, bg=GROUND, label=True):
    pad, lab = 12, 14 if label else 0
    cw = max(im.width for _, im in items) * scale + pad
    ch = max(im.height for _, im in items) * scale + pad + lab
    rows = (len(items) + cols - 1) // cols
    out = Image.new("RGBA", (cols * cw + pad, rows * ch + pad), bg)
    d = ImageDraw.Draw(out)
    for i, (name, im) in enumerate(items):
        up = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
        x = pad + (i % cols) * cw
        y = pad + (i // cols) * ch
        out.alpha_composite(up, (x, y + ch - pad - lab - up.height))
        if label:
            d.text((x, y + ch - lab - 2), name, fill=(255, 255, 255))
    return out


# ---------------------------------------------------------------------------
# the set, its manifest and its checks
# ---------------------------------------------------------------------------

STRUCTURES = {                     # id: (builder, window/door states, burnt seed)
    "well": (well, False, 212),
    "market_stall": (market_stall, False, 213),
    "mine_entrance": (mine_entrance, False, 214),
    "windmill": (windmill, False, 211),
    "lighthouse": (lighthouse, False, 217),
    "chapel_small": (chapel_small, True, 208),
    "temple": (temple, True, 503),
    "bathhouse": (bathhouse, True, 505),
}
BLADES_BURNT_SEED = 311
RUIN_SOURCE = {"bathhouse": {"steam": False}}      # a ruin has no hot water


def variants(sid):
    fn, has_states, seed = STRUCTURES[sid]
    imgs = {suffix: fn(st, op) for st, op, suffix in STATES} if has_states else {"": fn()}
    src = fn(**RUIN_SOURCE[sid]) if sid in RUIN_SOURCE else imgs[""]
    imgs["_burnt"] = burnt(src, seed + 100)
    return imgs


def blades_pair():
    return windmill_blades(), burnt(windmill_blades(True), BLADES_BURNT_SEED, roof_bottom=8)


def manifest_entry(sid, img):
    """Size and collision footprint relative to the sprite's bottom-centre, as
    TownBuilding anchors it. The footprint ends on the facade's bottom outline,
    so doors and steps stay reachable."""
    g = img.info["geom"]
    base = g.get("base", g.get("facade_bottom"))
    x0, x1 = g["fp"] if "fp" in g else (-(g["base_w"] // 2), g["base_w"] // 2)
    depth = g.get("depth", 20)
    base_y = base + 1 - img.height
    has_states = STRUCTURES[sid][1]
    entry = {"id": sid, "w": img.width, "h": img.height,
             "footprint": [x0, base_y - depth, x1 - x0 + 1, depth], "states": has_states}
    if has_states:
        entry["door"] = [0, base_y]
    if "hub_px" in g:                  # centre of the hub pixel; the blades' centre goes here
        hx, hy = g["hub_px"]
        entry["hub"] = [hx + 0.5 - img.width / 2, hy + 0.5 - img.height]
        entry["blades"] = {"w": 2 * BLADE_R + 1, "h": 2 * BLADE_R + 1}
    return entry


def check_art(name, img):
    """Only the user's alphas (0, the 147 ground shadow, opaque), the shadow in
    its exact colour, and a black silhouette: every opaque pixel touching a
    non-opaque pixel or the canvas edge is black."""
    W, H = img.size
    px = img.load()
    # The one exception is the user's own: the door part's threshold pixels
    # (15, 16, 17) lie on the facade's bottom outline in the sheet itself.
    outline_ok = {BLACK, STEP_DARK}
    for y in range(H):
        for x in range(W):
            c = px[x, y]
            if c[3] not in (0, 147, 255):
                raise AssertionError(f"{name}: alpha {c[3]} at {x},{y}")
            if c[3] == 147 and c != SHADOW:
                raise AssertionError(f"{name}: shadow colour {c} at {x},{y}")
            if c[3] == 255 and c not in outline_ok:
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if not (0 <= nx < W and 0 <= ny < H) or px[nx, ny][3] != 255:
                        raise AssertionError(f"{name}: silhouette pixel {c} at {x},{y} is not black")


def check_blades(name, img, symmetric):
    S = img.width
    R = S // 2
    assert img.height == S and S % 2 == 1, (name, img.size)
    assert img.getpixel((R, R))[3] == 255, f"{name}: no hub on the centre pixel"
    if symmetric:
        turned = img.transpose(Image.Transpose.ROTATE_90)
        assert list(turned.getdata()) == list(img.getdata()), f"{name}: not 4-fold symmetric about the centre"
        left, top, right, bottom = img.getbbox()
        assert left + right == S and top + bottom == S, (name, img.getbbox())


def run_checks(sets, blades, blades_burnt):
    for sid, imgs in sets.items():
        size = imgs[""].size
        assert len(imgs) == (9 if STRUCTURES[sid][1] else 2), (sid, sorted(imgs))
        for suffix, im in imgs.items():
            assert im.size == size, (sid, suffix, im.size, size)
            check_art(sid + suffix, im)
    for name, im in (("windmill_blades", blades), ("windmill_blades_burnt", blades_burnt)):
        check_art(name, im)
    check_blades("windmill_blades", blades, True)
    check_blades("windmill_blades_burnt", blades_burnt, False)
    assert blades.size == blades_burnt.size
    # The manifest hub, used the way Godot does it (mill sprite offset -w/2,-h;
    # blades Sprite2D centred on the hub), must land the blades' top-left on
    # the same whole pixel as the composite in the preview sheets.
    mill = sets["windmill"][""]
    hub = manifest_entry("windmill", mill)["hub"]
    hx, hy = mill.info["geom"]["hub_px"]
    R = blades.width // 2
    gx = mill.width / 2 + hub[0] - blades.width / 2
    gy = mill.height + hub[1] - blades.height / 2
    assert (gx, gy) == (hx - R, hy - R), ((gx, gy), (hx - R, hy - R))


def row_sheet(images, scale, gap=10, bg=GROUND):
    """Images standing on one ground line, left to right."""
    pad = 12
    Hm = max(im.height for im in images)
    out = Image.new("RGBA", (sum(im.width for im in images) + gap * (len(images) - 1) + 2 * pad,
                             Hm + 2 * pad), bg)
    x = pad
    for im in images:
        out.alpha_composite(im, (x, pad + Hm - im.height))
        x += im.width + gap
    return out.resize((out.width * scale, out.height * scale), Image.NEAREST)


def write_sheets(d, sets, blades, blades_burnt):
    mill = sets["windmill"][""]
    items = []
    for sid, imgs in sets.items():
        items += [(sid, imgs[""]), (sid + "_burnt", imgs["_burnt"])]
    items += [("windmill_blades", blades), ("windmill_blades_burnt", blades_burnt)]
    sheet(items, 3, 6).convert("RGB").save(os.path.join(d, "special_all.png"))
    player = V._sheet().crop((432, 138, 445, 158))          # the user's player figure
    street = [V.reference(), sets["well"][""], sets["market_stall"][""], sets["chapel_small"][""],
              with_blades(mill, blades), sets["lighthouse"][""], player]
    row_sheet(street, 3).convert("RGB").save(os.path.join(d, "special_street.png"))
    street2 = [V.reference(), sets["temple"][""], sets["bathhouse"][""], sets["mine_entrance"][""],
               player]
    row_sheet(street2, 3).convert("RGB").save(os.path.join(d, "special_street2.png"))
    chapel = sets["chapel_small"]
    sheet([(suffix or "day", chapel[suffix]) for _, _, suffix in STATES], 3, 4).convert("RGB").save(
        os.path.join(d, "special_chapel_states.png"))
    sheet([(f"{a} deg", with_blades(mill, blades, a)) for a in (0, 22, 45)], 3, 3).convert("RGB").save(
        os.path.join(d, "special_blades_rotation.png"))


def save_png(img, path):
    clean = img.copy()
    clean.info = {}
    clean.save(path)


def main():
    ap = argparse.ArgumentParser(description="Special structures in the forgotten-Valley style.")
    ap.add_argument("--preview", metavar="DIR", help="write contact sheets only")
    ap.add_argument("--out", metavar="DIR", default=OUT_DIR,
                    help="write PNGs + %s here (default: art/Towns/valley)" % MANIFEST_NAME)
    args = ap.parse_args()
    parity = roof_parity()
    assert all(same and diff == 0 for _, _, same, diff in parity), parity
    assert arch_parity() == 0
    sets = {sid: variants(sid) for sid in STRUCTURES}
    blades, blades_burnt = blades_pair()
    run_checks(sets, blades, blades_burnt)
    entries = [manifest_entry(sid, imgs[""]) for sid, imgs in sets.items()]
    for e in entries:
        extra = f" hub {e['hub']}" if "hub" in e else ""
        print(f"  {e['id']:14s} {e['w']:3d}x{e['h']:<3d} footprint {e['footprint']}"
              f" states {e['states']}{extra}")
    print("checks passed: roof + window parity, alphas, shadow colour, black silhouettes,"
          " blades square with the hub on the centre pixel")
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
        write_sheets(args.preview, sets, blades, blades_burnt)
        print("wrote contact sheets to", args.preview)
        return
    os.makedirs(args.out, exist_ok=True)
    count = 0
    for sid, imgs in sets.items():
        for suffix, im in imgs.items():
            save_png(im, os.path.join(args.out, f"{sid}{suffix}.png"))
            count += 1
    save_png(blades, os.path.join(args.out, "windmill_blades.png"))
    save_png(blades_burnt, os.path.join(args.out, "windmill_blades_burnt.png"))
    # Like gen_valley_town.py: the game-art run keeps its manifest beside the tools.
    manifest_path = os.path.join(HERE if os.path.abspath(args.out) == OUT_DIR else args.out, MANIFEST_NAME)
    with open(manifest_path, "w") as fh:
        json.dump(entries, fh, indent=1)
    print("wrote", count + 2, "PNGs to", args.out, "and", manifest_path)


if __name__ == "__main__":
    main()
