"""Town props and ground decor in the user's "forgotten Valley" style.

The street furniture of every town (23 props) and the flat ground tiles under
it (8 decor tiles), redrawn in the rendering language of
art/House in the forgotten Valley.png (see valleystyle.py):

  - props: pure black 1 px silhouette outline, flat colour fields, no
    gradients, dithering or anti-aliasing; light from the upper right, so
    shade strips sit on the left and ground shadows fall left and down
  - the only translucent colour is the user's ground shadow #1a1c1d a=147,
    shaped like the shadow under the user's barrel; props that float on water
    get a flat waterline (foam dashes) instead
  - materials and colours from the sheet: grey STONE with broken MORTAR
    courses, the door-step stone for surfaces facing up, PLANK/PLASTER wood,
    the barrel's grey and water blues, the maroon roof family, the awning
    red/cream, and the lit-window yellow for flames and lamps; plant greens
    and earth browns come from the user's grass tile on the same sheet
  - prop_barrel IS the user's barrel: its visible part lifted from the sheet
    (x 77-83, y 138-157) pixel for pixel, the half hidden behind the house
    corner completed as its mirror, the shadow kept (alpha normalised to 147)

Decor tiles keep their registry sizes, have no outline on tile edges and wrap
seamlessly in the directions listed in DECOR.

    python3 tools/townart/gen_valley_props.py --preview DIR  # sheets + checks only
    python3 tools/townart/gen_valley_props.py --out DIR      # PNGs + manifest into DIR
    python3 tools/townart/gen_valley_props.py                # into art/Towns/valley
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

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT_DIR = os.path.join(ROOT, "art", "Towns", "valley")
MANIFEST_NAME = "manifest_valley_props.json"

BLACK, CLEAR = V.BLACK, V.CLEAR
SHADOW = (0x1a, 0x1c, 0x1d, 147)          # the user's ground shadow
GROUND = (64, 77, 38, 255)                 # preview grass
# rift_sea.gdshader evaluated with each region's parameters (the tileset
# water PNGs are "Premium Version" placeholders): dominant colours.
SEA = (21, 75, 100, 255)                   # farmlands (Nebelhafen, Seewacht)
SEA_VELMARE = (10, 58, 48, 255)
FOAM = (170, 208, 206, 255)                # waterline dashes, near the glint

PAL = {
    ".": CLEAR, "#": BLACK, ",": SHADOW,
    # stone: facade, sill, and the door step for surfaces facing up
    "s": V.STONE, "m": V.MORTAR, "d": V.STONE_DARK, "i": V.SILL_LIGHT,
    "l": (126, 126, 143, 255), "r": V.MORTAR_ALT, "Z": (15, 16, 17, 255),
    # the user's barrel and its water
    "b": (174, 173, 173, 255), "n": (51, 51, 56, 255),
    "W": (77, 166, 255, 255), "j": (75, 161, 248, 255), "h": (73, 155, 238, 255),
    "w": (68, 141, 214, 255), "v": (55, 107, 158, 255),
    # wood
    "P": V.PLANK_LIGHT, "p": V.PLANK, "q": V.PLANK_SHADE, "k": V.PLANK_DARK,
    "t": V.TIMBER, "o": V.SIGN_WOOD, "O": V.SIGN_LIGHT,
    # straw and gold
    "y": V.HAY, "Y": V.HAY_DARK, "G": (224, 184, 64, 255),
    # cloth: awning red with the lean-to fascia and door maroons, cream, plaster
    "R": V.AWNING_RED, "e": (119, 41, 41, 255), "E": (84, 19, 19, 255),
    "z": (61, 7, 12, 255), "c": V.AWNING_CREAM, "a": V.PLASTER,
    "A": V.PLASTER_SHADE, "H": (236, 230, 212, 255),
    "B": (44, 101, 181, 255), "C": (29, 67, 138, 255),     # the player's blues
    # light and fire: lit-window yellow and salmon, ember
    "L": (255, 255, 0, 255), "F": (255, 145, 102, 255),
    "f": (232, 120, 34, 255), "x": (188, 58, 28, 255),
    # the user's grass tile: greens and earth
    "N": (53, 119, 73, 255), "M": (41, 102, 64, 255), "K": (17, 69, 23, 255),
    "D": (117, 83, 56, 255), "T": (80, 54, 37, 255), "U": (33, 17, 13, 255),
    # char (the burnt-building ramp)
    "1": (22, 18, 18, 255), "2": (40, 34, 33, 255), "3": (60, 52, 50, 255),
    "4": (86, 77, 73, 255), "5": (114, 105, 99, 255),
    "~": FOAM,
}
C = {k: v for k, v in PAL.items()}         # short colour access: C["s"]


# ---------------------------------------------------------------------------
# pixel helpers
# ---------------------------------------------------------------------------

def canvas(w, h):
    return Image.new("RGBA", (w, h), CLEAR)


def grid(rows, legend=None):
    """ASCII rows -> image (PAL characters, plus an optional legend)."""
    pal = dict(PAL)
    pal.update(legend or {})
    w = len(rows[0])
    bad = [(i, len(r)) for i, r in enumerate(rows) if len(r) != w]
    assert not bad, "ragged rows %s (width %d)" % (bad, w)
    img = canvas(w, len(rows))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            px[x, y] = pal[ch]
    return img


def sym(rows):
    """Left halves including the centre column -> odd-width mirrored rows."""
    return [r + r[-2::-1] for r in rows]


def paste(dst, src, x, y):
    """Opaque src pixels replace dst; src shadow only lands on empty dst."""
    sp, dp = src.load(), dst.load()
    for yy in range(src.height):
        for xx in range(src.width):
            c = sp[xx, yy]
            X, Y = x + xx, y + yy
            if c[3] == 0 or not (0 <= X < dst.width and 0 <= Y < dst.height):
                continue
            if c[3] == 255 or dp[X, Y][3] == 0:
                dp[X, Y] = c


def put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.load()[x, y] = c


def rect(img, x0, y0, w, h, c):
    px = img.load()
    for y in range(max(0, y0), min(img.height, y0 + h)):
        for x in range(max(0, x0), min(img.width, x0 + w)):
            px[x, y] = c


def line(img, x0, y0, x1, y1, c):
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    while True:
        put(img, x0, y0, c)
        if x0 == x1 and y0 == y1:
            return
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def ellipse(img, cx, cy, rx, ry, c):
    """Filled ellipse on the pixel grid; cx/cy may be half-integers."""
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1.0:
                px[x, y] = c


def outline(img, keep=frozenset()):
    """The sheet's silhouette rule: every opaque pixel touching transparency
    (or the canvas edge) turns black."""
    W, H = img.size
    snap = img.copy().load()
    px = img.load()
    for y in range(H):
        for x in range(W):
            if snap[x, y][3] != 255 or (x, y) in keep:
                continue
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if not (0 <= nx < W and 0 <= ny < H) or snap[nx, ny][3] != 255:
                    px[x, y] = BLACK
                    break


def opaque_span(img, y):
    xs = [x for x in range(img.width) if img.getpixel((x, y))[3] == 255]
    return (min(xs), max(xs)) if xs else None


def base_row(img):
    return max(y for y in range(img.height) if opaque_span(img, y))


def ground_shadow(img, base=None, x0=None, cx=None, reach=4):
    """The shadow under the user's barrel, generalised: light from the upper
    right, so it fills `reach` px left of the base's lowest four rows and two
    rows under the base, tapering towards the object's centre."""
    px = img.load()
    base = base_row(img) if base is None else base
    span = opaque_span(img, base)
    if x0 is None:
        x0 = min(opaque_span(img, y)[0] for y in range(base - 3, base + 1)
                 if opaque_span(img, y))
    cx = (span[0] + span[1]) // 2 if cx is None else cx

    def fill(y, a, b):
        for x in range(a, b + 1):
            if 0 <= x < img.width and 0 <= y < img.height and px[x, y][3] == 0:
                px[x, y] = SHADOW

    for k, y in enumerate(range(base - 3, base + 1)):
        start = x0 - reach + (1 if k == 0 else 0)
        row = opaque_span(img, y)
        fill(y, start, (row[0] - 1) if row else x0 - 1)
    fill(base + 1, x0 - reach, cx)
    fill(base + 2, x0 - reach + 1, cx - 2)


# ---------------------------------------------------------------------------
# registry
# ---------------------------------------------------------------------------

PROPS = {}      # id -> (fn, footprint half-width, footprint depth) or None
DECOR = {}      # id -> (fn, (w, h), tiles)  tiles: "both" | "h" | "v" | "alone"


def prop(pid, footprint=None):
    def deco(fn):
        PROPS[pid] = (fn, footprint)
        return fn
    return deco


def decor(did, size, tiles):
    def deco(fn):
        DECOR[did] = (fn, size, tiles)
        return fn
    return deco


# ---------------------------------------------------------------------------
# the user's barrel
# ---------------------------------------------------------------------------

# Visible left part on the sheet, x 77..83 (x 83 = the barrel's centre column,
# x 84 is the house corner that hides the rest), for rows y 138..155.
BARREL_LEFT = [
    "..#####", ".#ddddr", "#ddrrrr", "#drrrhj", "#drhwww", "#rrhwwv",
    "#rhhhvv", "##wwvvw", "#b#####", "#nbbbbb", "#nnnnnb", "#nbbnbb",
    "#bbbnnn", "#nbbbbb", "#nnnbbb", "#bbnnnn", ".#bbnbb", "..#####",
]
# Hidden right part, x 84..89: the rim and water mirrored, the body's broken
# marks re-laid so its lit side stays on the right.
BARREL_RIGHT = [
    "####..", "dddd#.", "rrrdd#", "jhrrd#", "wwwhd#", "wwwhr#",
    "vvhhr#", "vvww##", "####b#", "bbbbb#", "bnnnb#", "nbbbb#",
    "nnbbb#", "bbbnb#", "bbnnb#", "nbbbb#", "bnbb#.", "####..",
]


