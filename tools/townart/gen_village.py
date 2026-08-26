"""Village-tier structures for Out of the Fog, in the Forge house idiom.

Everything here is calibrated against art/Forge/PNG/Exterior_house.png:

    trapezoidal fish-scale roof with a wide overhang and a dark eave lip
    warm brown board upper storey held between dark timber posts + braces
    rounded fieldstone ground floor with pale mortar showing between stones
    pale dressed-stone footing ledge that seats the building on the ground
    4-pane blue windows with projecting sills, arched plank doors

This module also holds the shared drawing helpers used by gen_city.py — the
two generators are one art style, so gen_city imports from here rather than
duplicating the primitives. townstyle.py is shared with other agents and is
never modified; everything private lives here.

Run: python3 tools/townart/gen_village.py
"""

from __future__ import annotations

import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import townstyle as T  # noqa: E402

px, rect, hline, vline = T.px, T.rect, T.hline, T.vline

# ---------------------------------------------------------------------------
# Palette extensions — every value below was sampled out of Exterior_house.png
# ---------------------------------------------------------------------------

# The muted reference palette. The village reference is grey-brown slate,
# warm mid-brown boarding, grey fieldstone and cream plaster, all desaturated,
# over a soft dark-brown outline rather than black. townstyle owns the six base
# ramps; everything below is derived from them, and the older names (BOARD,
# LEDGE, MORTAR, POST...) are re-pointed at those derivations so every shared
# primitive in this module — and every use of them from gen_city — lands
# inside the one gamut without changing a single call site.

SLATE = T.SLATE
SLATE_WARM = T.SLATE_WARM
TIMBER = T.TIMBER
FIELDSTONE = T.FIELDSTONE
SOFT = T.SOFT_OUTLINE


