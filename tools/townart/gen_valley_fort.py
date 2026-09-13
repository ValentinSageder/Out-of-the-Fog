"""Fortifications in the user's "forgotten Valley" style.

Curtain walls, corner tower, gatehouse, keep and watchtower, drawn with the
rules valleystyle measured off art/House in the forgotten Valley.png:
  - pure black 1 px silhouette outline; flat colour fields, no dithering
  - faces toward the camera are the user's grey STONE in 3-row courses of
    broken MORTAR runs with short 2-row joints; the two rows under anything
    that overhangs (eave, walk lip, tower head) are STONE_DARK
  - surfaces facing up use the two light greys the user gave horizontal
    surfaces: the door step's #7e7e8f for small tops (merlons, crenel sills,
    voussoirs) and the window sill's #676769 for broad ones (wall-walks,
    tower platforms), both flecked with STONE like the step
  - shade falls to the left, as the ridge's shade strip and the step's ground
    shadow do on the house; the only translucent colour is the user's ground
    shadow #1a1c1d at alpha 147
  - roofs are the user's roof form (ridge toward the camera, flat planes, the
    ridge bar with its shade strip on the left, gable under the eave chevron,
    the facade-top chevron with its 2-row cast shadow)

Walls are tiles: fort_wall_h repeats every 32 px left-right, fort_wall_v every
32 px top-bottom. Every tile feature has a period dividing 32 and the outline
pass wraps across the seams, so neighbours join without a line.

    python3 tools/townart/gen_valley_fort.py --preview DIR   # contact sheets only
    python3 tools/townart/gen_valley_fort.py --out DIR       # PNGs + manifest into DIR
    python3 tools/townart/gen_valley_fort.py                 # PNGs + manifest into art/Towns/valley
"""

from __future__ import annotations

import argparse
import json
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from PIL import Image, ImageDraw  # noqa: E402

import valleystyle as V  # noqa: E402
from gen_valley_town import burnt  # noqa: E402

OUT_DIR = os.path.abspath(os.path.join(HERE, "..", "..", "art", "Towns", "valley"))
MANIFEST = "manifest_valley_fort.json"
TILE = 32
GRASS = (64, 77, 38, 255)

K, CLEAR = V.BLACK, V.CLEAR
STONE, MORTAR, SHADE, SILL = V.STONE, V.MORTAR, V.STONE_DARK, V.SILL_LIGHT
PALE = (0x7E, 0x7E, 0x8F, 255)        # the user's door step / chimney stone
VOID = (0x09, 0x09, 0x09, 255)        # the user's chimney mouth
GROUND = (0x1A, 0x1C, 0x1D, 147)      # the user's ground shadow
M = V.MAROON

MERLON_W, CRENEL_W = 10, 6            # period 16 divides the 32 px tile


# ---------------------------------------------------------------------------
# Pixel grid
# ---------------------------------------------------------------------------

class Grid:
    """RGBA pixel grid. wrap_x / wrap_y make it a torus on that axis, so tile
    patterns and the outline pass run straight across the seams."""

    def __init__(self, w, h, wrap_x=False, wrap_y=False):
        self.w, self.h, self.wx, self.wy = w, h, wrap_x, wrap_y
        self.px = [[CLEAR] * w for _ in range(h)]

    def _xy(self, x, y):
        return (x % self.w if self.wx else x), (y % self.h if self.wy else y)

    def get(self, x, y):
        x, y = self._xy(x, y)
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return CLEAR

    def put(self, x, y, c):
        x, y = self._xy(x, y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, c)

    def hline(self, x0, x1, y, c):
        self.rect(x0, y, x1, y, c)

    def vline(self, x, y0, y1, c):
        self.rect(x, y0, x, y1, c)

    def outline(self):
        """Black on every opaque pixel that touches a fully clear one (or the
        canvas edge on a non-wrapping axis) — the user's silhouette line."""
        snap = [row[:] for row in self.px]
        for y in range(self.h):
            for x in range(self.w):
                if snap[y][x][3] != 255:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = self._xy(x + dx, y + dy)
                    if not (0 <= nx < self.w and 0 <= ny < self.h) or snap[ny][nx][3] == 0:
                        self.px[y][x] = K
                        break

    def shadow(self, x0, x1, y):
        """Ground shadow on clear pixels only (never over the structure)."""
        for x in range(x0, x1 + 1):
            if self.get(x, y)[3] == 0:
                self.put(x, y, GROUND)

    def stamp(self, part, ox, oy):
        """Paint a part lifted off the user's sheet (valleystyle.part). Like
        valleystyle._paint it refuses parts that do not fit; translucent
        pixels may only land on clear ones so no new colour is mixed."""
        cells = [(ox + dx, oy + dy, c) for (dx, dy), c in part.items()]
        assert all(0 <= x < self.w and 0 <= y < self.h for x, y, _ in cells), "part off canvas"
        for x, y, c in cells:
            assert c[3] == 255 or self.get(x, y)[3] == 0, "translucent part pixel over paint"
            self.put(x, y, c)

    def image(self):
        img = Image.new("RGBA", (self.w, self.h))
        img.putdata([c for row in self.px for c in row])
        return img


# ---------------------------------------------------------------------------
# The user's surfaces
# ---------------------------------------------------------------------------

def _runs(rng, span, lo, hi, gap_lo, gap_hi, lead, wrap):
    """Offsets in [0, span) covered by broken runs lo..hi long with gaps
    gap_lo..gap_hi. Open rows start within `lead` of the left edge and are
    clipped at the right (as on the house); wrapping rows go exactly once
    round a circle of `span`, so the row repeats without a seam."""
    out = set()
    if not wrap:
        x = rng.randint(0, lead)
        while x < span:
            run = rng.randint(lo, hi)
            out.update(range(x, min(span, x + run)))
            x += run + rng.randint(gap_lo, gap_hi)
        return out
    start, x = rng.randrange(span), 0
    while x < span - gap_lo:
        run = min(rng.randint(lo, hi), span - gap_lo - x)
        if run < min(lo, 3):
            break
        out.update((start + x + i) % span for i in range(run))
        x += run + rng.randint(gap_lo, gap_hi)
    return out


