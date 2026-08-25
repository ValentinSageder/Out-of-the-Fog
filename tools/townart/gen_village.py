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

MORTAR = (197, 179, 173, 255)          # pale grout between fieldstones
MORTAR_DK = (162, 140, 140, 255)
LEDGE = [(96, 84, 84, 255), (122, 101, 104, 255), (155, 134, 133, 255),
         (183, 164, 160, 255), (211, 190, 180, 255)]

# upper-storey boarding: warmer and more saturated than townstyle's WOOD_PALE
BOARD = [(77, 44, 39, 255), (99, 58, 46, 255), (133, 79, 57, 255),
         (153, 102, 67, 255), (171, 127, 71, 255)]
BOARD_LIGHT = [(99, 58, 46, 255), (133, 79, 57, 255), (165, 116, 70, 255),
               (190, 148, 104, 255), (212, 176, 136, 255)]
POST = (77, 44, 39, 255)
POST_LIT = (110, 66, 50, 255)
BEAM_DK = (58, 34, 32, 255)

GLASS_HI = (168, 178, 224, 255)
PLASTER = T.PLASTER
PLASTER_SH = T.PLASTER_SHADE
PLASTER_DK = T.PLASTER_DARK

DOOR_DOT = (86, 84, 168, 255)          # the little blue door studs on the ref