def mid(a, b):
    """Midpoint of two palette colours — used for extra shingle tones."""
    return ((a[0] + b[0]) // 2, (a[1] + b[1]) // 2, (a[2] + b[2]) // 2, 255)


def _clamp(v):
    return max(0, min(255, int(v)))


def scale_ramp(ramp, f):
    """Brighten/darken a whole ramp, keeping its internal contrast."""
    return [(_clamp(c[0] * f), _clamp(c[1] * f), _clamp(c[2] * f), 255)
            for c in ramp]


def desat(c, amt=0.5):
    """Pull one colour toward its own luminance — the reference is muted."""
    g = (c[0] * 3 + c[1] * 6 + c[2]) // 10
    return (_clamp(c[0] + (g - c[0]) * amt), _clamp(c[1] + (g - c[1]) * amt),
            _clamp(c[2] + (g - c[2]) * amt), 255)


def desat_ramp(ramp, amt=0.5):
    return [desat(c, amt) for c in ramp]


SLATE_DK = scale_ramp(SLATE, 0.72)          # fortress roofs, tower helms
SLATE_COOL = [(52, 52, 54, 255), (72, 73, 76, 255), (96, 98, 101, 255),
              (120, 122, 126, 255), (146, 148, 152, 255)]  # neutral cool slate
STONE_PALE = scale_ramp(FIELDSTONE, 1.18)   # dressed civic ashlar
STONE_DK = scale_ramp(FIELDSTONE, 0.62)     # fortress masonry
TIMBER_DK = scale_ramp(TIMBER, 0.70)        # posts, beams, shop interiors
TIMBER_PALE = scale_ramp(TIMBER, 1.14)      # fresh boards, decking

IRON_M = desat_ramp(T.IRON, 0.55)           # ironwork, straps, hinges
BRASS = desat_ramp(T.GOLD, 0.42)            # bells, finials, sign glyphs
WATER_M = desat_ramp(T.WATER, 0.42)         # harbour water, bath pools
STRAW = [(78, 62, 38, 255), (108, 88, 54, 255), (140, 116, 72, 255),
         (168, 142, 94, 255), (192, 168, 118, 255)]    # old straw, muted
CLOTH = [desat(c, 0.42) for c in (T.ROOF_RED[2], T.ROOF_BLUE[2],
                                  T.ROOF_GREEN[2], T.GOLD[2])]
CLOTH_RAMP = desat_ramp(T.ROOF_RED, 0.48)   # awning / banner cloth
MEAT = desat((150, 58, 58, 255), 0.34)
MEAT_LIT = desat((192, 104, 98, 255), 0.34)

# --- the older names, now aliases into the muted gamut ---------------------
MORTAR = FIELDSTONE[1]                 # dark grout between the pale stones
MORTAR_DK = FIELDSTONE[0]
LEDGE = STONE_PALE                     # pale dressed-stone footing
BOARD = TIMBER                         # facade boarding
BOARD_LIGHT = TIMBER_PALE
POST = TIMBER_DK[1]                    # dark timber framing over the boards
POST_LIT = TIMBER_DK[3]
BEAM_DK = TIMBER_DK[0]

GLASS_HI = (168, 178, 224, 255)
PLASTER = T.PLASTER
PLASTER_SH = T.PLASTER_SHADE
PLASTER_DK = T.PLASTER_DARK

DOOR_DOT = desat((86, 84, 168, 255), 0.35)   # the little door studs


# ---------------------------------------------------------------------------
# Span geometry — a "span list" is [(y, x0, x1), ...], one entry per row
# ---------------------------------------------------------------------------

def _interp(keys, t):
    """Piecewise-linear lookup over [(t, value), ...] sorted by t."""
    if t <= keys[0][0]:
        return keys[0][1]
    for i in range(1, len(keys)):
        t0, v0 = keys[i - 1]
        t1, v1 = keys[i]
        if t <= t1:
            f = 0.0 if t1 == t0 else (t - t0) / (t1 - t0)
            return v0 + (v1 - v0) * f
    return keys[-1][1]


def spans_profile(y0, h, cx, keys):
    """Rows of a shape whose half-width follows `keys` = [(t, half), ...]."""
    out = []
    for i in range(int(h)):
        t = i / float(max(1, h - 1))
        half = _interp(keys, t)
        out.append((int(y0 + i), int(round(cx - half)), int(round(cx + half))))
    return out


def spans_trapezoid(y0, h, cx, half_top, half_bot, flare=0.62):
    """The reference roof: straight flare from a short ridge, then vertical."""
    return spans_profile(y0, h, cx, [(0.0, half_top), (flare, half_bot),
                                     (1.0, half_bot)])


def spans_triangle(y0, h, cx, half_bot):
    return spans_profile(y0, h, cx, [(0.0, 0.0), (1.0, half_bot)])


def spans_rect(y0, h, x0, x1):
    return [(int(y0 + i), int(x0), int(x1)) for i in range(int(h))]


def fill_spans(img, spans, color):
    for y, x0, x1 in spans:
        hline(img, x0, x1, y, color)


def spans_dict(spans):
    return {y: (x0, x1) for y, x0, x1 in spans}


# ---------------------------------------------------------------------------
# Roofs
# ---------------------------------------------------------------------------

# The fish-scale motif lifted pixel-for-pixel off Exterior_house.png: a 5x4
# repeating block whose five brightness levels map onto any roof ramp as
# [ramp1, mid(ramp1,ramp2), ramp2, mid(ramp2,ramp3), ramp3].
SHINGLE_TILE = ((0, 1, 0, 4, 4),
                (2, 2, 1, 0, 0),
                (2, 2, 2, 3, 0),
                (2, 3, 3, 4, 0))


def shingle_levels(ramp, dim=0):
    lo = max(0, 1 - dim)
    return [ramp[lo], mid(ramp[lo], ramp[lo + 1]), ramp[lo + 1],
            mid(ramp[lo + 1], ramp[lo + 2]), ramp[lo + 2]]


def shingle_roof(img, spans, ramp, seed=0, ridge=True, verge=True, hip=True,
                 shear=0, phase=0, dim=0, rafter=False):
    """Fish-scale shingles over an arbitrary span list.

    `hip` mirrors the motif about the roof centre so the courses meet in a
    chevron, which is how the reference's hip roofs read. `shear` slides the
    motif one step per row for planes that lean.
    """
    if not spans:
        return
    lv = shingle_levels(ramp, dim)
    lo = max(0, 1 - dim)
    edge0 = ramp[max(0, lo - 1)]
    edge1 = ramp[lo]
    for y, x0, x1 in spans:
        row = SHINGLE_TILE[y % 4]
        if hip:
            cx = (x0 + x1) // 2
            for x in range(x0, x1 + 1):
                u = x if x > cx else 2 * cx - x
                px(img, x, y, lv[row[(u + phase + shear * y) % 5]])
        else:
            for x in range(x0, x1 + 1):
                px(img, x, y, lv[row[(x + phase + shear * y) % 5]])

    if hip:
        for y, x0, x1 in spans:
            cx = (x0 + x1) // 2
            if x1 - x0 < 6:
                continue
            if rafter:
                px(img, cx, y, TIMBER[1])
                px(img, cx + 1, y, TIMBER[3])
            else:
                px(img, cx, y, ramp[max(0, min(4, lo))])

    if verge:
        for y, x0, x1 in spans:
            px(img, x0, y, edge0)
            px(img, x1, y, edge0)
            if x1 - x0 > 5:
                px(img, x0 + 1, y, edge1)
                px(img, x1 - 1, y, edge1)
    if ridge:
        y, x0, x1 = spans[0]
        hline(img, x0, x1, y, edge0)
        if len(spans) > 1:
            y1, a, b = spans[1]
            hline(img, a, b, y1, ramp[min(4, lo + 2)])
            px(img, a, y1, edge0)
            px(img, b, y1, edge0)
    # eave lip
    y, x0, x1 = spans[-1]
    hline(img, x0, x1, y, edge0)
    if len(spans) > 2:
        y2, a, b = spans[-2]
        for x in range(a, b + 1):
            if (x + phase) % 5 in (0, 4):
                px(img, x, y2, edge0)


# Thatch motif: 5x8 courses of combed straw, deep shadow at each course break.
THATCH_TILE = ((0, 0, 0, 0, 0),
               (3, 4, 3, 4, 3),
               (2, 3, 2, 3, 2),
               (2, 2, 3, 2, 2),
               (1, 2, 2, 2, 1),
               (1, 1, 2, 1, 1),
               (1, 1, 1, 1, 1),
               (0, 1, 0, 1, 0))


def thatch_roof(img, spans, seed=0, ramp=STRAW):
    """Straw thatch: combed strokes in deep courses, bound ridge, ragged eave."""
    sd = spans_dict(spans)
    ys = sorted(sd)
    if not ys:
        return
    y_top, y_bot = ys[0], ys[-1]
    for y in ys:
        x0, x1 = sd[y]
        for x in range(x0, x1 + 1):
            wob = ((x * 5) % 7) // 3 + ((x * 3) % 11) // 6   # wavy course line
            k = y_bot - y + wob
            row = THATCH_TILE[7 - (k % 8)]
            px(img, x, y, ramp[row[(x + (k // 8) * 2) % 5]])
        px(img, x0, y, ramp[0])
        px(img, x1, y, ramp[0])
        if x1 - x0 > 5:
            px(img, x0 + 1, y, ramp[1])
            px(img, x1 - 1, y, ramp[1])
    # ragged, overhanging bottom edge
    x0, x1 = sd[y_bot]
    hline(img, x0, x1, y_bot, ramp[0])
    for x in range(x0, x1 + 1):
        if (x * 3) % 5 < 2:
            px(img, x, y_bot, (0, 0, 0, 0))
    # bound ridge: a fat rounded roll with binding ties
    for i in range(5):
        if y_top + i not in sd:
            continue
        a, b = sd[y_top + i]
        hline(img, a, b, y_top + i,
              (ramp[0], ramp[3], ramp[4], ramp[3], ramp[1])[i])
    for i in (2, 3):
        if y_top + i not in sd:
            continue
        a, b = sd[y_top + i]
        for x in range(a + 1, b, 5):
            px(img, x, y_top + i, ramp[0])


def lean_to(img, x0, x1, y_left, y_right, y_bot, roof=SLATE,
            wall=BOARD, seed=0):
    """Mono-pitch outbuilding leaning against a wall between x0 and x1."""
    x0, x1 = int(x0), int(x1)
    span = max(1, x1 - x0)
    for i in range(x1 - x0 + 1):
        y_top = int(round(y_left + (y_right - y_left) * i / span))
        vline(img, x0 + i, y_top + 4, y_bot, wall[2 + (i // 4) % 2])
        px(img, x0 + i, y_top + 4, wall[3])
        if i % 5 == 0:
            vline(img, x0 + i, y_top + 4, y_bot, wall[1])
        lv = shingle_levels(roof)
        for j in range(4):
            row = SHINGLE_TILE[(y_top + j) % 4]
            px(img, x0 + i, y_top + j, lv[row[(x0 + i) % 5]])
        px(img, x0 + i, y_top, roof[0])
        px(img, x0 + i, y_top + 3, roof[0])
    vline(img, x1, int(y_right) + 4, y_bot, BEAM_DK)
    hline(img, x0, x1, y_bot, BEAM_DK)


def eave_shadow(img, x, y, w, rows=3):
    T.shade_band(img, x, y, w, rows, strength=2)


# ---------------------------------------------------------------------------
# Top-down Spitzdach projection
# ---------------------------------------------------------------------------
# The game is a 16x16 top-down Zelda-like: the camera looks DOWN, so a
# structure shows mostly ROOF with only a short strip of front wall beneath the
# eave carrying the door. The roofs are Spitzdaecher — steep alpine pitches
# that come to a sharp apex — so a building reads through four cues:
#
#   a pointed apex at the top of the sprite, not a broad flat ridge
#   two steep slopes meeting on a front crease that runs down from the apex
#   the left slope deepened and the right slope lit, so it is a solid
#   a flared eave overhanging a short wall strip, with an AO band under it
#
# townstyle.spitz_roof draws the same geometry in its own shingle motif; the
# local version below is built on shingle_roof/thatch_roof instead so that the
# whole town — thatch, gambrel barn, tower helms, awnings — shares one motif.

def spitz_spans(y0, h, cx, half_bot, eaves=2, shoulder=0.0, flare=1.5,
                pitch_pow=1.0):
    """Rows of a steep pointed roof: apex at the top, straight slopes to the
    eaves, the last `eaves` rows kicking out into an overhang.

    `shoulder` > 0 blunts the very tip into a short ridge (used where a razor
    point would alias badly at small sizes); 0 gives a true apex.
    `pitch_pow` > 1 bends the slope bell-cast: near-vertical at the apex,
    kicking out toward the eave — used on the widest bodies so their roofs
    stay as acute as a cottage's.
    """
    out = []
    h = int(h)
    for i in range(h):
        t = i / float(max(1, h - 1))
        half = shoulder + (t ** pitch_pow) * (half_bot - shoulder)
        if i >= h - eaves:
            half += (i - (h - eaves - 1)) * flare
        out.append((int(y0 + i), int(round(cx - half)), int(round(cx + half))))
    return out


def spitz_fit(w, eaves=2, flare=1.5, margin=1):
    """Widest half-width a spitz roof may use on a canvas `w` px across and
    still leave `margin` px for the outline once the eave has flared out."""
    return max(4.0, (w - 1) / 2.0 - eaves * flare - margin)


def slope_row(roof_h, half_bot, dx, pitch_pow=1.0):
    """The roof row whose half-width is `dx` — i.e. where a stack standing at
    horizontal offset `dx` from the apex actually breaks through the shingles."""
    t = min(1.0, max(0.0, dx / max(1.0, half_bot)))
    if pitch_pow != 1.0:
        t = t ** (1.0 / pitch_pow)
    return t * (roof_h - 1)


def spitz_roof(img, spans, ramp, seed=0, thatch=False, phase=0, dim=0,
               left=0.80, crease=0.55, apex=True, rafter=False):
    """Steep pointed roof seen from above.

    The shingle motif is mirrored about each row's centre so the courses meet
    in a chevron down the front crease — the line where the two slopes fold
    toward the camera. `crease` is the fraction of the roof height that line is
    drawn over; the rest fades out so it never fights a gable window.
    """
    if not spans:
        return
    if thatch:
        thatch_roof(img, spans, seed=seed, ramp=ramp)
    else:
        shingle_roof(img, spans, ramp, seed=seed, hip=True, phase=phase,
                     dim=dim, ridge=False, rafter=rafter)

    lo = max(0, 1 - dim)
    edge0 = ramp[max(0, lo - 1)]
    h = len(spans)

    # --- deepen the left slope -------------------------------------------
    for y, x0, x1 in spans:
        cx = (x0 + x1) // 2
        for x in range(x0, cx):
            c = img.getpixel((x, y))
            if c[3] < 200:
                continue
            px(img, x, y, (int(c[0] * left), int(c[1] * left),
                           int(c[2] * left), 255))

    # --- front crease, apex-down ------------------------------------------
    run = int(h * crease)
    for i, (y, x0, x1) in enumerate(spans):
        if i >= run or x1 - x0 < 5:
            continue
        cx = (x0 + x1) // 2
        px(img, cx, y, edge0)
        if i < run - 2:
            px(img, cx + 1, y, ramp[min(4, lo + 2)])

    # --- crisp slope edges, redrawn over the shading -----------------------
    for y, x0, x1 in spans:
        px(img, x0, y, edge0)
        px(img, x1, y, edge0)
        if x1 - x0 > 5:
            px(img, x0 + 1, y, ramp[lo])
            px(img, x1 - 1, y, ramp[lo])

    # --- apex --------------------------------------------------------------
    if apex:
        y, x0, x1 = spans[0]
        cx = (x0 + x1) // 2
        px(img, cx, y, edge0)
        if h > 1:
            y1, a1, b1 = spans[1]
            hline(img, a1, b1, y1, ramp[min(4, lo + 3)])
            px(img, (a1 + b1) // 2, y1, edge0)
    # eave lip along the very bottom
    y, x0, x1 = spans[-1]
    hline(img, x0, x1, y, edge0)


def spitz_cap(img, cx, y, h, half_bot, ramp, seed=0, eaves=1, dim=0,
              crease=0.7, shoulder=0.0):
    """Steep pointed helm for a tower, turret, windmill or spire."""
    spans = spitz_spans(y, h, cx, half_bot, eaves=eaves, shoulder=shoulder,
                        flare=1.0)
    spitz_roof(img, spans, ramp, seed=seed, dim=dim, crease=crease,
               left=0.78)
    return spans


def roof_stack(img, w, roof_h, half_bot, frac, seed=0, sw=8, sh=None,
               ramp=FIELDSTONE, pitch_pow=1.0):
    """A chimney standing ON the slope of a spitz roof.

    `frac` is where along the canvas width the flue comes through. The base is
    planted at the row where the shingles actually are at that offset, so the
    stack never floats in the air beside a steep roof.
    """
    cx = (w - 1) / 2.0
    x = frac * (w - 1)
    y_bot = int(round(slope_row(roof_h, half_bot, abs(x - cx), pitch_pow))) + 2
    sh = max(11, sh or int(roof_h * 0.30))
    y_top = max(0, y_bot - sh)
    if y_bot - y_top < 8:
        return
    x0 = max(2, min(int(w) - sw - 2, int(round(x - sw / 2.0))))
    T.shade_band(img, x0 - 1, y_bot - 1, sw + 2, 3, strength=2)  # roof shadow
    stack(img, x0, y_top, sw, y_bot, seed=seed, ramp=ramp)


def gable_window(img, cx, y, w=9, h=9, lit=True, ramp=None):
    """The signature little window up in a steep roof: recessed dark reveal,
    timber surround, shutters pinned back against the shingles."""
    ramp = ramp or BOARD
    x = int(cx - w // 2)
    rect(img, x - 1, y - 1, w + 2, h + 2, BEAM_DK)
    win4(img, x, y, w, h, lit=lit)
    hline(img, x - 2, x + w + 1, y + h, LEDGE[4])
    hline(img, x - 2, x + w + 1, y + h + 1, LEDGE[1])
    for sx in (x - 3, x + w):
        rect(img, sx, y, 3, h - 1, ramp[1])
        vline(img, sx + 1, y + 1, y + h - 3, ramp[3])


def roof_dormer(img, cx, y, w, h, ramp, seed=0, lit=True):
    """A dormer standing proud of the slope: little pointed cap over a window,
    with its own shadow thrown down the roof so it reads as a solid."""
    cx, y, w, h = int(cx), int(y), int(w), int(h)
    cap_h = max(5, int(h * 0.52))
    T.shade_band(img, cx - w // 2 - 1, y + 2, w + 3, h + 2, strength=2)
    spans = spitz_spans(y, cap_h, cx, w / 2.0, eaves=1, flare=1.0)
    spitz_roof(img, spans, ramp, seed=seed, crease=0.8, left=0.80)
    fy = y + cap_h
    fh = h - cap_h
    fx = cx - (w - 4) // 2
    if fh >= 4:
        plaster_panel(img, fx, fy, w - 4, fh, seed=seed + 1, frame=False)
        vline(img, fx, fy, fy + fh - 1, POST)
        vline(img, fx + w - 5, fy, fy + fh - 1, POST)
        hline(img, fx - 1, fx + w - 4, fy + fh - 1, BEAM_DK)
        ww = max(3, w - 10)
        if fh >= 6:
            rect(img, cx - ww // 2, fy + 1, ww, fh - 3,
                 T.GLASS_LIT if lit else T.GLASS)
            hline(img, cx - ww // 2, cx + ww // 2 - 1, fy + 1,
                  (200, 160, 90, 255) if lit else T.GLASS_DARK)


def cylinder_body(img, cx, y0, y1, keys, ramp=FIELDSTONE, seed=0, kind="field",
                  mortar=MORTAR):
    """A round tower shaft: masonry clipped to a tapered silhouette, then
    barrel-shaded so it turns away from the light at both edges."""
    h = y1 - y0 + 1
    spans = spans_profile(y0, h, cx, keys)
    fill_spans(img, spans, mortar)
    widest = max(b - a + 1 for _, a, b in spans)
    x0 = int(cx - widest / 2.0) - 1
    if kind == "ashlar":
        ashlar(img, x0, y0, widest + 2, h, ramp, seed=seed, bw=9, bh=5)
    else:
        fieldstone(img, x0, y0, widest + 2, h, ramp, seed=seed, mortar=mortar)
    sd = spans_dict(spans)
    for y in range(y0, y1 + 1):
        a, b = sd[y]
        for x in range(0, img.width):
            if x < a or x > b:
                px(img, x, y, (0, 0, 0, 0))
    cylinder_shade(img, spans)
    return spans


def parapet_ring(img, cx, y, w, h, ramp=FIELDSTONE, period=8, solid=5,
                 phase=0, seed=0, wall=6):
    """A tower head seen from above: an elliptical wall-walk ringed by merlons.

    This is what makes a tower share the camera with the houses — you look
    down INTO the crenellation instead of at it edge-on.
    """
    cx, y, w, h = int(cx), int(y), int(w), int(h)
    rx, ry = w / 2.0, h / 2.0
    ccy = y + ry

    def half_at(yy, sx, sy):
        dy = (yy + 0.5 - ccy) / max(0.5, ry - sy)
        if abs(dy) >= 1.0:
            return -1.0
        return (rx - sx) * (1.0 - dy * dy) ** 0.5

    rows = {}
    for j in range(h):
        yy = y + j
        ho = half_at(yy, 0, 0)
        if ho < 0:
            continue
        hi = half_at(yy, wall, max(1.0, wall * 0.55))
        rows[yy] = (ho, hi)
        a, b = int(round(cx - ho)), int(round(cx + ho))
        hline(img, a, b, yy, ramp[2])
        px(img, a, yy, ramp[1])
        px(img, b, yy, ramp[1])
    # the walk inside the ring
    for yy, (ho, hi) in rows.items():
        if hi <= 0:
            continue
        a, b = int(round(cx - hi)), int(round(cx + hi))
        for x in range(a, b + 1):
            c = ramp[3] if ((x // 6) + (yy // 3)) % 2 == 0 else ramp[2]
            px(img, x, yy, c)
        px(img, a, yy, ramp[0])
        px(img, b, yy, ramp[0])
    # merlon tops lit, crenels sunk to the walk
    ys = sorted(rows)
    if not ys:
        return
    for yy in ys:
        ho, hi = rows[yy]
        a, b = int(round(cx - ho)), int(round(cx + ho))
        ia, ib = int(round(cx - hi)), int(round(cx + hi))
        for x in range(a, b + 1):
            if hi > 0 and ia < x < ib:
                continue
            if (x + phase) % period >= solid:            # crenel: sunken
                px(img, x, yy, ramp[1] if yy > ccy else ramp[0])
            elif yy == ys[0] or yy == ys[0] + 1:
                px(img, x, yy, ramp[4])
    # near rim shadow inside the ring, so the ring has thickness
    for yy in ys[:max(1, len(ys) // 3)]:
        ho, hi = rows[yy]
        if hi <= 0:
            continue
        hline(img, int(round(cx - hi)), int(round(cx + hi)), yy + 1, ramp[1])


def wall_head(img, x, y, w, ramp=FIELDSTONE, period=8, solid=5, phase=2,
              far=7, walk=15, near=6, seed=0):
    """A straight wall run seen from above: far merlons, the walkway between
    them, then the near merlons. Every row spans the full width, so a strip
    built from this tiles seamlessly.  Returns the y of the first face row.
    """
    x, y, w = int(x), int(y), int(w)
    # far parapet
    for j in range(far):
        yy = y + j
        for i in range(w):
            merlon = (i + phase) % period < solid
            if merlon:
                c = ramp[4] if j == 0 else (ramp[2] if j < far - 2 else ramp[1])
            else:
                c = ramp[0] if j < far - 2 else ramp[1]
            px(img, x + i, yy, c)
    # walkway
    slab_deck_flat(img, x, y + far, w, walk, ramp, seed=seed)
    T.shade_band(img, x, y + far, w, 2, strength=2)
    # near parapet
    ny = y + far + walk
    for j in range(near):
        yy = ny + j
        for i in range(w):
            merlon = (i + phase) % period < solid
            if merlon:
                c = ramp[4] if j == 0 else (ramp[3] if j < near - 2 else
                                            ramp[1])
            else:
                c = ramp[1] if j < near - 2 else ramp[0]
            px(img, x + i, yy, c)
    return ny + near


def slab_deck_flat(img, x, y, w, h, ramp=FIELDSTONE, seed=0, s=8):
    """Flagstone walkway seen from above; joints on an s-px grid so a strip
    built from it repeats without a visible seam."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    for j in range(h):
        yy = y + j
        for i in range(w):
            row = ((y + j) // 4)
            col = ((x + i) // s)
            c = ramp[3] if (row + col) % 2 == 0 else ramp[2]
            if (y + j) % 4 == 0:
                c = ramp[4] if (row + col) % 2 == 0 else ramp[3]
            elif (y + j) % 4 == 3:
                c = ramp[1]
            if (x + i) % s == 0:
                c = ramp[1]
            px(img, x + i, yy, c)


def porch(img, x, y, w, h, ramp=SLATE, seed=0, posts=True,
          post_ramp=TIMBER, base_y=None):
    """A projecting entrance canopy seen from above: its own little pointed
    roof standing proud of the main eave, on posts down to the ground."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    cx = x + (w - 1) / 2.0
    if posts and base_y is not None:
        for sx in (x + 1, x + w - 3):
            vline(img, sx, y + h - 2, base_y, post_ramp[1])
            vline(img, sx + 1, y + h - 2, base_y, post_ramp[3])
    spans = spitz_spans(y, h, cx, (w - 1) / 2.0, eaves=2, shoulder=1.0,
                        flare=1.0)
    spitz_roof(img, spans, ramp, seed=seed, crease=0.75, left=0.80)
    return spans


# ---------------------------------------------------------------------------
# Walls
# ---------------------------------------------------------------------------

def _blob(img, x, y, w, h, tone, ramp, cx0, cy0, cx1, cy1):
    """A rounded fieldstone clipped to a wall rect."""
    for j in range(h):
        for i in range(w):
            corner = (i == 0 or i == w - 1) and (j == 0 or j == h - 1)
            if corner:
                continue
            xx, yy = x + i, y + j
            if xx < cx0 or xx > cx1 or yy < cy0 or yy > cy1:
                continue
            c = tone
            if j == 0:
                c = ramp[4]
            elif j == h - 1:
                c = ramp[1]
            elif i == 0:
                c = ramp[1]
            px(img, xx, yy, c)


def fieldstone(img, x, y, w, h, ramp=FIELDSTONE, seed=0, mortar=MORTAR):
    """Rounded rubble masonry with pale grout — the reference ground floor."""
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y, w, h, mortar)
    for _ in range(max(4, w * h // 18)):
        px(img, rng.randrange(x, x + w), rng.randrange(y, y + h), MORTAR_DK)
    cx1, cy1 = x + w - 1, y + h - 1
    yy, row = y, 0
    while yy <= cy1:
        sh = rng.choice([4, 4, 5, 5, 6])
        xx = x - (3 if row % 2 else 0)
        while xx <= cx1:
            sw = rng.choice([5, 6, 6, 7, 7, 8])
            tone = ramp[rng.choice([2, 2, 3, 3, 4])]
            _blob(img, xx, yy, sw, sh, tone, ramp, x, y, cx1, cy1)
            xx += sw + 1
        yy += sh + 1
        row += 1


def ashlar(img, x, y, w, h, ramp=FIELDSTONE, seed=0, bw=9, bh=5):
    """Dressed rectangular blocks — civic / fortress masonry."""
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y, w, h, ramp[0])
    for row, yy in enumerate(range(y, y + h, bh)):
        off = (bw // 2) if row % 2 else 0
        for bx in range(x - off, x + w, bw):
            tone = ramp[rng.choice([2, 2, 3, 3, 4])]
            x0, x1 = max(x, bx), min(x + w - 1, bx + bw - 2)
            y1 = min(yy + bh - 2, y + h - 1)
            if x1 < x0 or y1 < yy:
                continue
            for yyy in range(yy, y1 + 1):
                hline(img, x0, x1, yyy, tone)
            hline(img, x0, x1, yy, ramp[4] if tone != ramp[4] else ramp[3])
            hline(img, x0, x1, y1, ramp[1])
            for _ in range(2):
                px(img, rng.randint(x0, x1), rng.randint(yy, y1), ramp[1])


def boards_v(img, x, y, w, h, ramp=BOARD, seed=0, pw=4):
    """Vertical boarding with dark seams — the reference upper storey."""
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y, w, h, ramp[2])
    for sx in range(x, x + w, pw):
        tone = ramp[rng.choice([2, 3, 3, 4, 4])]
        for xx in range(sx + 1, min(sx + pw, x + w)):
            vline(img, xx, y, y + h - 1, tone)
        vline(img, sx, y, y + h - 1, ramp[1])
        for _ in range(max(1, h // 8)):
            px(img, rng.randrange(sx + 1, max(sx + 2, sx + pw)),
               rng.randrange(y, y + h), ramp[1])
    hline(img, x, x + w - 1, y, ramp[3])


def boards_h(img, img_x, y, w, h, ramp=BOARD, seed=0, ph=4):
    """Horizontal lap siding — sheds, barns, storehouses."""
    rng = random.Random(seed)
    x, y, w, h = int(img_x), int(y), int(w), int(h)
    rect(img, x, y, w, h, ramp[2])
    for sy in range(y, y + h, ph):
        tone = ramp[rng.choice([2, 2, 3, 3])]
        for yy in range(sy, min(sy + ph - 1, y + h)):
            hline(img, x, x + w - 1, yy, tone)
        hline(img, x, x + w - 1, sy, ramp[3])
        low = min(sy + ph - 1, y + h - 1)
        hline(img, x, x + w - 1, low, ramp[0])
        for _ in range(max(1, w // 12)):
            px(img, rng.randrange(x, x + w), rng.randrange(sy, low + 1), ramp[1])


def timberframe(img, x, y, w, h, seed=0, ramp=BOARD, braces=True, mid_post=True):
    """Boarded panel framed by dark posts and top/sill plates, with corner
    braces — the whole reason the reference's upper storey reads as timber."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    boards_v(img, x, y, w, h, ramp, seed=seed)
    hline(img, x, x + w - 1, y, BEAM_DK)                     # top plate
    hline(img, x, x + w - 1, y + 1, POST_LIT)
    if h >= 8:
        hline(img, x, x + w - 1, y + h - 2, POST_LIT)
        hline(img, x, x + w - 1, y + h - 1, BEAM_DK)         # sill plate
    posts = [x, x + w - 2]
    if mid_post and w >= 34:
        posts.append(x + w // 2 - 1)
    for sx in posts:
        vline(img, sx, y, y + h - 1, POST)
        vline(img, sx + 1, y, y + h - 1, POST_LIT)
    if braces and h >= 12 and w >= 20:
        run = min(h - 5, w // 3, 12)
        for i in range(run):
            px(img, x + 2 + i, y + 2 + i, POST)
            px(img, x + 3 + i, y + 2 + i, POST_LIT)
            px(img, x + w - 3 - i, y + 2 + i, POST)
            px(img, x + w - 4 - i, y + 2 + i, POST_LIT)


def plaster_panel(img, x, y, w, h, seed=0, frame=True):
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y, w, h, PLASTER)
    for _ in range(max(3, w * h // 22)):
        px(img, rng.randrange(x, x + w), rng.randrange(y, y + h), PLASTER_SH)
    for _ in range(max(1, w * h // 90)):
        px(img, rng.randrange(x, x + w), rng.randrange(y, y + h), PLASTER_DK)
    if frame:
        hline(img, x, x + w - 1, y, POST)
        hline(img, x, x + w - 1, y + h - 1, POST)
        vline(img, x, y, y + h - 1, POST)
        vline(img, x + w - 1, y, y + h - 1, POST)


def half_timber(img, x, y, w, h):
    """Dark framing laid over a plaster panel: plates, posts, corner braces."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    hline(img, x, x + w - 1, y, BEAM_DK)
    hline(img, x, x + w - 1, y + 1, POST_LIT)
    hline(img, x, x + w - 1, y + h - 2, POST_LIT)
    hline(img, x, x + w - 1, y + h - 1, BEAM_DK)
    step = 18 if w >= 40 else max(13, w // 2)
    posts = list(range(x, x + w - 3, step)) + [x + w - 2]
    for sx in posts:
        vline(img, sx, y, y + h - 1, POST)
        vline(img, sx + 1, y, y + h - 1, POST_LIT)
    if h >= 26:                                    # mid-rail across the panel
        my = y + h // 2 - 1
        hline(img, x, x + w - 1, my, POST)
        hline(img, x, x + w - 1, my + 1, POST_LIT)
    if h >= 14 and w >= 22:
        run = min(h - 6, w // 3, 11)
        for i in range(run):
            px(img, x + 2 + i, y + h - 3 - i, POST)
            px(img, x + 3 + i, y + h - 3 - i, POST_LIT)
            px(img, x + w - 3 - i, y + h - 3 - i, POST)
            px(img, x + w - 4 - i, y + h - 3 - i, POST_LIT)


def ledge_band(img, x, y, w, h=3, ramp=LEDGE):
    """Pale dressed-stone plinth: lit cap, body, dark base, block joints."""
    x, y, w = int(x), int(y), int(w)
    hline(img, x, x + w - 1, y, ramp[4])
    for j in range(1, h - 1):
        hline(img, x, x + w - 1, y + j, ramp[3])
    hline(img, x, x + w - 1, y + h - 1, ramp[1])
    for sx in range(x + 4, x + w - 1, 9):
        for j in range(h - 1):
            px(img, sx, y + j, ramp[2])


# ---------------------------------------------------------------------------
# Openings and furniture
# ---------------------------------------------------------------------------

def win4(img, x, y, w=8, h=9, lit=False, shutters=False):
    """4-pane window: wood frame, blue glass, cross mullion, projecting sill."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y, w, h, BOARD[1])
    g = T.GLASS_LIT if lit else T.GLASS
    gd = (200, 160, 90, 255) if lit else T.GLASS_DARK
    gh = (250, 226, 168, 255) if lit else GLASS_HI
    rect(img, x + 1, y + 1, w - 2, h - 3, g)
    hline(img, x + 1, x + w - 2, y + h - 3, gd)
    for i in range(1, min(3, w - 2)):
        px(img, x + i, y + 1, gh)
    px(img, x + 1, y + 2, gh)
    vline(img, x + w // 2, y + 1, y + h - 3, BOARD[2])
    hline(img, x + 1, x + w - 2, y + (h - 2) // 2, BOARD[2])
    hline(img, x, x + w - 1, y, BOARD[3])
    hline(img, x - 1, x + w, y + h - 2, LEDGE[4])            # sill
    hline(img, x - 1, x + w, y + h - 1, LEDGE[1])
    if shutters:
        for sx in (x - 3, x + w):
            rect(img, sx, y, 3, h - 2, BOARD[1])
            vline(img, sx + 1, y + 1, y + h - 4, BOARD[3])


def arch_win(img, x, y, w, h, lit=False, glass=None):
    """Round-headed window — chapels, temples, gable fans."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    g = glass or (T.GLASS_LIT if lit else T.GLASS)
    gd = (200, 160, 90, 255) if lit else T.GLASS_DARK
    r = w / 2.0
    cx = x + (w - 1) / 2.0
    for j in range(h):
        if j < r:
            dy = r - 1 - j
            half = (max(0.0, r * r - dy * dy)) ** 0.5
            x0, x1 = int(round(cx - half)), int(round(cx + half))
        else:
            x0, x1 = x, x + w - 1
        hline(img, x0, x1, y + j, BOARD[1])
        if x1 - x0 >= 2:
            hline(img, x0 + 1, x1 - 1, y + j, g if j % 3 else gd)
    if w >= 6:
        vline(img, x + w // 2, y + 2, y + h - 2, BOARD[1])
    if h >= 9:
        hline(img, x + 1, x + w - 2, y + h - h // 3, BOARD[1])
    hline(img, x - 1, x + w, y + h - 1, LEDGE[4])


def plank_door(img, x, y, w=11, h=16, arched=True, ramp=BOARD, studs=True):
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y, w, h, ramp[1])
    for sx in range(x + 1, x + w - 1, 3):
        vline(img, sx, y + 1, y + h - 1, ramp[2])
        vline(img, sx + 1, y + 1, y + h - 1, ramp[3])
    if arched:
        for i in range(2):
            px(img, x + i, y + 1 - i, (0, 0, 0, 0))
            px(img, x + w - 1 - i, y + 1 - i, (0, 0, 0, 0))
        hline(img, x + 2, x + w - 3, y, BEAM_DK)
        px(img, x + 1, y + 1, BEAM_DK)
        px(img, x + w - 2, y + 1, BEAM_DK)
    hline(img, x, x + w - 1, y + 2, BEAM_DK)                 # lintel band
    hline(img, x, x + w - 1, y + h - 1, BEAM_DK)
    vline(img, x, y + 2, y + h - 1, BEAM_DK)
    vline(img, x + w - 1, y + 2, y + h - 1, BEAM_DK)
    if studs:
        px(img, x + w // 2 - 2, y + h // 2 + 1, DOOR_DOT)
        px(img, x + w // 2 + 2, y + h // 2 + 1, DOOR_DOT)


def double_door(img, x, y, w, h, ramp=BOARD, iron=True):
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y, w, h, ramp[1])
    for sx in range(x + 1, x + w - 1, 3):
        vline(img, sx, y + 1, y + h - 2, ramp[2])
        vline(img, sx + 1, y + 1, y + h - 2, ramp[3])
    vline(img, x + w // 2, y + 1, y + h - 1, BEAM_DK)
    vline(img, x + w // 2 - 1, y + 1, y + h - 1, ramp[1])
    hline(img, x, x + w - 1, y, BEAM_DK)
    hline(img, x, x + w - 1, y + h - 1, BEAM_DK)
    vline(img, x, y, y + h - 1, BEAM_DK)
    vline(img, x + w - 1, y, y + h - 1, BEAM_DK)
    if iron:
        for yy in (y + 3, y + h - 5):
            hline(img, x + 1, x + w // 2 - 2, yy, IRON_M[2])
            hline(img, x + w // 2 + 1, x + w - 2, yy, IRON_M[2])
            hline(img, x + 1, x + w // 2 - 2, yy + 1, IRON_M[1])
            hline(img, x + w // 2 + 1, x + w - 2, yy + 1, IRON_M[1])


def stack(img, x, y_top, w, y_bot, seed=0, ramp=FIELDSTONE, cap=True):
    """Chimney stack rising out of a roof: coursed brick, dark flue, capstone."""
    x, y_top, w, y_bot = int(x), int(y_top), int(w), int(y_bot)
    ashlar(img, x, y_top + 3, w, y_bot - y_top - 2, ramp, seed=seed, bw=5, bh=4)
    if cap:
        rect(img, x - 1, y_top, w + 2, 4, ramp[2])
        hline(img, x - 1, x + w, y_top, ramp[4])
        hline(img, x - 1, x + w, y_top + 3, ramp[0])
        rect(img, x + 1, y_top + 1, w - 2, 2, T.CHARRED[0])
        hline(img, x + 1, x + w - 2, y_top + 1, T.CHARRED[1])
    T.shade_band(img, x + w - 2, y_top, 2, y_bot - y_top, strength=1)


def awning_stripes(img, x, y, w, h=6, a=None, b=LEDGE, period=4):
    a = a or CLOTH_RAMP
    for i in range(int(w)):
        lit = (i // period) % 2 == 0
        stripe = a[2] if lit else b[4]
        shade = a[1] if lit else b[3]
        vline(img, x + i, y, y + h - 2, stripe)
        px(img, x + i, y, a[3] if lit else b[4])
        px(img, x + i, y + h - 2, shade)
        if i % period in (1, 2):
            px(img, x + i, y + h - 1, shade)


def hang_sign(img, x, y, emblem, w=11, h=12):
    """Wrought bracket + a board hung on two links, carrying a shield emblem."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    hline(img, x + 1, x + w + 4, y, IRON_M[1])                # bracket arm
    hline(img, x + 1, x + w + 4, y + 1, IRON_M[3])
    for i in range(3):                                        # angle stay
        px(img, x + w + 2 - i, y + 2 + i, IRON_M[2])
    px(img, x + 2, y + 2, IRON_M[2])                          # links
    px(img, x + w - 3, y + 2, IRON_M[2])
    rect(img, x, y + 3, w, h, BOARD[1])
    rect(img, x + 1, y + 4, w - 2, h - 2, BOARD[2])
    hline(img, x + 1, x + w - 2, y + 4, BOARD[3])
    hline(img, x + 1, x + w - 2, y + h + 1, BOARD[0])
    cx, cy = x + w // 2, y + 6                                # shield emblem
    rect(img, cx - 3, cy, 7, 4, emblem)
    hline(img, cx - 2, cx + 2, cy + 4, emblem)
    hline(img, cx - 1, cx + 1, cy + 5, emblem)
    px(img, cx, cy + 6, emblem)
    hline(img, cx - 2, cx + 1, cy, mid(emblem, (255, 255, 255, 255)))


def barrel(img, x, y, w=7, h=9):
    """A cask seen from the front: bulged staves, two iron hoops, lit rim."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    for j in range(h):
        bulge = 1 if 1 < j < h - 2 else 0
        x0, x1 = x - bulge, x + w - 1 + bulge
        for xx in range(x0, x1 + 1):
            u = (xx - x0) / float(max(1, x1 - x0))
            c = TIMBER[1] if u < 0.13 or u > 0.87 else (
                TIMBER[3] if 0.20 < u < 0.44 else TIMBER[2])
            px(img, xx, y + j, c)
    hline(img, x - 1, x + w, y + 2, IRON_M[2])
    hline(img, x - 1, x + w, y + h - 3, IRON_M[2])
    hline(img, x + 1, x + w - 2, y, TIMBER[4])              # lit top rim
    hline(img, x + 1, x + w - 2, y + h - 1, TIMBER_DK[0])
    px(img, x, y, (0, 0, 0, 0))
    px(img, x + w - 1, y, (0, 0, 0, 0))
    px(img, x, y + h - 1, (0, 0, 0, 0))
    px(img, x + w - 1, y + h - 1, (0, 0, 0, 0))


def crate(img, x, y, s=8):
    rect(img, x, y, s, s, TIMBER[2])
    hline(img, x, x + s - 1, y, TIMBER[4])
    hline(img, x, x + s - 1, y + s - 1, TIMBER[0])
    vline(img, x, y, y + s - 1, TIMBER[1])
    vline(img, x + s - 1, y, y + s - 1, TIMBER[1])
    for i in range(s):
        px(img, x + i, y + i, TIMBER[3])
        px(img, x + i, y + s - 1 - i, TIMBER[3])


def cylinder_shade(img, spans, dark=1):
    """Darken the outer columns of a round body so it reads as a cylinder."""
    for y, x0, x1 in spans:
        w = x1 - x0 + 1
        if w < 6:
            continue
        e = max(1, w // 9)
        T.shade_band(img, x0, y, e + 1, 1, strength=2)
        T.shade_band(img, x1 - e, y, e + 1, 1, strength=dark)


# ---------------------------------------------------------------------------
# Ridge-toward-camera geometry (the reference camera)
# ---------------------------------------------------------------------------
# townstyle.gable_house draws the reference house: the ridge runs FRONT-TO-BACK
# so two roof planes meet on a vertical ridge, the near end closes in a gable
# pointing up, and the roof silhouette is a hexagon — short far eave, sides
# flaring with perspective, chevron bottom edge. Under the chevron sit the
# boarded gable, the facade and the fieldstone footing.
#
# gable_house builds its own canvas and outlines itself, so anything bolted on
# afterwards is drawn over the returned image and re-outlined. The helpers here
# reproduce its interior geometry exactly so those additions land on the wall
# instead of floating beside it.


def fit_half(w, margin=3):
    """Half-width of the near eave that still leaves `margin` px for the
    outline. Kept an exact integer so the roof is symmetric about cx."""
    return (w // 2 - margin) / float(w)


def gable_geom(w, h, *, roof_frac, top_half, bot_half, gable_rise, body_half,
               base_frac):
    """The resolved interior geometry of a townstyle.gable_house call."""
    cx = w // 2
    roof_h = max(14, int(h * roof_frac))
    rise = gable_rise * roof_h
    bod = int(body_half * w)
    apex_y = int(roof_h - rise)
    base_h = max(8, int(h * base_frac))
    wall_y = roof_h - 2
    body_bot = h - 1
    stone_top = body_bot - base_h
    return {
        "w": w, "h": h, "cx": cx, "roof_h": roof_h,
        "top_half": top_half * w, "half_bot": bot_half * w, "rise": rise,
        "bod": bod, "body_x": cx - bod, "body_w": bod * 2,
        "apex_y": apex_y, "wall_y": wall_y, "face_y": wall_y,
        "wall_top": wall_y, "stone_top": stone_top, "low_y": stone_top,
        "base_h": base_h, "body_bot": body_bot, "base_y": body_bot,
        "body_h": body_bot - wall_y + 1, "lower_h": base_h,
        "upper_h": stone_top - wall_y,
    }


def roof_half_at(g, y):
    """Half-width of the roof hexagon on canvas row `y`."""
    t = min(1.0, max(0.0, y / float(max(1, g["roof_h"] - 1))))
    return g["top_half"] + (g["half_bot"] - g["top_half"]) * t


def roof_row_at(g, dx):
    """The row where the gable's chevron underside sits `dx` px off centre —
    i.e. where a stack standing at that offset breaks through the slates."""
    d = min(1.0, abs(dx) / max(1.0, g["half_bot"]))
    return int(round(g["roof_h"] - g["rise"] * (1.0 - d))) - 1


def slate_cone(img, cx, y, h, half_bot, ramp, seed=0, eaves=1, flare=1.0,
               shoulder=0.0, pitch_pow=1.0, ridge=True):
    """A steep pointed cap in the houses' own idiom: two planes meeting on a
    vertical ridge, the left plane dimmed, chunky staggered slates.

    Towers, spires, turret helms and canopies all use this, which is what puts
    them on the same camera and in the same material as the roofs.
    """
    cx = int(cx)
    left, right = [], []
    for i in range(int(h)):
        t = i / float(max(1, h - 1))
        hw = shoulder + (t ** pitch_pow) * (half_bot - shoulder)
        if i >= h - eaves:
            hw += (i - (h - eaves - 1)) * flare
        yy = int(y) + i
        for x in range(int(round(cx - hw)), int(round(cx + hw)) + 1):
            (left if x < cx else right).append((x, yy))
    T.slate_field(img, left, ramp, seed=seed, dim=0.80)
    T.slate_field(img, right, ramp, seed=seed + 1, dim=1.0)
    if ridge:
        vline(img, cx, y, y + h - 1, ramp[0])
        vline(img, cx - 1, y, y + h - 1, ramp[3])
    # crisp verges and an eave lip, redrawn over the slates
    for i in range(int(h)):
        t = i / float(max(1, h - 1))
        hw = shoulder + (t ** pitch_pow) * (half_bot - shoulder)
        if i >= h - eaves:
            hw += (i - (h - eaves - 1)) * flare
        yy = int(y) + i
        px(img, int(round(cx - hw)), yy, ramp[0])
        px(img, int(round(cx + hw)), yy, ramp[0])
    yy = int(y) + int(h) - 1
    hw = half_bot + eaves * flare
    hline(img, int(round(cx - hw)), int(round(cx + hw)), yy, ramp[0])


def slate_panel(img, x, y, w, h, ramp, seed=0, dim=1.0):
    """A flat rectangle of the same chunky slates — canopies, lean-to roofs."""
    pts = [(xx, yy) for yy in range(int(y), int(y + h))
           for xx in range(int(x), int(x + w))]
    T.slate_field(img, pts, ramp, seed=seed, dim=dim)
    hline(img, x, x + w - 1, y + h - 1, ramp[0])


def ashlar_tile(img, x, y, w, h, ramp=None, bw=8, bh=5, seed=0):
    """Dressed blocks whose tone depends only on the block's grid position, so
    a strip built from this repeats without a visible seam. Fort walls need
    this; the random-toned `ashlar` above does not tile."""
    ramp = ramp or FIELDSTONE
    x, y, w, h = int(x), int(y), int(w), int(h)
    rect(img, x, y, w, h, ramp[0])
    for row, yy in enumerate(range(y, y + h, bh)):
        off = (bw // 2) if row % 2 else 0
        for bx in range(x - off - bw, x + w + bw, bw):
            col = bx // bw
            tone = ramp[[2, 3, 2, 4, 3, 2, 1, 3][(col * 5 + row * 3 + seed) % 8]]
            x0, x1 = max(x, bx), min(x + w - 1, bx + bw - 2)
            y1 = min(yy + bh - 2, y + h - 1)
            if x1 < x0 or y1 < yy:
                continue
            for yyy in range(yy, y1 + 1):
                hline(img, x0, x1, yyy, tone)
            hline(img, x0, x1, yy, ramp[4] if tone != ramp[4] else ramp[3])
            hline(img, x0, x1, y1, ramp[1])


def dark_bay(img, x, y, w, h, ramp=None):
    """A recessed opening: near-black interior graded lighter toward the back,
    with a lintel shadow. Shop bays, forge bays, stalls and adits share it."""
    ramp = ramp or TIMBER_DK
    x, y, w, h = int(x), int(y), int(w), int(h)
    for j in range(h):
        t = j / float(max(1, h - 1))
        c = ramp[0] if t < 0.62 else mid(ramp[0], ramp[1])
        hline(img, x, x + w - 1, y + j, c)
    hline(img, x, x + w - 1, y, T.CHARRED[0])
    if h > 2:
        hline(img, x, x + w - 1, y + 1, T.CHARRED[1])


# ---------------------------------------------------------------------------
# The house composite
# ---------------------------------------------------------------------------

def wall_band(img, x, y, w, h, kind="board", ramp=BOARD, seed=0):
    """The one strip of wall visible beneath a steep eave, in `kind` material.

    Every structure in the town — village cottage or city guild hall — shows
    exactly this much wall, which is what keeps them on one camera.
    """
    if kind == "board":
        timberframe(img, x, y, w, h, seed=seed, ramp=ramp)
    elif kind == "plaster":
        plaster_panel(img, x, y, w, h, seed=seed, frame=False)
        half_timber(img, x, y, w, h)
    elif kind == "plank":
        boards_v(img, x, y, w, h, ramp, seed=seed, pw=5)
        for sx in (x, x + w - 2):
            vline(img, sx, y, y + h - 1, POST)
            vline(img, sx + 1, y, y + h - 1, POST_LIT)
        hline(img, x, x + w - 1, y + h - 1, BEAM_DK)
    elif kind == "lap":
        boards_h(img, x, y, w, h, ramp, seed=seed, ph=5)
        for sx in (x, x + w - 2):
            vline(img, sx, y, y + h - 1, POST)
            vline(img, sx + 1, y, y + h - 1, POST_LIT)
    elif kind == "stone":
        ashlar(img, x, y, w, h, STONE_PALE, seed=seed, bw=10, bh=6)
    elif kind == "dark":
        ashlar(img, x, y, w, h, STONE_DK, seed=seed, bw=9, bh=5)
    elif kind == "marble":
        ashlar(img, x, y, w, h, STONE_PALE, seed=seed, bw=11, bh=6)
    else:                                              # "field"
        fieldstone(img, x, y, w, h, FIELDSTONE, seed=seed)


def _win_slots(x0, x1, n, ww=8, pitch=3):
    """`n` window x-positions spread evenly across [x0, x1], clipped to what
    actually fits."""
    room = x1 - x0 + 1
    if n <= 0 or room < ww:
        return []
    n = min(n, max(1, (room + pitch) // (ww + pitch)))
    if n == 1:
        return [int(x0 + (room - ww) // 2)]
    gap = (room - n * ww) / float(n - 1)
    return [int(round(x0 + i * (ww + gap))) for i in range(n)]


def shop_awning(img, g, y=None, ramp=None):
    """Cloth canopy hung under the eave on iron stays — a shop's read at a
    glance. Muted stripes, so it accents the facade instead of shouting."""
    ramp = ramp or CLOTH
    x = g["body_x"] - 1
    w = g["body_w"] + 2
    y = g["stone_top"] - 8 if y is None else int(y)
    hline(img, x, x + w - 1, y - 1, BEAM_DK)
    for i in range(w):
        lit = (i // 5) % 2 == 0
        a = ramp[0] if lit else STONE_PALE[3]
        b = desat(a, 0.3)
        vline(img, x + i, y, y + 5, a)
        px(img, x + i, y, mid(a, STONE_PALE[4]))
        px(img, x + i, y + 5, b)
        if i % 5 in (1, 2, 3):
            px(img, x + i, y + 6, b)
    for sx in (x + 1, x + w - 2):                       # stays back to the wall
        px(img, sx, y - 2, IRON_M[2])
        px(img, sx, y - 3, IRON_M[1])


def eave_sign(img, g, emblem, side=-1, w=9, h=11):
    """A trade sign projecting out from under the eave on a wrought bracket.

    Mounted clear of the wall so the board sits against grass rather than
    against the boarding it is nailed to, which is the only way a sign this
    small stays legible at 1x.
    """
    y = g["wall_y"] + 2
    if side < 0:
        x = max(1, g["body_x"] - w - 1)
        arm0, arm1 = x + w - 1, g["body_x"] + 3
    else:
        x = min(g["w"] - w - 2, g["body_x"] + g["body_w"] + 1)
        arm0, arm1 = g["body_x"] + g["body_w"] - 4, x
    hline(img, arm0, arm1, y, IRON_M[1])                 # bracket arm
    hline(img, arm0, arm1, y + 1, IRON_M[3])
    for i in range(3):                                   # angle stay to the wall
        px(img, (arm1 - 2 + i) if side < 0 else (arm0 + 2 - i), y + 2 + i,
           IRON_M[2])
    px(img, x + 1, y + 2, IRON_M[2])                     # links
    px(img, x + w - 2, y + 2, IRON_M[2])
    rect(img, x, y + 3, w, h, TIMBER_DK[0])
    rect(img, x + 1, y + 4, w - 2, h - 2, TIMBER[2])
    hline(img, x + 1, x + w - 2, y + 4, TIMBER[3])
    hline(img, x + 1, x + w - 2, y + h + 1, TIMBER_DK[0])
    cx, cy = x + w // 2, y + 6                           # shield emblem
    rect(img, cx - 2, cy, 5, 3, emblem)
    hline(img, cx - 2, cx + 2, cy + 3, emblem)
    hline(img, cx - 1, cx + 1, cy + 4, emblem)
    px(img, cx, cy + 5, emblem)
    hline(img, cx - 2, cx + 1, cy, mid(emblem, (255, 255, 255, 255)))


def stack_shadow(img, g, side):
    """The shadow a chimney throws down the slope, so it sits ON the roof."""
    chx = int(g["cx"] + side * g["half_bot"] * 0.52)
    top = int(g["roof_h"] * 0.06)
    bot = top + max(10, g["roof_h"] // 3)
    T.shade_band(img, chx - 4, bot, 10, 2, strength=2)


def house(w, h, *, roof=None, roof_frac=0.58, top_frac=0.80, wall="timber",
          seed=0, gable_rise=0.34, body_frac=0.78, base_frac=0.26, margin=3,
          windows=2, lit=True, door=True, gable_window=True, ledge=True,
          chimneys=1, chimney_side=-1, sign=None, awning=False, extra=None,
          fill="slate"):
    """A structure drawn on the reference's camera: the ridge runs toward the
    viewer, so two slate planes meet on a vertical ridge and the near end of the
    roof closes in a gable that points up. Under that chevron sit a boarded
    gable with its little window, the timber facade, and a fieldstone footing.

    Every pitched-roof building in the town — village cottage and city guild
    hall alike — is built from this, so a lane and a boulevard read as one place.
    Proportion is what separates them: `roof_frac` (how much of the sprite the
    roof takes), `top_frac` (how hard the roof flares), `body_frac` (how far the
    eave overhangs) and `base_frac` (how tall the stone footing stands).

    `extra(img, g)` runs just before the final outline, with `g` carrying the
    resolved geometry, so callers can bolt on shopfronts, porticos, forges,
    lean-tos and stalls without losing the shared form.
    """
    roof = roof or SLATE
    bot_half = fit_half(w, margin)
    top_half = bot_half * top_frac
    body_half = bot_half * body_frac
    img = T.gable_house(
        w, h, roof=roof, roof_frac=roof_frac, wall=wall, base="stone",
        seed=seed, top_half=top_half, bot_half=bot_half,
        gable_rise=gable_rise, body_half=body_half, base_frac=base_frac,
        chimney_side=(chimney_side if chimneys else 0), windows=windows,
        lit=lit, door=door, gable_window=gable_window, ledge=ledge,
        fill=fill)

    g = gable_geom(w, h, roof_frac=roof_frac, top_half=top_half,
                   bot_half=bot_half, gable_rise=gable_rise,
                   body_half=body_half, base_frac=base_frac)
    g["roof"], g["seed"], g["wall"] = roof, seed, wall

    if chimneys:
        stack_shadow(img, g, chimney_side)
    # a second stack on the opposite slope is what makes a civic block read
    # grander without leaving the village's visual language
    for i in range(1, chimneys):
        side = -chimney_side if i % 2 else chimney_side
        chx = int(g["cx"] + side * g["half_bot"] * 0.52)
        T.chimney(img, chx - 3, int(g["roof_h"] * 0.06), 7,
                  max(10, g["roof_h"] // 3), FIELDSTONE, seed=seed + 9 + i)
        stack_shadow(img, g, side)

    if awning:
        shop_awning(img, g)
    if sign:
        eave_sign(img, g, sign, side=-1)
    if extra:
        extra(img, g)

    T.outline(img, SOFT)
    return img


# ---------------------------------------------------------------------------
# Shared composition helpers for the structures
# ---------------------------------------------------------------------------

def gable_half(g, y):
    """Half-width of the boarded gable on canvas row `y` — the chevron."""
    d = 1.0 - (g["roof_h"] - y) / float(max(1.0, g["rise"]))
    return int(min(g["bod"], max(0.0, d) * g["half_bot"] * 0.94))


def stone_face(img, g, ramp=None, seed=0, full=True, bw=11, bh=6):
    """Re-skin the gable, facade and footing in dressed stone.

    Painted only where the house is already opaque, so the civic register
    changes the material without touching the silhouette the roof established.
    """
    ramp = ramp or STONE_PALE
    scratch = T.canvas(g["w"], g["h"])
    y0 = g["apex_y"]
    y1 = g["body_bot"] if full else g["stone_top"] - 1
    ashlar(scratch, g["body_x"] - 2, y0, g["body_w"] + 4, y1 - y0 + 1, ramp,
           seed=seed, bw=bw, bh=bh)
    for y in range(y0, y1 + 1):
        half = gable_half(g, y) if y < g["wall_y"] else g["bod"]
        if half <= 0:
            continue
        for x in range(g["cx"] - half, g["cx"] + half + 1):
            c = scratch.getpixel((x, y))
            if c[3] >= 200 and img.getpixel((x, y))[3] >= 200:
                img.putpixel((x, y), c)
    if full:
        ledge_band(img, g["body_x"] - 1, g["body_bot"] - 1, g["body_w"] + 2, 2)


def cargo_doors(img, g, dw, dh=None, iron=True):
    """Wide recessed double doors in the footing — barns, stores, warehouses."""
    dh = dh or min(g["base_h"] - 1, 30)
    dx = g["cx"] - dw // 2
    dy = g["body_bot"] - 1 - dh
    rect(img, dx - 1, dy - 1, dw + 2, dh + 2, BEAM_DK)
    double_door(img, dx, dy, dw, dh)
    T.shade_band(img, dx, dy, dw, 3, strength=2)
    return dx, dy


def loft_hoist(img, g, ramp=None):
    """Hoist beam and pulley poking out of the gable — a working store."""
    ramp = ramp or TIMBER
    cx, y = g["cx"], g["apex_y"] + 1
    rect(img, cx - 3, y, 7, 4, ramp[2])
    hline(img, cx - 3, cx + 3, y, ramp[4])
    hline(img, cx - 3, cx + 3, y + 3, ramp[0])
    vline(img, cx, y + 4, y + 9, IRON_M[2])
    rect(img, cx - 2, y + 9, 5, 3, ramp[1])
    hline(img, cx - 2, cx + 2, y + 9, ramp[3])


def shop_bay(img, g, goods, bw=None, interior=None, counter=True, seed=0):
    """The shared shopfront: a dark bay cut into the footing, a plank counter
    across it, and the trade's own goods laid out on and behind it.

    Bolted on after the house is drawn, so a shop keeps its identity while
    still being unmistakably the same building as its neighbours.
    """
    bw = bw or (g["body_w"] - 8)
    x = g["cx"] - bw // 2
    top = g["stone_top"] - 4
    cy = g["body_bot"] - 13
    dark_bay(img, x, top, bw, cy - top, interior)
    for sx in (x - 2, x + bw):                          # bay posts
        vline(img, sx, top - 1, g["body_bot"] - 1, POST)
        vline(img, sx + 1, top - 1, g["body_bot"] - 1, POST_LIT)
    if counter:
        rect(img, x - 2, cy, bw + 4, 4, TIMBER[2])
        hline(img, x - 2, x + bw + 1, cy, TIMBER[4])
        hline(img, x - 2, x + bw + 1, cy + 3, TIMBER[0])
        boards_v(img, x, cy + 4, bw, g["body_bot"] - cy - 4, TIMBER,
                 seed=seed + 8, pw=5)
        hline(img, x, x + bw - 1, g["body_bot"] - 1, BEAM_DK)
    goods(img, x, cy, bw, top)


# ---------------------------------------------------------------------------
# Village structures
# ---------------------------------------------------------------------------
# Proportion carries the variety: how much sprite the roof takes, how hard it
# flares, how far the eave overhangs, how tall the footing stands, plus the
# choice of grey or warm slate and of boarded, plastered or planked facade.

def house_wood_a():
    return house(64, 80, roof=SLATE, roof_frac=0.58, top_frac=0.80,
                 wall="timber", seed=101, base_frac=0.26, chimney_side=1,
                 windows=2, lit=True)


def house_wood_b():
    return house(64, 80, roof=SLATE_WARM, roof_frac=0.62, top_frac=0.74,
                 wall="plank", seed=112, base_frac=0.23, body_frac=0.74,
                 chimney_side=-1, windows=2, lit=False)


def house_stone_a():
    return house(64, 88, roof=SLATE_COOL, roof_frac=0.53, top_frac=0.84,
                 wall="plaster", seed=123, base_frac=0.34, body_frac=0.80,
                 chimney_side=1, windows=2, lit=True)


def house_wood_c():
    return house(64, 80, roof=SLATE_WARM, roof_frac=0.60, top_frac=0.78,
                 wall="plaster", seed=134, base_frac=0.25, body_frac=0.76,
                 chimney_side=-1, windows=2, lit=True)


def cottage_thatch():
    """The one straw roof left in town: same form and camera, softer ramp and
    a squat, hard-flaring profile so it still reads as the poorest house."""
    return house(64, 72, roof=T.STRAW, roof_frac=0.60, top_frac=0.70,
                 wall="timber", seed=145, base_frac=0.24, body_frac=0.72,
                 gable_rise=0.38, chimney_side=1, windows=2, lit=True,
                 fill="thatch")


def _farmhouse_extra(img, g):
    """Lean-to woodshed against the right flank, under its own slate pitch."""
    x0 = g["body_x"] + g["body_w"] - 2
    x1 = g["w"] - 3
    top = g["stone_top"] - 6
    boards_v(img, x0, top + 5, x1 - x0 + 1, g["body_bot"] - top - 5, TIMBER,
             seed=61, pw=5)
    slate_panel(img, x0, top, x1 - x0 + 1, 6, g["roof"], seed=62, dim=0.92)
    vline(img, x1, top + 6, g["body_bot"] - 1, POST)
    hline(img, x0, x1, g["body_bot"] - 1, BEAM_DK)
    ledge_band(img, x0, g["body_bot"] - 1, x1 - x0 + 1, 2)
    barrel(img, x0 + 2, g["body_bot"] - 11)
    crate(img, x0 + 9, g["body_bot"] - 10, 7)
    for i in range(4):                                    # split logs stacked
        px(img, x0 + 3 + i * 3, top + 8, TIMBER_PALE[3])
        px(img, x0 + 3 + i * 3, top + 9, TIMBER_PALE[1])


def farmhouse():
    return house(80, 80, roof=SLATE, roof_frac=0.55, top_frac=0.82,
                 wall="timber", seed=156, base_frac=0.28, body_frac=0.74,
                 chimney_side=-1, windows=2, lit=True, extra=_farmhouse_extra)


def _storehouse_extra(img, g):
    cargo_doors(img, g, 26)
    loft_hoist(img, g)
    crate(img, g["body_x"] + 3, g["body_bot"] - 9, 8)
    crate(img, g["body_x"] + 3, g["body_bot"] - 17, 8)
    barrel(img, g["body_x"] + g["body_w"] - 10, g["body_bot"] - 10)


def storehouse():
    return house(72, 72, roof=SLATE, roof_frac=0.48, top_frac=0.86,
                 wall="plank", seed=167, base_frac=0.34, body_frac=0.80,
                 gable_rise=0.30, chimneys=0, windows=2, lit=False, door=False,
                 gable_window=True, extra=_storehouse_extra)


def _chapel_extra(img, g):
    """Arched windows and a studded west door instead of the domestic ones."""
    stone_face(img, g, STONE_PALE, seed=51, bw=10, bh=6)
    wy = g["wall_y"] + 2
    for sx in (g["body_x"] + 4, g["body_x"] + g["body_w"] - 13):
        arch_win(img, sx, wy, 9, g["stone_top"] - wy + 6, lit=(sx < g["cx"]))
    dh = min(g["base_h"] - 3, 20)
    plank_door(img, g["cx"] - 6, g["body_bot"] - 1 - dh, 13, dh)
    px(img, g["cx"], g["body_bot"] - 1 - dh + 8, BRASS[3])


def chapel_small():
    """Nave on the village camera, with a bell flèche standing on the ridge."""
    w, h = 56, 96
    img = T.canvas(w, h)
    off = 28
    body = house(w, h - off, roof=SLATE_COOL, roof_frac=0.50, top_frac=0.76,
                 wall="plaster", seed=178, base_frac=0.40, body_frac=0.78,
                 chimneys=0, windows=0, door=False, gable_window=False,
                 extra=_chapel_extra)
    T.paste(img, body, 0, off)
    # bell stage: a boarded box straddling the ridge, under a steep slate cone
    cx = w // 2
    bx, bw_, by, bh_ = cx - 8, 17, off - 12, 18
    fieldstone(img, bx, by, bw_, bh_, STONE_PALE, seed=52)
    ledge_band(img, bx - 1, by + bh_ - 2, bw_ + 2, 2)
    ledge_band(img, bx - 1, by - 2, bw_ + 2, 2)
    dark_bay(img, bx + 4, by + 3, 9, 11, STONE_DK)         # belfry opening
    rect(img, bx + 6, by + 6, 5, 5, BRASS[2])              # the bell
    hline(img, bx + 5, bx + 11, by + 10, BRASS[1])
    px(img, bx + 8, by + 5, BRASS[4])
    px(img, bx + 8, by + 11, BRASS[1])
    slate_cone(img, cx, 4, by - 4, 11.0, SLATE_COOL, seed=53, eaves=2,
               flare=1.5, shoulder=0.5)
    vline(img, cx, 1, 5, BRASS[2])                         # cross finial
    hline(img, cx - 2, cx + 2, 3, BRASS[3])
    px(img, cx, 1, BRASS[4])
    T.outline(img, SOFT)
    return img


def _fish_goods(img, x, cy, cw, top):
    for i in range(4):                                     # the catch on ice
        fx = x + 3 + i * 8
        rect(img, fx, cy - 4, 6, 3, FIELDSTONE[4])
        px(img, fx, cy - 3, FIELDSTONE[2])
        px(img, fx + 5, cy - 4, FIELDSTONE[2])
        px(img, fx + 4, cy - 4, WATER_M[3])
        px(img, fx + 1, cy - 3, STONE_DK[4])
    for i in range(2):                                     # drying rack above
        hy = top + 3 + i * 7
        hline(img, x + 2, x + cw - 3, hy - 2, IRON_M[2])
        for j in range(3):
            fx = x + 4 + j * 10
            rect(img, fx, hy, 8, 4, FIELDSTONE[3])
            hline(img, fx + 1, fx + 6, hy, FIELDSTONE[4])
            px(img, fx, hy + 1, FIELDSTONE[1])
            px(img, fx + 7, hy + 2, FIELDSTONE[1])
            px(img, fx + 2, hy + 1, STONE_DK[4])
            vline(img, fx + 4, hy - 2, hy - 1, IRON_M[3])


def _fishmonger_extra(img, g):
    shop_bay(img, g, _fish_goods, seed=63)
    shop_awning(img, g, y=g["stone_top"] - 7)
    barrel(img, g["body_x"] + 1, g["body_bot"] - 10)


def fishmonger():
    return house(64, 64, roof=SLATE_WARM, roof_frac=0.50, top_frac=0.82,
                 wall="plank", seed=189, base_frac=0.36, body_frac=0.80,
                 gable_rise=0.30, chimneys=0, windows=0, door=False,
                 extra=_fishmonger_extra)


def _barn_extra(img, g):
    cargo_doors(img, g, 34)
    loft_hoist(img, g)
    for sx in (g["body_x"] + 6, g["body_x"] + g["body_w"] - 15):
        win4(img, sx, g["wall_y"] + 4, 9, 10, lit=(sx < g["cx"]))
    for i in range(5):                                     # hay spilling out
        px(img, g["cx"] - 18 + i * 9, g["stone_top"] - 1, STRAW[3])
        px(img, g["cx"] - 17 + i * 9, g["stone_top"], STRAW[2])


def barn():
    return house(96, 88, roof=SLATE_WARM, roof_frac=0.56, top_frac=0.86,
                 wall="plank", seed=210, base_frac=0.32, body_frac=0.82,
                 gable_rise=0.32, chimneys=0, windows=0, door=False,
                 extra=_barn_extra)


def _smithy_extra(img, g):
    """Open forge bay on the right: dark shed, glowing hearth, anvil, tools."""
    bx = g["body_x"] + g["body_w"] - 30
    by = g["stone_top"] - 6
    bot = g["body_bot"] - 1
    dark_bay(img, bx, by, 28, bot - by + 1)
    for sx in (bx - 2, bx + 28):
        vline(img, sx, by - 2, bot, POST)
        vline(img, sx + 1, by - 2, bot, POST_LIT)
    hx, hy = bx + 3, bot - 14
    fieldstone(img, hx, hy, 13, 14, STONE_DK, seed=44, mortar=T.CHARRED[1])
    rect(img, hx + 3, hy + 4, 7, 7, T.FIRE[1])             # the forge glow
    rect(img, hx + 4, hy + 6, 5, 4, T.FIRE[2])
    rect(img, hx + 5, hy + 7, 3, 2, T.FIRE[4])
    px(img, hx + 5, hy + 3, T.FIRE[3])
    px(img, hx + 8, hy + 2, T.FIRE[2])
    for i in range(5):                                     # firelight on the bay
        px(img, hx + 14 + i, hy + 5 + (i % 3), T.FIRE[3])
    ax, ay = bx + 19, bot - 9
    rect(img, ax, ay, 8, 3, IRON_M[2])                     # anvil
    hline(img, ax, ax + 7, ay, IRON_M[4])
    rect(img, ax + 2, ay + 3, 3, 3, IRON_M[1])
    rect(img, ax + 1, ay + 6, 5, 2, IRON_M[2])
    rect(img, ax - 2, ay + 8, 9, 1, TIMBER[1])
    vline(img, bx + 24, by + 3, by + 9, IRON_M[3])         # tools on the wall
    px(img, bx + 24, by + 10, IRON_M[4])
    vline(img, bx + 21, by + 3, by + 8, TIMBER[2])
    rect(img, bx + 20, by + 8, 3, 2, IRON_M[2])
    barrel(img, g["body_x"] + 2, g["body_bot"] - 10)


def smithy():
    return house(80, 80, roof=SLATE, roof_frac=0.55, top_frac=0.84,
                 wall="timber", seed=201, base_frac=0.32, body_frac=0.80,
                 chimneys=2, chimney_side=-1, windows=1, lit=True, door=False,
                 sign=IRON_M[3], extra=_smithy_extra)


def _dock_extra(img, g):
    """Trade the footing for a plank deck on pilings over harbour water."""
    w, h = g["w"], g["h"]
    deck_y = g["body_bot"] - 8
    for y in range(deck_y, h):                             # water first
        for x in range(2, w - 2):
            n = (x * 3 + y * 5) % 11
            c = WATER_M[3] if n < 3 else (WATER_M[1] if (x * 7 + y * 2) % 13 < 2
                                          else WATER_M[2])
            px(img, x, y, c)
        px(img, 2, y, WATER_M[1])
        px(img, w - 3, y, WATER_M[1])
    for sx in (6, 20, 48, 63):                             # pilings
        vline(img, sx, deck_y, h - 1, TIMBER_DK[1])
        vline(img, sx + 1, deck_y, h - 1, TIMBER_DK[2])
    rect(img, 3, deck_y - 4, w - 6, 5, TIMBER[2])          # the deck
    for sx in range(3, w - 3, 5):
        vline(img, sx, deck_y - 4, deck_y, TIMBER[1])
    hline(img, 3, w - 4, deck_y - 4, TIMBER[4])
    hline(img, 3, w - 4, deck_y, TIMBER[0])
    T.shade_band(img, 3, deck_y - 4, w - 6, 2, strength=2)
    dh = min(14, deck_y - g["stone_top"] - 3)
    if dh >= 8:
        plank_door(img, g["cx"] - 6, deck_y - 4 - dh, 12, dh)
    for i in range(9):                                     # net drying on deck
        px(img, 6 + i, deck_y - 6 - (i % 2), STONE_PALE[3])
        px(img, 6 + i, deck_y - 7 - (i % 2), STONE_PALE[2])
    barrel(img, w - 13, deck_y - 13)


def dock_house():
    return house(72, 72, roof=SLATE_COOL, roof_frac=0.48, top_frac=0.80,
                 wall="plank", seed=212, base_frac=0.30, body_frac=0.78,
                 chimneys=1, chimney_side=1, windows=2, lit=True, door=False,
                 extra=_dock_extra)


# --- structures with no pitched roof of their own --------------------------
# These keep their own forms — a wall is not a house — but take the same
# palette, the same soft outline, the same slate technique on every cap and
# the same camera, so they belong to the town rather than visiting it.

def windmill():
    w, h = 80, 128
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 26)
    base_y = h - 4
    cx = (w - 1) / 2.0
    tower_top = 40
    spans = cylinder_body(img, cx, tower_top, base_y,
                          [(0.0, 13), (1.0, 23)], FIELDSTONE, seed=81)
    ledge_band(img, int(cx - 24), base_y + 1, 49, 3)
    gy = tower_top + 26                                    # gallery / balcony
    rect(img, int(cx - 22), gy, 45, 3, TIMBER[1])
    hline(img, int(cx - 22), int(cx + 22), gy, TIMBER[3])
    for sx in range(int(cx - 21), int(cx + 22), 5):
        vline(img, sx, gy + 3, gy + 6, TIMBER[1])
    hline(img, int(cx - 21), int(cx + 21), gy + 6, TIMBER[2])
    T.shade_band(img, int(cx - 22), gy + 7, 45, 2, strength=2)
    slate_cone(img, cx, 8, 34, 17.0, SLATE, seed=82, eaves=2, flare=1.5,
               shoulder=1.0, pitch_pow=1.25)
    T.shade_band(img, int(cx - 17), tower_top, 35, 3, strength=2)
    rect(img, int(cx - 2), 20, 5, 6, TIMBER_DK[1])         # windshaft stub
    px(img, int(cx), 21, TIMBER[3])
    win4(img, int(cx - 4), tower_top + 8, 8, 9, lit=True)
    win4(img, int(cx - 16), gy + 12, 8, 9)
    win4(img, int(cx + 9), gy + 12, 8, 9)
    plank_door(img, int(cx - 6), base_y - 18, 12, 19)
    T.outline(img, SOFT)
    return img


def windmill_blades(burnt=False):
    w = h = 64
    img = T.canvas(w, h)
    cx = cy = 31.5
    wood = T.CHARRED if burnt else TIMBER_DK
    sail = T.CHARRED if burnt else STONE_PALE
    for arm in range(4):
        for t in range(4, 30):
            if arm == 0:
                x, y = cx, cy - t
            elif arm == 1:
                x, y = cx + t, cy
            elif arm == 2:
                x, y = cx, cy + t
            else:
                x, y = cx - t, cy
            if arm % 2 == 0:
                vline(img, int(x), int(y), int(y), wood[1])
                px(img, int(x) - 1, int(y), wood[2])
                px(img, int(x) + 1, int(y), wood[2])
                if t > 6:
                    off = 2 if arm == 0 else -8
                    for i in range(6):
                        edge = (i in (0, 5)) or t in (7, 28)
                        c = wood[1] if edge else (
                            sail[3] if (t + i) % 3 else sail[2])
                        px(img, int(x) + off + i, int(y), c)
            else:
                px(img, int(x), int(y), wood[1])
                px(img, int(x), int(y) - 1, wood[2])
                px(img, int(x), int(y) + 1, wood[2])
                if t > 6:
                    off = 2 if arm == 1 else -8
                    for i in range(6):
                        edge = (i in (0, 5)) or t in (7, 28)
                        c = wood[1] if edge else (
                            sail[3] if (t + i) % 3 else sail[2])
                        px(img, int(x), int(y) + off + i, c)
    rect(img, 28, 28, 8, 8, wood[2])                       # hub
    hline(img, 28, 35, 28, wood[3])
    hline(img, 28, 35, 35, wood[0])
    for cxy in ((28, 28), (35, 28), (28, 35), (35, 35)):
        px(img, cxy[0], cxy[1], (0, 0, 0, 0))
    rect(img, 30, 30, 4, 4, IRON_M[2])
    px(img, 31, 31, IRON_M[4])
    if burnt:
        rng = random.Random(88)
        d = img.load()
        for _ in range(60):
            x, y = rng.randrange(w), rng.randrange(h)
            if d[x, y][3] >= 200:
                d[x, y] = T.FIRE[1] if rng.random() < 0.3 else T.CHARRED[0]
    T.outline(img, SOFT)
    return img


def well():
    w, h = 32, 40
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 12)
    base_y = h - 3
    fieldstone(img, 4, 26, 24, base_y - 25, FIELDSTONE, seed=91)
    rect(img, 8, 24, 16, 3, FIELDSTONE[3])
    hline(img, 7, 24, 24, FIELDSTONE[4])
    rect(img, 10, 25, 12, 2, STONE_DK[0])                  # dark water hole
    ledge_band(img, 3, base_y + 1, 26, 2)
    for sx in (7, 23):                                     # canopy posts
        vline(img, sx, 13, 27, POST)
        vline(img, sx + 1, 13, 27, POST_LIT)
    slate_cone(img, 15, 1, 13, 11.0, SLATE, seed=92, eaves=1, flare=1.5,
               shoulder=0.5)
    T.shade_band(img, 5, 14, 22, 2, strength=2)
    hline(img, 8, 23, 16, TIMBER[1])                       # winch
    hline(img, 8, 23, 17, TIMBER[3])
    vline(img, 15, 18, 21, IRON_M[2])
    rect(img, 13, 21, 6, 5, TIMBER[2])                     # bucket
    hline(img, 13, 18, 21, TIMBER[4])
    hline(img, 13, 18, 23, IRON_M[2])
    hline(img, 13, 18, 25, TIMBER[0])
    vline(img, 25, 17, 19, TIMBER[1])
    T.outline(img, SOFT)
    return img


def market_stall():
    w, h = 48, 48
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 20)
    base_y = h - 3
    for sx in (3, 42):
        vline(img, sx, 10, base_y, POST)
        vline(img, sx + 1, 10, base_y, POST_LIT)
    for i in range(44):                                    # cloth canopy
        lit = (i // 5) % 2 == 0
        a = CLOTH[0] if lit else STONE_PALE[3]
        b = desat(a, 0.3)
        vline(img, 2 + i, 6, 12, a)
        px(img, 2 + i, 6, mid(a, STONE_PALE[4]))
        px(img, 2 + i, 12, b)
        if i % 5 in (1, 2, 3):
            px(img, 2 + i, 13, b)
    hline(img, 2, 45, 5, TIMBER_DK[1])
    T.shade_band(img, 4, 14, 40, 3, strength=2)
    rect(img, 4, 30, 40, 4, TIMBER[2])                     # counter
    hline(img, 3, 44, 30, TIMBER[4])
    hline(img, 4, 43, 33, TIMBER[0])
    boards_v(img, 5, 34, 38, base_y - 34, TIMBER, seed=95, pw=5)
    ledge_band(img, 3, base_y + 1, 42, 2)
    for i, c in enumerate(CLOTH):                          # goods on the counter
        gx = 7 + i * 9
        rect(img, gx, 26, 6, 4, c)
        hline(img, gx + 1, gx + 4, 26, mid(c, (255, 255, 255, 255)))
        px(img, gx, 26, (0, 0, 0, 0))
        px(img, gx + 5, 26, (0, 0, 0, 0))
    barrel(img, 36, 21, 7, 9)
    T.outline(img, SOFT)
    return img


def mine_entrance():
    w, h = 80, 72
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 34)
    base_y = h - 3
    spans = spans_profile(6, base_y - 5, (w - 1) / 2.0,
                          [(0.0, 12), (0.35, 27), (1.0, 38)])
    fill_spans(img, spans, FIELDSTONE[1])
    sd = spans_dict(spans)
    rng = random.Random(96)
    for y in range(6, base_y + 1):
        a, b = sd[y]
        for x in range(a, b + 1):
            n = (x * 5 + y * 11) % 13
            c = FIELDSTONE[2] if n < 6 else (FIELDSTONE[3] if n < 10
                                             else FIELDSTONE[1])
            px(img, x, y, c)
        hline(img, a, min(a + 2, b), y, FIELDSTONE[1])
        hline(img, max(a, b - 2), b, y, STONE_DK[2])
    for _ in range(70):                                    # crag facets
        x = rng.randrange(6, w - 6)
        y = rng.randrange(8, base_y)
        if sd.get(y) and sd[y][0] <= x <= sd[y][1]:
            for i in range(rng.randrange(2, 6)):
                px(img, x + i, y + i,
                   FIELDSTONE[4] if rng.random() < 0.4 else STONE_DK[2])
    for i, (y, a, b) in enumerate(spans[:9]):              # turf on the crown
        for x in range(a, b + 1):
            if (x * 7 + y * 5) % 11 < (6 - i):
                px(img, x, y, T.GRASS[2] if (x + y) % 3 else T.GRASS[3])
                if i and (x * 3 + y) % 4 == 0:
                    px(img, x, y - 1, T.GRASS[1])
    ax, aw, ah = w // 2 - 13, 26, 30                       # timbered adit
    ay = base_y - ah + 1
    dark_bay(img, ax, ay, aw, ah, STONE_DK)
    for i in range(6):                                     # arched head
        hline(img, ax, ax + 3 - i, ay + i, FIELDSTONE[2])
        hline(img, ax + aw - 4 + i, ax + aw - 1, ay + i, FIELDSTONE[2])
    for sx in (ax - 5, ax + aw + 1):
        rect(img, sx, ay - 3, 5, ah + 3, TIMBER_DK[1])
        vline(img, sx + 1, ay - 3, base_y, TIMBER[3])
        vline(img, sx + 2, ay - 3, base_y, TIMBER[2])
        vline(img, sx + 4, ay - 3, base_y, TIMBER_DK[0])
        for yy in range(ay, base_y, 7):
            hline(img, sx, sx + 4, yy, IRON_M[2])
    rect(img, ax - 9, ay - 8, aw + 19, 5, TIMBER[1])       # lintel beam
    hline(img, ax - 9, ax + aw + 9, ay - 8, TIMBER[4])
    hline(img, ax - 9, ax + aw + 9, ay - 7, TIMBER[3])
    hline(img, ax - 9, ax + aw + 9, ay - 4, TIMBER_DK[0])
    for bx in (ax - 9, ax + aw + 5):
        rect(img, bx, ay - 10, 5, 2, TIMBER[2])
        hline(img, bx, bx + 4, ay - 10, TIMBER[4])
    for i in range(3):                                     # inner ribs
        yy = ay + 6 + i * 8
        hline(img, ax + 2, ax + aw - 3, yy, TIMBER_DK[0])
        px(img, ax + 2, yy + 1, TIMBER[1])
        px(img, ax + aw - 3, yy + 1, TIMBER[1])
    for sx in (ax + 7, ax + aw - 9):                       # rails out of the adit
        vline(img, sx, base_y - 5, base_y, IRON_M[3])
    for yy in range(base_y - 5, base_y + 1, 2):
        hline(img, ax + 6, ax + aw - 8, yy, TIMBER[1])
    rect(img, ax - 3, ay - 12, 4, 6, IRON_M[2])            # lantern
    rect(img, ax - 2, ay - 11, 2, 4, T.GLASS_LIT)
    vline(img, ax - 1, ay - 14, ay - 12, IRON_M[1])
    T.outline(img, SOFT)
    return img


def lighthouse():
    w, h = 48, 112
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 20)
    base_y = h - 4
    cx = (w - 1) / 2.0
    top = 32
    spans = cylinder_body(img, cx, top, base_y, [(0.0, 8), (1.0, 18)],
                          STONE_PALE, seed=121, kind="ashlar")
    sd = spans_dict(spans)
    band = desat_ramp(T.ROOF_RED, 0.66)                    # muted signal bands
    for by in (top + 12, top + 32, top + 52):
        for y in range(by, min(by + 8, base_y + 1)):
            if y not in sd:
                continue
            a, b = sd[y]
            for x in range(a, b + 1):
                cur = img.getpixel((x, y))
                if cur[3] < 200:
                    continue
                lum = (cur[0] * 3 + cur[1] * 6 + cur[2]) // 10
                px(img, x, y, band[3] if lum > 170 else
                   (band[2] if lum > 130 else band[1]))
    cylinder_shade(img, spans)
    ledge_band(img, 3, base_y + 1, 42, 3)
    gy = top - 5                                           # gallery
    rect(img, 8, gy, 32, 4, IRON_M[2])
    hline(img, 8, 39, gy, IRON_M[4])
    for sx in range(9, 40, 4):
        vline(img, sx, gy - 4, gy - 1, IRON_M[3])
    hline(img, 8, 39, gy - 4, IRON_M[3])
    rect(img, 13, 12, 22, 16, IRON_M[1])                   # lantern room
    rect(img, 15, 14, 18, 12, T.GLASS_LIT)
    for xx in range(15, 33):
        for yy in range(14, 26):
            if (xx + yy) % 4 == 0:
                px(img, xx, yy, (255, 240, 190, 255))
    for sx in (18, 23, 28):
        vline(img, sx, 14, 25, IRON_M[2])
    hline(img, 15, 32, 19, IRON_M[2])
    rect(img, 20, 16, 8, 7, (255, 250, 220, 255))          # the lamp
    slate_cone(img, cx, 1, 11, 12.0, SLATE_DK, seed=122, eaves=1, flare=1.0,
               shoulder=0.5)
    plank_door(img, int(cx) - 5, base_y - 17, 11, 18)
    win4(img, int(cx) - 4, top + 22, 8, 9, lit=True)
    win4(img, int(cx) - 4, top + 44, 8, 9)
    T.outline(img, SOFT)
    return img


# ---------------------------------------------------------------------------
# Registry
# ---------------------------------------------------------------------------

VILLAGE = [
    ("house_wood_a", house_wood_a, (64, 80), 201, "two-storey timber house, plaster gable"),
    ("house_wood_b", house_wood_b, (64, 80), 202, "timber house, slate roof, side door"),
    ("house_stone_a", house_stone_a, (64, 88), 203, "tall fieldstone house, blue roof"),
    ("house_wood_c", house_wood_c, (64, 80), 204, "plastered upper storey, green roof"),
    ("cottage_thatch", cottage_thatch, (64, 72), 205, "single-storey thatched cottage"),
    ("farmhouse", farmhouse, (80, 80), 206, "wide farmhouse with lean-to woodshed"),
    ("storehouse", storehouse, (72, 72), 207, "plank storehouse with wide doors"),
    ("chapel_small", chapel_small, (56, 96), 208, "village chapel with bell tower"),
    ("fishmonger", fishmonger, (64, 64), 209, "fish shop with awning and drying rack"),
    ("barn", barn, (96, 88), 210, "gambrel barn with hayloft and double doors"),
    ("windmill", windmill, (80, 128), 211, "stone windmill tower with gallery"),
    ("well", well, (32, 40), 212, "stone well with shingled canopy"),
    ("market_stall", market_stall, (48, 48), 213, "striped market stall"),
    ("mine_entrance", mine_entrance, (80, 72), 214, "timbered mine adit in a rock face"),
    ("smithy", smithy, (80, 80), 215, "smithy with open forge bay and anvil"),
    ("dock_house", dock_house, (72, 72), 216, "stilted dock house over water"),
    ("lighthouse", lighthouse, (48, 112), 217, "banded lighthouse with lit lantern"),
]


def main() -> int:
    made = []
    for name, fn, size, burn_seed, _kind in VILLAGE:
        img = fn()
        T.save(img, f"{name}.png", expect_size=size)
        T.save(T.burnt_variant(img, seed=burn_seed), f"{name}_burnt.png",
               expect_size=size)
        made.append((name, img))
    blades = windmill_blades(False)
    T.save(blades, "windmill_blades.png", expect_size=(64, 64))
    T.save(windmill_blades(True), "windmill_blades_burnt.png",
           expect_size=(64, 64))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