def masonry(rng, width, rows, wrap=False):
    """Mortar of the user's stone facade as {(col, row)} under a black line:
    a mortar row every 3rd row starting at row 1 (b0 + 2 on the house), runs
    of 7-14 px with 2-7 px gaps, and one 2-row joint per ~17 px of width."""
    mortar = set()
    for my in range(1, rows, 3):
        mortar.update((x, my) for x in _runs(rng, width, 7, 14, 2, 7, 4, wrap))
        for _ in range(max(1, round(width / 17))):
            jx = rng.randrange(width)
            mortar.update({(jx, my + 1), (jx, my + 2)})
    return {(x, y) for x, y in mortar if y < rows}


def dashes(rng, width, rows, wrap=False):
    """STONE flecks of the user's step stone as {(col, row)}: one or two
    short runs per row."""
    out = set()
    for r in range(rows):
        out.update((x, r) for x in _runs(rng, width, 1, 7, 5, 11, 6, wrap))
    return out


def paint_face(g, x0, x1, line, last, mortar, shadow=2, period=None, only=None):
    """Stone face over columns x0..x1, rows line+1..last (the black line at
    `line` is the caller's). The first `shadow` rows are the overhang's cast
    shadow; `only` restricts painting to pixels currently of those colours."""
    for y in range(line + 1, last + 1):
        r = y - line - 1
        for x in range(x0, x1 + 1):
            if only is not None and g.get(x, y) not in only:
                continue
            i = (x - x0) % period if period else x - x0
            c = MORTAR if (i, r) in mortar else (SHADE if r < shadow else STONE)
            g.put(x, y, c)


def paint_top(g, x0, x1, y0, y1, fleck, base=SILL, period=None, period_y=None):
    """An upward-facing stone surface: flat `base` flecked with STONE."""
    for y in range(y0, y1 + 1):
        r = (y - y0) % period_y if period_y else y - y0
        for x in range(x0, x1 + 1):
            i = (x - x0) % period if period else x - x0
            g.put(x, y, STONE if (i, r) in fleck else base)