@prop("prop_barrel")
def prop_barrel():
    sheet = Image.open(os.path.abspath(V.SHEET)).convert("RGBA")
    sp = sheet.load()
    lifted = grid([l + r for l, r in zip(BARREL_LEFT, BARREL_RIGHT)])
    # verify the ASCII against the user's pixels, pixel for pixel
    lp = lifted.load()
    for y in range(18):
        for x in range(7):
            want = sp[77 + x, 138 + y]
            have = lp[x, y]
            if have[3] == 255:
                assert have == want, ("barrel lift", x, y, have, want)
    img = canvas(21, 20)                    # sheet x 73..93, y 138..157
    paste(img, lifted, 4, 0)
    px = img.load()
    for y in range(138, 158):               # the barrel's own shadow
        for x in range(73, 94):
            c = sp[x, y]
            if c[:3] == SHADOW[:3] and c[3] in (230, 197) or (y == 157 and c[3] == 147):
                if px[x - 73, y - 138][3] == 0:
                    px[x - 73, y - 138] = SHADOW
    return img


def finish(img, cx=None, shadow=True):
    """Ground shadow, then crop to the used box centred on the object's centre
    column (default: the middle of its lowest row), so the sprite's
    bottom-centre is where the object stands."""
    if cx is None:
        span = opaque_span(img, base_row(img))
        cx = (span[0] + span[1]) // 2
    if shadow:
        ground_shadow(img, cx=cx)
    x0, y0, x1, y1 = img.getbbox()
    half = max(cx - x0, x1 - 1 - cx)
    return img.crop((cx - half, y0, cx + half + 1, y1))


def waterline(img, cx, y, half, gap):
    """Flat foam dashes where a floating thing meets the water."""
    px = img.load()
    for x in range(cx - half, cx + half + 1):
        if abs(x - cx) >= gap and (x + y) % 5 != 0 and px[x, y][3] == 0:
            px[x, y] = FOAM


# ---------------------------------------------------------------------------
# small street props
# ---------------------------------------------------------------------------

def _crate(w, h, top):
    img = canvas(w, h)
    rect(img, 0, 0, w, h, C["p"])
    rect(img, 0, 0, w, top, C["P"])
    outline(img)
    px = img.load()
    brace = (top + h) // 2 + 1
    for x in range(1, w - 1):
        px[x, top] = BLACK                      # front edge of the lid
        px[x, top + 1] = C["k"]                 # lid overhang shade
        px[x, brace] = C["k"]
        if top > 2 and x % 6 in (2, 3, 4):
            px[x, top - 1] = C["p"]             # lid board seam
    for y in range(top + 2, h - 1):
        for x in range(4, w - 2, 4):
            px[x, y] = C["k"]
    return img


@prop("prop_crates")
def prop_crates():
    img = canvas(40, 30)
    paste(img, _crate(14, 13, 4), 8, 12)
    paste(img, _crate(11, 11, 3), 10, 3)
    paste(img, _crate(11, 10, 3), 19, 15)
    return finish(img)