def mid(a, b):
    """Midpoint of two palette colours — used for extra shingle tones."""
    return ((a[0] + b[0]) // 2, (a[1] + b[1]) // 2, (a[2] + b[2]) // 2, 255)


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
                px(img, cx, y, T.WOOD[1])
                px(img, cx + 1, y, T.WOOD[3])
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


def thatch_roof(img, spans, seed=0, ramp=T.THATCH):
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


def lean_to(img, x0, x1, y_left, y_right, y_bot, roof=T.ROOF_RED,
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
               ramp=T.COBBLE, pitch_pow=1.0):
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


def cylinder_body(img, cx, y0, y1, keys, ramp=T.COBBLE, seed=0, kind="field",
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


def parapet_ring(img, cx, y, w, h, ramp=T.STONE_GREY, period=8, solid=5,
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


def wall_head(img, x, y, w, ramp=T.STONE_GREY, period=8, solid=5, phase=2,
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


def slab_deck_flat(img, x, y, w, h, ramp=T.STONE_GREY, seed=0, s=8):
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


def porch(img, x, y, w, h, ramp=T.ROOF_RED, seed=0, posts=True,
          post_ramp=T.WOOD, base_y=None):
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


def fieldstone(img, x, y, w, h, ramp=T.COBBLE, seed=0, mortar=MORTAR):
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


def ashlar(img, x, y, w, h, ramp=T.STONE_GREY, seed=0, bw=9, bh=5):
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
            hline(img, x + 1, x + w // 2 - 2, yy, T.IRON[2])
            hline(img, x + w // 2 + 1, x + w - 2, yy, T.IRON[2])
            hline(img, x + 1, x + w // 2 - 2, yy + 1, T.IRON[1])
            hline(img, x + w // 2 + 1, x + w - 2, yy + 1, T.IRON[1])


def stack(img, x, y_top, w, y_bot, seed=0, ramp=T.COBBLE, cap=True):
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


def awning_stripes(img, x, y, w, h=6, a=T.ROOF_RED, b=LEDGE, period=4):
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
    hline(img, x + 1, x + w + 4, y, T.IRON[1])                # bracket arm
    hline(img, x + 1, x + w + 4, y + 1, T.IRON[3])
    for i in range(3):                                        # angle stay
        px(img, x + w + 2 - i, y + 2 + i, T.IRON[2])
    px(img, x + 2, y + 2, T.IRON[2])                          # links
    px(img, x + w - 3, y + 2, T.IRON[2])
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
    rect(img, x, y, w, h, T.WOOD[2])
    vline(img, x, y + 1, y + h - 2, T.WOOD[1])
    vline(img, x + w - 1, y + 1, y + h - 2, T.WOOD[1])
    for i in range(1, w - 1):
        px(img, x + i, y, T.WOOD[3])
    hline(img, x, x + w - 1, y + 2, T.IRON[2])
    hline(img, x, x + w - 1, y + h - 3, T.IRON[2])
    px(img, x + 1, y + 1, T.WOOD[4])
    px(img, x, y, (0, 0, 0, 0))
    px(img, x + w - 1, y, (0, 0, 0, 0))
    px(img, x, y + h - 1, (0, 0, 0, 0))
    px(img, x + w - 1, y + h - 1, (0, 0, 0, 0))


def crate(img, x, y, s=8):
    rect(img, x, y, s, s, T.WOOD[2])
    hline(img, x, x + s - 1, y, T.WOOD[4])
    hline(img, x, x + s - 1, y + s - 1, T.WOOD[0])
    vline(img, x, y, y + s - 1, T.WOOD[1])
    vline(img, x + s - 1, y, y + s - 1, T.WOOD[1])
    for i in range(s):
        px(img, x + i, y + i, T.WOOD[3])
        px(img, x + i, y + s - 1 - i, T.WOOD[3])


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
        ashlar(img, x, y, w, h, T.STONE_GREY, seed=seed, bw=10, bh=6)
    elif kind == "dark":
        ashlar(img, x, y, w, h, T.STONE_DARK, seed=seed, bw=9, bh=5)
    elif kind == "marble":
        ashlar(img, x, y, w, h, T.MARBLE, seed=seed, bw=11, bh=6)
    else:                                              # "field"
        fieldstone(img, x, y, w, h, T.COBBLE, seed=seed)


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


def house(w, h, *, roof=T.ROOF_RED, roof_frac=0.68, overhang=5, seed=0,
          wall="board", wall_ramp=BOARD, ledge=True, thatch=False,
          chimneys=1, chimney_at=0.74, chimney_w=8, windows=2, lit=(0,),
          door="center", door_w=11, door_max=15,
          gable_win=True, gable_lit=True, dormers=0, dormer_w=18,
          sign=None, awning=False, shutters=False,
          shoulder=0.0, eaves=2, flare=1.5, pitch_pow=1.0,
          porch_w=0, porch_roof=None, extra=None, **legacy):
    """A Spitzdach structure seen from the game's top-down camera.

    The roof is a steep pointed gable that takes roughly two thirds of the
    sprite and comes to an actual apex; beneath its flared eave sits a single
    band of wall carrying the door and its windows, on a pale footing ledge.
    Every pitched-roof building in the town is built from this, so a village
    lane and a city street read as the same place.

    `extra(img, g)` runs just before outlining, with g carrying the resolved
    geometry so callers can bolt on porticos, shopfronts, forges and so on.
    """
    # Call sites written against the older two-storey elevation signature are
    # still supported: a Spitzdach shows one wall band under the roof, so the
    # ground-floor material and window count are the ones that survive.
    if legacy:
        if "lower" in legacy:
            wall = legacy["lower"]
        elif "upper" in legacy:
            wall = legacy["upper"]
        if "win_lower" in legacy:
            windows = legacy["win_lower"]
        elif "win_upper" in legacy:
            windows = legacy["win_upper"]
        if "dormer" in legacy and not dormers:
            dormers = int(bool(legacy["dormer"]))
        # lower_frac / ridge_half / storeys / roof_keys / upper_rows described
        # the old elevation's proportions and have no meaning for a pointed
        # roof; they are accepted and ignored so the call sites keep working.
    img = T.canvas(w, h)
    cx = (w - 1) / 2.0
    roof_h = max(16, int(round(h * roof_frac)))
    half_bot = spitz_fit(w, eaves=eaves, flare=flare)
    body_x = overhang
    body_w = w - overhang * 2
    ledge_h = 3 if ledge else 0
    base_y = h - 1 - ledge_h
    wall_top = roof_h - 2                      # top 2 rows hide under the eave
    body_h = base_y - wall_top + 1
    face_y = roof_h + 1                        # first wall row the camera sees

    T.drop_shadow(img, w // 2, h - 1, body_w // 2 + 3)

    # ---- the one wall band ------------------------------------------------
    wall_band(img, body_x, wall_top, body_w, body_h, wall, wall_ramp,
              seed=seed + 5)
    if ledge:
        ledge_band(img, body_x - 1, base_y + 1, body_w + 2, ledge_h)

    # ---- roof (last, so the eave overhangs the wall) ----------------------
    spans = spitz_spans(0, roof_h, cx, half_bot, eaves=eaves,
                        shoulder=shoulder, flare=flare, pitch_pow=pitch_pow)
    spitz_roof(img, spans, roof, seed=seed + 2, thatch=thatch, crease=0.52)
    eave_shadow(img, body_x, roof_h, body_w, 3)

    # ---- roof furniture ---------------------------------------------------
    for i in range(dormers):
        f = 0.5 if dormers == 1 else (0.28 + 0.44 * i)
        dcx = cx + (f - 0.5) * (w - 1)
        need = abs(dcx - cx) + dormer_w * 0.62
        dy = int(round(slope_row(roof_h, half_bot, need, pitch_pow)))
        dh = max(11, int(roof_h * 0.30))
        if dy + dh < roof_h - 1:
            roof_dormer(img, dcx, dy, dormer_w, dh, roof, seed=seed + 11 + i,
                        lit=(i == 0))

    if gable_win and roof_h >= 26 and not dormers:
        gy = int(roof_h * 0.58)
        gable_window(img, cx, gy, 9, 9, lit=gable_lit)

    for i in range(chimneys):
        f = chimney_at if i % 2 == 0 else (1.0 - chimney_at)
        roof_stack(img, w, roof_h, half_bot, f, seed=seed + 7 + i,
                   sw=chimney_w, sh=int(roof_h * 0.32), pitch_pow=pitch_pow)

    if porch_w:
        ph = max(9, int(roof_h * 0.20))
        porch(img, w // 2 - porch_w // 2, roof_h - ph + 3, porch_w, ph,
              ramp=porch_roof or roof, seed=seed + 13, base_y=base_y)

    # ---- openings ---------------------------------------------------------
    door_h = min(body_h - 1, door_max)
    if door == "center":
        dx = w // 2 - door_w // 2
    elif door == "left":
        dx = body_x + 4
    elif door == "right":
        dx = body_x + body_w - 4 - door_w
    elif door == "none":
        dx = None
    else:
        dx = int(body_x + (body_w - door_w) * float(door))
    if dx is not None and door_h >= 9:
        plank_door(img, dx, base_y - door_h + 1, door_w, door_h)

    if windows > 0 and base_y - face_y >= 10:
        ww, wh = 8, 9
        wy = face_y + max(1, (base_y - face_y + 1 - wh) // 2)
        if dx is None:
            slots = _win_slots(body_x + 3, body_x + body_w - 4, windows)
        else:
            n_left = windows // 2 + windows % 2
            slots = _win_slots(body_x + 3, dx - 3, n_left) + \
                _win_slots(dx + door_w + 2, body_x + body_w - 4, windows // 2)
        for i, wx in enumerate(slots):
            win4(img, wx, wy, ww, wh, lit=(i in lit), shutters=shutters)

    if awning:
        hline(img, body_x - 1, body_x + body_w, face_y, BEAM_DK)
        awning_stripes(img, body_x - 1, face_y + 1, body_w + 2, 7)
    if sign:
        hang_sign(img, max(1, body_x - 9), face_y + 2, sign)

    g = {"body_x": body_x, "body_w": body_w, "wall_top": wall_top,
         "low_y": wall_top, "face_y": face_y, "base_y": base_y,
         "roof_h": roof_h, "half_bot": half_bot, "upper_h": 0,
         "lower_h": body_h, "body_h": body_h, "w": w, "h": h,
         "pitch_pow": pitch_pow}
    if extra:
        extra(img, g)

    T.outline(img)
    return img


# ---------------------------------------------------------------------------
# Village structures
# ---------------------------------------------------------------------------

def house_wood_a():
    return house(64, 80, roof=T.ROOF_RED, roof_frac=0.69, overhang=6, seed=101,
                 dormer=True, dormer_w=22, lit=(0,), sign=T.ROOF_RED[3],
                 win_upper=2, win_lower=2, chimneys=1, chimney_at=0.80)


def house_wood_b():
    return house(64, 80, roof=T.ROOF_SLATE, roof_frac=0.63, overhang=5,
                 seed=102, lower="field", lower_frac=0.40, door="left",
                 door_w=10, win_upper=2, win_lower=1, lit=(1,), shutters=True,
                 chimneys=1, chimney_at=0.20, flare=0.62)


def house_stone_a():
    return house(64, 88, roof=T.ROOF_BLUE, roof_frac=0.65, overhang=5,
                 seed=103, upper="field", lower="stone", lower_frac=0.46,
                 win_upper=2, win_lower=2, lit=(0,), chimneys=1,
                 chimney_at=0.78, ridge_half=7)


def house_wood_c():
    return house(64, 80, roof=T.ROOF_GREEN, roof_frac=0.67, overhang=6,
                 seed=104, upper="plaster", lower="field", lower_frac=0.42,
                 win_upper=2, win_lower=2, lit=(0,), shutters=True,
                 chimneys=1, chimney_at=0.22, flare=0.74)


def cottage_thatch():
    return house(64, 72, roof=T.THATCH, roof_frac=0.72, overhang=7, seed=105,
                 thatch=True, storeys=1, lower="field", win_lower=2,
                 door="center", door_w=11, chimneys=1, chimney_at=0.80,
                 shutters=True,
                 roof_keys=[(0.0, 7), (0.30, 19), (0.62, 28.5),
                            (0.85, 31.5), (1.0, 31.5)])


def _farmhouse_extra(img, g):
    """Lean-to woodshed against the right gable."""
    x0 = g["body_x"] + g["body_w"] - 3
    x1 = g["w"] - 2
    lean_to(img, x0, x1, g["low_y"] - 3, g["low_y"] + 4, g["base_y"],
            roof=T.ROOF_RED, wall=BOARD, seed=61)
    ledge_band(img, x0, g["base_y"] + 1, x1 - x0 + 1, 3)
    barrel(img, x0 + 3, g["base_y"] - 9)
    crate(img, x0 + 10, g["base_y"] - 8, 7)


def farmhouse():
    return house(80, 80, roof=T.ROOF_RED, roof_frac=0.63, overhang=7, seed=106,
                 lower_frac=0.46, win_upper=3, win_lower=2, lit=(1,),
                 door="center", door_w=12, chimneys=1, chimney_at=0.24,
                 dormer=True, dormer_w=24, extra=_farmhouse_extra)


def _storehouse_extra(img, g):
    w, base = g["w"], g["base_y"]
    # wide cargo doors, recessed
    dw, dh = 26, min(26, base - g["low_y"] + 1)
    dx = w // 2 - dw // 2
    rect(img, dx - 1, base - dh, dw + 2, dh, BEAM_DK)
    double_door(img, dx, base - dh + 1, dw, dh - 1)
    T.shade_band(img, dx, base - dh + 1, dw, 3, strength=2)
    # loft hoist in the gable
    hy = g["roof_h"] - 12
    rect(img, w // 2 - 2, hy, 5, 4, T.WOOD[2])
    hline(img, w // 2 - 2, w // 2 + 2, hy, T.WOOD[4])
    vline(img, w // 2, hy + 4, hy + 9, T.IRON[2])
    rect(img, w // 2 - 2, hy + 9, 5, 3, T.WOOD[1])
    crate(img, g["body_x"] + 2, base - 8, 8)
    crate(img, g["body_x"] + 2, base - 16, 8)
    barrel(img, g["body_x"] + g["body_w"] - 9, base - 9)


def storehouse():
    return house(72, 72, roof=T.ROOF_SLATE, roof_frac=0.42, overhang=6,
                 seed=107, upper="board", lower="plank", lower_frac=0.55,
                 win_upper=2, win_lower=0, lit=(), door="none",
                 chimneys=0, extra=_storehouse_extra, flare=0.66)


def chapel_small():
    w, h = 56, 96
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 22)
    base_y = h - 4

    # --- nave: fieldstone body under a steep shingled roof ----------------
    nave_x, nave_w = 3, 34
    nave_top = 46
    fieldstone(img, nave_x, nave_top, nave_w, base_y - nave_top + 1,
               T.COBBLE, seed=51)
    ledge_band(img, nave_x - 1, base_y + 1, nave_w + 2, 3)
    nspans = spans_trapezoid(22, 26, nave_x + (nave_w - 1) / 2.0, 3,
                             (nave_w + 3) / 2.0, flare=0.80)
    shingle_roof(img, nspans, T.ROOF_BLUE, seed=52, hip=True)
    eave_shadow(img, nave_x, nave_top, nave_w, 3)

    # --- bell tower on the right ------------------------------------------
    tx, tw = 36, 17
    ttop = 24
    ashlar(img, tx, ttop, tw, base_y - ttop + 1, T.MARBLE, seed=53, bw=8, bh=5)
    ledge_band(img, tx - 1, base_y + 1, tw + 2, 3)
    ledge_band(img, tx - 1, ttop + 16, tw + 2, 3)             # belfry sill
    tspans = spans_profile(6, 18, tx + (tw - 1) / 2.0,
                           [(0.0, 1.5), (0.88, 10.0), (1.0, 10.0)])
    shingle_roof(img, tspans, T.ROOF_BLUE, seed=54, hip=True)
    eave_shadow(img, tx, ttop, tw, 3)
    # belfry opening with the bell
    bx, by, bw_, bh_ = tx + 4, ttop + 4, 9, 13
    for j in range(bh_):
        if j < 4:
            k = 4 - j
            inset = int(round((k * k) ** 0.5)) - 1
        else:
            inset = 0
        hline(img, bx + inset, bx + bw_ - 1 - inset, by + j, T.CHARRED[0])
    rect(img, bx + 3, by + 4, 4, 5, T.GOLD[2])
    hline(img, bx + 2, bx + 7, by + 9, T.GOLD[1])
    px(img, bx + 4, by + 3, T.GOLD[4])
    px(img, bx + 4, by + 10, T.GOLD[1])
    # cross on the spire
    cxx = tx + (tw - 1) // 2
    vline(img, cxx, 0, 6, T.GOLD[2])
    vline(img, cxx + 1, 0, 6, T.GOLD[3])
    hline(img, cxx - 2, cxx + 3, 2, T.GOLD[2])
    hline(img, cxx - 2, cxx + 3, 3, T.GOLD[3])
    px(img, cxx + 1, 0, T.GOLD[4])

    # --- openings ---------------------------------------------------------
    arch_win(img, nave_x + 4, nave_top + 6, 9, 16, lit=True)
    arch_win(img, nave_x + 21, nave_top + 6, 9, 16, lit=False)
    plank_door(img, nave_x + 11, base_y - 20, 12, 21)
    px(img, nave_x + 16, base_y - 12, T.GOLD[3])
    T.outline(img)
    return img


def _fishmonger_extra(img, g):
    """Open counter with the day's catch laid out under the awning."""
    x = g["body_x"] + 2
    cw = 30
    cy = g["base_y"] - 14
    top = g["wall_top"] + 14
    rect(img, x - 1, top, cw + 2, cy - top, T.CHARRED[1])     # shop interior
    rect(img, x - 1, cy, cw + 2, 4, T.WOOD[2])                # counter top
    hline(img, x - 1, x + cw, cy, T.WOOD[4])
    hline(img, x - 1, x + cw, cy + 3, T.WOOD[0])
    boards_v(img, x, cy + 4, cw, g["base_y"] - cy - 4, T.WOOD, seed=63, pw=5)
    for i in range(4):                                        # fish on ice
        fx = x + 2 + i * 7
        rect(img, fx, cy - 4, 6, 3, T.STONE_GREY[4])
        px(img, fx, cy - 3, T.STONE_GREY[2])
        px(img, fx + 5, cy - 4, T.STONE_GREY[2])
        px(img, fx + 4, cy - 4, T.WATER[3])
        px(img, fx + 1, cy - 3, T.STONE_DARK[4])
    for i in range(2):                                        # hanging catch
        hy = top + 3 + i * 6
        for j in range(2):
            fx = x + 4 + j * 15
            rect(img, fx, hy, 9, 4, T.STONE_GREY[3])
            px(img, fx, hy, T.STONE_GREY[1])
            px(img, fx + 8, hy + 1, T.STONE_GREY[1])
            px(img, fx + 8, hy + 2, T.STONE_GREY[1])
            hline(img, fx + 1, fx + 6, hy, T.STONE_GREY[4])
            px(img, fx + 2, hy + 1, T.STONE_DARK[4])
            vline(img, fx + 4, hy - 2, hy - 1, T.IRON[3])


def fishmonger():
    return house(64, 64, roof=T.ROOF_BLUE, roof_frac=0.62, overhang=6,
                 seed=108, storeys=1, lower="plank", win_lower=0,
                 door="right", door_w=10, awning=True, chimneys=0,
                 extra=_fishmonger_extra, flare=0.64)


# --- barn ------------------------------------------------------------------

def barn():
    w, h = 96, 88
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 40)
    base_y = h - 4
    body_x, body_w = 8, 80
    roof_h = 40
    wall_top = roof_h - 2
    boards_v(img, body_x, wall_top, body_w, base_y - wall_top + 1, BOARD,
             seed=71, pw=5)
    # barn-red weatherboard: darken the lower third for a plinth
    hline(img, body_x, body_x + body_w - 1, base_y, BEAM_DK)
    for sx in (body_x, body_x + body_w - 2, body_x + body_w // 2 - 1):
        vline(img, sx, wall_top, base_y, POST)
        vline(img, sx + 1, wall_top, base_y, POST_LIT)
    ledge_band(img, body_x - 1, base_y + 1, body_w + 2, 3)
    # gambrel roof: steep upper break to a shallow lower slope
    spans = spans_profile(0, roof_h, (w - 1) / 2.0,
                          [(0.0, 12), (0.40, 22), (0.76, 47.5), (1.0, 47.5)])
    shingle_roof(img, spans, T.ROOF_RED, seed=72, hip=True)
    eave_shadow(img, body_x, wall_top, body_w, 3)
    # hayloft door in the gable
    hx = w // 2 - 8
    rect(img, hx - 2, 11, 20, 19, BEAM_DK)
    boards_v(img, hx, 13, 16, 15, T.WOOD, seed=73, pw=4)
    hline(img, hx, hx + 15, 13, T.WOOD[4])
    hline(img, hx, hx + 15, 27, T.WOOD[0])
    vline(img, hx + 7, 13, 27, T.WOOD[0])
    T.shade_band(img, hx, 13, 16, 3, strength=2)
    # hoist beam
    hline(img, w // 2 - 2, w // 2 + 1, 8, T.WOOD[1])
    vline(img, w // 2, 8, 11, T.WOOD[2])
    # big doors
    dw, dh = 32, 34
    rect(img, w // 2 - dw // 2 - 1, base_y - dh, dw + 2, dh + 1, BEAM_DK)
    double_door(img, w // 2 - dw // 2, base_y - dh + 1, dw, dh)
    T.shade_band(img, w // 2 - dw // 2, base_y - dh + 1, dw, 3, strength=2)
    # flanking windows
    win4(img, body_x + 7, wall_top + 10, 8, 9, lit=True)
    win4(img, body_x + body_w - 15, wall_top + 10, 8, 9)
    T.outline(img)
    return img


# --- windmill --------------------------------------------------------------

def windmill():
    w, h = 80, 128
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 26)
    base_y = h - 4
    cx = (w - 1) / 2.0
    tower_top = 34
    spans = spans_profile(tower_top, base_y - tower_top + 1, cx,
                          [(0.0, 13), (1.0, 23)])
    fill_spans(img, spans, MORTAR)
    y0, y1 = tower_top, base_y
    fieldstone(img, cx - 23, tower_top, 47, base_y - tower_top + 1, T.COBBLE,
               seed=81)
    # clip the stone back to the tapered silhouette
    sd = spans_dict(spans)
    for y in range(tower_top, base_y + 1):
        a, b = sd[y]
        for x in range(0, w):
            if x < a or x > b:
                px(img, x, y, (0, 0, 0, 0))
    cylinder_shade(img, spans)
    ledge_band(img, int(cx - 24), base_y + 1, 49, 3)
    # gallery / balcony
    gy = tower_top + 26
    rect(img, int(cx - 22), gy, 45, 3, T.WOOD[1])
    hline(img, int(cx - 22), int(cx + 22), gy, T.WOOD[3])
    for sx in range(int(cx - 21), int(cx + 22), 5):
        vline(img, sx, gy + 3, gy + 6, T.WOOD[1])
    hline(img, int(cx - 21), int(cx + 21), gy + 6, T.WOOD[2])
    # conical cap
    cap = spans_profile(6, 30, cx, [(0.0, 2), (0.35, 10), (1.0, 17)])
    shingle_roof(img, cap, T.ROOF_SLATE, seed=82)
    eave_shadow(img, int(cx - 14), tower_top, 29, 3)
    # windshaft stub the blades mount on
    rect(img, int(cx - 2), 18, 5, 6, T.WOOD[1])
    px(img, int(cx), 19, T.WOOD[3])
    # openings
    win4(img, int(cx - 4), tower_top + 8, 8, 9, lit=True)
    win4(img, int(cx - 16), gy + 12, 8, 9)
    win4(img, int(cx + 9), gy + 12, 8, 9)
    plank_door(img, int(cx - 6), base_y - 18, 12, 19)
    T.outline(img)
    return img


def windmill_blades(burnt=False):
    w = h = 64
    img = T.canvas(w, h)
    cx = cy = 31.5
    wood = T.CHARRED if burnt else T.WOOD
    sail = T.CHARRED if burnt else LEDGE
    # four arms as a cross with latticed sails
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
            # spar 3px thick, perpendicular sail 7px wide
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
    # hub
    rect(img, 28, 28, 8, 8, wood[2])
    hline(img, 28, 35, 28, wood[3])
    hline(img, 28, 35, 35, wood[0])
    px(img, 28, 28, (0, 0, 0, 0))
    px(img, 35, 28, (0, 0, 0, 0))
    px(img, 28, 35, (0, 0, 0, 0))
    px(img, 35, 35, (0, 0, 0, 0))
    rect(img, 30, 30, 4, 4, T.IRON[2])
    px(img, 31, 31, T.IRON[4])
    if burnt:
        rng = random.Random(88)
        d = img.load()
        for _ in range(60):
            x, y = rng.randrange(w), rng.randrange(h)
            if d[x, y][3] >= 200:
                d[x, y] = T.FIRE[1] if rng.random() < 0.3 else T.CHARRED[0]
    T.outline(img)
    return img


# --- well ------------------------------------------------------------------

def well():
    w, h = 32, 40
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 12)
    base_y = h - 3
    # stone ring
    fieldstone(img, 4, 26, 24, base_y - 25, T.COBBLE, seed=91)
    hline(img, 4, 27, 26, MORTAR)
    rect(img, 8, 24, 16, 3, T.COBBLE[3])
    hline(img, 7, 24, 24, T.COBBLE[4])
    rect(img, 10, 25, 12, 2, T.STONE_DARK[0])                # dark water hole
    ledge_band(img, 3, base_y + 1, 26, 3)
    # posts + canopy
    vline(img, 7, 12, 27, T.WOOD[1])
    vline(img, 8, 12, 27, T.WOOD[3])
    vline(img, 23, 12, 27, T.WOOD[1])
    vline(img, 24, 12, 27, T.WOOD[3])
    spans = spans_triangle(1, 13, 15.5, 15)
    shingle_roof(img, spans, T.ROOF_RED, seed=92)
    # winch + bucket
    hline(img, 8, 23, 15, T.WOOD[1])
    hline(img, 8, 23, 16, T.WOOD[2])
    vline(img, 15, 17, 21, T.IRON[2])
    rect(img, 13, 21, 6, 5, T.WOOD[2])
    hline(img, 13, 18, 21, T.WOOD[4])
    hline(img, 13, 18, 23, T.IRON[2])
    hline(img, 13, 18, 25, T.WOOD[0])
    px(img, 25, 16, T.WOOD[1])
    vline(img, 25, 16, 18, T.WOOD[1])
    T.outline(img)
    return img


# --- market stall ----------------------------------------------------------

def market_stall():
    w, h = 48, 48
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 20)
    base_y = h - 3
    for sx in (3, 42):
        vline(img, sx, 10, base_y, T.WOOD[1])
        vline(img, sx + 1, 10, base_y, T.WOOD[3])
    awning_stripes(img, 2, 6, 44, 9, a=T.ROOF_RED, b=LEDGE)
    hline(img, 2, 45, 5, T.WOOD[1])
    # counter
    rect(img, 4, 30, 40, 4, T.WOOD[2])
    hline(img, 3, 44, 30, T.WOOD[4])
    hline(img, 4, 43, 33, T.WOOD[0])
    boards_v(img, 5, 34, 38, base_y - 34, T.WOOD, seed=95, pw=5)
    ledge_band(img, 3, base_y + 1, 42, 3)
    # goods on the counter
    for i, c in enumerate((T.ROOF_RED[3], T.GRASS[3], T.GOLD[3], T.ROOF_BLUE[3])):
        gx = 7 + i * 9
        rect(img, gx, 26, 6, 4, c)
        hline(img, gx + 1, gx + 4, 26, mid(c, (255, 255, 255, 255)))
        px(img, gx, 26, (0, 0, 0, 0))
        px(img, gx + 5, 26, (0, 0, 0, 0))
    barrel(img, 36, 21, 7, 9)
    T.outline(img)
    return img


# --- mine entrance ---------------------------------------------------------

def mine_entrance():
    w, h = 80, 72
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 34)
    base_y = h - 3
    # rock face
    spans = spans_profile(6, base_y - 5, (w - 1) / 2.0,
                          [(0.0, 12), (0.35, 27), (1.0, 38)])
    fill_spans(img, spans, T.STONE_GREY[1])
    sd = spans_dict(spans)
    rng = random.Random(96)
    for y in range(6, base_y + 1):
        a, b = sd[y]
        for x in range(a, b + 1):
            n = (x * 5 + y * 11) % 13
            c = T.STONE_GREY[2] if n < 6 else (
                T.STONE_GREY[3] if n < 10 else T.STONE_GREY[1])
            px(img, x, y, c)
        hline(img, a, min(a + 2, b), y, T.STONE_GREY[1])
        hline(img, max(a, b - 2), b, y, T.STONE_GREY[0])
    for _ in range(70):                                       # crag facets
        x = rng.randrange(6, w - 6)
        y = rng.randrange(8, base_y)
        if sd.get(y) and sd[y][0] <= x <= sd[y][1]:
            L = rng.randrange(2, 6)
            for i in range(L):
                px(img, x + i, y + i, T.STONE_GREY[4] if rng.random() < 0.4
                   else T.STONE_GREY[0])
    # grass tufts scattered over the crown and the upper ledges
    for i, (y, a, b) in enumerate(spans[:9]):
        for x in range(a, b + 1):
            if (x * 7 + y * 5) % 11 < (6 - i):
                px(img, x, y, T.GRASS[2] if (x + y) % 3 else T.GRASS[3])
                if i and (x * 3 + y) % 4 == 0:
                    px(img, x, y - 1, T.GRASS[1])
    # timber-framed adit
    ax, aw, ah = w // 2 - 13, 26, 30
    ay = base_y - ah + 1
    rect(img, ax, ay, aw, ah, T.CHARRED[0])
    for j in range(ah):                                       # tunnel falloff
        t = j / float(ah)
        c = T.CHARRED[1] if t > 0.75 else T.CHARRED[0]
        hline(img, ax + 2, ax + aw - 3, ay + j, c)
    for i in range(6):                                        # arched head
        hline(img, ax, ax + 3 - i, ay + i, T.STONE_GREY[2])
        hline(img, ax + aw - 4 + i, ax + aw - 1, ay + i, T.STONE_GREY[2])
    for sx in (ax - 5, ax + aw + 1):
        rect(img, sx, ay - 3, 5, ah + 3, T.WOOD[1])
        vline(img, sx + 1, ay - 3, base_y, T.WOOD[3])
        vline(img, sx + 2, ay - 3, base_y, T.WOOD[2])
        vline(img, sx + 4, ay - 3, base_y, T.WOOD[0])
        for yy in range(ay, base_y, 7):                       # iron straps
            hline(img, sx, sx + 4, yy, T.IRON[2])
    rect(img, ax - 9, ay - 8, aw + 19, 5, T.WOOD[1])          # lintel beam
    hline(img, ax - 9, ax + aw + 9, ay - 8, T.WOOD[4])
    hline(img, ax - 9, ax + aw + 9, ay - 7, T.WOOD[3])
    hline(img, ax - 9, ax + aw + 9, ay - 4, T.WOOD[0])
    for bx in (ax - 9, ax + aw + 5):                          # beam ends
        rect(img, bx, ay - 10, 5, 2, T.WOOD[2])
        hline(img, bx, bx + 4, ay - 10, T.WOOD[4])
    for i in range(3):                                        # inner ribs
        yy = ay + 6 + i * 8
        hline(img, ax + 2, ax + aw - 3, yy, T.WOOD[0])
        px(img, ax + 2, yy + 1, T.WOOD[1])
        px(img, ax + aw - 3, yy + 1, T.WOOD[1])
    # rails running out of the adit
    for sx in (ax + 7, ax + aw - 9):
        vline(img, sx, base_y - 5, base_y, T.IRON[3])
    for yy in range(base_y - 5, base_y + 1, 2):
        hline(img, ax + 6, ax + aw - 8, yy, T.WOOD[1])
    # lantern
    rect(img, ax - 3, ay - 12, 4, 6, T.IRON[2])
    rect(img, ax - 2, ay - 11, 2, 4, T.GLASS_LIT)
    vline(img, ax - 1, ay - 14, ay - 12, T.IRON[1])
    T.outline(img)
    return img


# --- smithy ----------------------------------------------------------------

def _smithy_extra(img, g):
    # open forge bay on the right: dark interior, glowing hearth, anvil
    bx = g["body_x"] + g["body_w"] - 30
    by = g["low_y"] + 1
    bh = g["base_y"] - by + 1
    rect(img, bx, by, 28, bh, T.CHARRED[1])
    hline(img, bx, bx + 27, by, T.CHARRED[0])
    for sx in (bx - 1, bx + 27):
        vline(img, sx, by - 2, g["base_y"], T.WOOD[1])
        vline(img, sx + 1, by - 2, g["base_y"], T.WOOD[3])
    # hearth
    hx, hy = bx + 3, g["base_y"] - 13
    fieldstone(img, hx, hy, 12, 13, T.STONE_DARK, seed=44, mortar=T.CHARRED[2])
    rect(img, hx + 3, hy + 4, 6, 6, T.FIRE[1])
    rect(img, hx + 4, hy + 6, 4, 4, T.FIRE[2])
    rect(img, hx + 5, hy + 7, 2, 2, T.FIRE[4])
    px(img, hx + 5, hy + 3, T.FIRE[3])
    px(img, hx + 7, hy + 2, T.FIRE[2])
    # anvil
    ax, ay = bx + 18, g["base_y"] - 8
    rect(img, ax, ay, 8, 3, T.IRON[2])
    hline(img, ax, ax + 7, ay, T.IRON[4])
    rect(img, ax + 2, ay + 3, 3, 3, T.IRON[1])
    rect(img, ax + 1, ay + 6, 5, 2, T.IRON[2])
    rect(img, ax - 2, ay + 8, 9, 1, T.WOOD[1])
    # tools on the wall
    vline(img, bx + 24, by + 3, by + 9, T.IRON[3])
    px(img, bx + 24, by + 10, T.IRON[4])
    vline(img, bx + 21, by + 3, by + 8, T.WOOD[2])
    rect(img, bx + 20, by + 8, 3, 2, T.IRON[2])


def smithy():
    return house(80, 80, roof=T.ROOF_SLATE, roof_frac=0.62, overhang=6,
                 seed=109, upper="board", lower="field", lower_frac=0.50,
                 win_upper=2, win_lower=0, lit=(0,), door="left", door_w=11,
                 chimneys=2, chimney_at=0.86, sign=T.IRON[3],
                 extra=_smithy_extra, flare=0.66)


# --- dock house ------------------------------------------------------------

def dock_house():
    w, h = 72, 72
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 28)
    base_y = h - 10
    # water and pilings underneath
    for y in range(base_y + 1, h):
        t = (y - base_y) / float(h - base_y)
        half = int(round(w / 2.0 - 2 + t * 2))
        x0 = max(0, w // 2 - half + ((y % 2) * 1))
        x1 = min(w - 1, w // 2 + half - ((y % 3) * 1))
        for x in range(x0, x1 + 1):
            if (x * 3 + y * 5) % 11 < 3:
                px(img, x, y, T.WATER[3])
            elif (x * 7 + y * 2) % 13 < 2:
                px(img, x, y, T.WATER[1])
            else:
                px(img, x, y, T.WATER[2])
        px(img, x0, y, T.WATER[1])
        px(img, x1, y, T.WATER[1])
    for sx in (7, 21, 47, 62):
        vline(img, sx, base_y - 4, h - 1, T.WOOD[1])
        vline(img, sx + 1, base_y - 4, h - 1, T.WOOD[2])
        px(img, sx, base_y - 4, T.WOOD[3])
    # deck
    rect(img, 2, base_y - 4, w - 4, 5, T.WOOD[2])
    for sx in range(2, w - 2, 5):
        vline(img, sx, base_y - 4, base_y, T.WOOD[1])
    hline(img, 2, w - 3, base_y - 4, T.WOOD[4])
    hline(img, 2, w - 3, base_y, T.WOOD[0])
    # body
    body_x, body_w = 10, 52
    roof_h = 28
    wall_top = roof_h - 2
    wall_bot = base_y - 5
    boards_v(img, body_x, wall_top, body_w, wall_bot - wall_top + 1, BOARD,
             seed=111, pw=5)
    for sx in (body_x, body_x + body_w - 2):
        vline(img, sx, wall_top, wall_bot, POST)
        vline(img, sx + 1, wall_top, wall_bot, POST_LIT)
    hline(img, body_x, body_x + body_w - 1, wall_bot, BEAM_DK)
    spans = spans_trapezoid(0, roof_h, (w - 1) / 2.0, 6, (w - 1) / 2.0,
                            flare=0.68)
    shingle_roof(img, spans, T.ROOF_BLUE, seed=112)
    eave_shadow(img, body_x, wall_top, body_w, 3)
    win4(img, body_x + 5, wall_top + 8, 8, 9, lit=True)
    win4(img, body_x + body_w - 13, wall_top + 8, 8, 9)
    plank_door(img, w // 2 - 5, wall_bot - 16, 11, 17)
    # net + float on the deck
    for i in range(9):
        px(img, 4 + i, base_y - 6 - (i % 2), LEDGE[3])
        px(img, 4 + i, base_y - 7 - (i % 2), LEDGE[2])
    barrel(img, 62, base_y - 13, 7, 9)
    T.outline(img)
    return img


# --- lighthouse ------------------------------------------------------------

def lighthouse():
    w, h = 48, 112
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 1, 20)
    base_y = h - 4
    cx = (w - 1) / 2.0
    top = 30
    spans = spans_profile(top, base_y - top + 1, cx, [(0.0, 8), (1.0, 18)])
    fill_spans(img, spans, MORTAR)
    ashlar(img, 5, top, 38, base_y - top + 1, T.MARBLE, seed=121, bw=9, bh=6)
    sd = spans_dict(spans)
    for y in range(top, base_y + 1):
        a, b = sd[y]
        for x in range(w):
            if x < a or x > b:
                px(img, x, y, (0, 0, 0, 0))
    # red bands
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
                px(img, x, y, T.ROOF_RED[3] if lum > 200 else
                   (T.ROOF_RED[2] if lum > 160 else T.ROOF_RED[1]))
    cylinder_shade(img, spans)
    ledge_band(img, 3, base_y + 1, 42, 3)
    # gallery
    gy = top - 5
    rect(img, 8, gy, 32, 4, T.IRON[2])
    hline(img, 8, 39, gy, T.IRON[4])
    for sx in range(9, 40, 4):
        vline(img, sx, gy - 4, gy - 1, T.IRON[3])
    hline(img, 8, 39, gy - 4, T.IRON[3])
    # lantern room
    rect(img, 13, 10, 22, 16, T.IRON[1])
    rect(img, 15, 12, 18, 12, T.GLASS_LIT)
    for xx in range(15, 33):
        for yy in range(12, 24):
            if (xx + yy) % 4 == 0:
                px(img, xx, yy, (255, 240, 190, 255))
    for sx in (18, 23, 28):
        vline(img, sx, 12, 23, T.IRON[2])
    hline(img, 15, 32, 17, T.IRON[2])
    rect(img, 20, 14, 8, 7, (255, 250, 220, 255))            # the lamp
    # cap
    cap = spans_triangle(1, 10, cx, 13)
    shingle_roof(img, cap, T.ROOF_RED, seed=122)
    vline(img, int(cx), 0, 1, T.IRON[3])
    # door + windows
    plank_door(img, int(cx) - 5, base_y - 17, 11, 18)
    win4(img, int(cx) - 4, top + 22, 8, 9, lit=True)
    win4(img, int(cx) - 4, top + 44, 8, 9)
    T.outline(img)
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