def merlon_spans(x0, x1, mw=MERLON_W, cw=CRENEL_W):
    """Merlon column spans across x0..x1, symmetric, merlons at both corners."""
    width = x1 - x0 + 1
    n = max(2, round((width + cw) / (mw + cw)))
    widths = [mw if k % 2 == 0 else cw for k in range(2 * n - 1)]
    extra = width - sum(widths)
    widths[0] += extra // 2
    widths[-1] += extra // 2
    if extra % 2:
        widths[len(widths) // 2] += 1
    spans, x = [], x0
    for k, w in enumerate(widths):
        if k % 2 == 0:
            spans.append((x, x + w - 1))
        x += w
    return spans


def parapet(g, x0, x1, top, bottom, rng):
    """Crenellated parapet seen from the front over columns x0..x1: merlons
    rise from `top`, crenel sills 5 rows lower; merlon tops and sills are
    step stone; the face runs down to `bottom` (exclusive)."""
    spans = merlon_spans(x0, x1)
    mortar = masonry(rng, x1 - x0 + 1, bottom - top - 3)
    cren = top + 5
    for x in range(x0, x1 + 1):
        merlon = any(a <= x <= b for a, b in spans)
        edge = any(x in (a, b) for a, b in spans)
        for y in range(top, bottom):
            if merlon:
                c = K if y == top else PALE if y <= top + 2 else STONE
                if edge and y <= cren + 2:
                    c = K
            elif y < cren:
                continue
            else:
                c = K if y == cren else PALE if y <= cren + 2 else STONE
            if c == STONE and (x - x0, y - top - 3) in mortar:
                c = MORTAR
            g.put(x, y, c)


def slit(g, xl, top, h=11, core=1, cross=True, sill=True):
    """Arrow slit: black frame round a VOID core `core` px wide, a cross arm a
    third of the way down, and the user's window sill under it."""
    xr = xl + core - 1
    g.rect(xl - 1, top, xr + 1, top + h - 1, K)
    g.rect(xl, top + 1, xr, top + h - 2, VOID)
    if cross:
        ay = top + h // 3
        g.rect(xl - 3, ay - 1, xr + 3, ay + 1, K)
        g.hline(xl - 2, xr + 2, ay, VOID)
        g.rect(xl, ay - 1, xr, ay + 1, VOID)
    if sill:
        g.hline(xl - 1, xr + 1, top + h, SILL)
        g.hline(xl - 1, xr + 1, top + h + 1, SHADE)


def ledge(g, x0, x1, y):
    """String course in the user's window-sill idiom."""
    g.hline(x0, x1, y, SILL)
    g.hline(x0, x1, y + 1, SHADE)


# ---------------------------------------------------------------------------
# The user's roof, at any size
# ---------------------------------------------------------------------------

def gable_roof(g, cx, y0, fhw, ridge, P=M):
    """valleystyle.building's roof with a free ridge length (building() fixes
    it at 48 rows, far too deep for a tower): the roof overhangs a facade of
    half-width fhw by 5 px, planes meet at the ridge bar, the ridge ends over
    the gable, and the facade top is the stepped chevron. Returns the apex
    row b0 and the facade-top row for every facade column."""
    hw = fhw + V.OVERHANG
    full = next(y for y in range(2, 10 * hw) if V._half(y, hw) >= hw)
    ya = full + ridge
    r = 2
    while V._eave(r) < hw - 1:
        r += 1
    b0 = ya + r
    left_steps = [int(k * 14.5 + 0.5) for k in range(1, 60)]
    right_steps = [15 * k for k in range(1, 60)]

    def boundary(dx):
        steps = left_steps if dx < 0 else right_steps
        return b0 + sum(1 for t in steps if t <= fhw and abs(dx) >= t)

    for y in range(b0 + 4):
        for x in range(cx - hw, cx + hw + 1):
            dx = x - cx
            a = abs(dx)
            by = boundary(dx)
            c = None
            if y < ya + 2:
                if a <= V._half(y, hw):
                    c = P["roof"]
            else:
                rr = y - ya
                outer = V._eave(rr)
                prev = V._eave(rr - 1) if rr >= 3 else outer - 1
                if a <= V._half(y, hw) and a > outer and y < by:
                    c = P["roof"]
                elif prev < a <= outer and a <= hw and y <= by:
                    c = K
                elif a <= outer and y < by:
                    band = outer - a
                    if dx > 0 and band <= 6:
                        c = P["gable_shade"]
                    elif dx < 0 and rr <= 5 and band <= 3:
                        c = P["gable_shade"]
                    else:
                        c = P["gable"]
                elif y == by and a <= hw - 1:
                    c = K
            if c:
                g.put(x, y0 + y, c)
    for y in range(0, ya + 5):
        if y == 0:
            g.hline(cx - 2, cx + 2, y0, K)
        elif y <= ya + 3:
            g.put(cx - 2, y0 + y, K if y == 1 else P["deep"])
            g.put(cx + 2, y0 + y, K if y == 1 else P["deep"])
            fill = P["ridge"] if y < ya else (P["roof"] if y == ya else P["fascia"])
            g.hline(cx - 1, cx + 1, y0 + y, fill)
        else:
            g.hline(cx - 2, cx + 2, y0 + y, P["deep"])
    for y in range(3, b0 + 4):
        for d in (-5, -4, -3):
            if g.get(cx + d, y0 + y) == P["roof"]:
                g.put(cx + d, y0 + y, P["roof_shade"])
    return y0 + b0, {x: y0 + boundary(x - cx) for x in range(cx - fhw, cx + fhw + 1)}


def roofed_face(g, cx, fhw, b0, tops, bottom, rng):
    """The facade under gable_roof exactly as building() lays it: black sides
    and foot, stone with mortar rows at b0 + 2 + 3k (7-14 px runs, 2-7 px
    gaps, facade_w // 17 two-row joints), STONE_DARK two rows under the
    chevron."""
    facade_w = 2 * fhw + 1
    mortar = set()
    for my in range(b0 + 2, bottom, 3):
        x = cx - fhw + 1 + rng.randint(0, 4)
        while x < cx + fhw:
            run = rng.randint(7, 14)
            mortar.update((xx, my) for xx in range(x, min(cx + fhw, x + run)))
            x += run + rng.randint(2, 7)
        for _ in range(max(1, facade_w // 17)):
            jx = rng.randint(cx - fhw + 1, cx + fhw - 1)
            mortar.update({(jx, my + 1), (jx, my + 2)})
    for x in range(cx - fhw, cx + fhw + 1):
        by = tops[x]
        for y in range(by + 1, bottom + 1):
            if abs(x - cx) == fhw or y == bottom:
                c = K
            elif (x, y) in mortar:
                c = MORTAR
            else:
                c = SHADE if y <= by + 2 else STONE
            g.put(x, y, c)


# ---------------------------------------------------------------------------
# Curtain walls (tiles)
# ---------------------------------------------------------------------------

WALL_H = dict(w=TILE, h=64, crenel=5, crease=13, edge=24, base=62, depth=14)
WALL_V = dict(w=TILE, h=TILE)


def wall_h(tiles=1, seed=611):
    """Horizontal curtain wall, 32 px tile: far parapet with merlons along the
    top edge, the wall-walk, the lip's 2-row cast shadow, the stone face and a
    1-row ground shadow at the foot."""
    T = WALL_H
    W, H = TILE * tiles, T["h"]
    crease, edge, base = T["crease"], T["edge"], T["base"]
    g = Grid(W, H, wrap_x=True)
    rng = random.Random(seed)
    par = masonry(rng, TILE, crease - 3, wrap=True)
    walk = dashes(rng, TILE, edge - crease - 1, wrap=True)
    face = masonry(rng, TILE, base - edge - 1, wrap=True)
    for x in range(W):
        p = x % 16
        merlon = 3 <= p <= 12
        for y in range(0, crease):
            if merlon:
                c = K if y == 0 else PALE if y <= 2 else STONE
                if p in (3, 12) and y <= T["crenel"] + 2:
                    c = K
            elif y < T["crenel"]:
                continue
            else:
                c = K if y == T["crenel"] else PALE if y <= T["crenel"] + 2 else STONE
            if c == STONE and (x % TILE, y - 3) in par:
                c = MORTAR
            g.put(x, y, c)
    g.hline(0, W - 1, crease, K)
    paint_top(g, 0, W - 1, crease + 1, edge - 1, walk, period=TILE)
    g.hline(0, W - 1, edge, K)
    paint_face(g, 0, W - 1, edge, base - 1, face, shadow=2, period=TILE)
    g.hline(0, W - 1, base, K)
    g.outline()
    for y in range(base + 1, H):
        g.shadow(0, W - 1, y)
    return g.image()


def wall_v(tiles=1, seed=612):
    """Vertical curtain wall, 32 px tile seen from above: two parapets whose
    merlons show their top and, below it, their south face (5 rows, the same
    height as the merlons of fort_wall_h); the walk between with the right
    parapet's shade on it."""
    W, H = WALL_V["w"], TILE * tiles
    g = Grid(W, H, wrap_y=True)
    rng = random.Random(seed)
    paint_top(g, 8, 23, 0, H - 1, dashes(rng, 16, TILE, wrap=True), period=16, period_y=TILE)
    for y in range(H):
        p = (y + 4) % 16
        for x0, x1 in ((0, 6), (25, 31)):
            for x in range(x0, x1 + 1):
                if p in (0, 12):
                    c = K
                elif p <= 6 or p >= 13:
                    c = PALE
                else:
                    c = STONE
                g.put(x, y, c)
        g.put(7, y, K)
        g.put(24, y, K)
        for x in (22, 23):
            g.put(x, y, SHADE)
        if 1 <= p <= 12:
            for x in (20, 21):
                g.put(x, y, SHADE)
    g.outline()
    return g.image()


# ---------------------------------------------------------------------------
# Towers
# ---------------------------------------------------------------------------

def tower_head(g, x0, x1, top, head_line, head_bottom, rng, side=4):
    """Crenellated head seen by the 3/4 camera over columns x0..x1: far
    parapet against the sky, the platform floor (broad top: sill grey) with
    the right parapet's shade on it, side parapet tops, and near merlons
    standing on the head's front face."""
    crease = top + 9
    parapet(g, x0, x1, top, crease, rng)
    g.hline(x0, x1, crease, K)
    floor = dashes(rng, x1 - x0 + 1, head_line - crease)
    for y in range(crease + 1, head_line):
        for x in range(x0, x1 + 1):
            if x < x0 + side or x > x1 - side:
                c = PALE
            elif x in (x0 + side, x1 - side):
                c = K
            elif x >= x1 - side - 2:
                c = SHADE
            else:
                c = STONE if (x - x0, y - crease) in floor else SILL
            g.put(x, y, c)
    parapet(g, x0, x1, head_line - 7, head_bottom, rng)
    g.hline(x0, x1, head_bottom, K)


def shaft(g, x0, x1, line, base, rng, shadow=2):
    mortar = masonry(rng, x1 - x0 - 1, base - line - 1)
    paint_face(g, x0 + 1, x1 - 1, line, base - 1, mortar, shadow=shadow)
    g.vline(x0, line, base, K)
    g.vline(x1, line, base, K)
    g.hline(x0, x1, base, K)


def base_shadow(g, x0, x1, base):
    """The user's step shadow scaled to a tower foot: longer on the left."""
    g.shadow(x0 - 3, x1 - 6, base + 1)
    g.shadow(x0 - 2, x0 + (x1 - x0) // 3, base + 2)


TOWER = dict(w=47, h=138, fhw=18, ridge=10, base=134, depth=18)


def fort_tower(seed=621):
    """Corner tower: a stout square shaft under a steep cap in the user's roof
    form, with arrow slits and a sill-idiom string course."""
    T = TOWER
    g = Grid(T["w"], T["h"])
    rng = random.Random(seed)
    cx, fhw, base = T["fhw"] + V.OVERHANG, T["fhw"], T["base"]
    b0, tops = gable_roof(g, cx, 0, fhw, T["ridge"])
    roofed_face(g, cx, fhw, b0, tops, base, rng)
    slit(g, cx, b0 + 13, h=14)
    ledge(g, cx - fhw + 1, cx + fhw - 1, b0 + 40)
    slit(g, cx - 9, b0 + 50, h=12)
    slit(g, cx + 9, b0 + 50, h=12)
    g.outline()
    base_shadow(g, cx - fhw, cx + fhw, base)
    return g.image()


# ---------------------------------------------------------------------------
# Gatehouse
# ---------------------------------------------------------------------------

GATE = dict(w=140, h=124, base=120, towers=((2, 43), (96, 137)), shafts=((5, 40), (99, 134)),
            block=(36, 103), block_top=24, open=(57, 82), arch_top=74, floor=9, depth=18)


def arch_mask(xl, xr, top, base):
    """Pixels of a round-headed opening columns xl..xr, rows top..base-1."""
    cxl = (xl + xr) / 2
    rad = (xr - xl + 1) / 2
    pts = set()
    for y in range(top, base):
        dy = (top + rad) - y - 0.5
        for x in range(xl, xr + 1):
            dx = x - cxl
            if dy <= 0 or dx * dx + dy * dy <= rad * rad:
                pts.add((x, y))
    return pts


def grow(mask, d):
    """Round dilation, so rings follow round arches instead of chamfering."""
    disc = [(ox, oy) for ox in range(-d, d + 1) for oy in range(-d, d + 1) if ox * ox + oy * oy <= d * d + d]
    return {(x + ox, y + oy) for x, y in mask for ox, oy in disc}


def fort_gate(seed=631):
    """Gatehouse: two crenellated towers flank a raised stretch of wall with a
    round arch of step-stone voussoirs. Inside, the portcullis hangs raised
    in the dark vault and the road runs through: the floor lies in the user's
    ground shadow and the far end of the passage shows the ground beyond."""
    G = GATE
    W, H, base = G["w"], G["h"], G["base"]
    g = Grid(W, H)
    rng = random.Random(seed)
    c0, c1 = G["block"]
    top = G["block_top"]
    crease, edge = top + 13, top + 22
    parapet(g, c0, c1, top, crease, rng)
    g.hline(c0, c1, crease, K)
    paint_top(g, c0, c1, crease + 1, edge - 1, dashes(rng, c1 - c0 + 1, edge - crease - 1))
    g.hline(c0, c1, edge, K)
    paint_face(g, c0, c1, edge, base - 1, masonry(rng, c1 - c0 + 1, base - edge - 1), shadow=2)
    g.hline(c0, c1, base, K)
    ox0, ox1 = G["open"]
    at = G["arch_top"]
    ledge(g, c0 + 1, c1 - 1, at - 9)
    hole = arch_mask(ox0, ox1, at, base)
    inner = grow(hole, 1)
    for x, y in grow(hole, 5) - hole:          # black frame both sides of the ring
        if y < base:
            g.put(x, y, K)
    vd = dashes(rng, W, H)
    for x, y in grow(hole, 4) - inner:
        if y < base:
            g.put(x, y, STONE if (x, y) in vd else PALE)
    for x, y in hole:
        g.put(x, y, VOID)
    for x in range(ox0, ox1 + 1):              # raised portcullis
        for y in range(at, at + 12):
            if (x, y) not in hole:
                continue
            if (x - ox0) % 4 == 1:
                g.put(x, y, M["ridge"])
            elif (y - at) % 5 == 3 and y <= at + 8:
                g.put(x, y, M["roof"])
    for (hx0, hx1), (sx0, sx1) in zip(G["towers"], G["shafts"]):
        tower_head(g, hx0, hx1, 0, 22, 34, rng)
        shaft(g, sx0, sx1, 34, base, rng)
        mid = (sx0 + sx1) // 2
        slit(g, mid, 48, h=13)
        ledge(g, sx0 + 1, sx1 - 1, 72)
        slit(g, mid - 8, 84, h=11, cross=False)
        slit(g, mid + 9, 84, h=11, cross=False)
    g.outline()
    # the road through: shadowed floor, and the far opening onto the ground
    fl = G["floor"]
    far = arch_mask(ox0 + 3, ox1 - 3, at + 15, base - fl)
    for x, y in hole:
        if y >= base - fl:
            g.put(x, y, GROUND)
        elif (x, y) in far:
            g.put(x, y, CLEAR)
    for x, y in hole:
        if g.get(x, y) == VOID and any(g.get(x + dx, y + dy)[3] != 255
                                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            g.put(x, y, K)
    g.hline(ox0, ox1, base, GROUND)
    for sx0, sx1 in G["shafts"]:
        base_shadow(g, sx0, sx1, base)
    return g.image()


# ---------------------------------------------------------------------------
# Keep
# ---------------------------------------------------------------------------

KEEP = dict(w=152, h=204, base=198, block=(16, 135), head_top=30, depth=28)
EMBLEM = ["p.pp.p", "pppppp", ".pppp.", ".pppp.", ".p..p.", ".p..p."]


def banner(g, x0, x1, top, bottom):
    """Hanging banner in the user's gable reds: flat field, the shade band on
    the right (as under the house's right eave), swallowtail, black edge, a
    step-stone tower on it."""
    mid = (x0 + x1) / 2
    cloth = set()
    for y in range(top + 1, bottom + 1):
        notch = y - (bottom - 4)
        for x in range(x0, x1 + 1):
            if notch > 0 and abs(x - mid) < notch:
                continue
            cloth.add((x, y))
    for x, y in cloth:
        edge = any((x + dx, y + dy) not in cloth for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if edge:
            c = K
        elif x >= x1 - 3:
            c = M["gable_shade"]
        else:
            c = M["gable"]
        g.put(x, y, c)
    g.hline(x0 - 2, x1 + 2, top, K)
    ex = int(mid - 2.5)
    for r, row in enumerate(EMBLEM):
        for i, ch in enumerate(row):
            if ch == "p":
                g.put(ex + i, top + 6 + r, PALE)


def fort_keep(seed=641):
    """The keep: a big square stone keep with a corbelled crenellated head,
    corner turrets rising above it, a flag on the platform, a hanging banner,
    arrow slits, string courses, and the user's own arched door in a portal
    of step stone."""
    KP = KEEP
    W, H, base = KP["w"], KP["h"], KP["base"]
    g = Grid(W, H)
    rng = random.Random(seed)
    b0, b1 = KP["block"]
    top = KP["head_top"]
    tower_head(g, b0, b1, top, 56, 70, rng, side=6)      # ends hide behind the turrets
    shaft(g, b0, b1, 70, base, rng)
    pole = W // 2 - 1
    g.vline(pole, 2, top + 12, K)
    g.rect(pole - 1, 0, pole + 1, 2, K)
    g.put(pole, 1, PALE)
    for y in range(5, 17):
        wid = 18 - (1 if y in (10, 11) else 0)
        for x in range(pole + 1, pole + 1 + wid):
            if y in (5, 16) or x == pole + wid:
                c = K
            elif y >= 13:
                c = M["gable_shade"]
            else:
                c = M["gable"]
            g.put(x, y, c)
    for sy in (116, 154):
        ledge(g, b0 + 1, b1 - 1, sy)
    banner(g, W // 2 - 8, W // 2 + 7, 71, 104)
    for hx0, hx1 in ((13, 42), (109, 138)):
        tower_head(g, hx0, hx1, 14, 36, 48, rng)
        sx0, sx1 = hx0 + 3, hx1 - 3
        shaft(g, sx0, sx1, 48, base, rng)
        mid = (sx0 + sx1) // 2
        for sy in (60, 94, 128, 166):
            slit(g, mid, sy, h=12)
    for sx in (57, 94):
        slit(g, sx, 80, h=14)
    for sx in (52, 99):
        slit(g, sx, 126, h=13)
    cx = W // 2 - 1
    door = V.part("door")
    frame = {(cx + dx, base + dy) for (dx, dy), c in door.items()
             if dy < 0 and c[3] == 255 and -10 <= dx <= 10}
    for x, y in grow(frame, 4) - frame:
        if y < base:
            g.put(x, y, K)
    vd = dashes(rng, W, H)
    for x, y in grow(frame, 3) - frame:
        if y < base:
            g.put(x, y, STONE if (x, y) in vd else PALE)
    g.outline()
    g.stamp(door, cx, base)
    base_shadow(g, b0, b1, base)
    return g.image()


# ---------------------------------------------------------------------------
# Watchtower
# ---------------------------------------------------------------------------

WATCH = dict(w=45, h=146, fhw=15, ridge=6, base=142, shaft=(10, 34), depth=13)


def watchtower(seed=651):
    """Slender shaft; a corbelled lookout under a small roof in the user's
    form: two stone posts, the dark watch room, a parapet in front."""
    T = WATCH
    W, H, base = T["w"], T["h"], T["base"]
    g = Grid(W, H)
    rng = random.Random(seed)
    fhw = T["fhw"]
    cx = fhw + V.OVERHANG
    b0, tops = gable_roof(g, cx, 0, fhw, T["ridge"])
    lx0, lx1 = cx - fhw, cx + fhw
    sill_y = b0 + 14
    for x in range(lx0, lx1 + 1):
        for y in range(tops[x] + 1, sill_y):
            if x <= lx0 + 4 or x >= lx1 - 4:
                c = K if x in (lx0, lx1, lx0 + 4, lx1 - 4) else SHADE if y <= tops[x] + 2 else STONE
            else:
                c = VOID if y <= tops[x] + 2 else SHADE
            g.put(x, y, c)
    g.hline(lx0, lx1, sill_y, K)
    paint_top(g, lx0 + 1, lx1 - 1, sill_y + 1, sill_y + 2, dashes(rng, 2 * fhw, 2), base=PALE)
    paint_face(g, lx0 + 1, lx1 - 1, sill_y + 2, sill_y + 8, masonry(rng, 2 * fhw - 1, 7), shadow=0)
    g.vline(lx0, sill_y, sill_y + 9, K)
    g.vline(lx1, sill_y, sill_y + 9, K)
    g.hline(lx0, lx1, sill_y + 9, K)
    sx0, sx1 = T["shaft"]
    cb = sill_y + 10
    g.hline(lx0 + 2, lx1 - 2, cb, STONE)
    g.hline(lx0 + 4, lx1 - 4, cb + 1, STONE)
    shaft(g, sx0, sx1, cb + 1, base, rng)
    slit(g, cx, cb + 14, h=13)
    ledge(g, sx0 + 1, sx1 - 1, cb + 40)
    slit(g, cx, cb + 54, h=13)
    g.outline()
    base_shadow(g, sx0, sx1, base)
    return g.image()


# ---------------------------------------------------------------------------
# Registry, burnt twins, manifest
# ---------------------------------------------------------------------------

BUILDERS = {
    "fort_wall_h": wall_h,
    "fort_wall_v": wall_v,
    "fort_tower": fort_tower,
    "fort_gate": fort_gate,
    "fort_keep": fort_keep,
    "watchtower": watchtower,
}
BURNT_SEED = {"fort_wall_h": 711, "fort_wall_v": 712, "fort_tower": 721,
              "fort_gate": 731, "fort_keep": 741, "watchtower": 751}
TILE_AXIS = {"fort_wall_h": "x", "fort_wall_v": "y"}


def _seam_lines(img, axis):
    W, H = img.size
    px = img.load()
    if axis == "x":
        return [[px[x, y] for y in range(H)] for x in (0, 1, W - 2, W - 1)]
    return [[px[x, y] for x in range(W)] for y in (0, 1, H - 2, H - 1)]


def burnt_twin(bid, img):
    """gen_valley_town.burnt with the structure's seed. A tile repeats its
    holes every 32 px, so tiles take, from 40 seeds on from theirs, the one
    punching the fewest pixels among those whose holes (and hole outlines)
    keep off the two pixels either side of the seam."""
    seed = BURNT_SEED[bid]
    if bid not in TILE_AXIS:
        return burnt(img, seed)
    before = _seam_lines(img, TILE_AXIS[bid])
    best = None
    for s in range(seed, seed + 40):
        out = burnt(img, s)
        after = _seam_lines(out, TILE_AXIS[bid])
        if not all((a[3] == b[3]) and ((a == K) == (b == K))
                   for la, lb in zip(before, after) for a, b in zip(la, lb)):
            continue
        holes = sum(1 for a, b in zip(img.getdata(), out.getdata()) if a[3] and not b[3])
        if best is None or holes < best[0]:
            best = (holes, s, out)
    assert best is not None, "no seam-safe burnt seed for " + bid
    return best[2]


def manifest():
    """Footprints relative to the sprite's bottom-centre (y up is negative):
    full width x ground-contact depth at the foot of each structure. Depths
    are half the plan width, the camera's foreshortening (fort_wall_v is 32 px
    across and fort_wall_h shows 14 rows of top)."""
    def entry(bid, w, h, x0, x1, base, depth, **extra):
        foot = [x0 - w // 2, base + 1 - h - depth, x1 - x0 + 1, depth]
        return dict({"id": bid, "w": w, "h": h, "footprint": foot, "states": False}, **extra)

    G, KP, T, WT = GATE, KEEP, TOWER, WATCH
    tcx = T["fhw"] + V.OVERHANG
    gate_l = [G["shafts"][0][0] - G["w"] // 2, G["base"] + 1 - G["h"] - G["depth"],
              G["open"][0] - G["shafts"][0][0], G["depth"]]
    gate_r = [G["open"][1] + 1 - G["w"] // 2, gate_l[1],
              G["shafts"][1][1] - G["open"][1], G["depth"]]
    return [
        entry("fort_wall_h", WALL_H["w"], WALL_H["h"], 0, WALL_H["w"] - 1, WALL_H["base"], WALL_H["depth"]),
        {"id": "fort_wall_v", "w": WALL_V["w"], "h": WALL_V["h"],
         "footprint": [-WALL_V["w"] // 2, -WALL_V["h"], WALL_V["w"], WALL_V["h"]], "states": False},
        entry("fort_tower", T["w"], T["h"], tcx - T["fhw"], tcx + T["fhw"], T["base"], T["depth"]),
        {"id": "fort_gate", "w": G["w"], "h": G["h"], "footprint": gate_l, "states": False,
         "footprints": [gate_l, gate_r]},
        entry("fort_keep", KP["w"], KP["h"], KP["block"][0], KP["block"][1], KP["base"], KP["depth"]),
        entry("watchtower", WT["w"], WT["h"], WT["shaft"][0], WT["shaft"][1], WT["base"], WT["depth"]),
    ]


# ---------------------------------------------------------------------------
# Checks
# ---------------------------------------------------------------------------

ALLOWED = {c for c in V.reference().getdata() if c[3] == 255} | {GROUND, CLEAR}


def _near_black(c):
    return c[3] == 255 and max(c[:3]) <= 0x11     # K, #090909, the user's #0f1011


def check(imgs, burnts):
    """Programmatic style and tiling checks; raises on failure."""
    report = []

    def same(a, b):
        return list(a.getdata()) == list(b.getdata())

    h1, h3 = wall_h(1), wall_h(3)
    v1, v3 = wall_v(1), wall_v(3)
    assert same(h1, imgs["fort_wall_h"]) and same(v1, imgs["fort_wall_v"])
    for k in range(3):
        assert same(h3.crop((32 * k, 0, 32 * k + 32, h1.height)), h1), "wall_h tile %d differs" % k
        assert same(v3.crop((0, 32 * k, v1.width, 32 * k + 32)), v1), "wall_v tile %d differs" % k
    assert h1.width == 32 and v1.height == 32
    report.append("tiling: a native 3-tile render of each wall equals 3 copies of the tile")
    for name, tile, axis in (("fort_wall_h", h1, "x"), ("fort_wall_h_burnt", burnts["fort_wall_h"], "x"),
                             ("fort_wall_v", v1, "y"), ("fort_wall_v_burnt", burnts["fort_wall_v"], "y")):
        W, H = tile.size
        strip = Image.new("RGBA", (W * 3, H) if axis == "x" else (W, H * 3))
        for k in range(3):
            strip.paste(tile, (W * k, 0) if axis == "x" else (0, H * k))
        g = Grid(*strip.size)
        g.px = [[strip.getpixel((x, y)) for x in range(strip.width)] for y in range(strip.height)]
        g.outline()
        mid = (W, 0, 2 * W, H) if axis == "x" else (0, H, W, 2 * H)
        assert same(g.image().crop(mid), tile), name + ": a seam needs an outline"
    report.append("seams: re-outlining 3 pasted copies changes nothing (intact and burnt)")
    px = h1.load()
    for x in (0, 31):
        blk = [y for y in range(WALL_H["crease"] + 1, WALL_H["base"])
               if px[x, y] == K and y != WALL_H["edge"]]
        assert not blk, "wall_h seam column %d black at %s" % (x, blk)
    px = v1.load()
    for y in (0, 31):
        assert sum(px[x, y] == K for x in range(32)) <= 4, "wall_v seam row %d is a black line" % y
    report.append("seam edges: no black line along any tile edge")
    for bid, im in imgs.items():
        W, H = im.size
        px = im.load()
        bad = {px[x, y] for y in range(H) for x in range(W)} - ALLOWED
        assert not bad, "%s uses colours outside the user's sheet: %s" % (bid, sorted(bad))
        axis = TILE_AXIS.get(bid)
        missing, soft = [], []
        for y in range(H):
            for x in range(W):
                c = px[x, y]
                if c[3] != 255:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if axis == "x":
                        nx %= W
                    if axis == "y":
                        ny %= H
                    inside = 0 <= nx < W and 0 <= ny < H
                    if (not inside or px[nx, ny][3] == 0) and c != K:
                        missing.append((x, y))
                        break
                    if inside and 0 < px[nx, ny][3] < 255 and not _near_black(c):
                        soft.append((x, y))
                        break
        assert not missing, "%s: silhouette pixels not black: %s" % (bid, missing[:8])
        assert not soft, "%s: pixels against the ground shadow without a line: %s" % (bid, soft[:8])
        report.append("%-12s %3dx%-3d only the user's colours; black silhouette; shadows lined" % (bid, W, H))
    for bid, im in burnts.items():
        assert im.size == imgs[bid].size
        assert {c[3] for c in im.getdata()} <= {0, 147, 255}, bid
    report.append("burnt twins: same sizes, alpha only 0/147/255")
    return report


# ---------------------------------------------------------------------------
# Preview sheets
# ---------------------------------------------------------------------------

def contact(items, scale, cols, bg=GRASS):
    pad, lab = 12, 14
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
        d.text((x, y + ch - lab - 2), name, fill=(255, 255, 255))
    return out


def _figure():
    sheet = Image.open(os.path.abspath(V.SHEET)).convert("RGBA").crop((428, 134, 450, 162))
    return sheet.crop(sheet.getbbox())


def town_scene(tower, gate, wall, scale=3):
    """Tower, three walls, gate, three walls, tower; the user's house and
    figure in front. Sprites are y-sorted by their bottom edge."""
    overlap = 8
    house, fig = V.reference(), _figure()
    y0 = 30 + max(tower.height, gate.height, wall.height)
    x = 16
    sprites = [(y0 + 4, tower, x)]
    run = x + tower.width - overlap
    sprites += [(y0, wall, run + TILE * k) for k in range(3)]
    gx = run + 3 * TILE - overlap
    sprites.append((y0 + 4, gate, gx))
    run2 = gx + gate.width - overlap
    sprites += [(y0, wall, run2 + TILE * k) for k in range(3)]
    tx = run2 + 3 * TILE - overlap
    sprites.append((y0 + 4, tower, tx))
    sprites.append((y0 + 80, house, gx - 40))
    sprites.append((y0 + 78, fig, gx + 70))
    W = tx + tower.width + 16
    H = y0 + 90
    out = Image.new("RGBA", (W, H), GRASS)
    for bottom, im, sx in sorted(sprites, key=lambda s: s[0]):
        out.alpha_composite(im, (sx, bottom - im.height))
    return out.resize((W * scale, H * scale), Image.NEAREST)


def seam_zoom(tile, axis, scale=6):
    W, H = tile.size
    two = Image.new("RGBA", (2 * W, H) if axis == "x" else (W, 2 * H))
    two.paste(tile, (0, 0))
    two.paste(tile, (W, 0) if axis == "x" else (0, H))
    crop = two.crop((W // 2, 0, W // 2 + W, H) if axis == "x" else (0, H // 2, W, H // 2 + H))
    pad = 10
    out = Image.new("RGBA", (crop.width * scale + 2 * pad, crop.height * scale + 2 * pad), GRASS)
    out.alpha_composite(crop.resize((crop.width * scale, crop.height * scale), Image.NEAREST), (pad, pad))
    d = ImageDraw.Draw(out)
    if axis == "x":
        sx = pad + (W // 2) * scale
        d.line((sx, 0, sx, pad - 3), fill=(255, 255, 255))
        d.line((sx, out.height - pad + 2, sx, out.height), fill=(255, 255, 255))
    else:
        sy = pad + (H // 2) * scale
        d.line((0, sy, pad - 3, sy), fill=(255, 255, 255))
        d.line((out.width - pad + 2, sy, out.width, sy), fill=(255, 255, 255))
    return out


def row_sheet(images, gap=10, bg=GRASS):
    out = Image.new("RGBA", (sum(i.width for i in images) + gap * (len(images) + 1),
                             max(i.height for i in images) + 2 * gap), bg)
    x = gap
    for im in images:
        out.alpha_composite(im, (x, gap))
        x += im.width + gap
    return out


def preview(P, imgs, burnts):
    os.makedirs(P, exist_ok=True)
    items = []
    for bid, im in imgs.items():
        items += [(bid, im), (bid + "_burnt", burnts[bid])]
    contact(items, 3, 6).convert("RGB").save(os.path.join(P, "fort_a_all.png"))
    town_scene(imgs["fort_tower"], imgs["fort_gate"], imgs["fort_wall_h"]).convert("RGB").save(
        os.path.join(P, "fort_b_town.png"))
    v, vb = imgs["fort_wall_v"], burnts["fort_wall_v"]
    col, colb = Image.new("RGBA", (32, 128)), Image.new("RGBA", (32, 128))
    for k in range(4):
        col.paste(v, (0, 32 * k))
        colb.paste(vb, (0, 32 * k))
    contact([("v x4 pasted", col), ("v x4 native", wall_v(4)), ("v burnt x4", colb)], 3, 3).convert(
        "RGB").save(os.path.join(P, "fort_c_wall_v.png"))
    row_sheet([seam_zoom(imgs["fort_wall_h"], "x"), seam_zoom(burnts["fort_wall_h"], "x"),
               seam_zoom(imgs["fort_wall_v"], "y"), seam_zoom(burnts["fort_wall_v"], "y")]).convert(
        "RGB").save(os.path.join(P, "fort_d_seams.png"))
    z = 4
    up = lambda im: im.resize((im.width * z, im.height * z), Image.NEAREST)  # noqa: E731
    keep = imgs["fort_keep"]
    row_sheet([up(imgs["fort_gate"]), up(keep.crop((0, 0, keep.width, 120)))]).convert("RGB").save(
        os.path.join(P, "fort_f_detail1.png"))
    row_sheet([up(imgs["fort_tower"]), up(imgs["watchtower"]), up(keep.crop((0, 100, keep.width, keep.height)))]
              ).convert("RGB").save(os.path.join(P, "fort_f_detail2.png"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="write contact sheets here (no art)")
    ap.add_argument("--out", nargs="?", const=OUT_DIR,
                    help="write the PNGs and %s here (default %s; also used when "
                         "--preview is not given)" % (MANIFEST, OUT_DIR))
    args = ap.parse_args()
    out = args.out or (None if args.preview else OUT_DIR)
    imgs = {bid: fn() for bid, fn in BUILDERS.items()}
    burnts = {bid: burnt_twin(bid, im) for bid, im in imgs.items()}
    for line in check(imgs, burnts):
        print("  " + line)
    entries = manifest()
    for e in entries:
        assert (e["w"], e["h"]) == imgs[e["id"]].size, e["id"]
        print("  %-12s %3dx%-3d footprint %s%s" % (e["id"], e["w"], e["h"], e["footprint"],
                                                 "  footprints %s" % e["footprints"] if "footprints" in e else ""))
    if args.preview:
        preview(args.preview, imgs, burnts)
    if out:
        os.makedirs(out, exist_ok=True)

        def atomic(path, write):
            # write beside the target, then rename: an importer watching the
            # folder never sees a half-written file
            tmp = path + ".part"
            write(tmp)
            os.replace(tmp, path)

        for bid in BUILDERS:
            for suffix, im in (("", imgs[bid]), ("_burnt", burnts[bid])):
                atomic(os.path.join(out, bid + suffix + ".png"),
                       lambda p, im=im: im.save(p, format="PNG"))

        def dump(p):
            with open(p, "w") as fh:
                json.dump(entries, fh, indent=1)

        # Like gen_valley_town.py: the game-art run keeps its manifest beside the tools.
        manifest_path = os.path.join(HERE if os.path.abspath(out) == OUT_DIR else out, MANIFEST)
        atomic(manifest_path, dump)
        print("wrote", 2 * len(BUILDERS), "PNGs to", out, "and", manifest_path)


if __name__ == "__main__":
    main()