@prop("prop_hay")
def prop_hay():
    widths = [5, 11, 15, 17, 19, 21, 21, 23, 23, 23, 23, 23, 23, 23]
    img = canvas(38, 24)
    cx, top = 18, 4
    for i, wd in enumerate(widths):
        rect(img, cx - wd // 2, top + i, wd, 1, C["y"])
    for x, y in ((cx - 5, top - 1), (cx + 4, top), (cx - 9, top + 2),
                 (cx + 8, top + 3), (cx + 1, top - 2)):
        rect(img, x, y, 1, 2, C["y"])                  # loose straws
    outline(img)
    px = img.load()
    for y in range(img.height):
        xs = [x for x in range(img.width) if px[x, y] == C["y"]]
        for x in xs[:3]:
            px[x, y] = C["Y"]                          # shade strip, left
    for dx, dy in ((-4, 3), (1, 4), (5, 6), (-1, 7), (-6, 9), (3, 9), (8, 10),
                   (-3, 11), (6, 12)):
        for x, y in ((cx + dx, top + dy), (cx + dx, top + dy + 1),
                     (cx + dx - 1, top + dy + 2)):
            if px[x, y] == C["y"]:
                px[x, y] = C["Y"]
    return finish(img)


@prop("prop_sign")
def prop_sign():
    img = canvas(30, 34)
    cx = 12
    rect(img, cx - 2, 2, 5, 28, C["o"])
    rect(img, cx - 7, 5, 15, 10, C["o"])
    outline(img)
    px = img.load()
    for x in range(cx - 7, cx + 8):
        px[x, 5] = BLACK
        px[x, 14] = BLACK
        if cx - 7 < x < cx + 7:
            px[x, 6] = C["O"]
    for y in list(range(3, 5)) + list(range(15, 29)):
        px[cx - 1, y] = C["q"]
    for x0, x1, y in [(cx - 5, cx - 1, 8), (cx + 1, cx + 4, 8),
                      (cx - 5, cx + 2, 11), (cx + 4, cx + 5, 11)]:
        for x in range(x0, x1 + 1):
            px[x, y] = C["k"]
    return finish(img)


LANTERN = [
    "....#....",
    "...#d#...",
    "..#ddd#..",
    ".#ddddd#.",
    "#########",
    ".#LLLLL#.",
    ".#LLLLL#.",
    ".#LLLLL#.",
    ".#FFFFF#.",
    "#########",
    "...#d#...",
]


@prop("prop_lantern_post", footprint=(4, 4))
def prop_lantern_post():
    img = canvas(26, 44)
    cx = 12
    rect(img, cx - 2, 10, 5, 26, C["p"])
    rect(img, cx - 4, 34, 9, 6, C["s"])
    outline(img)
    px = img.load()
    for y in range(11, 34):
        px[cx - 1, y] = C["k"]
    for x in range(cx - 4, cx + 5):
        px[x, 34] = BLACK
    for x in range(cx - 3, cx + 4):
        px[x, 35] = C["l"]
    for x in (cx - 2, cx - 1, cx + 2):
        px[x, 37] = C["m"]
    paste(img, grid(LANTERN), cx - 4, 0)
    return finish(img)


FLAME = [
    ".....x.....",
    "..x..xx....",
    "..xx.xfx.x.",
    ".xxfxxfxxx.",
    ".xffxfLfxx.",
    "xxfLffLLfxx",
    "xfLLLLLLLfx",
    "xfLLLLLLLfx",
]


@prop("prop_brazier", footprint=(5, 4))
def prop_brazier():
    img = canvas(28, 36)
    cx = 12
    paste(img, grid(FLAME), cx - 5, 1)
    for i, wd in enumerate([13, 13, 13, 11, 9, 7]):
        rect(img, cx - wd // 2, 9 + i, wd, 1, C["n"])
    rect(img, cx - 1, 15, 3, 3, C["n"])
    for dx in (-1, 0, 1):
        line(img, cx + dx, 16, cx + 6 * dx, 26, C["n"])
        line(img, cx + dx + (1 if dx < 0 else -1 if dx > 0 else 0), 17,
             cx + 6 * dx + (1 if dx < 0 else -1 if dx > 0 else 0), 26, C["n"])
    outline(img)
    px = img.load()
    for x in range(cx - 6, cx + 7):
        px[x, 9] = BLACK
        if cx - 6 < x < cx + 6:
            px[x, 10] = C["i"]
    for y in (11, 12, 13):
        xs = [x for x in range(img.width) if px[x, y] == C["n"]]
        if xs:
            px[xs[0], y] = C["d"]
    return finish(img)


@prop("prop_forge_anvil")
def prop_forge_anvil():
    img = canvas(36, 30)
    cx = 17
    rect(img, cx - 7, 13, 15, 13, C["p"])           # stump
    rect(img, cx - 7, 5, 14, 5, C["n"])             # anvil plate
    for y, x0 in ((6, cx - 9), (7, cx - 11), (8, cx - 9)):
        rect(img, x0, y, cx - 7 - x0, 1, C["n"])   # horn
    rect(img, cx - 3, 10, 7, 3, C["n"])             # waist
    rect(img, cx - 5, 13, 11, 3, C["n"])            # foot
    outline(img)
    px = img.load()
    for x in range(img.width):
        if px[x, 6] == C["n"]:
            px[x, 6] = C["i"]                        # lit top face
    for x in range(cx - 8, cx + 7):
        if px[x, 7] == C["n"]:
            px[x, 7] = BLACK                         # edge of the top face
    for x in range(cx - 2, cx + 2):
        px[x, 6] = C["f"]                            # hot iron on the anvil
    for y in (8, 9, 10, 11, 12, 13, 14):
        xs = [x for x in range(img.width) if px[x, y] == C["n"]]
        if xs:
            px[xs[0], y] = C["d"]
    for x in range(cx - 6, cx + 7):
        px[x, 16] = BLACK                            # foot on the stump lid
        if px[x, 17] == C["p"]:
            px[x, 17] = C["P"]
        if px[x, 18] == C["p"]:
            px[x, 18] = BLACK
    for y in range(19, 25):
        for x in (cx - 4, cx + 1, cx + 5):
            if (y + x) % 4 != 0:
                px[x, y] = C["k"]
        px[cx - 6, y] = C["q"]
    return finish(img)


@prop("prop_mooring_pole")
def prop_mooring_pole():
    img = canvas(20, 40)
    cx = 9
    rect(img, cx - 2, 3, 5, 30, C["H"])
    rect(img, cx - 2, 1, 5, 4, C["G"])
    outline(img)
    px = img.load()
    for y in range(5, 32):
        for x in range(cx - 1, cx + 2):
            blue = ((y - x) // 3) % 2 == 0
            if x == cx - 1:
                px[x, y] = C["C"] if blue else C["b"]
            else:
                px[x, y] = C["B"] if blue else C["H"]
    for x in range(cx - 2, cx + 3):
        px[x, 5] = BLACK
    px[cx - 1, 2], px[cx - 1, 3] = C["Y"], C["Y"]
    waterline(img, cx, 32, 5, 3)
    waterline(img, cx, 33, 4, 0)
    return finish(img, cx=cx, shadow=False)


def solid(w, h, draw):
    """A separately outlined part; pasting parts back to front gives the
    user's black line wherever one part overlaps another."""
    img = canvas(w, h)
    draw(img)
    outline(img)
    return img


def shade_left(img, colour, shade, n=1):
    px = img.load()
    for y in range(img.height):
        xs = [x for x in range(img.width) if px[x, y] == colour]
        for x in xs[:n]:
            px[x, y] = shade


def ring(img, cx, cy, rx, ry, c=BLACK):
    px = img.load()

    def inside(x, y):
        return ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1.0
    for y in range(img.height):
        for x in range(img.width):
            if inside(x, y) and not all(inside(nx, ny) for nx, ny in
                                        ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
                px[x, y] = c


# ---------------------------------------------------------------------------
# work props: carts, racks, nets
# ---------------------------------------------------------------------------

@prop("prop_cart")
def prop_cart():
    W, H = 50, 34
    img = canvas(W, H)
    for x, y, rx, ry, c, sh in ((12, 10, 3, 3, "N", "M"), (18, 8, 4, 5, "a", "A"),
                                (26, 9, 4, 4, "a", "A"), (32, 11, 3, 3, "f", "x")):
        p = solid(W, H, lambda im: ellipse(im, x, y, rx, ry, C[c]))
        shade_left(p, C[c], C[sh], 2)
        paste(img, p, 0, 0)
    img.load()[18, 4] = C["A"]

    def handle(im):
        for k in range(3):
            line(im, 36, 13 + k, 46, 10 + k, C["p"])
            line(im, 41 + k, 13, 41 + k, 25, C["p"])
    paste(img, solid(W, H, handle), 0, 0)
    box = solid(W, H, lambda im: rect(im, 7, 12, 31, 11, C["p"]))
    bp = box.load()
    for x in range(8, 37):
        bp[x, 13] = C["P"]
        bp[x, 16] = C["k"]
        bp[x, 19] = C["k"]
    for y in range(13, 22):
        bp[8, y] = C["q"]
    paste(img, box, 0, 0)
    for wx in (14, 30):
        wheel = solid(W, H, lambda im: ellipse(im, wx, 24, 5, 5, C["k"]))
        for dx, dy in ((-3, 0), (3, 0), (0, -3), (0, 3), (-2, -2), (2, 2), (-2, 2), (2, -2)):
            line(wheel, wx, 24, wx + dx, 24 + dy, C["o"])
        wheel.load()[wx, 24] = BLACK
        paste(img, wheel, 0, 0)
    return finish(img)


@prop("prop_orecart")
def prop_orecart():
    W, H = 44, 34
    img = canvas(W, H)

    def rails(im):
        for sx in (3, 12, 21, 30):
            rect(im, sx, 26, 5, 3, C["k"])
        rect(im, 1, 24, 37, 3, C["i"])
    paste(img, solid(W, H, rails), 0, 0)

    def ore_shape(im):
        ellipse(im, 19, 11, 11, 5, C["i"])
        for ox, oy in ((12, 7), (19, 5), (26, 7)):
            ellipse(im, ox, oy, 3, 2, C["i"])
        rect(im, 0, 12, W, H - 12, CLEAR)
    ore = solid(W, H, ore_shape)
    op = ore.load()
    for x0, y0, n in ((10, 9, 3), (16, 7, 3), (23, 8, 3), (14, 11, 3), (21, 10, 3), (27, 10, 2)):
        for k in range(n):
            if op[x0 + k, y0] == C["i"]:
                op[x0 + k, y0] = C["n"]
        for k in range(2):
            if op[x0 + n - 1 - k, y0 - 1] == C["i"]:
                op[x0 + n - 1 - k, y0 - 1] = C["l"]
    for x, y in ((14, 8), (21, 7), (26, 9), (18, 10), (11, 10)):
        if op[x, y] in (C["i"], C["l"]):
            op[x, y] = C["G"]
    paste(img, ore, 0, 0)

    def body_shape(im):
        for y in range(11, 23):
            inset = (y - 11) // 4
            rect(im, 7 + inset, y, 25 - 2 * inset, 1, C["s"])
    body = solid(W, H, body_shape)
    bd = body.load()
    shade_left(body, C["s"], C["d"])
    for x in range(8, 31):
        if bd[x, 12] in (C["s"], C["d"]):
            bd[x, 12] = C["l"]
        if bd[x, 13] in (C["s"], C["d"]):
            bd[x, 13] = C["d"]
        if bd[x, 17] in (C["s"], C["d"]):
            bd[x, 17] = C["d"]
    for x, y in ((10, 15), (28, 15), (11, 20), (27, 20)):
        bd[x, y] = C["l"]
    paste(img, body, 0, 0)
    for wx in (12, 26):
        wheel = solid(W, H, lambda im: ellipse(im, wx, 23, 3, 3, C["n"]))
        wheel.load()[wx, 23] = C["i"]
        paste(img, wheel, 0, 0)
    return finish(img)


FISH = ["#...#", "##.##", ".#b#.", "#bbb#", "#ibb#", "#ibb#", "#ibb#", "#i#b#", ".###."]


@prop("prop_fishrack")
def prop_fishrack():
    W, H = 44, 40
    img = canvas(W, H)
    for x0 in (5, 32):
        post = solid(W, H, lambda im: rect(im, x0, 1, 5, 32, C["p"]))
        for y in range(2, 32):
            post.load()[x0 + 1, y] = C["k"]
        paste(img, post, 0, 0)
    for y0 in (5, 18):
        bar = solid(W, H, lambda im: rect(im, 3, y0, 38, 3, C["P"]))
        paste(img, bar, 0, 0)
    fish = grid(FISH)
    px = img.load()
    for fx, y0 in ((11, 8), (18, 8), (25, 8), (14, 21), (22, 21)):
        for k in range(3):
            px[fx + 2, y0 + k] = BLACK
        paste(img, fish, fx, y0 + 1)
    return finish(img)


@prop("prop_net")
def prop_net():
    W, H = 46, 34
    img = canvas(W, H)
    for x0 in (4, 33):
        post = solid(W, H, lambda im: rect(im, x0, 1, 5, 27, C["p"]))
        for y in range(2, 27):
            post.load()[x0 + 1, y] = C["k"]
        paste(img, post, 0, 0)

    def rope_top(x):
        return 4 + int(round(2 * math.sin(math.pi * (x - 8) / 25)))

    def net_shape(im):
        for x in range(8, 34):
            t = math.pi * (x - 8) / 25
            bot = 15 + int(round(2 * math.sin(t) + 2 * abs(math.sin(math.pi * (x - 8) / 6.5))))
            rect(im, x, rope_top(x), 1, bot - rope_top(x) + 1, C["A"])
    net = solid(W, H, net_shape)
    npx = net.load()
    for y in range(H):
        for x in range(W):
            if npx[x, y] == C["A"] and ((x + y) % 6 == 0 or (x - y) % 6 == 0):
                npx[x, y] = C["t"]
    paste(img, net, 0, 0)
    for fx in (13, 21, 29):
        fy = rope_top(fx)
        rect(img, fx - 1, fy - 1, 3, 3, BLACK)
        img.load()[fx, fy] = C["f"]
    return finish(img)


# ---------------------------------------------------------------------------
# stone showpieces: dwarf statue, fountain, throne
# ---------------------------------------------------------------------------

def courses(img, x0, x1, y0, y1, seed, dark_rows=0):
    """The user's facade stone on the STONE pixels of a box: STONE_DARK rows
    under an overhang, broken MORTAR runs every third row, short joints."""
    px = img.load()
    rng = random.Random(seed)
    stone = (C["s"], C["d"])
    for y in range(y0, min(y1 + 1, y0 + dark_rows)):
        for x in range(x0, x1 + 1):
            if px[x, y] == C["s"]:
                px[x, y] = C["d"]
    for my in range(y0 + dark_rows + 1, y1 + 1, 3):
        x = x0 + rng.randint(0, 3)
        while x <= x1:
            run = rng.randint(4, 9)
            for xx in range(x, min(x1 + 1, x + run)):
                if px[xx, my] in stone:
                    px[xx, my] = C["m"]
            x += run + rng.randint(2, 5)
        for _ in range(max(1, (x1 - x0) // 9)):
            jx = rng.randint(x0, x1)
            for jy in (my + 1, my + 2):
                if jy <= y1 and px[jx, jy] in stone:
                    px[jx, jy] = C["m"]


@prop("prop_dwarf_statue", footprint=(12, 7))
def prop_dwarf_statue():
    W, H = 46, 64
    cx = 22
    img = canvas(W, H)
    ped = solid(W, H, lambda im: rect(im, cx - 11, 50, 23, 9, C["s"]))
    courses(ped, cx - 10, cx + 10, 51, 57, seed=5, dark_rows=2)
    paste(img, ped, 0, 0)
    slab = solid(W, H, lambda im: rect(im, cx - 12, 46, 25, 5, C["l"]))
    for x in range(cx - 11, cx + 12):
        slab.load()[x, 49] = C["i"]
    paste(img, slab, 0, 0)
    px = img.load()
    rect(img, cx - 3, 53, 7, 3, BLACK)                   # gold rune plate
    for x, c in zip(range(cx - 2, cx + 3), "GYGYG"):
        px[x, 54] = C[c]
    for x0 in (cx - 6, cx + 2):
        leg = solid(W, H, lambda im: rect(im, x0, 39, 5, 9, C["s"]))
        shade_left(leg, C["s"], C["d"])
        paste(img, leg, 0, 0)
    arm = solid(W, H, lambda im: rect(im, cx - 12, 26, 5, 15, C["s"]))
    shade_left(arm, C["s"], C["d"])
    paste(img, arm, 0, 0)
    torso = solid(W, H, lambda im: rect(im, cx - 8, 24, 17, 17, C["s"]))
    shade_left(torso, C["s"], C["d"])
    tp = torso.load()
    for x in range(cx - 7, cx + 8):
        tp[x, 36] = C["d"]
        tp[x, 37] = C["d"]
    for x in range(cx - 1, cx + 2):
        tp[x, 36] = C["l"]
        tp[x, 37] = C["i"]
    paste(img, torso, 0, 0)
    paste(img, solid(W, H, lambda im: rect(im, cx + 10, 12, 3, 36, C["i"])), 0, 0)

    def blade_shape(im):
        for i, wd in enumerate((2, 4, 5, 6, 6, 6, 6, 5, 4, 2)):
            rect(im, cx + 12, 10 + i, wd, 1, C["l"])
    blade = solid(W, H, blade_shape)
    shade_left(blade, C["l"], C["i"])
    paste(img, blade, 0, 0)
    fist = solid(W, H, lambda im: (rect(im, cx + 6, 26, 5, 7, C["s"]),
                                   rect(im, cx + 8, 30, 6, 5, C["s"])))
    paste(img, fist, 0, 0)

    def horns(im):
        for side in (-1, 1):
            for k in range(3):
                line(im, cx + side * 6, 12 + k, cx + side * 11, 5 + k, C["l"])
            rect(im, cx + side * 11 - 1, 2, 3, 5, C["l"])
    paste(img, solid(W, H, horns), 0, 0)
    head = solid(W, H, lambda im: rect(im, cx - 6, 12, 13, 10, C["s"]))
    shade_left(head, C["s"], C["d"])
    hp = head.load()
    for x in (cx - 3, cx + 3):
        hp[x, 16] = C["Z"]
    for x in list(range(cx - 4, cx - 1)) + list(range(cx + 2, cx + 5)):
        hp[x, 15] = C["l"]
    hp[cx, 17], hp[cx, 18], hp[cx - 1, 18] = C["l"], C["l"], C["i"]
    paste(img, head, 0, 0)

    def beard_shape(im):
        for y in range(19, 42):
            half = 6 if y < 32 else max(1, 6 - (y - 31) // 2)
            rect(im, cx - half, y, 2 * half + 1, 1, C["l"])
    beard = solid(W, H, beard_shape)
    bp = beard.load()
    for y in range(20, 41):
        for dx in (-3, 0, 3):
            if (y + dx) % 3 != 0 and bp[cx + dx, y] == C["l"]:
                bp[cx + dx, y] = C["i"]
    paste(img, beard, 0, 0)

    def helmet_shape(im):
        ellipse(im, cx, 12, 7, 6, C["s"])
        rect(im, 0, 14, W, H - 14, CLEAR)
        rect(im, cx - 8, 11, 17, 3, C["s"])
    helmet = solid(W, H, helmet_shape)
    hp = helmet.load()
    for x in range(cx - 7, cx + 8):
        if hp[x, 12] == C["s"]:
            hp[x, 12] = C["l"]
    shade_left(helmet, C["s"], C["d"])
    for y in range(7, 11):
        if hp[cx, y] == C["s"]:
            hp[cx, y] = C["l"]
    for x in (cx - 5, cx, cx + 5):
        hp[x, 12] = C["i"]
    paste(img, helmet, 0, 0)
    return finish(img, cx=cx)


@prop("prop_fountain", footprint=(22, 12))
def prop_fountain():
    W, H = 60, 54
    cx, cy, rx, ry = 29, 27, 22, 10
    img = canvas(W, H)

    def inside(x, y, a, b, c0):
        return ((x - cx) / (a + 0.5)) ** 2 + ((y - c0) / (b + 0.5)) ** 2 <= 1.0

    def rim_bottom(x):
        ys = [y for y in range(H) if inside(x, y, rx, ry, cy)]
        return max(ys) if ys else None

    def wall_shape(im):
        for x in range(W):
            yb = rim_bottom(x)
            if yb is not None:
                rect(im, x, cy, 1, yb + 8 - cy, C["s"])
    wall = solid(W, H, wall_shape)
    wp = wall.load()
    for x in range(W):
        yb = rim_bottom(x)
        if yb is not None:
            for y in (yb + 1, yb + 2):
                if wp[x, y] == C["s"]:
                    wp[x, y] = C["d"]
    rng = random.Random(9)
    x = cx - rx + rng.randint(0, 2)
    while x <= cx + rx:
        run = rng.randint(5, 9)
        for xx in range(x, x + run):
            yb = rim_bottom(xx)
            if yb is not None and wp[xx, yb + 4] == C["s"]:
                wp[xx, yb + 4] = C["m"]
        jx = x + run + 1
        yb = rim_bottom(jx)
        if yb is not None:
            for y in (yb + 5, yb + 6):
                if wp[jx, y] == C["s"]:
                    wp[jx, y] = C["m"]
        x += run + rng.randint(2, 4)
    paste(img, wall, 0, 0)
    rim = solid(W, H, lambda im: ellipse(im, cx, cy, rx, ry, C["l"]))
    rp = rim.load()
    for x, y in ((cx - 15, cy - 7), (cx + 9, cy - 8), (cx + 19, cy + 1),
                 (cx - 20, cy + 1), (cx - 5, cy + 8), (cx + 12, cy + 7)):
        for k in range(2):
            if rp[x + k, y] == C["l"]:
                rp[x + k, y] = C["s"]
    paste(img, rim, 0, 0)
    wr, wy = 19, 7
    water = solid(W, H, lambda im: ellipse(im, cx, cy, wr, wy, C["w"]))
    wtp = water.load()
    for x in range(W):
        ys = [y for y in range(H) if wtp[x, y] == C["w"]]
        if not ys:
            continue
        span = abs(x - cx) / wr
        depth = 2 if span < 0.5 else 1 if span < 0.85 else 0
        for k in range(depth):
            wtp[x, ys[0] + k] = C["d"]                  # far inner wall
        if wtp[x, ys[0] + depth] == C["w"]:
            wtp[x, ys[0] + depth] = C["v"]              # its shadow on the water
    for x0, y0, n in ((cx + 6, cy - 2, 4), (cx + 12, cy + 1, 3), (cx - 13, cy + 3, 3),
                      (cx - 4, cy + 4, 5), (cx + 4, cy + 5, 3)):
        for k in range(n):
            if wtp[x0 + k, y0] == C["w"]:
                wtp[x0 + k, y0] = C["W"]
    paste(img, water, 0, 0)
    for sx in (cx - 7, cx + 7):
        paste(img, solid(W, H, lambda im: rect(im, sx - 1, cy - 9, 3, 8, C["W"])), 0, 0)
    col = solid(W, H, lambda im: rect(im, cx - 2, cy - 9, 5, 12, C["s"]))
    shade_left(col, C["s"], C["d"])
    paste(img, col, 0, 0)

    def bowl_shape(im):
        ellipse(im, cx, cy - 11, 8, 2, C["l"])
        for x in range(cx - 8, cx + 9):
            ys = [y for y in range(H) if im.getpixel((x, y))[3]]
            if ys:
                rect(im, x, max(ys) + 1, 1, 2, C["s"])
    bowl = solid(W, H, bowl_shape)
    bwp = bowl.load()
    for x in range(cx - 5, cx + 6):
        if bwp[x, cy - 11] == C["l"]:
            bwp[x, cy - 11] = C["w"]
    paste(img, bowl, 0, 0)
    paste(img, solid(W, H, lambda im: ellipse(im, cx, cy - 15, 2, 2, C["W"])), 0, 0)
    px = img.load()
    for sx in (cx - 7, cx + 7):
        for x in (sx - 3, sx - 2, sx + 2, sx + 3):
            if px[x, cy - 1] == C["w"]:
                px[x, cy - 1] = C["W"]
    return finish(img, cx=cx)


@prop("prop_throne", footprint=(14, 6))
def prop_throne():
    W, H = 46, 60
    cx = 22
    img = canvas(W, H)

    def step(x0, y0, w, h):
        p = solid(W, H, lambda im: rect(im, x0, y0, w, h, C["s"]))
        pp = p.load()
        for x in range(x0 + 1, x0 + w - 1):
            pp[x, y0 + 1] = C["l"]
            pp[x, y0 + 2] = C["l"]
            pp[x, y0 + 3] = BLACK
        return p
    paste(img, step(cx - 15, 50, 31, 7), 0, 0)
    paste(img, step(cx - 12, 45, 25, 7), 0, 0)
    back = solid(W, H, lambda im: rect(im, cx - 9, 7, 19, 33, C["G"]))
    shade_left(back, C["G"], C["Y"])
    paste(img, back, 0, 0)
    panel = solid(W, H, lambda im: rect(im, cx - 6, 10, 13, 24, C["R"]))
    shade_left(panel, C["R"], C["e"])
    pp = panel.load()
    for y in range(12, 32):
        for x in range(cx - 5, cx + 6):
            stud = ((y - 12) % 4 == 0 and (x - cx) % 4 == 0) or \
                   ((y - 14) % 4 == 0 and (x - cx - 2) % 4 == 0)
            if stud and pp[x, y] == C["R"]:
                pp[x, y] = C["G"]
    paste(img, panel, 0, 0)

    def crown_shape(im):
        rect(im, cx - 5, 3, 11, 5, C["G"])
        for sx in (cx - 5, cx - 1, cx + 3):
            rect(im, sx, 0, 3, 3, C["G"])
    crown = solid(W, H, crown_shape)
    crown.load()[cx, 5] = C["R"]
    paste(img, crown, 0, 0)
    seat = solid(W, H, lambda im: rect(im, cx - 9, 31, 19, 6, C["R"]))
    sp = seat.load()
    for x in range(cx - 8, cx + 9):
        sp[x, 34] = BLACK
        sp[x, 35] = C["e"]
    paste(img, seat, 0, 0)
    apron = solid(W, H, lambda im: rect(im, cx - 9, 36, 19, 11, C["Y"]))
    ap = apron.load()
    for y in range(37, 46):
        for x in range(cx - 8, cx + 9):
            if (x - cx) % 3 == 0 or y == 37:
                ap[x, y] = C["G"]
    paste(img, apron, 0, 0)
    for x0 in (cx - 14, cx + 9):
        arm = solid(W, H, lambda im: rect(im, x0, 26, 6, 21, C["Y"]))
        amp = arm.load()
        for x in range(x0 + 1, x0 + 5):
            amp[x, 27] = C["G"]
            amp[x, 28] = C["G"]
            amp[x, 29] = BLACK
        for y in range(30, 46):
            amp[x0 + 3, y] = C["G"]
        paste(img, arm, 0, 0)
    return finish(img, cx=cx)


# ---------------------------------------------------------------------------
# on the water: gondola, rowing boat, sailing ferry (waterline, no shadow)
# ---------------------------------------------------------------------------

def foam_run(img, y, x0, x1, step=5, dash=3):
    px = img.load()
    for x in range(x0, x1 + 1):
        if (x - x0) % step < dash and 0 <= x < img.width and 0 <= y < img.height \
                and px[x, y][3] == 0:
            px[x, y] = FOAM


@prop("prop_gondola")
def prop_gondola():
    W, H = 56, 26
    img = canvas(W, H)
    x0, x1 = 3, 50
    mid, half = (x0 + x1) / 2, (x1 - x0) / 2

    def hull(im):
        for x in range(x0, x1 + 1):
            t = (x - mid) / half
            a = max(0.0, abs(t) - 0.55) / 0.45
            lift = 1.25 if t > 0 else 1.0
            top = 13 - int(round(a * a * 9 * lift))
            bot = max(18 - int(round(a ** 1.5 * 8 * lift)), top + 2)
            rect(im, x, top, 1, bot - top + 1, C["r"])
    boat = solid(W, H, hull)
    bp = boat.load()
    for x in range(W):
        ys = [y for y in range(H) if bp[x, y] == C["r"]]
        if len(ys) >= 3:
            bp[x, ys[0]] = C["G"]                      # gilded gunwale
        if len(ys) >= 4:
            bp[x, ys[1]] = C["d"]
    paste(img, boat, 0, 0)
    seat = solid(W, H, lambda im: rect(im, 21, 8, 11, 6, C["R"]))
    for x in range(22, 31):
        seat.load()[x, 11] = BLACK
        seat.load()[x, 12] = C["e"]
    paste(img, seat, 0, 0)
    ferro = solid(W, H, lambda im: rect(im, 47, 0, 4, 8, C["b"]))
    for y in (2, 4):
        ferro.load()[48, y] = BLACK
        ferro.load()[49, y] = BLACK
    paste(img, ferro, 0, 0)
    foam_run(img, 19, 12, 42)
    foam_run(img, 18, 5, 9, step=4, dash=2)
    foam_run(img, 17, 44, 48, step=4, dash=2)
    return finish(img, cx=(x0 + x1) // 2, shadow=False)


@prop("boat_row")
def boat_row():
    W, H = 46, 26
    img = canvas(W, H)
    cx, cy = 21, 10

    def h_at(x, shrink=0):
        t = (x - cx) / (19.0 - shrink)
        if abs(t) >= 1:
            return 0
        v = math.sqrt(1 - t * t) if t < 0 else 1 - t ** 2.2
        return int(round((6 - shrink) * v))

    def side(im):
        for x in range(W):
            n = h_at(x)
            if n > 0:
                rect(im, x, cy - n, 1, 2 * n + 4, C["q"])
    shell = solid(W, H, side)
    sp = shell.load()
    for x in range(W):
        n = h_at(x)
        if n > 1 and sp[x, cy + n + 2] == C["q"]:
            sp[x, cy + n + 2] = C["k"]                  # strake
    paste(img, shell, 0, 0)

    def rim(im):
        for x in range(W):
            n = h_at(x)
            if n > 0:
                rect(im, x, cy - n, 1, 2 * n + 1, C["P"])
    paste(img, solid(W, H, rim), 0, 0)

    def floor(im):
        for x in range(W):
            n = h_at(x, 2)
            if n > 0:
                rect(im, x, cy - n, 1, 2 * n + 1, C["k"])
    fl = solid(W, H, floor)
    fp = fl.load()
    for x in range(W):
        if fp[x, cy] == C["k"] and x % 2 == 0:
            fp[x, cy] = C["q"]
    oar = [(x, cy + 2 - (x - (cx - 11)) * 3 // 20) for x in range(cx - 11, cx + 10)]
    for x, y in oar:
        if fp[x, y] in (C["k"], C["q"]):
            fp[x, y] = C["O"]
    paste(img, fl, 0, 0)
    for tx in (cx - 7, cx + 5):
        n = h_at(tx, 2)
        paste(img, solid(W, H, lambda im: rect(im, tx - 1, cy - n - 1, 3, 2 * n + 3, C["P"])), 0, 0)
    for x in range(W):
        n = h_at(x)
        if n > 0:
            if x % 5 < 3:
                put(img, x, cy + n + 4, FOAM) if img.getpixel((x, cy + n + 4))[3] == 0 else None
    foam_run(img, cy + 1, 42, 44, step=3, dash=2)
    return finish(img, cx=cx, shadow=False)


@prop("boat_sail")
def boat_sail():
    W, H = 64, 88
    cx = 32
    img = canvas(W, H)

    def half(y):
        if y < 5:
            return 0
        if y < 34:
            return int(round(23 * math.sqrt((y - 4) / 30.0)))
        if y < 70:
            return 23
        return max(0, 23 - int(round(5 * ((y - 70) / 12.0) ** 2)))

    def hull(im):
        for y in range(5, 83):
            rect(im, cx - half(y), y, 2 * half(y) + 1, 1, C["P"])
        for y in range(83, 86):
            rect(im, cx - half(82), y, 2 * half(82) + 1, 1, C["q"])
    ship = solid(W, H, hull)
    spx = ship.load()
    for x in range(W):
        if spx[x, 84] == C["q"]:
            spx[x, 83] = BLACK                         # stern edge over the transom
    paste(img, ship, 0, 0)

    def deck_shape(im):
        for y in range(9, 81):
            n = half(y) - 3
            if n > 0:
                rect(im, cx - n, y, 2 * n + 1, 1, C["p"])
    deck = solid(W, H, deck_shape)
    dp = deck.load()
    for y in range(H):
        for x in range(W):
            if dp[x, y] == C["p"]:
                if (x - cx) % 5 == 2:
                    dp[x, y] = C["k"]
                elif (y * 7 + (x - cx) // 5 * 13) % 29 == 0:
                    dp[x, y] = C["k"]                  # butt joints
    paste(img, deck, 0, 0)
    hatch = solid(W, H, lambda im: rect(im, cx - 6, 58, 13, 9, C["q"]))
    for y in (60, 62, 64):
        for x in range(cx - 5, cx + 6):
            hatch.load()[x, y] = C["k"]
    paste(img, hatch, 0, 0)
    cask = solid(W, H, lambda im: rect(im, cx + 9, 68, 7, 8, C["p"]))
    for y in (70, 73):
        for x in range(cx + 10, cx + 15):
            cask.load()[x, y] = C["k"]
    paste(img, cask, 0, 0)
    paste(img, solid(W, H, lambda im: rect(im, cx - 1, 84, 3, 4, C["o"])), 0, 0)

    def sail_shape(im):
        for y in range(32, 53):
            inset = (y - 32) // 5
            rect(im, 9 + inset, y, W - 18 - 2 * inset + 1, 1, C["c"])
    sail = solid(W, H, sail_shape)
    sl = sail.load()
    for y in range(33, 52):
        for x in range(W):
            if sl[x, y] != C["c"]:
                continue
            if abs(x - cx) in (5, 6, 7, 8):
                sl[x, y] = C["R"]
            elif (x - cx) % 9 == 0 and y > 36:
                sl[x, y] = C["a"]
    for x in range(W):
        if sl[x, 51] in (C["c"], C["a"]):
            sl[x, 51] = C["A"]
        elif sl[x, 51] == C["R"]:
            sl[x, 51] = C["e"]
    paste(img, sail, 0, 0)
    yard = solid(W, H, lambda im: rect(im, 6, 29, 53, 4, C["o"]))
    for x in range(7, 58):
        yard.load()[x, 30] = C["O"]
    paste(img, yard, 0, 0)
    paste(img, solid(W, H, lambda im: ellipse(im, cx, 30, 2, 2, C["k"])), 0, 0)
    flag = solid(W, H, lambda im: rect(im, cx + 1, 0, 7, 4, C["R"]))
    paste(img, flag, 0, 0)
    for y in range(0, 7):
        put(img, cx, y, BLACK)
    px = img.load()

    def hull_edge(y, side):
        x = cx
        while 0 <= x + side < W and px[x + side, y][3] != 0:
            x += side
        return x + side

    y = 9                                               # water lapping on the hull
    for length, gap in zip((4, 3, 5, 2, 4, 3, 5, 3), (8, 11, 7, 12, 9, 10, 8, 9)):
        for s in (-1, 1):
            start = y + (0 if s < 0 else 3)
            for yy in range(start, min(start + length, 82)):
                if 27 <= yy <= 54:
                    continue                            # under the yard and sail
                x = hull_edge(yy, s)
                if 0 <= x < W and px[x, yy][3] == 0:
                    px[x, yy] = FOAM
        y += length + gap
    for s in (-1, 1):                                   # bow wave
        for k, yy in enumerate((6, 9)):
            x = hull_edge(yy, s)
            for i in range(2 + k):
                xx = x + s * (i + 1 + k)
                if 0 <= xx < W and px[xx, yy][3] == 0:
                    px[xx, yy] = FOAM
    foam_run(img, 87, cx - 14, cx + 14, step=6, dash=3)  # stern wake
    return img


# ---------------------------------------------------------------------------
# village character: scarecrow, rubble, notice board, family banners
# ---------------------------------------------------------------------------

TUFT_L = ["##...", "#y##.", "#yyy#", "#y##.", "##..."]


@prop("prop_scarecrow")
def prop_scarecrow():
    W, H = 40, 46
    cx = 19
    img = canvas(W, H)
    paste(img, solid(W, H, lambda im: rect(im, cx - 1, 14, 3, 30, C["t"])), 0, 0)
    arms = solid(W, H, lambda im: rect(im, cx - 11, 17, 23, 5, C["R"]))
    shade_left(arms, C["R"], C["e"])
    paste(img, arms, 0, 0)
    tuft = grid(TUFT_L)
    paste(img, tuft, cx - 15, 17)
    paste(img, tuft.transpose(Image.FLIP_LEFT_RIGHT), cx + 11, 17)

    def torso_shape(im):
        rect(im, cx - 5, 16, 11, 12, C["R"])
        for x in range(cx - 5, cx + 6, 2):
            put(im, x, 28, C["R"])
    torso = solid(W, H, torso_shape)
    shade_left(torso, C["R"], C["e"])
    tp = torso.load()
    for x, y in ((cx + 2, 22), (cx + 3, 22), (cx + 2, 23), (cx + 3, 23)):
        tp[x, y] = C["B"]
    for x in range(cx - 4, cx + 5):
        tp[x, 17] = C["Y"]                              # rope belt at the neck
    paste(img, torso, 0, 0)
    head = solid(W, H, lambda im: rect(im, cx - 4, 8, 9, 8, C["a"]))
    shade_left(head, C["a"], C["A"])
    hp = head.load()
    for x, y in ((cx - 2, 11), (cx + 2, 11), (cx - 2, 13), (cx, 13), (cx + 2, 13)):
        hp[x, y] = BLACK
    paste(img, head, 0, 0)

    def hat_shape(im):
        rect(im, cx - 7, 7, 15, 3, C["y"])
        rect(im, cx - 4, 1, 9, 7, C["y"])
    hat = solid(W, H, hat_shape)
    shade_left(hat, C["y"], C["Y"])
    for x in range(cx - 3, cx + 4):
        hat.load()[x, 6] = C["Y"]
    for x in range(cx - 6, cx + 7):
        hat.load()[x, 7] = BLACK
    paste(img, hat, 0, 0)

    def crow_shape(im):
        ellipse(im, cx - 8, 15, 3, 1.5, C["n"])
        ellipse(im, cx - 11, 13, 1, 1, C["n"])
        rect(im, cx - 5, 15, 3, 2, C["n"])
    crow = solid(W, H, crow_shape)
    crow.load()[cx - 11, 13] = C["b"]
    crow.load()[cx - 13, 13] = BLACK
    paste(img, crow, 0, 0)
    return finish(img, cx=cx)


@prop("prop_rubble")
def prop_rubble():
    W, H = 46, 32
    img = canvas(W, H)

    def block(x, y, w, h, top, chip=(), lean=0):
        """A broken stone: lit top face, black front edge, a mortar scar;
        `chip` knocks corners off, `lean` shears it over."""
        def shape(im):
            for i in range(h):
                rect(im, x + (i * lean) // h, y + i, w, 1, C["s"])
            for dx, dy in chip:
                put(im, x + dx + (dy * lean) // h, y + dy, CLEAR)
        p = solid(W, H, shape)
        pp = p.load()
        for yy in range(y + 1, y + top + 1):
            for xx in range(W):
                if pp[xx, yy] == C["s"]:
                    pp[xx, yy] = C["l"] if yy < y + top else BLACK
        if h - top > 4:
            for xx in range(x + 2 + lean, x + min(w - 2, 7) + lean):
                if pp[xx, y + top + 3] == C["s"]:
                    pp[xx, y + top + 3] = C["m"]
        return p

    def beam(x0, y0, x1, y1):
        def shape(im):
            for k in range(4):
                line(im, x0, y0 + k, x1, y1 + k, C["3"])
        p = solid(W, H, shape)
        pp = p.load()
        n = 0
        for y in range(H):
            for x in range(W):
                if pp[x, y] == C["3"]:
                    n += 1
                    if n % 7 == 0:
                        pp[x, y] = C["2"]
                    elif n % 23 == 0:
                        pp[x, y] = C["x"]
        return p

    paste(img, beam(8, 5, 32, 14), 0, 0)
    paste(img, block(4, 14, 13, 10, 3, chip=((0, 0), (12, 0), (0, 9))), 0, 0)
    paste(img, block(17, 7, 11, 9, 3, chip=((10, 0), (0, 0)), lean=3), 0, 0)
    paste(img, beam(22, 17, 40, 8), 0, 0)
    paste(img, block(15, 12, 15, 12, 4, chip=((14, 0), (0, 11), (14, 11))), 0, 0)
    paste(img, block(29, 16, 10, 8, 3, chip=((9, 0), (9, 7))), 0, 0)
    paste(img, block(11, 20, 6, 4, 2, chip=((0, 0),)), 0, 0)
    paste(img, block(37, 19, 6, 5, 2, chip=((5, 0),)), 0, 0)
    paste(img, block(25, 21, 5, 3, 2), 0, 0)
    return finish(img)


@prop("prop_town_board", footprint=(14, 5))
def prop_town_board():
    W, H = 46, 50
    cx = 21
    img = canvas(W, H)
    for x0 in (cx - 14, cx + 10):
        post = solid(W, H, lambda im: rect(im, x0, 8, 5, 34, C["p"]))
        for y in range(9, 41):
            post.load()[x0 + 1, y] = C["k"]
        paste(img, post, 0, 0)
    board = solid(W, H, lambda im: rect(im, cx - 15, 12, 31, 21, C["q"]))
    bp = board.load()
    for y in range(13, 32):
        for x in range(cx - 14, cx + 15):
            edge = y in (13, 31) or x in (cx - 14, cx + 14)
            if edge:
                bp[x, y] = C["P"] if y == 13 else C["p"]
            elif (x - cx) % 5 == 0:
                bp[x, y] = C["k"]
    paste(img, board, 0, 0)

    def roof_shape(im):
        for y in range(1, 12):
            half = min(18, 3 + (y - 1) * 2)
            rect(im, cx - half, y, 2 * half + 1, 1, C["z"])
    roof = solid(W, H, roof_shape)
    rp = roof.load()
    for y in range(2, 11):
        rp[cx, y] = C["E"]
        for d in (-1, 1):
            if rp[cx + d, y] == C["z"]:
                rp[cx + d, y] = (27, 2, 2, 255)
        for d in (-4, -3, -2):
            if rp[cx + d, y] == C["z"]:
                rp[cx + d, y] = (46, 8, 8, 255)
    for x in range(cx - 17, cx + 18):
        if rp[x, 10] != BLACK:
            rp[x, 10] = C["e"]
    paste(img, roof, 0, 0)
    papers = ((cx - 12, 15, 9, 10, "R"), (cx - 2, 14, 9, 8, "B"),
              (cx + 8, 16, 6, 9, "G"), (cx - 5, 23, 11, 8, "R"))
    for x, y, w, h, pin in papers:
        paper = solid(W, H, lambda im: rect(im, x, y, w, h, C["H"]))
        pp = paper.load()
        for row in range(y + 2, y + h - 2, 2):
            length = w - 4 - ((row * 3 + x) % 3)
            for xx in range(x + 2, x + 2 + max(1, length)):
                pp[xx, row] = C["A"]
        paste(img, paper, 0, 0)
        img.load()[x + w // 2, y] = C[pin]
    img.load()[cx + 3, 28] = C["R"]
    img.load()[cx + 3, 27] = C["R"]
    return finish(img, cx=cx)


FALCON = ["G...G...G", "GG.GGG.GG", ".GGGGGGG.", "..GGGGG..", "...GGG...", "..G.G.G.."]
DRAGON = ["..HHHR.", ".H...HH", ".H.....", "..HHH..", ".....H.", "HH...H.", ".HHHH.."]


def _banner(cloth, shade, trim, emblem):
    W, H = 32, 58
    cx = 15
    img = canvas(W, H)
    paste(img, solid(W, H, lambda im: rect(im, cx - 1, 3, 3, 48, C["t"])), 0, 0)
    paste(img, solid(W, H, lambda im: ellipse(im, cx, 2, 1, 1, C["G"])), 0, 0)

    def cloth_shape(im):
        rect(im, cx - 7, 7, 15, 32, C[cloth])
        for k in range(4):
            rect(im, cx - (3 - k), 38 - k, 2 * (3 - k) + 1, 1, CLEAR)
    flag = solid(W, H, cloth_shape)
    fp = flag.load()
    shade_left(flag, C[cloth], C[shade])
    for y in range(9, 38):
        for x in (cx - 5, cx + 5):
            if fp[x, y] in (C[cloth], C[shade]):
                fp[x, y] = C[trim]
    paste(img, flag, 0, 0)
    paste(img, grid(emblem), cx - len(emblem[0]) // 2, 15)
    bar = solid(W, H, lambda im: rect(im, cx - 9, 5, 19, 3, C["t"]))
    bar.load()[cx - 8, 6] = C["G"]
    bar.load()[cx + 8, 6] = C["G"]
    paste(img, bar, 0, 0)
    paste(img, solid(W, H, lambda im: rect(im, cx - 3, 49, 7, 3, C["k"])), 0, 0)
    return finish(img, cx=cx)


@prop("prop_banner_falkenrath")
def prop_banner_falkenrath():
    return _banner("R", "e", "G", FALCON)


@prop("prop_banner_drachenstein")
def prop_banner_drachenstein():
    return _banner("B", "C", "b", DRAGON)


# ---------------------------------------------------------------------------
# decor tiles: flat ground, no outline on tile edges, wrap-around drawing
# ---------------------------------------------------------------------------

def wput(img, x, y, c):
    img.load()[x % img.width, y % img.height] = c


def partition(rng, total, parts, lo, hi):
    """`parts` spacings in [lo, hi] summing to `total` (a wrap-safe rhythm)."""
    while True:
        cuts = [rng.randint(lo, hi) for _ in range(parts - 1)]
        last = total - sum(cuts)
        if lo <= last <= hi:
            start = rng.randint(0, total - 1)
            out, x = [], start
            for s in cuts + [last]:
                out.append(x % total)
                x += s
            return out


def dashes(img, rng, n, colour, length=(2, 4), avoid=(), rows=None):
    px = img.load()
    for _ in range(n):
        for _try in range(20):
            x = rng.randrange(img.width)
            y = rng.choice(rows) if rows else rng.randrange(img.height)
            ln = rng.randint(*length)
            cells = [((x + k) % img.width, y) for k in range(ln)]
            near = [((cx + dx) % img.width, (y + dy) % img.height)
                    for cx, _ in cells for dx in (-1, 0, 1) for dy in (-1, 0, 1)]
            if all(px[p] not in avoid for p in near):
                for p in cells:
                    px[p] = colour
                break


@decor("decor_plaza_stone", (64, 64), "both")
def decor_plaza_stone():
    """Flagstones in the door-step stone, laid in 8-row courses: broken joint
    runs under each course and staggered joints within it."""
    img = Image.new("RGBA", (64, 64), C["l"])
    rng = random.Random(21)
    for course in range(8):
        y = course * 8 + 7
        x = rng.randrange(64)
        done = 0
        while done < 64:
            run, gap = rng.randint(10, 18), rng.randint(1, 2)
            for k in range(run):
                wput(img, x + k, y, C["s"])
            x += run + gap
            done += run + gap
        for jx in partition(rng, 64, 5, 9, 17):
            for yy in range(y - 7, y):
                wput(img, jx, yy, C["s"])
    dashes(img, rng, 14, C["s"], (2, 3), avoid=(C["s"],))
    return img


@decor("decor_canal_edge", (64, 32), "h")
def decor_canal_edge():
    """Quay edge: coping stones (rows 0-13) level with the plaza, a black
    front edge, the sill-light coping face, the stone quay wall in the user's
    courses, a black waterline, then the wall's ground shadow on the water;
    the water itself is left clear so the real sea shows through."""
    img = canvas(64, 32)
    rng = random.Random(33)
    rect(img, 0, 0, 64, 14, C["l"])
    for jx in partition(rng, 64, 3, 17, 26):
        for y in range(0, 14):
            wput(img, jx, y, C["s"])
    dashes(img, rng, 5, C["s"], (2, 3), avoid=(C["s"],), rows=list(range(2, 12)))
    rect(img, 0, 14, 64, 1, BLACK)
    rect(img, 0, 15, 64, 1, C["i"])
    rect(img, 0, 16, 64, 10, C["s"])
    rect(img, 0, 16, 64, 2, C["d"])
    px = img.load()
    for my in (18, 21, 24):
        x = rng.randrange(64)
        done = 0
        while done < 64:
            run, gap = rng.randint(6, 12), rng.randint(2, 5)
            for k in range(run):
                wput(img, x + k, my, C["m"])
            x += run + gap
            done += run + gap
        for jx in partition(rng, 64, 4, 12, 20):
            for jy in (my + 1, my + 2):
                if jy <= 25:
                    wput(img, jx, jy, C["m"])
    for x0 in partition(rng, 64, 3, 18, 25):
        for k in range(rng.randint(2, 4)):
            if px[(x0 + k) % 64, 25] == C["s"]:
                wput(img, x0 + k, 25, C["K"])           # weed at the waterline
    rect(img, 0, 26, 64, 1, BLACK)
    rect(img, 0, 27, 64, 3, SHADOW)
    return img


@decor("decor_dock_planks", (64, 32), "both")
def decor_dock_planks():
    """Four boards of the user's plank wood with dark gaps, butt joints and
    nails; every feature wraps, so the tile runs both along a quay and down a
    pier."""
    img = Image.new("RGBA", (64, 32), C["p"])
    rng = random.Random(44)
    for b in range(4):
        y0 = b * 8
        for x in range(64):
            wput(img, x, y0 + 7, C["k"])
        for jx in partition(rng, 64, 2, 24, 40):
            for y in range(y0, y0 + 7):
                wput(img, jx, y, C["k"])
            wput(img, jx - 2, y0 + 1, C["k"])
            wput(img, jx + 2, y0 + 5, C["k"])
        dashes(img, rng, 3, C["q"], (3, 6), avoid=(C["k"],), rows=[y0 + 2, y0 + 3, y0 + 4])
    return img


@decor("decor_road_dirt", (32, 32), "both")
def decor_road_dirt():
    """Packed earth in the brown of the user's grass tile, with ruts and a few
    pebbles whose shadow falls left."""
    img = Image.new("RGBA", (32, 32), C["D"])
    rng = random.Random(55)
    dashes(img, rng, 8, C["T"], (2, 4), avoid=(C["T"], C["l"]))
    px = img.load()
    for _ in range(4):
        for _try in range(20):
            x, y = rng.randrange(32), rng.randrange(32)
            cells = [((x + dx) % 32, (y + dy) % 32) for dx in (-2, -1, 0, 1, 2) for dy in (-1, 0, 1)]
            if all(px[c] == C["D"] for c in cells):
                wput(img, x, y, C["l"])
                wput(img, x + 1, y, C["l"])
                wput(img, x - 1, y, C["T"])
                break
    return img


def _field(ripe):
    img = Image.new("RGBA", (64, 48), C["T"])
    for r in range(4):
        y0 = r * 12
        for x in range(64):
            wput(img, x, y0 + 1, C["D"])                 # ridge
            wput(img, x, y0 + 2, C["U"])                 # furrow
        if ripe:
            rng = random.Random(90 + r)
            starts = partition(rng, 64, 9, 6, 8)
            for i, sx in enumerate(starts):
                w = (starts[(i + 1) % len(starts)] - sx) % 64 or 64
                lift = rng.randint(0, 1)
                for k in range(w):
                    x = sx + k
                    if k == w - 1:                       # notch between sheaves
                        wput(img, x, y0 + 4, BLACK)
                        for y in range(y0 + 5, y0 + 11):
                            wput(img, x, y, C["Y"])
                        continue
                    edge = k in (0, w - 2)
                    top = y0 + 4 - lift + (1 if edge else 0)
                    wput(img, x, top - 1, BLACK)
                    for y in range(top, y0 + 11):
                        wput(img, x, y, C["y"] if y < y0 + 9 else C["Y"])
                    if k == w // 2:
                        wput(img, x, y0 + 7, C["Y"])
                for k in range(w):
                    wput(img, sx + k, y0 + 11, C["U"])       # sheaves' shadow on soil
        else:
            for x in range(r * 4 % 8, 64, 8):
                wput(img, x, y0 + 6, C["N"])
                wput(img, x - 1, y0 + 7, C["N"])
                wput(img, x + 1, y0 + 7, C["M"])
                wput(img, x, y0 + 7, C["N"])
                wput(img, x, y0 + 8, C["K"])
                wput(img, x + 4, y0 + 8, C["M"])
                wput(img, x + 4, y0 + 9, C["K"])
    return img


@decor("decor_field", (64, 48), "both")
def decor_field():
    """Four crop rows of ripe grain on tilled soil (the grass tile's earth)."""
    return _field(True)


@decor("decor_field_young", (64, 48), "both")
def decor_field_young():
    """The same tilled rows with young sprouts in the grass tile's greens."""
    return _field(False)


@decor("decor_scorched", (48, 48), "alone")
def decor_scorched():
    """Burn scar: charred core, ash flecks, a few embers, and a halo of the
    user's ground shadow so it darkens whatever ground it lies on."""
    img = canvas(48, 48)
    px = img.load()
    lobes = [(24, 24, 13, 11), (16, 21, 7, 6), (32, 28, 8, 6), (26, 15, 6, 5), (18, 31, 6, 4)]

    def inside(x, y, grow):
        wobble = ((x * 7 + y * 13) % 5 - 2) * 0.35
        for a, b, rx, ry in lobes:
            ex, ey = rx + grow + wobble, ry + grow + wobble
            if ex > 0.5 and ey > 0.5 and ((x - a) / ex) ** 2 + ((y - b) / ey) ** 2 <= 1:
                return True
        return False
    for y in range(48):
        for x in range(48):
            if inside(x, y, -4):
                px[x, y] = C["1"]
            elif inside(x, y, 0):
                px[x, y] = C["2"]
            elif inside(x, y, 3):
                px[x, y] = SHADOW
    rng = random.Random(77)
    for colour, n, ln in ((C["4"], 7, (2, 3)), (C["3"], 6, (2, 4))):
        for _ in range(n):
            for _try in range(30):
                x, y = rng.randrange(8, 40), rng.randrange(8, 40)
                k = rng.randint(*ln)
                if all(px[x + i, y] in (C["1"], C["2"]) for i in range(-1, k + 1)):
                    for i in range(k):
                        px[x + i, y] = colour
                    break
    for x, y in ((21, 23), (28, 26), (19, 19), (25, 30)):
        if px[x, y] in (C["1"], C["2"]):
            px[x, y] = C["x"]
            px[x + 1, y] = C["f"]
    return img


@decor("decor_carpet_red", (32, 32), "both")
def decor_carpet_red():
    """Royal runner: awning red with the lean-to maroon, gold lines inset from
    both long sides and a gold diamond per tile; side by side the maroon
    margins meet as a centre band, end to end the diamonds form a chain."""
    img = Image.new("RGBA", (32, 32), C["R"])
    px = img.load()
    for y in range(32):
        for x in (0, 1, 30, 31):
            px[x, y] = C["e"]
        px[2, y] = C["G"]
        px[29, y] = C["G"]
        for x in range(3, 29):
            d = abs(x - 15.5) + abs(y - 15.5)
            if 6.0 <= d < 7.0:
                px[x, y] = C["G"]
            elif d < 6.0:
                px[x, y] = C["e"] if d >= 2.0 else C["G"]
            elif abs(x - 15.5) + min(abs(y + 0.5), abs(y - 31.5)) < 2.0:
                px[x, y] = C["G"]
    return img


# ---------------------------------------------------------------------------
# build, checks, previews
# ---------------------------------------------------------------------------

def build():
    items = {}
    for pid, (fn, foot) in PROPS.items():
        img = fn()
        entry = {"id": pid, "kind": "prop", "w": img.width, "h": img.height}
        if foot:
            hw, depth = foot
            bottom = base_row(img) + 1 - img.height
            entry["footprint"] = [-hw, bottom - depth, 2 * hw + 1, depth]
        items[pid] = (img, entry)
    for did, (fn, size, tiles) in DECOR.items():
        img = fn()
        items[did] = (img, {"id": did, "kind": "decor", "w": img.width, "h": img.height})
    return items


FOOTPRINT_IDS = {"prop_lantern_post", "prop_town_board", "prop_brazier",
                 "prop_dwarf_statue", "prop_fountain", "prop_throne"}
WATER_PROPS = {"prop_mooring_pole", "prop_gondola", "boat_row", "boat_sail"}


def tile(img, nx, ny):
    out = canvas(img.width * nx, img.height * ny)
    for j in range(ny):
        for i in range(nx):
            out.paste(img, (i * img.width, j * img.height))
    return out


def _coldiff(img, xa, xb):
    return sum(img.getpixel((xa, y)) != img.getpixel((xb, y)) for y in range(img.height))


def _rowdiff(img, ya, yb):
    return sum(img.getpixel((x, ya)) != img.getpixel((x, yb)) for x in range(img.width))


def seam_report(img, axis):
    """Differences across the wrap seam against the busiest interior pair."""
    if axis == "h":
        inner = [_coldiff(img, x, x + 1) for x in range(img.width - 1)]
        seam = _coldiff(img, img.width - 1, 0)
    else:
        inner = [_rowdiff(img, y, y + 1) for y in range(img.height - 1)]
        seam = _rowdiff(img, img.height - 1, 0)
    return seam, max(inner), sum(inner) / len(inner)


def check(items):
    report = []
    for key, (img, entry) in items.items():
        px = img.load()
        alphas = {px[x, y][3] for y in range(img.height) for x in range(img.width)}
        assert alphas <= {0, 147, 255}, (key, alphas)
        for y in range(img.height):
            for x in range(img.width):
                c = px[x, y]
                assert c[3] != 147 or c == SHADOW, (key, "translucent non-shadow", x, y, c)
        if entry["kind"] == "prop":
            assert (key in FOOTPRINT_IDS) == ("footprint" in entry), key
            W, H = img.size
            for y in range(H):
                for x in range(W):
                    c = px[x, y]
                    if c[3] != 255 or c == BLACK or c == FOAM:
                        continue
                    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                        edge = not (0 <= nx < W and 0 <= ny < H)
                        assert edge is False and px[nx, ny][3] == 255, \
                            (key, "unoutlined pixel", x, y, c)
            if key in WATER_PROPS:
                assert 147 not in alphas, (key, "ground shadow on water prop")
            else:
                assert 147 in alphas, (key, "no ground shadow")
            assert BLACK in set(img.getdata()), key
        else:
            fn, size, tiles = DECOR[key]
            assert img.size == size, (key, img.size, size)
            big = tile(img, 3, 3)
            first = big.crop((0, 0, img.width, img.height))
            mid = big.crop((img.width, img.height, 2 * img.width, 2 * img.height))
            assert list(first.getdata()) == list(mid.getdata()), key
            axes = {"both": "hv", "h": "h", "v": "v", "alone": ""}[tiles]
            for ax in axes:
                seam, worst, mean = seam_report(img, ax)
                assert seam <= worst, (key, ax, "seam", seam, "interior max", worst)
                report.append("%-20s %s-seam diff %3d (interior max %3d, mean %.1f)"
                              % (key, ax, seam, worst, mean))
            if tiles == "alone":
                box = img.getbbox()
                assert box[0] > 0 and box[1] > 0 and box[2] < img.width and box[3] < img.height, key
    return report


def up(img, s):
    return img.resize((img.width * s, img.height * s), Image.NEAREST)


def label_sheet(entries, scale, cols, bg, pad=10, lab=14):
    cw = max(im.width for _, im in entries) * scale + pad
    ch = max(im.height for _, im in entries) * scale + pad + lab
    rows = (len(entries) + cols - 1) // cols
    out = Image.new("RGBA", (cols * cw + pad, rows * ch + pad), bg)
    d = ImageDraw.Draw(out)
    for i, (name, im) in enumerate(entries):
        u = up(im, scale)
        x = pad + (i % cols) * cw
        y = pad + (i // cols) * ch
        out.alpha_composite(u, (x, y + ch - pad - lab - u.height))
        d.text((x, y + ch - lab - 2), name, fill=(255, 255, 255))
    return out


def user_barrel_crop():
    sheet = Image.open(os.path.abspath(V.SHEET)).convert("RGBA")
    return sheet.crop((70, 136, 93, 163))


def player_crop():
    sheet = Image.open(os.path.abspath(V.SHEET)).convert("RGBA")
    return sheet.crop((432, 138, 445, 158))


def on(bg, img):
    out = Image.new("RGBA", img.size, bg)
    out.alpha_composite(img)
    return out


def previews(items, out):
    os.makedirs(out, exist_ok=True)
    props = [(k, im) for k, (im, e) in items.items() if e["kind"] == "prop"]
    entries = [("USER barrel (sheet)", user_barrel_crop()), ("player", player_crop())] + props
    label_sheet(entries, 3, 7, GROUND).convert("RGB").save(os.path.join(out, "props_all3.png"))
    for name, fn in PREVIEWS:
        fn(items).convert("RGB").save(os.path.join(out, name))


PREVIEWS = []


def preview(name):
    def deco(fn):
        PREVIEWS.append((name, fn))
        return fn
    return deco


def place(dst, img, x, y):
    """Props: bottom-centre on (x, y), as TownBuilder places them."""
    dst.alpha_composite(img, (x - img.width // 2, y - img.height))


def decor_at(dst, img, x, y, nx=1, ny=1):
    """Decor: the first tile centred on (x, y), repeats right and down."""
    for j in range(ny):
        for i in range(nx):
            dst.alpha_composite(img, (x + i * img.width - img.width // 2,
                                      y + j * img.height - img.height // 2))


def valley_house(name):
    return Image.open(os.path.join(OUT_DIR, name)).convert("RGBA")


@preview("props_town_square3.png")
def preview_square(items):
    S = {k: im for k, (im, e) in items.items()}
    out = Image.new("RGBA", (400, 400), GROUND)
    decor_at(out, S["decor_road_dirt"], 184, 376, 2, 1)
    decor_at(out, S["decor_plaza_stone"], 136, 262, 3, 2)
    for img, x in ((valley_house("house_wood_a.png"), 112), (valley_house("inn.png"), 200),
                   (V.reference(), 300)):
        place(out, img, x, 232)
    things = [("prop_town_board", 132, 266), ("prop_lantern_post", 112, 302),
              ("prop_lantern_post", 288, 302), ("prop_fountain", 200, 326),
              ("prop_barrel", 258, 262), ("prop_barrel", 272, 268),
              ("prop_crates", 280, 254), ("prop_cart", 252, 352),
              ("prop_brazier", 146, 350), ("player", 208, 356)]
    for key, x, y in sorted(things, key=lambda t: t[2]):
        place(out, player_crop() if key == "player" else S[key], x, y)
    return up(out, 3)


@preview("props_tiling3.png")
def preview_tiling(items):
    ents = [(did + " 3x3", on(GROUND, tile(items[did][0], 3, 3))) for did in DECOR]
    ents.append(("dock 1x6 on sea", on(SEA, tile(items["decor_dock_planks"][0], 1, 6))))
    ents.append(("carpet 1x6", on(C["l"], tile(items["decor_carpet_red"][0], 1, 6))))
    ents.append(("carpet 2x6", on(C["l"], tile(items["decor_carpet_red"][0], 2, 6))))
    return label_sheet(ents, 3, 4, (34, 34, 34, 255))


@preview("props_seams6.png")
def preview_seams(items):
    ents = []
    for did in DECOR:
        img = items[did][0]
        big = on(SEA if did == "decor_canal_edge" else GROUND, tile(img, 3, 3))
        w, h = img.size
        ents.append((did, big.crop((w - 16, h - 16, w + 16, h + 16))))
    return label_sheet(ents, 6, 4, (34, 34, 34, 255))


@preview("props_harbour3.png")
def preview_harbour(items):
    S = {k: im for k, (im, e) in items.items()}
    out = Image.new("RGBA", (430, 330), SEA)
    rect(out, 300, 0, 130, 330, SEA_VELMARE)
    decor_at(out, S["decor_plaza_stone"], 32, 0, 7, 1)
    decor_at(out, S["decor_canal_edge"], 32, 32, 7, 1)
    decor_at(out, S["decor_dock_planks"], 32, 64, 4, 1)
    decor_at(out, S["decor_dock_planks"], 160, 96, 1, 5)
    things = [("prop_mooring_pole", 122, 150), ("prop_mooring_pole", 198, 150),
              ("prop_mooring_pole", 122, 230), ("prop_mooring_pole", 198, 230),
              ("boat_row", 84, 176), ("boat_sail", 256, 310), ("prop_gondola", 60, 262),
              ("prop_gondola", 364, 112), ("prop_mooring_pole", 406, 100),
              ("prop_barrel", 60, 72), ("prop_crates", 90, 70), ("prop_net", 230, 76)]
    for key, x, y in sorted(things, key=lambda t: t[2]):
        place(out, S[key], x, y)
    return up(out, 3)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="write contact sheets here (no art)")
    ap.add_argument("--out", default=OUT_DIR, help="PNGs + manifest directory")
    args = ap.parse_args()
    items = build()
    for e in (e for _, e in items.values()):
        print("  %-26s %-5s %3dx%-3d %s" % (e["id"], e["kind"], e["w"], e["h"],
                                            e.get("footprint", "")))
    if args.preview:
        previews(items, args.preview)
        print("previews ->", args.preview)
    report = check(items)
    print("\n".join(report))
    print("checks passed")
    if args.preview:
        return
    os.makedirs(args.out, exist_ok=True)
    entries = []
    for key, (img, entry) in items.items():
        img.save(os.path.join(args.out, key + ".png"))
        entries.append(entry)
    # Like gen_valley_town.py: the game-art run keeps its manifest beside the tools.
    manifest_path = os.path.join(HERE if os.path.abspath(args.out) == os.path.abspath(OUT_DIR) else args.out,
                                 MANIFEST_NAME)
    with open(manifest_path, "w") as fh:
        json.dump(entries, fh, indent=1)
    print("wrote", len(entries), "PNGs to", args.out, "and", manifest_path)


if __name__ == "__main__":
    main()
