"""Khaz Mordain, the Mountain Hold — carved dwarven hold art family.

A dwarven city hewn INSIDE a mountain: there is no sky here.  Every structure
is a carved facade or a piece of hall architecture that meets raw rock above,
so each sprite is built as

    rough basalt ceiling rock  (jagged lower edge, overhangs and shades)
    dressed granite masonry    (heavy square-cut ashlar, lit top edge/dark lip)
    carved arch openings       (voussoir ring + keystone, gloom or forge-fire)
    pale dressed plinth        (seats the bay on the hall floor)

Rendering technique matches the restyled village and city exactly: chunky
staggered masonry courses laid by `course_field` (the same technique as
townstyle.slate_field), a soft dark-brown outline (townstyle.SOFT_OUTLINE)
rather than black, and one muted tonal family.  Only the MATERIAL changes:
neutral basalt/granite greys, warm iron, restrained gold inlay, and
forge-orange light that spills ONTO the masonry instead of repainting it.

Everything here writes art/Towns/generated/khaz_*.png.  Run directly:
    python3 tools/townart/gen_khaz.py
"""

from __future__ import annotations

import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import townstyle as T  # noqa: E402

# ---------------------------------------------------------------------------
# Khaz Mordain palette — one muted family: neutral basalt/granite, warm iron
# ---------------------------------------------------------------------------
# Calibrated against the restyled village ramps in townstyle (FIELDSTONE runs
# 74->174 neutral grey, SLATE 58->152 warm grey, TIMBER 74->200 warm brown).
# The hold sits a stop or two darker than the village because it is lit only
# by fire, but it stays in the SAME hue family — nothing here is violet, and
# nothing is saturated except the fire itself.

BASALT = [(20, 19, 19, 255), (32, 30, 29, 255), (46, 44, 42, 255),
          (63, 60, 56, 255), (85, 81, 75, 255)]
GRANITE = [(45, 44, 42, 255), (65, 63, 59, 255), (89, 86, 80, 255),
           (115, 111, 103, 255), (143, 138, 128, 255)]
PALE = [(70, 68, 63, 255), (98, 96, 89, 255), (128, 125, 116, 255),
        (157, 153, 142, 255), (186, 181, 168, 255)]
GLOOM = [(22, 20, 18, 255), (32, 29, 26, 255), (44, 40, 36, 255),
         (58, 52, 46, 255), (76, 68, 60, 255)]
ASH = [(26, 24, 23, 255), (40, 37, 35, 255), (58, 54, 51, 255),
       (80, 75, 70, 255), (105, 99, 92, 255)]

BRONZE = [(50, 36, 22, 255), (78, 57, 34, 255), (112, 84, 50, 255),
          (148, 114, 72, 255), (186, 152, 104, 255)]
COPPER = [(58, 33, 21, 255), (90, 53, 31, 255), (128, 79, 46, 255),
          (166, 109, 68, 255), (200, 147, 100, 255)]
CRYSTAL = [(24, 42, 48, 255), (36, 66, 77, 255), (56, 99, 114, 255),
           (92, 143, 158, 255), (142, 191, 202, 255)]
TIMBER = [(46, 31, 20, 255), (70, 48, 30, 255), (98, 70, 44, 255),
          (128, 95, 62, 255), (158, 122, 84, 255)]
CLOTH_RED = [(52, 25, 24, 255), (78, 35, 32, 255), (108, 49, 42, 255),
             (140, 69, 56, 255), (170, 97, 78, 255)]

# Restrained gold: brass-toned inlay, never the saturated yellow of a coin
# sprite.  Fire stays the brightest thing in the hold because it is the only
# light source, but it is still pulled down out of pure orange.
GOLD = [(74, 52, 22, 255), (106, 76, 33, 255), (142, 105, 47, 255),
        (178, 138, 74, 255), (212, 178, 118, 255)]
IRON = [(36, 34, 33, 255), (56, 53, 51, 255), (80, 76, 72, 255),
        (110, 105, 99, 255), (144, 138, 130, 255)]
FIRE = [(104, 38, 18, 255), (158, 68, 26, 255), (206, 114, 38, 255),
        (234, 166, 70, 255), (250, 214, 140, 255)]
WATER = [(30, 48, 56, 255), (44, 70, 82, 255), (64, 98, 112, 255),
         (94, 132, 146, 255), (132, 172, 184, 255)]

# Hearth light seen THROUGH a window is warmer and paler than open flame —
# the village's lit windows are cream, not orange, and these must match.
HEARTH = [(88, 50, 24, 255), (140, 90, 40, 255), (192, 142, 70, 255),
          (226, 184, 112, 255), (246, 222, 164, 255)]

# Statues are carved out of the same rock as the hall — one notch under
# PALE so a brazier standing at their feet lights them instead of
# bleaching them.
CARVED = [(60, 58, 54, 255), (86, 83, 78, 255), (114, 110, 103, 255),
          (142, 137, 128, 255), (170, 165, 154, 255)]

LIGHT_WARM = (255, 180, 100)
LIGHT_COOL = (170, 214, 232)

SOFT_OUTLINE = T.SOFT_OUTLINE

BAYER4 = (0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5)


# ---------------------------------------------------------------------------
# Low-level raster helpers (private to this generator)
# ---------------------------------------------------------------------------

def _clamp(v, lo, hi):
    return lo if v < lo else (hi if v > hi else v)


def _mix(c, target, f):
    """Hard-pixel blend of an opaque colour toward `target` by factor f."""
    return (int(c[0] + (target[0] - c[0]) * f),
            int(c[1] + (target[1] - c[1]) * f),
            int(c[2] + (target[2] - c[2]) * f), 255)


def light_pool(img, cx, cy, r, strength=1.0, color=LIGHT_WARM, ry=None):
    """Quantised, ordered-dithered pool of light washing over existing pixels.

    This is the workhorse of the hold's lighting: braziers, forge mouths and
    lit windows all spill a warm pool onto the masonry around them.  Four hard
    steps + a 4x4 Bayer boundary keep it firmly pixel-art.

    The mix factors are deliberately low.  Forge glow has to read as LIGHT
    landing on stone — the masonry courses must still be legible through it —
    not as a coat of orange paint, so the strongest step only carries the
    stone about halfway to the light colour.
    """
    ry = ry if ry is not None else r
    strength = min(1.0, strength)
    y0, y1 = int(cy - ry) - 1, int(cy + ry) + 1
    x0, x1 = int(cx - r) - 1, int(cx + r) + 1
    for yy in range(max(0, y0), min(img.height, y1 + 1)):
        for xx in range(max(0, x0), min(img.width, x1 + 1)):
            p = img.getpixel((xx, yy))
            if p[3] < 200:
                continue
            d = math.hypot((xx - cx) / float(r), (yy - cy) / float(ry))
            if d >= 1.0:
                continue
            lvl = (1.0 - d) * 3.0
            step = int(lvl)
            if BAYER4[(yy % 4) * 4 + (xx % 4)] / 16.0 < lvl - step:
                step += 1
            step = min(3, step)
            if step <= 0:
                continue
            f = (0.13, 0.26, 0.42)[step - 1] * strength
            img.putpixel((xx, yy), _mix(p, color, f))


TONE_CYCLE = (2, 3, 2, 1, 3, 2, 4, 1)


def course_field(img, pts, ramp, seed=0, tw=10, th=6, ox=0, oy=0, dim=1.0,
                 lit_top=True):
    """Chunky staggered masonry courses over an arbitrary set of pixels.

    This is townstyle.slate_field's technique — the one the restyled village
    roofs and walls are laid with — with a local origin so a bay's courses
    start at its own top-left instead of the canvas origin.  Each block gets
    its own tone off a repeating cycle (so neighbours differ by a real step,
    not a fleck), a lit top row, a dark bottom lip and a dark left seam.
    """
    by_row = {}
    for (x, y) in pts:
        by_row.setdefault(y, []).append(x)
    for y, xs in by_row.items():
        ly = y - oy
        row = ly // th
        off = (tw // 2) if row % 2 else 0
        for x in xs:
            lx = x - ox + off
            k = lx // tw
            idx = TONE_CYCLE[(k * 7 + row * 13 + seed) % 8]
            tone = ramp[idx]
            if ly % th == th - 1:
                tone = ramp[0]                       # bottom lip of the course
            elif lit_top and ly % th == 0:
                tone = ramp[min(4, idx + 2)]         # lit top edge of the block
            if lx % tw == 0:
                tone = ramp[0]                       # vertical joint
            if dim != 1.0:
                tone = (int(tone[0] * dim), int(tone[1] * dim),
                        int(tone[2] * dim), 255)
            T.px(img, x, y, tone)


def tile_seams(img, pts, tw=8, th=5, seed=0, dark=0.64, light=1.18, ox=0,
               oy=0):
    """Modulate an ALREADY-SHADED surface with staggered courses.

    `course_field` paints flat blocks; this instead scales what is there, so
    curved forms — column shafts, arch rings, furnace cones — keep their
    volume shading while still reading as individually laid stone.
    """
    for (x, y) in pts:
        if not (0 <= x < img.width and 0 <= y < img.height):
            continue
        r, g, b, a = img.getpixel((x, y))
        if a < 200:
            continue
        ly, lx0 = y - oy, x - ox
        row = ly // th
        off = (tw // 2) if row % 2 else 0
        lx = lx0 + off
        k = lx // tw
        if lx % tw == 0 or ly % th == th - 1:
            f = dark
        elif ly % th == 0:
            f = light
        else:
            f = 1.0 + 0.06 * (((k * 7 + row * 13 + seed) % 5) - 2)
        img.putpixel((x, y), (min(255, int(r * f)), min(255, int(g * f)),
                              min(255, int(b * f)), 255))


def rect_pts(x, y, w, h):
    x, y, w, h = int(x), int(y), int(w), int(h)
    return [(xx, yy) for yy in range(y, y + h) for xx in range(x, x + w)]


def ashlar(img, x, y, w, h, ramp=GRANITE, seed=0, bw=10, bh=6, stagger=True,
           fleck=0.03, lit_top=True):
    """Heavy square-cut dwarven masonry laid in chunky staggered courses.

    Rendered with `course_field`, i.e. the same technique as the village
    roofs and walls, so a hall facade and a village gable read as stone cut
    by the same hands.
    """
    x, y, w, h = int(x), int(y), int(w), int(h)
    rng = random.Random(seed)
    course_field(img, rect_pts(x, y, w, h), ramp, seed=seed, tw=bw, th=bh,
                 ox=x, oy=y, lit_top=lit_top)
    if not stagger:
        # unstaggered variant: re-lay with every course on the same joints
        for yy in range(y, y + h):
            row = (yy - y) // bh
            for xx in range(x, x + w):
                k = (xx - x) // bw
                idx = TONE_CYCLE[(k * 7 + row * 13 + seed) % 8]
                tone = ramp[idx]
                if (yy - y) % bh == bh - 1:
                    tone = ramp[0]
                elif lit_top and (yy - y) % bh == 0:
                    tone = ramp[min(4, idx + 2)]
                if (xx - x) % bw == 0:
                    tone = ramp[0]
                T.px(img, xx, yy, tone)
    for _ in range(int(w * h * fleck)):
        fx, fy = x + rng.randrange(w), y + rng.randrange(h)
        p = img.getpixel((fx, fy))
        if p[3] < 200:
            continue
        img.putpixel((fx, fy), ramp[rng.choice([1, 1, 3])])


def rough_rock(img, x, y, w, h, seed=0, ramp=BASALT, jag=8, stalactites=2,
               top_flat=True):
    """Raw mountain rock — the ceiling every structure meets.

    Jagged lower edge, facetted blocky shading, and a dark 2px underside so
    the rock reads as overhanging the carved facade below it.  Returns the
    per-column depth list so callers can lay ambient occlusion beneath it.
    """
    x, y, w, h = int(x), int(y), int(w), int(h)
    rng = random.Random(seed)
    depth = h - jag // 2
    depths = []
    while len(depths) < w:
        depth += rng.choice([-2, -1, -1, 0, 0, 1, 1, 2])
        depth = _clamp(depth, h - jag, h)
        run = rng.choice([1, 2, 2, 3, 4])
        for _ in range(min(run, w - len(depths))):
            depths.append(depth)
    ramp_set = set(c[:3] for c in ramp)
    for i, d in enumerate(depths):
        for yy in range(y, y + d):
            T.px(img, x + i, yy, ramp[2])
    # facets: blocky chipped planes with hard value steps
    for _ in range(max(4, w * h // 42)):
        fw, fh = rng.randrange(4, 11), rng.randrange(2, 6)
        fx = x + rng.randrange(max(1, w - fw))
        fy = y + rng.randrange(max(1, h - fh))
        ti = rng.choice([0, 1, 1, 3, 3, 4])
        skew = rng.choice([-1, 0, 1])
        for k in range(fh):
            for xx in range(fx + k * skew, fx + fw + k * skew):
                yy = fy + k
                if 0 <= xx < img.width and 0 <= yy < img.height:
                    p = img.getpixel((xx, yy))
                    if p[3] >= 200 and p[:3] in ramp_set:
                        img.putpixel((xx, yy), ramp[ti])
    # cracks
    for _ in range(max(1, w // 18)):
        cx_ = x + rng.randrange(w)
        cy_ = y + rng.randrange(max(1, h // 2))
        for k in range(rng.randrange(3, 9)):
            p = img.getpixel((_clamp(cx_, 0, img.width - 1),
                              _clamp(cy_, 0, img.height - 1)))
            if p[3] >= 200 and p[:3] in ramp_set:
                T.px(img, cx_, cy_, ramp[0])
            cx_ += rng.choice([-1, 0, 1])
            cy_ += 1
    if top_flat:
        T.hline(img, x, x + w - 1, y, ramp[3])
        T.hline(img, x, x + w - 1, y + 1, ramp[1])
    # dark overhanging underside
    for i, d in enumerate(depths):
        for k in range(3):
            yy = y + d - 1 - k
            if yy >= y:
                T.px(img, x + i, yy, (ramp[0], ramp[0], ramp[1])[k])
    # a lit chip on the down-facing edge where the rock steps out
    for i in range(1, w):
        if depths[i] > depths[i - 1] + 1:
            T.px(img, x + i, y + depths[i - 1], ramp[3])
    # stalactites
    for s in range(stalactites):
        sx = x + rng.randrange(2, max(3, w - 3))
        base = y + depths[_clamp(sx - x, 0, w - 1)]
        ln = rng.randrange(4, 10)
        for k in range(ln):
            half = 1 if k < ln * 0.45 else 0
            for xx in range(sx - half, sx + half + 1):
                if x <= xx < x + w:
                    T.px(img, xx, base + k,
                         ramp[2] if k < ln - 3 else ramp[0])
            if half:
                T.px(img, sx - half, base + k, ramp[1])
    return depths


# ---------------------------------------------------------------------------
# Arches — the fundamental dwarven opening
# ---------------------------------------------------------------------------

def arch_spans(w, h, grow=0):
    """Row -> (x0, x1) spans of a round-headed arch, optionally grown."""
    r = w / 2.0
    cx = (w - 1) / 2.0
    cy = r - 0.5
    out = {}
    for row in range(-grow - 1, h + grow + 1):
        if row < cy:
            dy = cy - row
            rr = r + grow
            if dy > rr:
                continue
            half = math.sqrt(rr * rr - dy * dy)
        else:
            half = r + grow
        x0 = int(math.ceil(cx - half))
        x1 = int(math.floor(cx + half))
        if x1 >= x0:
            out[row] = (x0, x1)
    return out


def gloom_fill(img, ax, ay, spans, dark=GLOOM, floor=True):
    """Fill an arch interior with a RECEDING PASSAGE rather than flat black.

    A hall opening painted one solid dark value reads as a hole punched in
    the sprite — which is exactly what made the old tunnel_mouth_a fail.  A
    lit soffit, jamb returns catching a little of the hall light, and a floor
    running back into the dark turn the same silhouette into depth without
    adding a single bright pixel.
    """
    rows = sorted(spans)
    if not rows:
        return
    n = len(rows)
    span_h = max(1, rows[-1] - rows[0])
    floor_h = max(3, min(n - 1, int(span_h * 0.24)))
    for i, row in enumerate(rows):
        x0, x1 = spans[row]
        t = i / float(max(1, n - 1))
        wdt = x1 - x0 + 1
        jamb = max(1, int(wdt * 0.13))
        T.hline(img, ax + x0, ax + x1, ay + row,
                dark[1] if t < 0.30 else dark[0])
        if t < 0.10:                              # lit soffit of the vault
            T.hline(img, ax + x0, ax + x1, ay + row, dark[2])
        elif t < 0.18:
            T.hline(img, ax + x0, ax + x1, ay + row, dark[1])
        if t > 0.05 and wdt > 8:                  # jamb returns, near side lit
            T.hline(img, ax + x0, ax + x0 + jamb - 1, ay + row,
                    dark[2] if t < 0.5 else dark[1])
            T.hline(img, ax + x1 - jamb + 1, ax + x1, ay + row, dark[1])
    if floor:
        for k in range(floor_h):
            row = rows[-1 - k]
            x0, x1 = spans[row]
            inset = int(k * 0.8)
            if x1 - inset <= x0 + inset:
                break
            u = k / float(max(1, floor_h - 1))
            tone = dark[3] if u < 0.22 else (dark[2] if u < 0.55 else dark[1])
            T.hline(img, ax + x0 + inset, ax + x1 - inset, ay + row, tone)
        back = rows[-floor_h]                     # floor meets the back wall
        bx0, bx1 = spans[back]
        T.hline(img, ax + bx0, ax + bx1, ay + back, dark[0])


def receding_rings(img, ax, ay, aw, ah, n=2, ramp=PALE, step=6, dim=0.42):
    """Draw n progressively smaller, dimmer arch rings inside an opening.

    A passage arch whose interior is one dark value reads as a hole; showing
    the NEXT arches of the same passage marching away into the dark is what
    tells the eye it is a corridor.  Purely dim tones — no new light.
    """
    for k in range(1, n + 1):
        inset = step * k
        iw, ih = aw - inset * 2, ah - inset
        if iw < 10 or ih < 12:
            break
        f = dim ** k
        tone = [tuple(int(c * f) for c in t[:3]) + (255,) for t in ramp]
        spans = arch_spans(iw, ih, 0)
        rows = sorted(spans)
        for row in rows:
            x0, x1 = spans[row]
            for xx in (x0, x0 + 1, x1 - 1, x1):
                T.px(img, ax + inset + xx, ay + inset + row,
                     tone[3] if xx in (x0 + 1, x1 - 1) else tone[1])
        top = rows[0]
        tx0, tx1 = spans[top]
        for j in range(2):
            T.hline(img, ax + inset + tx0, ax + inset + tx1,
                    ay + inset + top + j, tone[3] if j else tone[1])


def fire_fill(img, ax, ay, spans, seed=0, heat=1.0):
    """Fill an arch interior with forge fire — bright at the bed, dark above."""
    rng = random.Random(seed)
    rows = sorted(spans)
    n = len(rows)
    for i, row in enumerate(rows):
        x0, x1 = spans[row]
        t = i / float(max(1, n - 1))
        cx = (x0 + x1) / 2.0
        span = max(1.0, (x1 - x0) / 2.0)
        for xx in range(x0, x1 + 1):
            u = abs(xx - cx) / span
            v = (t * 1.15 - u * 0.35) * heat
            if v > 0.86:
                c = FIRE[4]
            elif v > 0.68:
                c = FIRE[3]
            elif v > 0.46:
                c = FIRE[2]
            elif v > 0.26:
                c = FIRE[1]
            elif v > 0.10:
                c = FIRE[0]
            else:
                c = GLOOM[1]
            if rng.random() < 0.10:
                c = FIRE[_clamp(FIRE.index(c) + rng.choice([-1, 1]), 0, 4)] \
                    if c in FIRE else c
            img.putpixel((ax + xx, ay + row), c)


def carve_arch(img, ax, ay, aw, ah, *, ring=3, ring_ramp=PALE, fill="gloom",
               key=True, key_ramp=GOLD, seed=0, voussoirs=None, heat=1.0,
               inner_ramp=GLOOM):
    """Cut a round-headed arch into masonry and dress it with a voussoir ring.

    Returns the interior span dict (row -> (x0, x1)) in local coords so callers
    can put doors, fire, statues or shelves inside it.
    """
    inner = arch_spans(aw, ah, 0)
    outer = arch_spans(aw, ah, ring)
    r = aw / 2.0
    cx = (aw - 1) / 2.0
    cy = r - 0.5
    nv = voussoirs or max(5, int(aw // 4))
    for row, (ox0, ox1) in outer.items():
        for xx in range(ox0, ox1 + 1):
            if row in inner:
                ix0, ix1 = inner[row]
                if ix0 <= xx <= ix1:
                    continue
            py, px_ = row, xx
            if py < cy:
                dx, dy = px_ - cx, cy - py
                rad = math.hypot(dx, dy)
                layer = rad - r
                ang = math.atan2(max(0.0, dy), dx)
                idx = int(ang / (math.pi / nv))
            else:
                layer = (cx - r) - px_ if px_ < cx else px_ - (cx + r)
                idx = int((py - cy) // 5) + (0 if px_ < cx else 1)
            if layer < 0.0:
                tone = ring_ramp[1]
            elif layer < 1.0:
                tone = ring_ramp[3] if idx % 2 else ring_ramp[2]
            elif layer >= ring - 1:
                tone = ring_ramp[4] if idx % 2 else ring_ramp[3]
            else:
                tone = ring_ramp[2] if idx % 2 else ring_ramp[3]
            T.px(img, ax + px_, ay + py, tone)
    # radial voussoir seams over the head
    for k in range(nv + 1):
        ang = math.pi * k / float(nv)
        for step in range(0, ring * 3 + 2):
            rad = r + step / 3.0
            px_ = cx + math.cos(ang) * rad
            py = cy - math.sin(ang) * rad
            if py <= cy:
                T.px(img, ax + int(round(px_)), ay + int(round(py)), ring_ramp[0])
    # jamb courses
    for row in sorted(outer):
        if row <= cy:
            continue
        if int(row - cy) % 5 == 0:
            ox0, ox1 = outer[row]
            ix0, ix1 = inner.get(row, (ox0, ox1))
            T.hline(img, ax + ox0, ax + ix0 - 1, ay + row, ring_ramp[0])
            T.hline(img, ax + ix1 + 1, ax + ox1, ay + row, ring_ramp[0])
    # keystone
    if key:
        kw = max(4, aw // 7)
        kx = ax + int(round(cx)) - kw // 2
        ky = ay - ring - 1
        T.rect(img, kx, ky, kw, ring + 3, key_ramp[2])
        T.hline(img, kx, kx + kw - 1, ky, key_ramp[4])
        T.hline(img, kx, kx + kw - 1, ky + ring + 2, key_ramp[0])
        T.vline(img, kx, ky, ky + ring + 2, key_ramp[1])
        T.vline(img, kx + kw - 1, ky, ky + ring + 2, key_ramp[1])
        T.px(img, kx + kw // 2, ky + 2, key_ramp[4])
    if fill == "gloom":
        gloom_fill(img, ax, ay, inner, dark=inner_ramp)
    elif fill == "fire":
        fire_fill(img, ax, ay, inner, seed=seed, heat=heat)
    elif fill == "flat":
        for row, (x0, x1) in inner.items():
            T.hline(img, ax + x0, ax + x1, ay + row, inner_ramp[1])
    return inner


# ---------------------------------------------------------------------------
# Dwarven ornament
# ---------------------------------------------------------------------------

def inlay_line(img, x0, x1, y, ramp=GOLD, dull=False):
    hi = ramp[2] if dull else ramp[3]
    lo = ramp[0] if dull else ramp[1]
    T.hline(img, x0, x1, y, hi)
    T.hline(img, x0, x1, y + 1, lo)


def ornament_band(img, x, y, w, style="chevron", ramp=GOLD, h=6, seed=0,
                  dull=False):
    """Geometric dwarven ornament: chevrons, step-fret, lozenges, runes."""
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    hi = ramp[2] if dull else ramp[3]
    lo = ramp[0] if dull else ramp[1]
    top = ramp[3] if dull else ramp[4]
    if style == "chevron":
        period = 6
        for i in range(w):
            p = i % period
            k = p if p < period // 2 else period - 1 - p
            yy = y + h - 2 - k
            T.px(img, x + i, yy, hi)
            T.px(img, x + i, yy + 1, lo)
    elif style == "tooth":
        # row of downward-pointing dentils
        period = 6
        for i in range(w):
            p = i % period
            depth = 0 if p >= 4 else (h - 1 - abs(p - 1))
            T.px(img, x + i, y, top)
            for k in range(1, max(1, depth)):
                T.px(img, x + i, y + k, hi if k < depth - 1 else lo)
        T.hline(img, x, x + w - 1, y, top)
        T.hline(img, x, x + w - 1, y + 1, hi)
    elif style == "lozenge":
        # ◇ ◇ ◇ diamonds on a rule
        half = max(1, (h - 2) // 2)
        period = half * 2 + 3
        cy_ = y + h // 2
        for i in range(w):
            p = i % period
            if p > half * 2:
                continue
            k = half - abs(p - half)
            for d in range(-k, k + 1):
                T.px(img, x + i, cy_ + d, hi if d <= 0 else lo)
            if k == half:
                T.px(img, x + i, cy_ - k, top)
        T.hline(img, x, x + w - 1, y + h - 1, lo)
    elif style == "fret":
        period = 8
        for i in range(w):
            p = i % period
            if p in (0, 1):
                for k in range(h):
                    T.px(img, x + i, y + k, hi if p == 0 else lo)
            elif p in (4, 5):
                for k in range(h // 2):
                    T.px(img, x + i, y + k, hi if p == 4 else lo)
        T.hline(img, x, x + w - 1, y, hi)
        T.hline(img, x, x + w - 1, y + h - 1, lo)
    elif style == "rune":
        i = 2
        while i < w - 3:
            gh = h - 2
            T.vline(img, x + i, y + 1, y + gh, hi)
            form = rng.randrange(5)
            if form == 0:
                for k in range(3):
                    T.px(img, x + i + 1 + k, y + 1 + k, hi)
            elif form == 1:
                T.hline(img, x + i, x + i + 3, y + 1 + gh // 2, hi)
            elif form == 2:
                for k in range(3):
                    T.px(img, x + i + 1 + k, y + gh - k, hi)
                    T.px(img, x + i + 1 + k, y + 1 + k, hi)
            elif form == 3:
                T.vline(img, x + i + 3, y + 1, y + gh, hi)
                T.hline(img, x + i, x + i + 3, y + 1, hi)
            else:
                for k in range(3):
                    T.px(img, x + i + 1 + k, y + gh - k, hi)
            i += rng.choice([6, 7, 8])
    elif style == "cable":
        for i in range(w):
            k = int(round((h - 2) * 0.5 * (1 + math.sin(i * 0.7))))
            T.px(img, x + i, y + k, top)
            T.px(img, x + i, y + k + 1, hi)
            T.px(img, x + i, y + k + 2, lo)
    return h


def cornice(img, x, y, w, ramp=PALE, gold=True, style="chevron", seed=0,
            dull=True):
    """Projecting carved cornice: dark shadow lip, dressed band, ornament.

    `dull` is the DEFAULT here on purpose.  Every bay in the hold carries a
    cornice, so a bright gold run on each one turns the whole street into
    yellow rickrack.  Dulled inlay reads as dark brass let into the stone,
    which is what "restrained gold" means; the handful of landmarks that
    should actually gleam pass dull=False.
    """
    T.rect(img, x, y, w, 3, ramp[3])
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + 3, ramp[1])
    # the cornice band is dressed stone too — lay it as blocks, not a bar,
    # but keep the tone spread narrow: a cornice is dressed ashlar, so it
    # must not read as chequerboard rubble
    for i in range(int(w) - 2):
        k = i // 9
        idx = _clamp(TONE_CYCLE[(k * 7 + seed) % 8], 1, 3)
        for j in range(7):
            tone = ramp[idx] if j else ramp[min(4, idx + 1)]
            if i % 9 == 0:
                tone = ramp[1]
            T.px(img, x + 1 + i, y + 4 + j, tone)
    ornament_band(img, x + 2, y + 5, w - 4, style=style,
                  ramp=GOLD if gold else ramp, h=5, seed=seed, dull=dull)
    T.hline(img, x + 1, x + w - 2, y + 11, ramp[0])
    return y + 12


# ---------------------------------------------------------------------------
# Columns, plinths, floors
# ---------------------------------------------------------------------------

def _flute_shade(i, w, flutes=True, period=5):
    """Tone index for column pixel column i: cylinder shading + carved flutes."""
    t = i / float(max(1, w - 1))
    idx = 3 - int(abs(t - 0.32) * 5.2)
    if flutes:
        idx += (0, 1, 0, -1, -2)[i % period]
    return _clamp(idx, 0, 4)


def carved_column(img, x, y, w, h, ramp=GRANITE, seed=0, gold=True, bands=2,
                  capital=12, plinth=10, dull=False, flutes=True, abacus=4):
    """Floor-to-ceiling fluted dwarven column: square abacus, flared echinus,
    fluted shaft with inlaid bands, stepped plinth."""
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    sh_y0 = y + capital
    sh_y1 = y + h - plinth
    for i in range(w):
        idx = _flute_shade(i, w, flutes)
        for yy in range(sh_y0, sh_y1):
            T.px(img, x + i, yy, ramp[idx])
    # A dwarven shaft is a stack of drums, not a turned pole: modulate the
    # cylinder shading with tall courses so the joints read without flattening
    # the volume.
    tile_seams(img, rect_pts(x, y + capital, w, sh_y1 - sh_y0), tw=max(6, w),
               th=9, seed=seed, ox=x, oy=sh_y0, dark=0.70, light=1.14)
    for _ in range(int(w * (sh_y1 - sh_y0) * 0.018)):
        T.px(img, x + rng.randrange(w), rng.randrange(sh_y0, sh_y1), ramp[1])
    # capital: square abacus slab over a flared echinus
    ech = capital - abacus
    for k in range(ech):
        t = k / float(max(1, ech - 1))
        grow = int(round((1.0 - t) * 5))
        tone = ramp[3] if k < 2 else (ramp[2] if k < ech - 1 else ramp[1])
        T.hline(img, x - grow, x + w - 1 + grow, y + abacus + k, tone)
    ab_grow = 5
    T.rect(img, x - ab_grow, y, w + ab_grow * 2, abacus, ramp[3])
    T.hline(img, x - ab_grow, x + w - 1 + ab_grow, y, ramp[4])
    T.hline(img, x - ab_grow, x + w - 1 + ab_grow, y + abacus - 1, ramp[0])
    if gold:
        inlay_line(img, x - ab_grow + 1, x + w - 2 + ab_grow, y + abacus - 3,
                   dull=dull)
    ornament_band(img, x - 2, y + capital - 6, w + 4, style="chevron",
                  ramp=GOLD if gold else ramp, h=5, seed=seed + 1, dull=dull)
    # plinth: stepped base
    for k in range(plinth):
        t = k / float(max(1, plinth - 1))
        grow = int(round(t * 5))
        tone = ramp[3] if k % 4 == 0 else ramp[2]
        T.hline(img, x - grow, x + w - 1 + grow, sh_y1 + k, tone)
        T.px(img, x - grow, sh_y1 + k, ramp[1])
        T.px(img, x + w - 1 + grow, sh_y1 + k, ramp[1])
    T.hline(img, x - 5, x + w + 4, y + h - 1, ramp[0])
    # shaft bands
    for b in range(bands):
        by = sh_y0 + int((sh_y1 - sh_y0) * (b + 1) / float(bands + 1))
        T.rect(img, x - 2, by, w + 4, 6, ramp[3])
        T.hline(img, x - 2, x + w + 1, by, ramp[4])
        T.hline(img, x - 2, x + w + 1, by + 5, ramp[0])
        if gold:
            inlay_line(img, x - 1, x + w, by + 2, dull=dull)


def plinth_row(img, x, y, w, ramp=PALE, h=4, dull=False, seed=0):
    """Pale dressed footing course that seats a bay on the hall floor.

    Laid as individual kerb blocks with their own tones so it matches the
    village's stone footing rather than reading as a painted bar.
    """
    x, y, w, h = int(x), int(y), int(w), int(h)
    for i in range(w):
        k = i // 11
        idx = TONE_CYCLE[(k * 7 + seed) % 8]
        for j in range(h):
            tone = ramp[idx]
            if j == 0:
                tone = ramp[min(4, idx + 1)]
            elif j >= h - 2:
                tone = ramp[0] if j == h - 1 else ramp[1]
            if i % 11 == 0:
                tone = ramp[0]
            T.px(img, x + i, y + j, tone)


def pilaster(img, x, y, w, h, ramp=PALE, gold=True, seed=0, dull=False):
    """Flat engaged pier framing a bay — what makes facades tile as a street.

    Built out of stacked dressed blocks: cylinder-ish cross shading first,
    then chunky courses cut through it.
    """
    x, y, w, h = int(x), int(y), int(w), int(h)
    for i in range(w):
        t = i / float(max(1, w - 1))
        idx = 3 - int(abs(t - 0.3) * 4.4)
        for yy in range(y, y + h):
            T.px(img, x + i, yy, ramp[_clamp(idx, 0, 4)])
    tile_seams(img, rect_pts(x, y, w, h), tw=max(6, w), th=7, seed=seed + 3,
               ox=x, oy=y, dark=0.68, light=1.20)
    if gold:
        inlay_line(img, x + 1, x + w - 2, int(y + h * 0.5), dull=dull)


# ---------------------------------------------------------------------------
# Fixtures: doors, slits, braziers, forge mouths, statues
# ---------------------------------------------------------------------------

def dwarf_door(img, x, y, w, h, arched=True, metal=IRON, wood=TIMBER,
               rune=True, double=False, seed=0):
    """Heavy plank door bound in iron with a bronze ring and a gold rune."""
    spans = arch_spans(w, h, 0) if arched else \
        {r: (0, w - 1) for r in range(h)}
    rng = random.Random(seed)
    for row, (x0, x1) in spans.items():
        T.hline(img, x + x0, x + x1, y + row, wood[2])
    for sx in range(0, w, 4):
        for row, (x0, x1) in spans.items():
            if x0 <= sx <= x1:
                T.px(img, x + sx, y + row, wood[1])
            if x0 <= sx + 1 <= x1:
                T.px(img, x + sx + 1, y + row, wood[3])
    for _ in range(w * h // 26):
        row = rng.choice(list(spans))
        x0, x1 = spans[row]
        T.px(img, x + rng.randint(x0, x1), y + row, wood[1])
    if double:
        cx = w // 2
        for row, (x0, x1) in spans.items():
            if x0 <= cx <= x1:
                T.px(img, x + cx, y + row, wood[0])
                T.px(img, x + cx - 1, y + row, wood[1])
    for by in (int(h * 0.28), int(h * 0.62), h - 4):
        if by not in spans:
            continue
        x0, x1 = spans[by]
        T.hline(img, x + x0, x + x1, y + by, metal[3])
        T.hline(img, x + x0, x + x1, y + by + 1, metal[1])
        T.hline(img, x + x0, x + x1, y + by + 2, metal[0])
        for sx in range(x0 + 1, x1, 5):
            T.px(img, x + sx, y + by + 1, metal[4])
    if rune and h > 16:
        cx, cy = x + w // 2, y + int(h * 0.44)
        if double:
            for dx in (-w // 4, w // 4):
                T.px(img, cx + dx, cy, GOLD[3])
                T.px(img, cx + dx, cy + 1, GOLD[3])
                T.px(img, cx + dx - 1, cy + 2, GOLD[2])
                T.px(img, cx + dx + 1, cy + 2, GOLD[2])
        else:
            T.vline(img, cx, cy - 2, cy + 3, GOLD[3])
            T.px(img, cx + 1, cy - 1, GOLD[2])
            T.px(img, cx + 2, cy, GOLD[2])
            T.px(img, cx - 1, cy + 2, GOLD[2])
    # ring handle
    hx = x + w // 2 + (w // 5 if not double else 3)
    hy = y + int(h * 0.52)
    for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
        T.px(img, hx + dx, hy + dy, BRONZE[3])
    T.px(img, hx, hy, wood[0])


def slit_window(img, x, y, w, h, lit=True, ramp=PALE, glow=True, bars=True,
                seed=0):
    """Deep-set window; when lit it burns hearth-orange and spills light."""
    T.rect(img, x - 1, y - 1, w + 2, h + 2, ramp[3])
    T.hline(img, x - 1, x + w, y - 1, ramp[4])
    T.hline(img, x - 1, x + w, y + h, ramp[1])
    if lit:
        for row in range(h):
            t = row / float(max(1, h - 1))
            c = HEARTH[4] if t > 0.72 else (HEARTH[3] if t > 0.4 else HEARTH[2])
            T.hline(img, x, x + w - 1, y + row, c)
        T.hline(img, x, x + w - 1, y, HEARTH[1])
    else:
        for row in range(h):
            T.hline(img, x, x + w - 1, y + row, GLOOM[1] if row else GLOOM[0])
    if bars and w >= 5:
        T.vline(img, x + w // 2, y, y + h - 1, IRON[1])
        if h >= 9:
            T.hline(img, x, x + w - 1, y + h // 2, IRON[1])
    if lit and glow:
        light_pool(img, x + w / 2.0, y + h / 2.0, max(w, h) * 1.5,
                   strength=0.48)


def flame(img, cx, base_y, w, h, seed=0, ramp=FIRE):
    """A tongue of fire: broad flickering base narrowing to a licking tip."""
    rng = random.Random(seed)
    for k in range(h):
        t = 1.0 - k / float(h)
        half = (w / 2.0) * (t ** 0.62)
        if k > h * 0.6:
            half *= 0.72
        half_i = int(round(half))
        sway = int(round(math.sin(k * 0.55 + seed) * (1.0 - t) * 2.2))
        if half_i <= 0 and k < h - 2:
            half_i = 0
        for xx in range(cx - half_i + sway, cx + half_i + 1 + sway):
            u = abs(xx - (cx + sway)) / max(1.0, half)
            v = t * 0.55 + (1.0 - u) * 0.55
            if rng.random() < 0.12:
                v -= 0.16
            c = ramp[4] if v > 0.82 else (ramp[3] if v > 0.62 else
                                          (ramp[2] if v > 0.4 else ramp[1]))
            T.px(img, xx, base_y - k, c)
    for _ in range(3):
        T.px(img, cx + rng.randrange(-w // 2, w // 2 + 1),
             base_y - h - rng.randrange(1, 5), ramp[3])


def brazier(img, x, y, w=14, h=20, lit=True, seed=0, glow_r=28, ramp=BRONZE,
            stand=True, fire_color=None, flame_h=None, bowl_h=None):
    """Bronze fire-bowl on a splayed tripod — the hold's street lighting."""
    bowl_h = bowl_h or max(4, h // 4 + 1)
    by = y
    if stand:
        stem_top = y + bowl_h
        foot_y = y + h - 3
        sw = max(3, w // 4)
        sx = x + (w - sw) // 2
        T.rect(img, sx, stem_top, sw, foot_y - stem_top, ramp[1])
        T.vline(img, sx, stem_top, foot_y - 1, ramp[2])
        T.vline(img, sx + sw - 1, stem_top, foot_y - 1, ramp[0])
        legs = max(3, (w // 2) - 1)
        for k in range(legs):
            T.px(img, sx - 1 - k, foot_y - legs + k + 1, ramp[1])
            T.px(img, sx - k, foot_y - legs + k + 1, ramp[2])
            T.px(img, sx + sw + k, foot_y - legs + k + 1, ramp[1])
            T.px(img, sx + sw - 1 + k, foot_y - legs + k + 1, ramp[2])
        T.rect(img, sx - legs - 1, foot_y, sw + legs * 2 + 2, 3, ramp[2])
        T.hline(img, sx - legs - 1, sx + sw + legs, foot_y, ramp[3])
        T.hline(img, sx - legs - 1, sx + sw + legs, foot_y + 2, ramp[0])
    for k in range(bowl_h):
        inset = 0 if k < 2 else min(w // 2 - 1, k - 1)
        T.hline(img, x + inset, x + w - 1 - inset, by + k,
                ramp[2] if k < bowl_h - 1 else ramp[1])
    T.hline(img, x, x + w - 1, by, ramp[4])
    T.hline(img, x, x + w - 1, by + 1, ramp[3])
    T.px(img, x, by + 1, ramp[1])
    T.px(img, x + w - 1, by + 1, ramp[1])
    for sx2 in range(x + 2, x + w - 2, 4):
        T.px(img, sx2, by + 2, ramp[1])
    if lit:
        fc = fire_color or FIRE
        fh = flame_h or max(8, int(h * 0.8))
        for k in range(3):
            T.hline(img, x + 2 + k, x + w - 3 - k, by + 1 + k,
                    fc[2] if k else fc[3])
        flame(img, x + w // 2, by + 1, w - 2, fh, seed=seed, ramp=fc)
        light_pool(img, x + w / 2.0, by - fh * 0.3, glow_r, strength=0.62,
                   color=LIGHT_WARM if fire_color is None else LIGHT_COOL)
    else:
        for k in range(2):
            T.hline(img, x + 2 + k, x + w - 3 - k, by + 1 + k, ASH[2 - k])


def forge_mouth(img, x, y, w, h, lit=True, seed=0, ring_ramp=PALE, glow=True,
                grate=True):
    """Arched fire-box: fire and light spill when lit, dead clinker when cold."""
    spans = carve_arch(img, x, y, w, h, ring=3, ring_ramp=ring_ramp,
                       fill="fire" if lit else "flat", key=True,
                       key_ramp=GOLD if lit else IRON, seed=seed,
                       inner_ramp=ASH if not lit else GLOOM)
    if not lit:
        rng = random.Random(seed + 4)
        rows = sorted(spans)
        for row in rows:
            x0, x1 = spans[row]
            t = rows.index(row) / float(max(1, len(rows) - 1))
            for xx in range(x0, x1 + 1):
                c = GLOOM[1] if t < 0.55 else ASH[0]
                T.px(img, x + xx, y + row, c)
        for row in rows[int(len(rows) * 0.68):]:
            x0, x1 = spans[row]
            for xx in range(x0, x1 + 1):
                if rng.random() < 0.4:
                    T.px(img, x + xx, y + row, ASH[rng.choice([1, 1, 2, 3])])
    if grate:
        rows = sorted(spans)
        if rows:
            gy = y + rows[-1] - 2
            x0, x1 = spans[rows[-1]]
            for sx in range(x0 + 1, x1, 3):
                T.vline(img, x + sx, gy - 1, gy + 1, IRON[2] if lit else IRON[1])
            T.hline(img, x + x0, x + x1, gy + 2, IRON[1])
    if lit and glow:
        rows = sorted(spans)
        cy = y + rows[int(len(rows) * 0.78)] if rows else y + h
        light_pool(img, x + w / 2.0, cy, w * 1.55, strength=0.62, ry=h * 1.35)
    return spans


def dwarf_statue(img, x, y, w, h, ramp=GRANITE, gold=True, weapon="hammer",
                 seed=0, dull=False, plinth=True):
    """Carved ancestor-statue, built silhouette-first so the warm outline pass
    traces a dwarf and not a box: brimmed helm wider than the head, bare neck
    gap, sloping shoulders, waist pinch, splayed boots.  Inside that outline
    sit the three reading shapes — HELM, BEARD, BODY — plus the weapon.
    """
    rng = random.Random(seed)
    x, y, w, h = int(x), int(y), int(w), int(h)
    cx = x + w // 2
    plinth_h = max(5, h // 9) if plinth else 0
    H = h - plinth_h
    body_bot = y + H

    def fy(f):
        return y + int(round(H * f))

    brim_w = max(11, int(w * 0.72)) | 1
    head_w = max(9, int(w * 0.50)) | 1
    sh_w = max(head_w + 8, int(w * 0.94)) | 1
    waist_w = max(7, int(w * 0.72)) | 1
    hip_w = max(9, int(w * 0.80)) | 1
    boot_w = max(11, int(w * 0.92)) | 1

    dome_h = max(5, int(H * 0.135))
    brim_y = y + dome_h
    face_y = brim_y + 3
    face_bot = face_y + max(4, int(H * 0.075))
    sh_y = face_y
    sh_run = max(4, int(H * 0.075))
    hip_y = fy(0.80)
    boot_y = fy(0.885)
    beard_y0, beard_y1 = face_bot - 1, fy(0.635)
    fist_y = fy(0.555)
    arm_w = max(3, int(w * 0.19))

    # ---- silhouette half-width per row ------------------------------------
    half = {}
    for k in range(dome_h):                       # helm dome
        u = (dome_h - 1 - k) / float(dome_h)
        half[y + k] = max(1, int((head_w + 2) * math.sqrt(max(0.0, 1 - u * u)))) // 2
    for k in range(3):                            # brim
        half[brim_y + k] = brim_w // 2
    for k in range(sh_run):                       # shoulder slope
        t = (k + 1) / float(sh_run)
        half[sh_y + k] = int(head_w // 2 + (sh_w // 2 - head_w // 2) * t)
    for yy in range(sh_y + sh_run, hip_y):        # torso, pinched at the waist
        t = (yy - (sh_y + sh_run)) / float(max(1, hip_y - sh_y - sh_run))
        wd = sh_w + (waist_w - sh_w) * min(1.0, t / 0.55) if t < 0.55 else \
            waist_w + (hip_w - waist_w) * ((t - 0.55) / 0.45)
        half[yy] = int(wd) // 2
    for yy in range(hip_y, boot_y):
        half[yy] = hip_w // 2
    for yy in range(boot_y, body_bot):            # splayed boots
        t = (yy - boot_y) / float(max(1, body_bot - boot_y))
        half[yy] = int(hip_w + (boot_w - hip_w) * t) // 2

    # ---- fill the silhouette ----------------------------------------------
    for yy in sorted(half):
        hw2 = half[yy]
        x0, x1 = cx - hw2, cx + hw2
        T.hline(img, x0, x1, yy, ramp[2])
        T.px(img, x0, yy, ramp[0])
        T.px(img, x1, yy, ramp[0])
        T.px(img, x0 + 1, yy, ramp[3])            # lit left edge
        T.px(img, x1 - 1, yy, ramp[1])            # shaded right edge

    # ---- helm -------------------------------------------------------------
    for k in range(dome_h):
        hw2 = half[y + k]
        T.hline(img, cx - hw2 + 1, cx - hw2 + max(1, hw2 // 2), y + k, ramp[3])
        T.px(img, cx + hw2 - 1, y + k, ramp[1])
    T.hline(img, cx - brim_w // 2, cx + brim_w // 2, brim_y, ramp[4])
    T.hline(img, cx - brim_w // 2, cx + brim_w // 2, brim_y + 2, ramp[0])
    T.hline(img, cx - brim_w // 2 + 1, cx + brim_w // 2 - 1, brim_y + 1, ramp[3])
    T.px(img, cx - brim_w // 2 + 1, brim_y + 2, ramp[1])
    T.px(img, cx + brim_w // 2 - 1, brim_y + 2, ramp[1])
    if gold:
        dh = half[brim_y - 1]
        inlay_line(img, cx - dh + 1, cx + dh - 1, brim_y - 3, dull=dull)
        T.vline(img, cx, y - 3, y + 2, GOLD[2] if dull else GOLD[4])
        T.vline(img, cx - 1, y - 1, y + 2, GOLD[2] if dull else GOLD[3])
        T.vline(img, cx + 1, y - 1, y + 2, GOLD[1])
        T.px(img, cx - 2, y + 1, GOLD[1])
        T.px(img, cx + 2, y + 1, GOLD[1])

    # ---- shoulders / arms --------------------------------------------------
    T.hline(img, cx - sh_w // 2 + 1, cx + sh_w // 2 - 1, sh_y + sh_run, ramp[3])
    for side in (-1, 1):
        for yy in range(sh_y + sh_run, fist_y + 2):
            hw2 = half.get(yy, waist_w // 2)
            outer = cx + side * hw2
            for k in range(1, arm_w):
                T.px(img, outer - side * k, yy,
                     ramp[3] if k <= 1 else (ramp[2] if k < arm_w - 1 else ramp[1]))
            T.px(img, outer - side * arm_w, yy, ramp[0])
            T.px(img, outer, yy, ramp[0])
        T.hline(img, min(cx + side * (waist_w // 2), cx + side * (waist_w // 2 - arm_w)),
                max(cx + side * (waist_w // 2), cx + side * (waist_w // 2 - arm_w)),
                sh_y + sh_run + 1, ramp[0])
    if gold:
        belt = hip_y - max(3, H // 16)
        bl, br = cx - hip_w // 2 + arm_w, cx + hip_w // 2 - arm_w
        T.hline(img, bl, br, belt - 1, ramp[1])
        inlay_line(img, bl, br, belt, dull=dull)
    # boot split
    T.vline(img, cx, boot_y, body_bot - 1, ramp[0])
    T.hline(img, cx - hip_w // 2, cx + hip_w // 2, boot_y, ramp[0])
    T.hline(img, cx - hip_w // 2, cx + hip_w // 2, boot_y + 1, ramp[3])
    T.hline(img, cx - boot_w // 2, cx + boot_w // 2, body_bot - 1, ramp[0])

    # ---- weapon (in front of the body) -------------------------------------
    if weapon in ("hammer", "axe"):
        haft_y0 = fy(0.42)
        T.vline(img, cx - 2, haft_y0, body_bot - 2, ramp[0])
        T.vline(img, cx - 1, haft_y0, body_bot - 2, ramp[3])
        T.vline(img, cx, haft_y0, body_bot - 2, ramp[2])
        T.vline(img, cx + 1, haft_y0, body_bot - 2, ramp[0])
        hw = max(9, int(w * 0.40)) | 1
        hh = max(10, int(H * 0.22))
        hy = body_bot - hh - 1
        if weapon == "axe":
            reach_max = max(5, int(w * 0.34))
            for k in range(hh):
                t = k / float(max(1, hh - 1))
                bulge = math.sin(math.pi * min(1.0, max(0.0, t)))
                reach = int(reach_max * (0.34 + 0.66 * bulge))
                T.hline(img, cx + 2, cx + 1 + reach, hy + k, ramp[3])
                T.px(img, cx + 1 + reach, hy + k, ramp[0])
                T.px(img, cx + reach, hy + k, ramp[4])
                back = max(2, reach // 2)
                T.hline(img, cx - 1 - back, cx - 2, hy + k, ramp[2])
                T.px(img, cx - 1 - back, hy + k, ramp[0])
            T.hline(img, cx - 3, cx + 4, hy, ramp[0])
            T.hline(img, cx - 3, cx + 4, hy + hh - 1, ramp[0])
        else:
            for k in range(hh):
                t = k / float(max(1, hh - 1))
                cw = hw if 0.18 < t < 0.82 else max(5, hw - 4)
                cw |= 1
                T.hline(img, cx - cw // 2, cx + cw // 2, hy + k, ramp[2])
                T.px(img, cx - cw // 2, hy + k, ramp[0])
                T.px(img, cx + cw // 2, hy + k, ramp[0])
                T.px(img, cx - cw // 2 + 1, hy + k, ramp[3])
                T.px(img, cx + cw // 2 - 1, hy + k, ramp[1])
            T.hline(img, cx - hw // 2 + 2, cx + hw // 2 - 2, hy, ramp[0])
            T.hline(img, cx - hw // 2 + 2, cx + hw // 2 - 2, hy + 1, ramp[4])
            T.hline(img, cx - hw // 2 + 2, cx + hw // 2 - 2, hy + hh - 1,
                    ramp[0])
            if gold:
                inlay_line(img, cx - hw // 2 + 2, cx + hw // 2 - 2,
                           hy + hh // 2 - 1, dull=dull)
    elif weapon == "book":
        bwid, bh2 = max(13, int(w * 0.58)) | 1, max(8, int(H * 0.15))
        by2 = fy(0.56)
        T.rect(img, cx - bwid // 2, by2, bwid, bh2, ramp[3])
        T.hline(img, cx - bwid // 2, cx + bwid // 2, by2, ramp[0])
        T.hline(img, cx - bwid // 2, cx + bwid // 2, by2 + bh2 - 1, ramp[0])
        T.vline(img, cx - bwid // 2, by2, by2 + bh2 - 1, ramp[0])
        T.vline(img, cx + bwid // 2, by2, by2 + bh2 - 1, ramp[0])
        T.vline(img, cx, by2 + 1, by2 + bh2 - 2, ramp[1])
        if gold:
            T.px(img, cx, by2 + bh2 // 2, GOLD[3])

    # ---- beard: the dominant chest shape -----------------------------------
    beard_h = beard_y1 - beard_y0
    b_top = (head_w + 2) | 1
    b_max = max(b_top + 6, int(w * 0.70)) | 1
    for k in range(beard_h):
        t = k / float(max(1, beard_h - 1))
        if t < 0.58:
            bw = int(b_top + (b_max - b_top) * (t / 0.58))
        else:
            bw = int(b_max * (1.0 - (t - 0.58) / 0.42 * 0.74))
        bw = max(3, bw) | 1
        x0, x1 = cx - bw // 2, cx + bw // 2
        tone = ramp[4] if (k % 5 in (0, 1)) else ramp[3]
        T.hline(img, x0, x1, beard_y0 + k, tone)
        T.px(img, x0, beard_y0 + k, ramp[0])
        T.px(img, x1, beard_y0 + k, ramp[0])
        T.px(img, x1 - 1, beard_y0 + k, ramp[2])
    for braid in (-1, 1):
        bx = cx + braid * max(2, b_max // 4)
        T.vline(img, bx, beard_y0 + 3, beard_y1 - 4, ramp[1])
    if gold:
        for k in (int(beard_h * 0.45), beard_h - 5):
            bwid = max(5, int(b_max * 0.34))
            inlay_line(img, cx - bwid // 2, cx + bwid // 2, beard_y0 + k,
                       dull=dull)

    # ---- fists closed on the haft ------------------------------------------
    if weapon in ("hammer", "axe"):
        fw = max(4, int(w * 0.17))
        fh = max(4, int(H * 0.08))
        for side in (-1, 1):
            fx0 = cx + 2 if side > 0 else cx - 2 - fw
            T.rect(img, fx0, fist_y, fw, fh, ramp[3])
            T.hline(img, fx0, fx0 + fw - 1, fist_y, ramp[0])
            T.hline(img, fx0, fx0 + fw - 1, fist_y + fh - 1, ramp[0])
            T.vline(img, fx0 if side < 0 else fx0 + fw - 1, fist_y,
                    fist_y + fh - 1, ramp[0])
            for kk in range(2, fh - 1, 2):
                T.hline(img, fx0 + 1, fx0 + fw - 2, fist_y + kk, ramp[2])

    # ---- face in the helm's shadow ------------------------------------------
    fh2 = face_bot - face_y
    fx0, fx1 = cx - head_w // 2 + 1, cx + head_w // 2 - 1
    T.rect(img, fx0, face_y, fx1 - fx0 + 1, fh2, ramp[3])
    T.hline(img, fx0, fx1, face_y, ramp[1])              # helm shadow on brow
    T.px(img, fx0 - 1, face_y, ramp[0])
    T.px(img, fx1 + 1, face_y, ramp[0])
    T.vline(img, fx0 - 1, face_y, face_y + fh2 - 1, ramp[0])
    T.vline(img, fx1 + 1, face_y, face_y + fh2 - 1, ramp[0])
    eye = face_y + max(1, fh2 // 2)
    for dx in (-3, -2, 2, 3):
        T.px(img, cx + dx, eye, ramp[0])
    T.px(img, cx - 3, eye - 1, ramp[1])
    T.px(img, cx + 3, eye - 1, ramp[1])
    T.vline(img, cx, eye, face_y + fh2 - 1, ramp[4])     # nose ridge
    T.px(img, cx - 1, face_y + fh2 - 1, ramp[2])
    T.px(img, cx + 1, face_y + fh2 - 1, ramp[2])

    # ---- plinth --------------------------------------------------------------
    if plinth:
        T.rect(img, x, body_bot, w, plinth_h, ramp[2])
        T.hline(img, x, x + w - 1, body_bot, ramp[4])
        T.hline(img, x, x + w - 1, body_bot + 1, ramp[3])
        T.hline(img, x, x + w - 1, y + h - 1, ramp[0])
        for sx in range(x + 4, x + w - 2, 8):
            T.vline(img, sx, body_bot + 2, y + h - 2, ramp[1])
    _ = rng


# ---------------------------------------------------------------------------
# Shell builders — the standard carved bay every structure starts from
# ---------------------------------------------------------------------------

def shell(w, h, *, seed=0, rock_h=16, wall=GRANITE, plinth=5, piers=True,
          pier_w=5, floor_shadow=True, bw=10, bh=6):
    """Rough rock above, dressed ashlar wall below, pale plinth at the floor.

    Returns (img, wall_y0, wall_y1) — the vertical extent of dressable wall.
    """
    img = T.canvas(w, h)
    if floor_shadow:
        T.drop_shadow(img, w // 2, h - 2, w // 2 - 1)
    wall_y0 = rock_h - 3
    wall_y1 = h - plinth - 2
    ashlar(img, 0, wall_y0, w, wall_y1 - wall_y0, ramp=wall, seed=seed,
           bw=bw, bh=bh)
    if piers:
        pilaster(img, 0, wall_y0, pier_w, wall_y1 - wall_y0, ramp=PALE,
                 gold=False, seed=seed + 1)
        pilaster(img, w - pier_w, wall_y0, pier_w, wall_y1 - wall_y0,
                 ramp=PALE, gold=False, seed=seed + 2)
    if plinth:
        plinth_row(img, 0, wall_y1, w, ramp=PALE, h=plinth)
        T.rect(img, 0, h - 2, w, 2, GRANITE[1])
        T.hline(img, 0, w - 1, h - 2, GRANITE[2])
    if rock_h > 0:
        depths = rough_rock(img, 0, 0, w, rock_h, seed=seed + 3)
        for i, d in enumerate(depths):
            T.shade_band(img, i, d, 1, 4, strength=2)
            T.shade_band(img, i, d + 4, 1, 2, strength=1)
    return img, wall_y0, wall_y1


def finish(img, seed=0):
    """Soft dark-brown outline — never pure black, matching the village."""
    T.outline(img, SOFT_OUTLINE)
    return img


# ---------------------------------------------------------------------------
# Furniture and industry props
# ---------------------------------------------------------------------------

def banner_cloth(img, x, y, w, h, ramp=CLOTH_RED, emblem=True, rod=True):
    T.rect(img, x, y, w, h, ramp[2])
    T.vline(img, x, y, y + h - 1, ramp[1])
    T.vline(img, x + 1, y, y + h - 1, ramp[3])
    T.vline(img, x + w - 1, y, y + h - 1, ramp[1])
    T.hline(img, x, x + w - 1, y, ramp[3])
    for k in range(w // 2):                                  # swallow tail
        T.px(img, x + k, y + h - 1 - k, (0, 0, 0, 0))
        T.px(img, x + w - 1 - k, y + h - 1 - k, (0, 0, 0, 0))
        T.px(img, x + k, y + h - 2 - k, ramp[1])
        T.px(img, x + w - 1 - k, y + h - 2 - k, ramp[1])
    if rod:
        T.hline(img, x - 2, x + w + 1, y - 1, BRONZE[3])
        T.hline(img, x - 2, x + w + 1, y - 2, BRONZE[1])
        T.px(img, x - 2, y - 1, BRONZE[4])
        T.px(img, x + w + 1, y - 1, BRONZE[4])
    if emblem and w >= 7 and h >= 10:
        cx, cy = x + w // 2, y + h // 3
        T.hline(img, cx - 2, cx + 2, cy, GOLD[3])
        T.vline(img, cx, cy, cy + 3, GOLD[3])
        T.px(img, cx - 1, cy + 4, GOLD[2])
        T.px(img, cx + 1, cy + 4, GOLD[2])
        T.px(img, cx, cy - 1, GOLD[4])


def anvil(img, x, y, w=17, h=11, ramp=IRON):
    """Classic anvil: horn left, flat face, waisted body, splayed foot."""
    top_h = max(2, h // 4)
    T.rect(img, x + 2, y, w - 2, top_h, ramp[2])
    T.hline(img, x + 2, x + w - 1, y, ramp[4])
    T.hline(img, x + 2, x + w - 1, y + top_h - 1, ramp[0])
    for k in range(3):                                       # horn
        T.hline(img, x - 1 + k, x + 2, y + k, ramp[2] if k < 2 else ramp[1])
    waist_y = y + top_h
    waist_h = max(3, h - top_h - 3)
    for k in range(waist_h):
        t = k / float(max(1, waist_h - 1))
        ww = int((w - 4) * (1.0 - 0.42 * math.sin(math.pi * t)))
        wx = x + 3 + (w - 4 - ww) // 2
        T.hline(img, wx, wx + ww - 1, waist_y + k, ramp[1])
        T.px(img, wx, waist_y + k, ramp[0])
        T.px(img, wx + 1, waist_y + k, ramp[2])
    T.rect(img, x + 1, y + h - 3, w - 2, 3, ramp[1])
    T.hline(img, x + 1, x + w - 2, y + h - 3, ramp[3])
    T.hline(img, x + 1, x + w - 2, y + h - 1, ramp[0])


def barrel(img, x, y, w=11, h=14, ramp=TIMBER, hoop=IRON, lid=True):
    for k in range(h):
        t = k / float(max(1, h - 1))
        inset = 0 if 0.12 < t < 0.88 else 1
        T.hline(img, x + inset, x + w - 1 - inset, y + k, ramp[2])
    for sx in range(x + 2, x + w - 1, 3):
        T.vline(img, sx, y + 1, y + h - 2, ramp[1])
        T.vline(img, sx + 1, y + 1, y + h - 2, ramp[3])
    for hy in (y + 2, y + h - 4):
        T.hline(img, x, x + w - 1, hy, hoop[3])
        T.hline(img, x, x + w - 1, hy + 1, hoop[1])
    if lid:
        T.hline(img, x + 1, x + w - 2, y, ramp[4])
        T.hline(img, x + 1, x + w - 2, y + 1, ramp[3])


def crate(img, x, y, w=13, h=11, ramp=TIMBER):
    T.rect(img, x, y, w, h, ramp[2])
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + h - 1, ramp[0])
    T.vline(img, x, y, y + h - 1, ramp[1])
    T.vline(img, x + w - 1, y, y + h - 1, ramp[1])
    for k in range(min(w, h)):
        T.px(img, x + 1 + k * (w - 2) // max(1, min(w, h) - 1),
             y + 1 + k * (h - 2) // max(1, min(w, h) - 1), ramp[4])
        T.px(img, x + w - 2 - k * (w - 2) // max(1, min(w, h) - 1),
             y + 1 + k * (h - 2) // max(1, min(w, h) - 1), ramp[3])


def ore_pile(img, x, y, w, h, seed=0, ramp=GRANITE, ore=GOLD, density=0.22):
    rng = random.Random(seed)
    for k in range(h):
        t = k / float(max(1, h - 1))
        ww = int(w * (0.25 + 0.75 * t))
        x0 = x + (w - ww) // 2
        T.hline(img, x0, x0 + ww - 1, y + k, ramp[2])
        T.px(img, x0, y + k, ramp[1])
        T.px(img, x0 + ww - 1, y + k, ramp[1])
    for _ in range(int(w * h * 0.3)):
        cxp = x + rng.randrange(w)
        cyp = y + rng.randrange(h)
        p = img.getpixel((_clamp(cxp, 0, img.width - 1),
                          _clamp(cyp, 0, img.height - 1)))
        if p[3] < 200:
            continue
        if rng.random() < density:
            T.px(img, cxp, cyp, ore[3])
            T.px(img, cxp + 1, cyp, ore[1])
        else:
            T.px(img, cxp, cyp, ramp[rng.choice([1, 3, 3, 4])])


def ore_cart(img, x, y, w=20, h=15, seed=0, ore=GOLD):
    body_h = h - 5
    T.rect(img, x, y, w, body_h, IRON[2])
    T.hline(img, x, x + w - 1, y, IRON[4])
    T.hline(img, x, x + w - 1, y + body_h - 1, IRON[0])
    for sx in range(x + 3, x + w - 2, 5):
        T.vline(img, sx, y + 1, y + body_h - 2, IRON[1])
    ore_pile(img, x + 2, y - 4, w - 4, 5, seed=seed, ore=ore)
    for wx in (x + 3, x + w - 7):                            # wheels
        T.rect(img, wx, y + body_h, 5, 5, IRON[1])
        T.hline(img, wx + 1, wx + 3, y + body_h, IRON[3])
        T.px(img, wx + 2, y + body_h + 2, IRON[4])
        T.px(img, wx, y + body_h + 4, IRON[0])
        T.px(img, wx + 4, y + body_h + 4, IRON[0])


def rails(img, x0, x1, y, ramp=IRON, tie=TIMBER):
    for sx in range(int(x0), int(x1), 6):
        T.rect(img, sx, y + 1, 4, 2, tie[1])
        T.hline(img, sx, sx + 3, y + 1, tie[2])
    T.hline(img, x0, x1, y, ramp[3])
    T.hline(img, x0, x1, y + 3, ramp[2])
    T.hline(img, x0, x1, y + 4, ramp[0])


def timber_frame(img, x, y, w, h, ramp=TIMBER, post=4, lintel=5, brace=True):
    """Pit-prop frame: two posts and a lintel, the mine's timbering."""
    T.rect(img, x, y, w, lintel, ramp[2])
    T.hline(img, x, x + w - 1, y, ramp[4])
    T.hline(img, x, x + w - 1, y + lintel - 1, ramp[0])
    for sx in range(x + 3, x + w - 2, 7):
        T.vline(img, sx, y + 1, y + lintel - 2, ramp[1])
    for px_ in (x, x + w - post):
        T.rect(img, px_, y + lintel, post, h - lintel, ramp[2])
        T.vline(img, px_, y + lintel, y + h - 1, ramp[1])
        T.vline(img, px_ + 1, y + lintel, y + h - 1, ramp[3])
        T.vline(img, px_ + post - 1, y + lintel, y + h - 1, ramp[0])
        for gy in range(y + lintel + 3, y + h, 9):
            T.hline(img, px_, px_ + post - 1, gy, ramp[1])
    if brace:
        for k in range(6):
            T.px(img, x + post + k, y + lintel + 5 - k, ramp[3])
            T.px(img, x + post + k, y + lintel + 6 - k, ramp[1])
            T.px(img, x + w - post - 1 - k, y + lintel + 5 - k, ramp[3])
            T.px(img, x + w - post - 1 - k, y + lintel + 6 - k, ramp[1])


def lantern(img, x, y, lit=True, seed=0, ramp=BRONZE, glow_r=16, cool=False):
    T.rect(img, x, y + 2, 7, 8, ramp[1])
    T.rect(img, x + 1, y + 3, 5, 6, FIRE[3] if lit else GLOOM[1])
    if lit:
        T.rect(img, x + 2, y + 4, 3, 4, FIRE[4] if not cool else CRYSTAL[4])
        if cool:
            T.rect(img, x + 1, y + 3, 5, 6, CRYSTAL[3])
            T.rect(img, x + 2, y + 4, 3, 3, CRYSTAL[4])
    T.hline(img, x, x + 6, y + 1, ramp[3])
    T.hline(img, x, x + 6, y + 2, ramp[4])
    T.hline(img, x, x + 6, y + 10, ramp[2])
    T.px(img, x + 3, y, ramp[2])
    if lit:
        light_pool(img, x + 3, y + 6, glow_r,
                   color=LIGHT_COOL if cool else LIGHT_WARM, strength=0.6)


def chain(img, x, y0, y1, ramp=IRON):
    for yy in range(int(y0), int(y1)):
        if (yy - y0) % 3 == 0:
            T.px(img, x, yy, ramp[3])
            T.px(img, x + 1, yy, ramp[1])
        else:
            T.px(img, x, yy, ramp[1])
            T.px(img, x + 1, yy, ramp[3])


def steps(img, x, y, w, n, step_h=4, inset=5, ramp=PALE):
    """Flight of steps receding upward; returns the top step's (x, w)."""
    for k in range(n):
        sw = w - k * inset * 2
        sx = x + k * inset
        if sw <= 4:
            break
        yy = y + (n - 1 - k) * step_h
        T.rect(img, sx, yy, sw, step_h, ramp[2])
        T.hline(img, sx, sx + sw - 1, yy, ramp[4])
        T.hline(img, sx, sx + sw - 1, yy + 1, ramp[3])
        T.hline(img, sx, sx + sw - 1, yy + step_h - 1, ramp[0])
    return x + (n - 1) * inset, max(4, w - (n - 1) * inset * 2)


def rubble(img, x, y, w, h, seed=0, ramp=BASALT, slope=True):
    rng = random.Random(seed)
    for i in range(w):
        t = i / float(max(1, w - 1))
        d = int(h * (1.0 - abs(t - 0.5) * 1.5)) if slope else h
        d = max(0, d + rng.choice([-1, 0, 0, 1]))
        for yy in range(y + h - d, y + h):
            T.px(img, x + i, yy, ramp[2])
    for _ in range(int(w * h * 0.18)):
        bx = x + rng.randrange(w)
        by = y + rng.randrange(h)
        p = img.getpixel((_clamp(bx, 0, img.width - 1),
                          _clamp(by, 0, img.height - 1)))
        if p[3] < 200:
            continue
        # Fallen masonry is BLOCKS, not gravel: give each chunk a real tone
        # step, a lit top face and a dark bottom lip so the pile reads as the
        # same laid stone the ceiling was cut from.
        bw, bh = rng.randrange(3, 8), rng.randrange(2, 5)
        ti = rng.choice([1, 1, 2, 3, 3, 4])
        tone = ramp[ti]
        keep = set(c[:3] for c in ramp)
        for yy in range(by, by + bh):
            for xx in range(bx, bx + bw):
                q = img.getpixel((_clamp(xx, 0, img.width - 1),
                                  _clamp(yy, 0, img.height - 1)))
                if q[3] >= 200 and q[:3] in keep:
                    T.px(img, xx, yy, tone)
        T.hline(img, bx, bx + bw - 1, by, ramp[min(4, ti + 1)])
        T.hline(img, bx, bx + bw - 1, by + bh - 1, ramp[0])
        T.px(img, bx, by, ramp[0])


def ore_vein(img, x, y, w, h, seed=0, ore=GOLD, veins=4, ln=14):
    """Seams of metal following the rock's strata: short, mostly horizontal
    runs of nuggets rather than vertical lightning."""
    rng = random.Random(seed)
    for v in range(veins):
        vx = x + rng.randrange(max(1, w - ln))
        vy = y + rng.randrange(h)
        dy = rng.choice([-1, 0, 0, 1])
        for k in range(ln):
            for j in (0, 1):
                nx, ny = vx + k, vy + j
                p = img.getpixel((_clamp(nx, 0, img.width - 1),
                                  _clamp(ny, 0, img.height - 1)))
                if p[3] < 200:
                    continue
                T.px(img, nx, ny, ore[3] if j == 0 else ore[1])
            if k % 5 == 2:
                T.px(img, vx + k, vy - 1, ore[2])
            if rng.random() < 0.34:
                vy += dy
            if rng.random() < 0.2:
                dy = rng.choice([-1, 0, 0, 1])
            if not (y <= vy < y + h - 1):
                break


def niche(img, x, y, w, h, seed=0, ring=2, ramp=PALE, fill=GLOOM):
    """Shallow arched recess cut into a wall."""
    return carve_arch(img, x, y, w, h, ring=ring, ring_ramp=ramp,
                      fill="gloom", key=False, seed=seed, inner_ramp=fill)


def cloth_awning(img, x, y, w, h=6, a=CLOTH_RED, b=BRONZE):
    for i in range(int(w)):
        stripe = a[2] if (i // 4) % 2 == 0 else b[3]
        dark = a[0] if (i // 4) % 2 == 0 else b[1]
        T.vline(img, x + i, y, y + h - 2, stripe)
        T.px(img, x + i, y, a[3] if (i // 4) % 2 == 0 else b[4])
        if i % 4 in (1, 2):
            T.px(img, x + i, y + h - 1, dark)
        T.px(img, x + i, y + h - 2, dark)


def tool_rack(img, x, y, w, h, seed=0):
    rng = random.Random(seed)
    T.rect(img, x, y, w, 2, TIMBER[2])
    T.hline(img, x, x + w - 1, y, TIMBER[4])
    i = 1
    while i < w - 3:
        kind = rng.randrange(3)
        ln = rng.randrange(h - 4, h)
        T.vline(img, x + i, y + 2, y + ln, TIMBER[2])
        T.px(img, x + i + 1, y + 2, TIMBER[1])
        if kind == 0:                                  # hammer
            T.rect(img, x + i - 1, y + ln - 1, 4, 3, IRON[2])
            T.hline(img, x + i - 1, x + i + 2, y + ln - 1, IRON[4])
        elif kind == 1:                                # tongs
            T.px(img, x + i - 1, y + ln, IRON[3])
            T.px(img, x + i + 1, y + ln, IRON[3])
            T.px(img, x + i - 1, y + ln + 1, IRON[1])
            T.px(img, x + i + 1, y + ln + 1, IRON[1])
        else:                                          # axe head
            for k in range(3):
                T.hline(img, x + i + 1, x + i + 2 + k, y + ln - 2 + k, IRON[3])
        i += rng.choice([5, 6, 7])


def water_basin(img, x, y, w, h, seed=0, ramp=WATER, edge=PALE):
    rng = random.Random(seed)
    T.rect(img, x, y, w, h, ramp[2])
    for yy in range(y, y + h):
        t = (yy - y) / float(max(1, h - 1))
        T.hline(img, x, x + w - 1, yy, ramp[1] if t < 0.35 else ramp[2])
    for _ in range(w * h // 14):
        rx, ry = x + rng.randrange(w), y + rng.randrange(h)
        T.hline(img, rx, rx + rng.randrange(1, 4), ry, ramp[4])
    T.hline(img, x, x + w - 1, y, ramp[0])
    T.rect(img, x - 2, y + h, w + 4, 3, edge[2])
    T.hline(img, x - 2, x + w + 1, y + h, edge[4])
    T.hline(img, x - 2, x + w + 1, y + h + 2, edge[0])


def stone_shelf(img, x, y, w, h, seed=0, rows=3, ramp=PALE, item=GOLD):
    rng = random.Random(seed)
    gap = max(4, h // rows)
    for r in range(rows):
        yy = y + r * gap
        T.hline(img, x, x + w - 1, yy + gap - 2, ramp[3])
        T.hline(img, x, x + w - 1, yy + gap - 1, ramp[0])
        i = 0
        while i < w - 2:
            tw = rng.choice([2, 3, 3, 4])
            th = rng.randrange(max(2, gap - 4), gap - 1)
            tone = item[rng.choice([1, 2, 3])] if rng.random() < 0.3 else \
                ramp[rng.choice([1, 2, 3])]
            T.rect(img, x + i, yy + gap - 2 - th, tw, th, tone)
            T.px(img, x + i, yy + gap - 2 - th, ramp[4])
            i += tw + 1


def coin_heap(img, x, y, w, h, seed=0, ramp=GOLD):
    rng = random.Random(seed)
    for k in range(h):
        t = k / float(max(1, h - 1))
        ww = int(w * (0.2 + 0.8 * t))
        x0 = x + (w - ww) // 2
        T.hline(img, x0, x0 + ww - 1, y + k, ramp[2])
        T.hline(img, x0 + 1, x0 + ww - 2, y + k, ramp[3])
        T.px(img, x0, y + k, ramp[1])
        T.px(img, x0 + ww - 1, y + k, ramp[1])
    for _ in range(w * h // 5):
        cxp, cyp = x + rng.randrange(w), y + rng.randrange(h)
        p = img.getpixel((_clamp(cxp, 0, img.width - 1),
                          _clamp(cyp, 0, img.height - 1)))
        if p[3] >= 200 and p[:3] in set(c[:3] for c in ramp):
            T.px(img, cxp, cyp, ramp[rng.choice([1, 4, 4])])


def door_in_arch(img, ax, ay, spans, wood=TIMBER, metal=IRON, rune=True,
                 double=False, seed=0, inset=1):
    """Fill an already-carved arch with a plank door that fits its curve."""
    rng = random.Random(seed)
    rows = sorted(spans)
    if not rows:
        return
    top, bot = rows[0], rows[-1]
    for row in rows:
        x0, x1 = spans[row]
        x0, x1 = x0 + inset, x1 - inset
        if x1 < x0 or row < top + inset:
            continue
        T.hline(img, ax + x0, ax + x1, ay + row, wood[2])
        for sx in range(x0, x1 + 1):
            if (sx - x0) % 4 == 0:
                T.px(img, ax + sx, ay + row, wood[1])
            elif (sx - x0) % 4 == 1:
                T.px(img, ax + sx, ay + row, wood[3])
        if rng.random() < 0.25:
            T.px(img, ax + rng.randint(x0, x1), ay + row, wood[1])
        T.px(img, ax + x0, ay + row, wood[0])
        T.px(img, ax + x1, ay + row, wood[0])
    h = bot - top
    for frac in (0.30, 0.66, 0.92):
        row = top + int(h * frac)
        if row not in spans:
            continue
        x0, x1 = spans[row]
        x0, x1 = x0 + inset, x1 - inset
        T.hline(img, ax + x0, ax + x1, ay + row, metal[3])
        T.hline(img, ax + x0, ax + x1, ay + row + 1, metal[1])
        T.hline(img, ax + x0, ax + x1, ay + row + 2, metal[0])
        for sx in range(x0 + 1, x1, 5):
            T.px(img, ax + sx, ay + row + 1, metal[4])
    cxp = ax + (spans[bot][0] + spans[bot][1]) // 2
    cyp = ay + top + int(h * 0.48)
    if double:
        T.vline(img, cxp, ay + top + 2, ay + bot, wood[0])
        T.vline(img, cxp - 1, ay + top + 2, ay + bot, wood[1])
        for dx in (-max(4, h // 8), max(4, h // 8)):
            T.px(img, cxp + dx, cyp, BRONZE[3])
            T.px(img, cxp + dx - 1, cyp + 1, BRONZE[2])
            T.px(img, cxp + dx + 1, cyp + 1, BRONZE[2])
            T.px(img, cxp + dx, cyp + 2, BRONZE[3])
    if rune:
        T.vline(img, cxp, cyp - 3, cyp + 3, GOLD[3])
        T.px(img, cxp + 1, cyp - 2, GOLD[2])
        T.px(img, cxp + 2, cyp - 1, GOLD[2])
        T.px(img, cxp - 1, cyp + 1, GOLD[2])
        T.px(img, cxp - 2, cyp + 2, GOLD[2])
    if not double:
        hx = cxp + max(3, h // 7)
        for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
            T.px(img, hx + dx, cyp + 4 + dy, BRONZE[3])


def wall_bracket(img, x, y, lit=True, seed=0, glow_r=22):
    """Iron wall bracket holding a small fire — lights a facade's face."""
    T.hline(img, x, x + 4, y + 4, IRON[2])
    T.px(img, x, y + 5, IRON[1])
    T.px(img, x + 1, y + 5, IRON[1])
    for k in range(3):
        T.px(img, x + 1 + k, y + 5 + k, IRON[1])
    T.rect(img, x + 3, y, 7, 5, BRONZE[2])
    T.hline(img, x + 3, x + 9, y, BRONZE[4])
    T.hline(img, x + 3, x + 9, y + 4, BRONZE[0])
    if lit:
        flame(img, x + 6, y - 1, 7, 9, seed=seed)
        light_pool(img, x + 6, y - 2, glow_r, strength=0.6)

def bellows(img, x, y, ln, ht, seed=0, wood=TIMBER, metal=IRON, flip=False):
    """Smith's bellows in side view: round board tapering to an iron nozzle."""
    cy = y + ht // 2
    for i in range(ln):
        t = i / float(max(1, ln - 1))
        half = int((ht / 2.0) * math.sqrt(max(0.0, 1.0 - t * t)))
        half = max(1, half)
        xx = x + (ln - 1 - i if flip else i)
        for k in range(-half, half + 1):
            tone = wood[3] if k < -half + 2 else (
                wood[1] if k > half - 2 else wood[2])
            T.px(img, xx, cy + k, tone)
        T.px(img, xx, cy - half, wood[0])
        T.px(img, xx, cy + half, wood[0])
    # leather pleats
    for i in range(2, ln - 2, 4):
        t = i / float(max(1, ln - 1))
        half = max(1, int((ht / 2.0) * math.sqrt(max(0.0, 1.0 - t * t))))
        xx = x + (ln - 1 - i if flip else i)
        T.vline(img, xx, cy - half + 2, cy + half - 2, wood[1])
        T.vline(img, xx + 1, cy - half + 3, cy + half - 3, wood[4])
    # nozzle
    nx = x - 5 if flip else x + ln - 1
    T.rect(img, nx, cy - 2, 6, 4, metal[2])
    T.hline(img, nx, nx + 5, cy - 2, metal[4])
    T.hline(img, nx, nx + 5, cy + 1, metal[0])
    # lever arm
    lx = x + (ln - 4 if flip else 3)
    T.vline(img, lx, y - 8, cy - ht // 3, wood[3])
    T.vline(img, lx + 1, y - 8, cy - ht // 3, wood[1])
    T.hline(img, lx - 4, lx + 8, y - 9, wood[2])
    T.hline(img, lx - 4, lx + 8, y - 8, wood[0])



# ===========================================================================
# HALL FACADES — dwellings carved into the walls of the great hall
# ===========================================================================

def facade_a(w=64, h=96, seed=101):
    img, y0, y1 = shell(w, h, seed=seed)
    ny = cornice(img, 2, y0 + 1, w - 4, style="chevron", seed=seed)
    slit_window(img, 13, ny + 5, 8, 12, lit=True)
    slit_window(img, w - 21, ny + 5, 8, 12, lit=True)
    aw, ah = 26, 38
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=3, seed=seed + 1)
    door_in_arch(img, ax, ay, spans, seed=seed + 2)
    ornament_band(img, 10, y1 - ah - 9, w - 20, style="lozenge", h=6,
                  seed=seed + 3)
    return finish(img)


def facade_b(w=64, h=96, seed=111):
    img, y0, y1 = shell(w, h, seed=seed)
    aw, ah = 38, 48
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=4, seed=seed + 1)
    # recessed porch: inner door set back inside the gloom
    dw, dh = 20, 30
    dx, dy = w // 2 - dw // 2, y1 - dh
    dspans = carve_arch(img, dx, dy, dw, dh, ring=2, ring_ramp=GRANITE,
                        key=False, seed=seed + 2)
    door_in_arch(img, dx, dy, dspans, seed=seed + 3)
    T.shade_band(img, ax + 3, ay + 4, aw - 6, ah - 6, strength=1)
    # balcony ledge over the porch
    T.rect(img, 6, ay - 8, w - 12, 4, PALE[3])
    T.hline(img, 6, w - 7, ay - 8, PALE[4])
    T.hline(img, 6, w - 7, ay - 5, PALE[0])
    inlay_line(img, 8, w - 9, ay - 7)
    for sx in range(9, w - 9, 6):
        T.vline(img, sx, ay - 12, ay - 9, PALE[2])
        T.px(img, sx + 1, ay - 12, PALE[1])
    slit_window(img, w // 2 - 4, y0 + 6, 9, 13, lit=True)
    return finish(img)


def facade_c(w=72, h=96, seed=121):
    img, y0, y1 = shell(w, h, seed=seed)
    ny = cornice(img, 2, y0 + 1, w - 4, style="fret", seed=seed)
    for wx in (14, w - 25):
        aw, ah = 11, 17
        sp = carve_arch(img, wx, ny + 6, aw, ah, ring=2, key=False,
                        ring_ramp=PALE, fill="gloom", seed=seed + 1)
        rows = sorted(sp)
        for r in rows[2:]:
            x0, x1 = sp[r]
            t = rows.index(r) / float(len(rows))
            T.hline(img, wx + x0, wx + x1, ny + 6 + r,
                    FIRE[3] if t > 0.4 else FIRE[2])
        T.vline(img, wx + aw // 2, ny + 8, ny + 6 + ah - 1, IRON[1])
        light_pool(img, wx + aw / 2.0, ny + 6 + ah * 0.6, 20, strength=0.6)
    aw, ah = 24, 36
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=3, seed=seed + 2)
    door_in_arch(img, ax, ay, spans, seed=seed + 3)
    wall_bracket(img, 8, y1 - 30, seed=seed + 4)
    return finish(img)


def facade_d(w=72, h=96, seed=131):
    img, y0, y1 = shell(w, h, seed=seed)
    ornament_band(img, 6, y0 + 3, w - 12, style="rune", h=9, seed=seed)
    T.hline(img, 6, w - 7, y0 + 13, PALE[1])
    nw, nh = 24, 42
    nx, ny2 = 7, y1 - nh
    niche(img, nx, ny2, nw, nh, seed=seed + 1)
    dwarf_statue(img, nx + 2, ny2 + 6, nw - 4, nh - 7, ramp=CARVED,
                 seed=seed + 2, plinth=False)
    T.shade_band(img, nx, ny2, nw, 8, strength=1)
    aw, ah = 22, 34
    ax, ay = w - aw - 9, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=3, seed=seed + 3)
    door_in_arch(img, ax, ay, spans, seed=seed + 4)
    slit_window(img, ax + aw // 2 - 4, y1 - ah - 16, 8, 11, lit=True)
    return finish(img)


def facade_e(w=80, h=96, seed=141):
    img, y0, y1 = shell(w, h, seed=seed)
    mid = y0 + 34
    cornice(img, 2, mid - 12, w - 4, style="tooth", seed=seed)
    for i in range(3):
        wx = 12 + i * ((w - 30) // 2)
        slit_window(img, wx, y0 + 6, 7, 16, lit=(i != 1))
    aw, ah = 26, 36
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=3, seed=seed + 1)
    door_in_arch(img, ax, ay, spans, double=True, seed=seed + 2)
    slit_window(img, 12, mid + 6, 9, 13, lit=True)
    slit_window(img, w - 21, mid + 6, 9, 13, lit=False)
    return finish(img)


def facade_f(w=56, h=96, seed=151):
    img, y0, y1 = shell(w, h, seed=seed, pier_w=6)
    inlay_line(img, 1, 4, y0 + 6)
    inlay_line(img, w - 5, w - 2, y0 + 6)
    inlay_line(img, 1, 4, y1 - 8)
    inlay_line(img, w - 5, w - 2, y1 - 8)
    ny = cornice(img, 5, y0 + 1, w - 10, style="cable", seed=seed)
    aw, ah = 12, 34
    carve_arch(img, w // 2 - aw // 2, ny + 4, aw, ah, ring=2, key=False,
               fill="gloom", seed=seed + 1)
    for k in range(3):
        yy = ny + 10 + k * 10
        T.hline(img, w // 2 - aw // 2, w // 2 + aw // 2 - 1, yy, PALE[2])
    slit_window(img, w // 2 - 3, ny + 8, 7, 22, lit=True)
    aw2, ah2 = 18, 28
    ax = w // 2 - aw2 // 2
    spans = carve_arch(img, ax, y1 - ah2, aw2, ah2, ring=3, seed=seed + 2)
    door_in_arch(img, ax, y1 - ah2, spans, seed=seed + 3)
    return finish(img)


def facade_g(w=64, h=96, seed=161):
    """Shopfront: wide counter opening under a carved stone canopy."""
    img, y0, y1 = shell(w, h, seed=seed)
    ny = cornice(img, 2, y0 + 1, w - 4, style="lozenge", seed=seed)
    ow, oh = w - 22, 28
    ox, oy = 11, y1 - oh
    T.rect(img, ox, oy, ow, oh, GLOOM[1])
    T.hline(img, ox, ox + ow - 1, oy, GLOOM[0])
    T.hline(img, ox, ox + ow - 1, oy + 1, GLOOM[0])
    for k in range(4):
        T.hline(img, ox, ox + ow - 1, oy + 2 + k, GLOOM[2 - min(2, k)])
    # goods on shelves inside the dark opening
    stone_shelf(img, ox + 2, oy + 5, ow - 4, 12, seed=seed + 1, rows=2,
                ramp=GRANITE, item=GOLD)
    # counter slab
    T.rect(img, ox - 2, oy + oh - 9, ow + 4, 9, PALE[2])
    T.hline(img, ox - 2, ox + ow + 1, oy + oh - 9, PALE[4])
    T.hline(img, ox - 2, ox + ow + 1, oy + oh - 8, PALE[3])
    T.hline(img, ox - 2, ox + ow + 1, oy + oh - 1, PALE[0])
    for sx in range(ox + 3, ox + ow - 2, 10):
        T.vline(img, sx, oy + oh - 7, oy + oh - 2, PALE[1])
    ore_pile(img, ox + 2, oy + oh - 17, 14, 8, seed=seed + 2, ore=COPPER)
    for k in range(3):                                  # ingots on the counter
        T.rect(img, ox + 20 + k * 7, oy + oh - 13, 6, 4, GOLD[3])
        T.hline(img, ox + 20 + k * 7, ox + 25 + k * 7, oy + oh - 13, GOLD[4])
        T.hline(img, ox + 20 + k * 7, ox + 25 + k * 7, oy + oh - 10, GOLD[0])
    barrel(img, ox + ow - 12, oy + oh - 20, 10, 11)
    lantern(img, ox + ow // 2 - 3, oy + 1, lit=True, seed=seed + 3, glow_r=26)
    # canopy
    T.rect(img, ox - 5, oy - 7, ow + 10, 5, PALE[3])
    T.hline(img, ox - 5, ox + ow + 4, oy - 7, PALE[4])
    T.hline(img, ox - 5, ox + ow + 4, oy - 3, PALE[0])
    cloth_awning(img, ox - 4, oy - 2, ow + 8, 6)
    T.rect(img, w // 2 - 9, ny + 4, 19, 11, TIMBER[2])
    T.hline(img, w // 2 - 9, w // 2 + 9, ny + 4, TIMBER[4])
    T.hline(img, w // 2 - 9, w // 2 + 9, ny + 14, TIMBER[0])
    T.vline(img, w // 2 - 9, ny + 4, ny + 14, TIMBER[1])
    T.vline(img, w // 2 + 9, ny + 4, ny + 14, TIMBER[1])
    for i in range(-6, 7, 4):
        T.px(img, w // 2 + i, ny + 9, GOLD[3])
        T.px(img, w // 2 + i, ny + 10, GOLD[1])
    chain(img, w // 2 - 1, ny + 1, ny + 4)
    return finish(img)


def facade_h(w=72, h=96, seed=171):
    """The grand house: engaged columns and a carved pediment."""
    img, y0, y1 = shell(w, h, seed=seed, piers=False)
    for cxp in (8, w - 20):
        carved_column(img, cxp, y0 + 12, 12, y1 - y0 - 12, seed=seed + cxp,
                      bands=1, capital=10, plinth=8)
    # pediment
    ph = 16
    py = y0 + 1
    for k in range(ph):
        t = k / float(max(1, ph - 1))
        half = int((w - 12) / 2.0 * t)
        T.hline(img, w // 2 - half, w // 2 + half, py + k, PALE[2])
        T.px(img, w // 2 - half, py + k, PALE[0])
        T.px(img, w // 2 + half, py + k, PALE[0])
        T.px(img, w // 2 - half + 1, py + k, PALE[4])
    T.hline(img, 6, w - 7, py + ph, PALE[0])
    T.hline(img, 6, w - 7, py + ph - 1, PALE[3])
    ornament_band(img, w // 2 - 12, py + ph - 8, 25, style="chevron", h=5,
                  seed=seed + 1)
    T.px(img, w // 2, py + 3, GOLD[4])
    T.px(img, w // 2, py + 4, GOLD[3])
    aw, ah = 28, 40
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=3, seed=seed + 2)
    door_in_arch(img, ax, ay, spans, double=True, seed=seed + 3)
    banner_cloth(img, 24, py + ph + 4, 8, 18, seed if False else CLOTH_RED)
    banner_cloth(img, w - 32, py + ph + 4, 8, 18, CLOTH_RED)
    return finish(img)


# ===========================================================================
# COLUMNS, ARCHES AND STRUCTURE
# ===========================================================================

def _pillar(w, h, seed, shaft, bands, gold=True, flutes=True, base_glow=False):
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 1)
    rock = 12
    carved_column(img, (w - shaft) // 2, rock - 3, shaft, h - rock - 1,
                  seed=seed, bands=bands, gold=gold, flutes=flutes)
    depths = rough_rock(img, 0, 0, w, rock, seed=seed + 5, stalactites=1)
    for i, d in enumerate(depths):
        T.shade_band(img, i, d, 1, 3, strength=2)
    return img


def pillar_a(w=28, h=96, seed=201):
    img = _pillar(w, h, seed, 16, 2)
    return finish(img)


def pillar_b(w=24, h=96, seed=211):
    img = _pillar(w, h, seed, 12, 3, flutes=False)
    ornament_band(img, 5, 40, 14, style="rune", h=10, seed=seed)
    return finish(img)


def pillar_c(w=32, h=96, seed=221):
    img = _pillar(w, h, seed, 18, 1)
    for k in range(2):
        yy = 30 + k * 26
        ornament_band(img, 7, yy, 18, style="lozenge", h=7, seed=seed + k)
    wall_bracket(img, 1, 46, seed=seed + 3, glow_r=18)
    return finish(img)


def pillar_d(w=26, h=96, seed=231):
    """Pillar carved as a standing ancestor — the hall's honoured columns."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 1)
    rock = 12
    ashlar(img, 3, rock - 2, w - 6, h - rock - 1, seed=seed, bw=8, bh=6)
    T.rect(img, 1, rock - 2, w - 2, 6, PALE[3])
    T.hline(img, 1, w - 2, rock - 2, PALE[4])
    T.hline(img, 1, w - 2, rock + 3, PALE[0])
    plinth_row(img, 0, h - 8, w, h=6)
    T.shade_band(img, 3, rock + 4, w - 6, 6, strength=1)
    dwarf_statue(img, 2, rock + 6, w - 4, h - rock - 14, ramp=CARVED,
                 seed=seed + 1, plinth=False)
    depths = rough_rock(img, 0, 0, w, rock, seed=seed + 5, stalactites=1)
    for i, d in enumerate(depths):
        T.shade_band(img, i, d, 1, 3, strength=2)
    return finish(img)


def arch_a(w=64, h=96, seed=241):
    img, y0, y1 = shell(w, h, seed=seed, piers=False)
    for cxp in (3, w - 13):
        carved_column(img, cxp, y0 + 6, 10, y1 - y0 - 6, seed=seed + cxp,
                      bands=1, capital=9, plinth=8)
    aw, ah = 34, 54
    ax, ay = w // 2 - aw // 2, y1 - ah
    carve_arch(img, ax, ay, aw, ah, ring=4, seed=seed + 1)
    receding_rings(img, ax, ay, aw, ah, n=2, step=6)
    ornament_band(img, 12, y0 + 2, w - 24, style="chevron", h=5, seed=seed + 2,
                  dull=True)
    return finish(img)


def arch_b(w=80, h=96, seed=251):
    img, y0, y1 = shell(w, h, seed=seed)
    ny = cornice(img, 2, y0 + 1, w - 4, style="fret", seed=seed)
    aw, ah = 46, 62
    ax, ay = w // 2 - aw // 2, y1 - ah
    carve_arch(img, ax, ay, aw, ah, ring=5, seed=seed + 1)
    receding_rings(img, ax, ay, aw, ah, n=2, step=7)
    for bx in (7, w - 15):
        brazier(img, bx, ny + 22, 8, 16, lit=True, seed=seed + bx, glow_r=24)
    return finish(img)


def buttress(w=32, h=96, seed=261):
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    rock = 14
    steps_n = 4
    for k in range(steps_n):
        sy = rock + k * (h - rock - 6) // steps_n
        sh = (h - rock - 6) // steps_n + 2
        sw = 10 + k * (w - 12) // steps_n
        sx = (w - sw) // 2
        ashlar(img, sx, sy, sw, sh, seed=seed + k, bw=9, bh=6)
        T.hline(img, sx, sx + sw - 1, sy, PALE[3])
        T.hline(img, sx, sx + sw - 1, sy + 1, PALE[1])
    plinth_row(img, 1, h - 7, w - 2, h=5)
    T.rect(img, 0, h - 2, w, 2, GRANITE[1])
    inlay_line(img, 6, w - 7, h - 30)
    wall_bracket(img, 2, 34, seed=seed + 2, glow_r=18)
    depths = rough_rock(img, 0, 0, w, rock, seed=seed + 5, stalactites=1)
    for i, d in enumerate(depths):
        T.shade_band(img, i, d, 1, 3, strength=2)
    return finish(img)


def vault_rib(w=64, h=36, seed=271):
    """Ceiling rib springing across the hall, landing on dressed springers.

    The old version was a thin ring floating in a field of rock, so it read
    as an orphaned cutout.  Two things fix that: the rib is now a real depth
    of voussoirs, and it visibly LANDS — heavy stepped springer blocks at
    both ends sit on the bottom edge of the canvas with a contact shadow, so
    the piece has feet wherever it is placed.
    """
    img = T.canvas(w, h)
    r = w / 2.0
    cx = (w - 1) / 2.0
    rng = random.Random(seed)
    ramp_set = set(c[:3] for c in BASALT)
    sp_w, sp_h = 13, 15                       # springer block footprint

    def rib_xy(ang, rad):
        return (int(round(cx + math.cos(ang) * rad)),
                int(round((h - 1) - math.sin(ang) * rad * (h / float(r)))))

    T.drop_shadow(img, sp_w // 2, h - 1, sp_w // 2 + 1)
    T.drop_shadow(img, w - 1 - sp_w // 2, h - 1, sp_w // 2 + 1)

    # --- raw rock spandrels ------------------------------------------------
    for yy in range(h):
        for xx in range(w):
            dy = ((h - 1) - yy) * (r / float(h))
            dx = xx - cx
            if math.hypot(dx, dy) > r * 0.97:
                T.px(img, xx, yy, BASALT[2])
    for _ in range(w * h // 14):
        fx, fy = rng.randrange(w), rng.randrange(h)
        if img.getpixel((fx, fy))[3] < 200:
            continue
        fw, fh = rng.randrange(3, 9), rng.randrange(2, 5)
        tone = BASALT[rng.choice([1, 1, 3, 3, 4])]
        for yy in range(fy, min(h, fy + fh)):
            for xx in range(fx, min(w, fx + fw)):
                p = img.getpixel((xx, yy))
                if p[3] >= 200 and p[:3] in ramp_set:
                    T.px(img, xx, yy, tone)
    T.hline(img, 0, w - 1, 0, BASALT[3])
    T.hline(img, 0, w - 1, 1, BASALT[1])

    # --- the rib: a real depth of voussoirs --------------------------------
    # Kept a stop darker than the pale plinth stone so it sits in the gloom of
    # the ceiling rather than glowing like marble.
    RIB = [PALE[0], PALE[1], GRANITE[3], PALE[2], PALE[3]]
    depth = 11
    nv = 15
    for step in range(0, 1200):
        ang = math.pi * step / 1199.0
        idx = int(ang / (math.pi / nv))
        for layer in range(depth):
            px_, py = rib_xy(ang, r * 0.97 - layer)
            if not (0 <= px_ < w and 0 <= py < h):
                continue
            if layer == 0 or layer >= depth - 1:
                tone = RIB[0]                  # crisp extrados / intrados
            elif layer == 1:
                tone = RIB[4] if idx % 2 else RIB[3]
            elif layer >= depth - 3:
                tone = RIB[1]                  # shaded soffit under the rib
            else:
                tone = RIB[3] if idx % 2 else RIB[2]
            T.px(img, px_, py, tone)
    for k in range(nv + 1):                    # voussoir joints
        ang = math.pi * k / float(nv)
        for layer in range(depth + 1):
            px_, py = rib_xy(ang, r * 0.97 - layer)
            T.px(img, px_, py, RIB[0])

    # --- springers: the rib lands on stacked corbel blocks -----------------
    for side in (0, 1):
        bx = 0 if side == 0 else w - sp_w
        by = h - sp_h
        for k in range(sp_h):
            grow = 0 if k < 4 else (2 if k < 10 else 4)
            x0 = max(0, bx - (grow if side else 0))
            x1 = min(w - 1, bx + sp_w - 1 + (0 if side else grow))
            for xx in range(x0, x1 + 1):
                kk = (xx - bx) // 7
                idx = TONE_CYCLE[(kk * 7 + (k // 5) * 13 + side + seed) % 8]
                tone = RIB[_clamp(idx, 0, 4)]
                if k % 5 == 0:
                    tone = RIB[min(4, idx + 1)]
                elif k % 5 == 4:
                    tone = RIB[0]
                if (xx - bx) % 7 == 0:
                    tone = RIB[0]
                T.px(img, xx, by + k, tone)
            T.px(img, x0, by + k, RIB[1])
            T.px(img, x1, by + k, RIB[1])
        T.hline(img, max(0, bx - 4), min(w - 1, bx + sp_w + 3), h - 1, RIB[0])
        inlay_line(img, max(1, bx - 2), min(w - 2, bx + sp_w + 1), h - 6,
                   dull=True)
    # ambient occlusion where the rock meets the springer heads
    for side in (0, 1):
        bx = 0 if side == 0 else w - sp_w
        T.shade_band(img, bx, h - sp_h - 3, sp_w, 3, strength=1)

    # gold keystone at the crown
    T.rect(img, int(cx) - 3, 1, 7, 10, GOLD[2])
    T.hline(img, int(cx) - 3, int(cx) + 3, 1, GOLD[4])
    T.hline(img, int(cx) - 3, int(cx) + 3, 10, GOLD[0])
    T.vline(img, int(cx) - 3, 1, 10, GOLD[1])
    T.vline(img, int(cx) + 3, 1, 10, GOLD[1])
    T.px(img, int(cx), 5, GOLD[4])
    return finish(img)


def brazier_great(w=32, h=80, seed=281):
    """Free-standing hall brazier — a carved column crowned with fire."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    for k in range(3):
        bw = w - k * 5
        by = h - 9 + k * 3
        T.rect(img, (w - bw) // 2, by, bw, 4, PALE[2])
        T.hline(img, (w - bw) // 2, (w - bw) // 2 + bw - 1, by, PALE[4])
        T.hline(img, (w - bw) // 2, (w - bw) // 2 + bw - 1, by + 3, PALE[0])
    shaft = 14
    sx = (w - shaft) // 2
    for i in range(shaft):
        idx = _flute_shade(i, shaft)
        T.vline(img, sx + i, 26, h - 10, GRANITE[idx])
    for by in (44, 58):
        T.rect(img, sx - 2, by, shaft + 4, 5, GRANITE[3])
        T.hline(img, sx - 2, sx + shaft + 1, by, GRANITE[4])
        T.hline(img, sx - 2, sx + shaft + 1, by + 4, GRANITE[0])
        inlay_line(img, sx - 1, sx + shaft, by + 2)
    # flared capital carrying the bowl
    for k in range(6):
        t = k / 5.0
        cw = int(shaft + (w - 6 - shaft) * t)
        cx0 = (w - cw) // 2
        T.hline(img, cx0, cx0 + cw - 1, 26 - k, GRANITE[3] if k < 4 else GRANITE[2])
        T.px(img, cx0, 26 - k, GRANITE[1])
        T.px(img, cx0 + cw - 1, 26 - k, GRANITE[1])
    T.rect(img, 3, 16, w - 6, 5, GRANITE[3])
    T.hline(img, 3, w - 4, 16, GRANITE[4])
    T.hline(img, 3, w - 4, 20, GRANITE[0])
    ornament_band(img, 4, 17, w - 8, style="chevron", h=4, seed=seed)
    brazier(img, 3, 6, w - 6, 12, lit=True, seed=seed, glow_r=36, stand=False,
            bowl_h=11, flame_h=15)
    return finish(img)


# ===========================================================================
# LANDMARKS
# ===========================================================================

def great_gate(w=192, h=160, seed=301):
    """The mountain gate: a colossal arch cut into the cliff, flanked by
    ancestor colossi, barred by iron-bound doors."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    deep_wood = [T.tint(c, 0.6) for c in TIMBER]
    rock_h = 34
    wall_y0, wall_y1 = rock_h - 4, h - 12
    ashlar(img, 0, wall_y0, w, wall_y1 - wall_y0, seed=seed, bw=14, bh=8)
    rough_rock(img, 0, wall_y0, 16, h - wall_y0 - 12, seed=seed + 1, jag=10,
               stalactites=0, top_flat=False)
    rough_rock(img, w - 16, wall_y0, 16, h - wall_y0 - 12, seed=seed + 2,
               jag=10, stalactites=0, top_flat=False)
    steps(img, 4, h - 12, w - 8, 3, step_h=4, inset=8)
    T.rect(img, 0, h - 2, w, 2, GRANITE[1])
    aw, ah = 74, 106
    ax, ay = w // 2 - aw // 2, wall_y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=6, seed=seed + 3,
                       voussoirs=15)
    door_in_arch(img, ax, ay, spans, double=True, seed=seed + 4, inset=2,
                 wood=deep_wood, rune=False)
    rows = sorted(spans)
    for frac in (0.16, 0.40, 0.64, 0.88):
        row = rows[0] + int((rows[-1] - rows[0]) * frac)
        if row not in spans:
            continue
        x0, x1 = spans[row]
        T.hline(img, ax + x0 + 2, ax + x1 - 2, ay + row, IRON[3])
        T.hline(img, ax + x0 + 2, ax + x1 - 2, ay + row + 1, IRON[1])
        T.hline(img, ax + x0 + 2, ax + x1 - 2, ay + row + 2, IRON[0])
        for sx in range(x0 + 5, x1 - 3, 8):
            T.px(img, ax + sx, ay + row + 1, IRON[4])
    gcx, gcy = ax + aw // 2, ay + rows[0] + int((rows[-1] - rows[0]) * 0.52)
    T.vline(img, gcx - 12, gcy - 14, gcy + 14, GOLD[3])
    T.vline(img, gcx + 12, gcy - 14, gcy + 14, GOLD[3])
    T.vline(img, gcx - 11, gcy - 14, gcy + 14, GOLD[1])
    T.vline(img, gcx + 11, gcy - 14, gcy + 14, GOLD[1])
    for k in range(13):
        T.px(img, gcx - 12 + k, gcy - 14 + k, GOLD[3])
        T.px(img, gcx + 12 - k, gcy - 14 + k, GOLD[3])
        T.px(img, gcx - 12 + k, gcy + 14 - k, GOLD[2])
        T.px(img, gcx + 12 - k, gcy + 14 - k, GOLD[2])
    T.hline(img, gcx - 6, gcx + 6, gcy, GOLD[4])
    T.hline(img, gcx - 6, gcx + 6, gcy + 1, GOLD[1])
    for by in (rows[0] + 24, rows[-1] - 18):
        for dx in (-26, 26):
            bx = ax + aw // 2 + dx
            for k in range(-3, 4):
                for j in range(-3, 4):
                    if abs(k) + abs(j) <= 4:
                        T.px(img, bx + k, ay + by + j, BRONZE[2])
            T.hline(img, bx - 3, bx + 3, ay + by - 2, BRONZE[4])
            T.px(img, bx, ay + by, BRONZE[0])
    ly = ay - 16
    T.rect(img, 26, ly, w - 52, 12, PALE[2])
    T.hline(img, 26, w - 27, ly, PALE[4])
    T.hline(img, 26, w - 27, ly + 11, PALE[0])
    ornament_band(img, 30, ly + 2, w - 60, style="rune", h=9, seed=seed + 5)
    cornice(img, 18, wall_y0 + 1, w - 36, style="chevron", seed=seed + 6,
            dull=False)
    for sx in (18, w - 60):
        ashlar(img, sx - 2, wall_y1 - 106, 46, 106, seed=seed + sx, bw=11,
               bh=7)
        niche(img, sx, wall_y1 - 104, 42, 100, seed=seed + sx, ring=3)
        dwarf_statue(img, sx + 3, wall_y1 - 92, 36, 88, ramp=CARVED,
                     seed=seed + sx, plinth=False)
        T.shade_band(img, sx, wall_y1 - 104, 42, 12, strength=1)
    for bx in (26, w - 42):
        brazier(img, bx, h - 34, 16, 26, lit=True, seed=seed + bx, glow_r=44)
    depths = rough_rock(img, 0, 0, w, rock_h, seed=seed + 7, jag=12,
                        stalactites=4)
    for i, d in enumerate(depths):
        T.shade_band(img, i, d, 1, 5, strength=2)
    return finish(img)


def king_hall(w=160, h=128, seed=311):
    """Thorgrim's audience hall: deep portico, four columns, gold and banners."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    rock_h = 20
    wall_y0, wall_y1 = rock_h - 4, h - 12
    ashlar(img, 0, wall_y0, w, wall_y1 - wall_y0, seed=seed, bw=12, bh=7)
    ix, iw = 16, w - 32
    iy, ih = wall_y0 + 20, wall_y1 - wall_y0 - 20
    T.rect(img, ix, iy, iw, ih, GLOOM[1])
    T.hline(img, ix, ix + iw - 1, iy, GLOOM[0])
    carve_arch(img, w // 2 - 22, iy + 10, 44, ih - 10, ring=2,
               ring_ramp=GRANITE, key=False, fill="flat", seed=seed + 1,
               inner_ramp=GLOOM)
    for k in range(9):
        T.hline(img, w // 2 - 16 + k, w // 2 + 16 - k, iy + ih - 11 + k,
                FIRE[0] if k < 4 else FIRE[1])
    flame(img, w // 2, iy + ih - 4, 13, 14, seed=seed + 8)
    light_pool(img, w / 2.0, iy + ih - 8, 46, strength=0.6, ry=28)
    T.rect(img, ix + 1, iy + ih - 5, iw - 2, 5, GLOOM[3])
    T.hline(img, ix + 1, ix + iw - 2, iy + ih - 5, GLOOM[4])
    steps(img, 6, h - 12, w - 12, 3, step_h=4, inset=9)
    T.rect(img, 0, h - 2, w, 2, GRANITE[1])
    for i in range(4):
        cxp = 18 + i * ((w - 48) // 3)
        carved_column(img, cxp, wall_y0 + 6, 14, wall_y1 - wall_y0 - 6,
                      ramp=PALE, seed=seed + i, bands=2, capital=11, plinth=9)
    ey = wall_y0 + 2
    T.rect(img, 4, ey, w - 8, 14, PALE[2])
    T.hline(img, 4, w - 5, ey, PALE[4])
    T.hline(img, 4, w - 5, ey + 13, PALE[0])
    ornament_band(img, 8, ey + 3, w - 16, style="fret", h=8, seed=seed + 2)
    for bx in (48, w - 60):
        banner_cloth(img, bx, ey + 16, 12, 30, CLOTH_RED)
    for bx2 in (6, w - 22):
        brazier(img, bx2, h - 40, 14, 22, lit=True, seed=seed + bx2, glow_r=34)
    depths = rough_rock(img, 0, 0, w, rock_h, seed=seed + 3, stalactites=3)
    for i, d in enumerate(depths):
        T.shade_band(img, i, d, 1, 4, strength=2)
    return finish(img)


def _heartfurnace(lit, w=144, h=136, seed=321):
    """The great forge. Same geometry cold and lit so the game can swap them."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    rock_h = 18
    stone = GRANITE if lit else ASH
    base_y = h - 62
    flue_top = rock_h - 6

    def flue_w_at(yy):
        t = (yy - flue_top) / float(max(1, base_y - flue_top))
        return int(44 + (84 - 44) * t)

    # ---- flue rising into the rock ----------------------------------------
    for yy in range(flue_top, base_y):
        fw = flue_w_at(yy)
        fx = w // 2 - fw // 2
        T.hline(img, fx, fx + fw - 1, yy, stone[2])
    ashlar(img, w // 2 - 42, flue_top, 84, base_y - flue_top, ramp=stone,
           seed=seed, bw=12, bh=7)
    for yy in range(flue_top, base_y):
        fw = flue_w_at(yy)
        fx = w // 2 - fw // 2
        for xx in range(0, w):
            if xx < fx or xx >= fx + fw:
                p = img.getpixel((xx, yy))
                if p[:3] in set(c[:3] for c in stone):
                    T.px(img, xx, yy, (0, 0, 0, 0))
        T.px(img, fx, yy, stone[0])
        T.px(img, fx + 1, yy, stone[3])
        T.px(img, fx + 2, yy, stone[3])
        T.px(img, fx + fw - 1, yy, stone[0])
        T.px(img, fx + fw - 2, yy, stone[1])
    # iron hoops binding the flue
    for hy in (rock_h + 4, rock_h + 24, rock_h + 44):
        fw = flue_w_at(hy) + 4
        fx = w // 2 - fw // 2
        T.rect(img, fx, hy, fw, 4, IRON[2])
        T.hline(img, fx, fx + fw - 1, hy, IRON[4] if lit else IRON[3])
        T.hline(img, fx, fx + fw - 1, hy + 3, IRON[0])
        for sx in range(fx + 3, fx + fw - 2, 7):
            T.px(img, sx, hy + 1, IRON[0])
        inlay_line(img, fx + 2, fx + fw - 3, hy + 1, dull=not lit)
    # ---- hearth block ------------------------------------------------------
    ashlar(img, 6, base_y, w - 12, h - base_y - 6, ramp=stone, seed=seed + 1,
           bw=14, bh=8)
    T.rect(img, 2, base_y, w - 4, 6, stone[3])
    T.hline(img, 2, w - 3, base_y, stone[4])
    T.hline(img, 2, w - 3, base_y + 5, stone[0])
    ornament_band(img, 6, base_y + 1, w - 12, style="chevron", h=4,
                  seed=seed + 2, dull=not lit)
    plinth_row(img, 0, h - 6, w, ramp=PALE if lit else ASH, h=5)
    T.rect(img, 0, h - 2, w, 2, GRANITE[1] if lit else ASH[1])
    # ---- firebox -----------------------------------------------------------
    fbw, fbh = 52, 46
    fbx, fby = w // 2 - fbw // 2, h - 8 - fbh
    forge_mouth(img, fbx, fby, fbw, fbh, lit=lit, seed=seed + 3,
                ring_ramp=PALE if lit else ASH)
    # ---- bellows on the left ----------------------------------------------
    bellows(img, 4, base_y - 34, 34, 26, seed=seed + 6,
            wood=TIMBER if lit else ASH)
    # ---- anvil and quench trough on the right ------------------------------
    ax2 = w - 44
    T.rect(img, ax2, base_y - 16, 22, 16, TIMBER[1] if lit else ASH[1])
    T.hline(img, ax2, ax2 + 21, base_y - 16, TIMBER[3] if lit else ASH[2])
    anvil(img, ax2 + 2, base_y - 27, 18, 12, ramp=IRON if lit else ASH)
    T.rect(img, w - 20, base_y - 12, 16, 12, TIMBER[2] if lit else ASH[2])
    T.hline(img, w - 20, w - 5, base_y - 12, TIMBER[4] if lit else ASH[3])
    T.hline(img, w - 20, w - 5, base_y - 1, TIMBER[0])
    if lit:
        water_basin(img, w - 18, base_y - 10, 12, 6, seed=seed + 4)
    else:
        T.rect(img, w - 18, base_y - 10, 12, 6, ASH[1])
    # ---- molten runnel ------------------------------------------------------
    ry = h - 12
    T.rect(img, fbx + 6, ry, fbw - 12, 4, stone[1])
    T.hline(img, fbx + 6, fbx + fbw - 7, ry, stone[3])
    if lit:
        for k in range(2):
            T.hline(img, fbx + 7, fbx + fbw - 8, ry + 1 + k,
                    FIRE[4] if k == 0 else FIRE[3])
        light_pool(img, w / 2.0, ry + 1, 46, strength=0.5, ry=14)
        light_pool(img, w / 2.0, fby + fbh * 0.8, 76, strength=0.6, ry=58)
        rng = random.Random(seed + 9)
        for _ in range(16):
            sx = w // 2 + rng.randrange(-30, 31)
            sy = fby - rng.randrange(2, 26)
            if img.getpixel((_clamp(sx, 0, w - 1), _clamp(sy, 0, h - 1)))[3]:
                T.px(img, sx, sy, FIRE[rng.choice([3, 4])])
    else:
        for k in range(2):
            T.hline(img, fbx + 7, fbx + fbw - 8, ry + 1 + k, ASH[1 + k])
        rng = random.Random(seed + 11)
        for _ in range(80):
            sx = 8 + rng.randrange(w - 16)
            sy = base_y + rng.randrange(h - base_y - 8)
            p = img.getpixel((sx, sy))
            if p[3] >= 200:
                T.px(img, sx, sy, ASH[rng.choice([0, 1, 3])])
    depths = rough_rock(img, 0, 0, w, rock_h, seed=seed + 5, stalactites=3)
    for i, d in enumerate(depths):
        T.shade_band(img, i, d, 1, 4, strength=2)
    return finish(img)


def heartfurnace_cold(w=144, h=136, seed=321):
    return _heartfurnace(False, w, h, seed)


def heartfurnace_lit(w=144, h=136, seed=321):
    return _heartfurnace(True, w, h, seed)


def throne_dais(w=96, h=80, seed=331):
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    # banner wall behind
    ashlar(img, 18, 2, w - 36, h - 26, seed=seed, bw=10, bh=6)
    banner_cloth(img, w // 2 - 9, 4, 18, 34, CLOTH_RED)
    steps(img, 6, h - 14, w - 12, 3, step_h=4, inset=8)
    T.rect(img, 0, h - 2, w, 2, GRANITE[1])
    # carpet
    T.rect(img, w // 2 - 8, h - 14, 17, 14, CLOTH_RED[2])
    T.vline(img, w // 2 - 8, h - 14, h - 1, CLOTH_RED[1])
    T.vline(img, w // 2 + 8, h - 14, h - 1, CLOTH_RED[1])
    for yy in range(h - 13, h - 1, 4):
        T.hline(img, w // 2 - 7, w // 2 + 7, yy, GOLD[2])
    # throne
    tx, ty, tw = w // 2 - 15, h - 58, 31
    T.rect(img, tx, ty, tw, 30, GRANITE[2])                 # back
    T.hline(img, tx, tx + tw - 1, ty, GRANITE[4])
    T.vline(img, tx, ty, ty + 29, GRANITE[1])
    T.vline(img, tx + tw - 1, ty, ty + 29, GRANITE[1])
    for k in range(5):                                       # crenellated back
        T.rect(img, tx + 1 + k * 6, ty - 4, 4, 5, GRANITE[3])
        T.hline(img, tx + 1 + k * 6, tx + 4 + k * 6, ty - 4, GRANITE[4])
    ornament_band(img, tx + 3, ty + 4, tw - 6, style="chevron", h=5,
                  seed=seed + 1)
    # hammer device
    T.rect(img, w // 2 - 5, ty + 12, 11, 6, GOLD[3])
    T.hline(img, w // 2 - 5, w // 2 + 5, ty + 12, GOLD[4])
    T.hline(img, w // 2 - 5, w // 2 + 5, ty + 17, GOLD[0])
    T.vline(img, w // 2, ty + 18, ty + 25, GOLD[2])
    T.rect(img, tx - 4, ty + 22, tw + 8, 8, GRANITE[3])      # seat
    T.hline(img, tx - 4, tx + tw + 3, ty + 22, GRANITE[4])
    T.hline(img, tx - 4, tx + tw + 3, ty + 29, GRANITE[0])
    for arm in (tx - 4, tx + tw - 2):                        # arm rests
        T.rect(img, arm, ty + 16, 6, 8, GRANITE[3])
        T.hline(img, arm, arm + 5, ty + 16, GRANITE[4])
        T.hline(img, arm, arm + 5, ty + 23, GRANITE[0])
    for bx in (7, w - 21):
        brazier(img, bx, h - 42, 14, 22, lit=True, seed=seed + bx, glow_r=32)
    return finish(img)


def grand_stair(w=128, h=96, seed=341):
    """A great flight rising to an arch, balustraded and brazier-lit."""
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    rock_h = 16
    ashlar(img, 0, rock_h - 4, w, h - rock_h - 2, seed=seed, bw=12, bh=7)
    # the arch at the head of the stair
    aw, ah = 44, 50
    ax, ay = w // 2 - aw // 2, rock_h + 6
    carve_arch(img, ax, ay, aw, ah, ring=4, seed=seed + 1)
    receding_rings(img, ax, ay, aw, ah, n=2, step=7)
    # steps descending toward the viewer
    n = 9
    top_w, bot_w = 52, w - 8
    for k in range(n):
        t = k / float(n - 1)
        sw = int(top_w + (bot_w - top_w) * t)
        sx = w // 2 - sw // 2
        sy = ay + ah - 4 + int(k * (h - ay - ah - 2) / float(n))
        sh = max(3, int((h - ay - ah + 2) / float(n)) + 1)
        T.rect(img, sx, sy, sw, sh, CARVED[2])
        for tx in range(sx, sx + sw):
            if (tx - sx) % 13 == 0:
                T.vline(img, tx, sy + 1, sy + sh - 2, CARVED[1])
        T.hline(img, sx, sx + sw - 1, sy, CARVED[4])
        T.hline(img, sx, sx + sw - 1, sy + 1, CARVED[3])
        T.hline(img, sx, sx + sw - 1, sy + sh - 1, CARVED[0])
        T.px(img, sx, sy, CARVED[0])
        T.px(img, sx + sw - 1, sy, CARVED[0])
    # balustrades
    for side in (-1, 1):
        for k in range(n):
            t = k / float(n - 1)
            sw = int(top_w + (bot_w - top_w) * t)
            sx = w // 2 + side * (sw // 2) - (5 if side > 0 else 0)
            sy = ay + ah - 4 + int(k * (h - ay - ah - 2) / float(n))
            T.rect(img, sx, sy - 9, 5, 10, GRANITE[2])
            T.hline(img, sx, sx + 4, sy - 9, GRANITE[4])
            T.vline(img, sx, sy - 9, sy, GRANITE[1])
            T.vline(img, sx + 4, sy - 9, sy, GRANITE[1])
            if k % 3 == 0:
                inlay_line(img, sx + 1, sx + 3, sy - 5)
    for bx, by in ((4, h - 40), (w - 18, h - 40)):
        brazier(img, bx, by, 14, 22, lit=True, seed=seed + bx, glow_r=34)
    depths = rough_rock(img, 0, 0, w, rock_h, seed=seed + 3, stalactites=2)
    for i, d in enumerate(depths):
        T.shade_band(img, i, d, 1, 4, strength=2)
    return finish(img)


def arcade(img, x, y, n, aw, ah, gap, seed=0, ring=3, fill="gloom",
           ring_ramp=PALE, key=True):
    """A run of n arches; returns the list of interior span dicts."""
    out = []
    for i in range(n):
        ax = x + i * (aw + gap)
        out.append((ax, carve_arch(img, ax, y, aw, ah, ring=ring,
                                   ring_ramp=ring_ramp, fill=fill,
                                   key=key, seed=seed + i)))
    return out


def hood_chimney(img, x, y, w, h, ramp=IRON, seed=0):
    """Dark iron forge hood tapering up into a flue, sooted at the mouth."""
    rng = random.Random(seed)
    flue_w = max(6, w // 3)
    hood_h = max(6, int(h * 0.55))
    flue_h = h - hood_h
    fx = x + (w - flue_w) // 2
    T.rect(img, fx, y, flue_w, flue_h + 2, ramp[1])
    T.vline(img, fx, y, y + flue_h + 1, ramp[0])
    T.vline(img, fx + 1, y, y + flue_h + 1, ramp[3])
    T.vline(img, fx + flue_w - 1, y, y + flue_h + 1, ramp[0])
    for by in range(y + 4, y + flue_h, 9):
        T.hline(img, fx - 1, fx + flue_w, by, ramp[3])
        T.hline(img, fx - 1, fx + flue_w, by + 1, ramp[0])
    for k in range(hood_h):
        t = k / float(max(1, hood_h - 1))
        cw = int(flue_w + (w - flue_w) * t)
        cx0 = x + (w - cw) // 2
        T.hline(img, cx0, cx0 + cw - 1, y + flue_h + k, ramp[1])
        T.px(img, cx0, y + flue_h + k, ramp[0])
        T.px(img, cx0 + 1, y + flue_h + k, ramp[3])
        T.px(img, cx0 + cw - 1, y + flue_h + k, ramp[0])
        T.px(img, cx0 + cw - 2, y + flue_h + k, ramp[2])
    T.hline(img, x, x + w - 1, y + h - 1, ramp[0])
    T.hline(img, x, x + w - 1, y + h - 2, ramp[3])
    for _ in range(w):
        T.px(img, x + rng.randrange(w), y + h - 2 - rng.randrange(4), ASH[0])


# ===========================================================================
# FORGES AND INDUSTRY
# ===========================================================================

def forge_a(w=80, h=96, seed=401):
    img, y0, y1 = shell(w, h, seed=seed)
    cornice(img, 2, y0 + 1, w - 4, style="tooth", seed=seed)
    fw, fh = 30, 30
    fx, fy = 8, y1 - fh
    hood_chimney(img, fx - 1, y0 + 13, fw + 2, fy - y0 - 11, seed=seed + 2)
    forge_mouth(img, fx, fy, fw, fh, lit=True, seed=seed + 1)
    anvil(img, w - 34, y1 - 20, 20, 13)
    T.rect(img, w - 36, y1 - 8, 24, 8, TIMBER[1])
    T.hline(img, w - 36, w - 13, y1 - 8, TIMBER[3])
    barrel(img, w - 14, y1 - 15, 11, 15)
    tool_rack(img, w - 40, y0 + 22, 32, 16, seed=seed + 3)
    light_pool(img, fx + fw / 2.0, fy + fh * 0.7, 54, strength=0.6)
    return finish(img)


def forge_b(w=80, h=96, seed=411):
    """Armourer: shields on the wall, a mail shirt hanging, helm on the bench."""
    img, y0, y1 = shell(w, h, seed=seed)
    ny = cornice(img, 2, y0 + 1, w - 4, style="chevron", seed=seed)
    fw, fh = 26, 26
    fx, fy = w - fw - 9, y1 - fh
    forge_mouth(img, fx, fy, fw, fh, lit=True, seed=seed + 1)
    # shield rack on the left wall
    for i, (shx, shy) in enumerate(((8, ny + 5), (26, ny + 5), (8, ny + 24))):
        for k in range(16):
            t = k / 15.0
            cw = int(15 * (1.0 - max(0.0, t - 0.5) * 1.7))
            cw = max(3, cw) | 1
            cx0 = shx + (15 - cw) // 2
            T.hline(img, cx0, cx0 + cw - 1, shy + k,
                    IRON[3] if k < 3 else IRON[2])
            T.px(img, cx0, shy + k, IRON[0])
            T.px(img, cx0 + cw - 1, shy + k, IRON[0])
            T.px(img, cx0 + 1, shy + k, IRON[4] if k < 3 else IRON[3])
        T.hline(img, shx, shx + 14, shy, IRON[0])
        T.hline(img, shx + 1, shx + 13, shy + 1, IRON[4])
        if i == 1:
            inlay_line(img, shx + 3, shx + 11, shy + 6)
            T.px(img, shx + 7, shy + 8, GOLD[4])
        else:
            T.vline(img, shx + 7, shy + 3, shy + 11, IRON[4])
            T.hline(img, shx + 3, shx + 11, shy + 6, IRON[4])
    # --- mail shirt hanging from a peg ------------------------------------
    # The old one was a checkerboard rectangle, which read as a texture swatch
    # rather than a garment.  What makes mail legible at this scale is the
    # SILHOUETTE (square shoulders, short sleeves stepping out, a waist, a
    # flared hem with hanging links) plus a riveted-ring weave that is offset
    # course to course and shaded — lit across the shoulders, dark under the
    # arms and in the fold down the middle.
    mx, my = 45, ny + 5
    # Drop the wall into shadow behind the shirt: polished mail is close in
    # value to dressed granite, so without this the silhouette dissolves.
    T.shade_band(img, mx - 6, my - 2, 30, 28, strength=2)
    T.rect(img, mx + 6, my - 4, 3, 4, TIMBER[2])            # peg
    T.px(img, mx + 6, my - 4, TIMBER[4])
    T.hline(img, mx - 2, mx + 20, my - 2, TIMBER[3])        # rail
    T.hline(img, mx - 2, mx + 20, my - 1, TIMBER[1])

    mcx = mx + 8
    BODY = 6                                                # half-width, torso
    SLEEVE_TOP, SLEEVE_BOT = 2, 10

    def mail_half(k):
        """Half-width of the shirt at row k — the garment's silhouette."""
        if k <= 1:
            return 5                                        # shoulder yoke
        if k <= 17:
            return BODY                                     # torso
        if k <= 19:
            return BODY + 1
        return BODY + 3                                     # flared skirt

    def weave(xx, k, shade):
        """Riveted rings, offset course to course."""
        ring = ((xx + (k % 2) * 2) % 4 == 0)
        if ring:
            return IRON[min(4, shade + 1)]
        return IRON[shade]

    # torso + skirt
    for k in range(23):
        half = mail_half(k)
        for xx in range(mcx - half, mcx + half + 1):
            u = (xx - mcx) / float(half)
            shade = 3 if -0.8 < u < 0.25 else 2             # lit from the left
            if u > 0.7:
                shade = 2
            if k >= 18:
                shade = max(2, shade - 1)                   # skirt in shadow
            T.px(img, xx, my + k, weave(xx, k, shade))
        T.px(img, mcx - half, my + k, IRON[0])
        T.px(img, mcx + half, my + k, IRON[0])
    # sleeves: separate blocks either side, with an armhole seam and a cuff
    for side in (-1, 1):
        for k in range(SLEEVE_TOP, SLEEVE_BOT + 1):
            near = BODY + 1
            far = BODY + 5 if k > SLEEVE_TOP + 1 else BODY + 3
            for d in range(near, far + 1):
                xx = mcx + side * d
                shade = 3 if side < 0 else 2
                if d >= far - 1:
                    shade = max(2, shade - 1)
                T.px(img, xx, my + k, weave(xx, k, shade))
            T.px(img, mcx + side * far, my + k, IRON[0])
        # armhole seam and cuff
        T.vline(img, mcx + side * BODY, my + SLEEVE_TOP, my + SLEEVE_BOT,
                IRON[1])
        T.hline(img, mcx + side * (BODY + 1), mcx + side * (BODY + 5),
                my + SLEEVE_BOT, IRON[0])
        T.hline(img, mcx + side * (BODY + 1), mcx + side * (BODY + 5),
                my + SLEEVE_TOP, IRON[4])
    # collar, neck opening, belt
    T.hline(img, mcx - 5, mcx + 5, my, IRON[4])
    for k in range(1, 4):                                   # V of the neck
        wdt = 2 - (k - 1) // 2
        T.hline(img, mcx - wdt, mcx + wdt, my + k, GLOOM[1])
        T.px(img, mcx - wdt - 1, my + k, IRON[0])
        T.px(img, mcx + wdt + 1, my + k, IRON[0])
    T.hline(img, mcx - 2, mcx + 2, my + 4, IRON[4])
    for k in (15, 16):                                      # leather belt
        T.hline(img, mcx - BODY, mcx + BODY, my + k, TIMBER[2 if k == 15 else 1])
    T.px(img, mcx + 1, my + 15, GOLD[3])
    T.px(img, mcx + 1, my + 16, GOLD[1])
    for i in range(-(BODY + 3), BODY + 4, 2):               # hanging hem links
        T.px(img, mcx + i, my + 23, IRON[0])
        T.px(img, mcx + i, my + 24, IRON[1])
    # bench with a helm and hammer
    T.rect(img, 6, y1 - 15, 34, 6, TIMBER[2])
    T.hline(img, 6, 39, y1 - 15, TIMBER[4])
    T.hline(img, 6, 39, y1 - 10, TIMBER[0])
    for lx in (9, 35):
        T.rect(img, lx, y1 - 9, 4, 9, TIMBER[1])
        T.vline(img, lx + 1, y1 - 9, y1 - 1, TIMBER[3])
    for k in range(4):                                  # stack of iron plates
        py2 = y1 - 18 + k * 3
        T.rect(img, 9 - k, py2, 15 + k * 2, 3, IRON[2])
        T.hline(img, 9 - k, 23 + k, py2, IRON[4])
        T.hline(img, 9 - k, 23 + k, py2 + 2, IRON[0])
    anvil(img, 25, y1 - 27, 16, 12)
    barrel(img, w - 14, y1 - 16, 11, 16)
    light_pool(img, fx + fw / 2.0, fy + fh * 0.7, 50, strength=0.55)
    return finish(img)


def forge_c(w=80, h=96, seed=421):
    img, y0, y1 = shell(w, h, seed=seed)
    cornice(img, 2, y0 + 1, w - 4, style="fret", seed=seed)
    fw, fh = 24, 26
    fx, fy = 10, y1 - fh
    forge_mouth(img, fx, fy, fw, fh, lit=True, seed=seed + 1)
    # grindstone
    gx, gy = w - 30, y1 - 26
    for k in range(18):
        t = (k - 8.5) / 9.0
        half = int(9 * math.sqrt(max(0.0, 1 - t * t)))
        T.hline(img, gx + 9 - half, gx + 9 + half, gy + k, GRANITE[2])
        T.px(img, gx + 9 - half, gy + k, GRANITE[0])
        T.px(img, gx + 9 + half, gy + k, GRANITE[0])
    T.rect(img, gx + 7, gy + 7, 5, 5, IRON[2])
    T.px(img, gx + 9, gy + 9, IRON[4])
    T.rect(img, gx - 3, gy + 18, 25, 6, TIMBER[2])
    T.hline(img, gx - 3, gx + 21, gy + 18, TIMBER[4])
    T.vline(img, gx - 2, gy + 22, y1 - 1, TIMBER[1])
    T.vline(img, gx + 20, gy + 22, y1 - 1, TIMBER[1])
    # sword rack
    T.hline(img, 8, w - 34, y0 + 20, TIMBER[3])
    T.hline(img, 8, w - 34, y0 + 21, TIMBER[1])
    for i, sx in enumerate(range(11, w - 36, 8)):
        ln = 20 + (i % 3) * 3
        T.vline(img, sx, y0 + 22, y0 + 22 + ln, IRON[3])
        T.vline(img, sx + 1, y0 + 22, y0 + 22 + ln, IRON[1])
        T.hline(img, sx - 2, sx + 3, y0 + 24, BRONZE[3])
        T.px(img, sx, y0 + 23 + ln, IRON[4])
    light_pool(img, fx + fw / 2.0, fy + fh * 0.7, 46, strength=0.5)
    return finish(img)


def forge_d(w=80, h=96, seed=431):
    """Borin Stahlhammer's master forge — gold-trimmed, twin fires."""
    img, y0, y1 = shell(w, h, seed=seed, piers=False)
    for cxp in (2, w - 12):
        carved_column(img, cxp, y0 + 10, 10, y1 - y0 - 10, seed=seed + cxp,
                      bands=1, capital=9, plinth=8)
    ey = y0 + 1
    T.rect(img, 0, ey, w, 12, PALE[2])
    T.hline(img, 0, w - 1, ey, PALE[4])
    T.hline(img, 0, w - 1, ey + 11, PALE[0])
    ornament_band(img, 3, ey + 2, w - 6, style="rune", h=8, seed=seed + 1)
    for fx in (16, w - 40):
        forge_mouth(img, fx, y1 - 26, 24, 26, lit=True, seed=seed + fx)
    anvil(img, w // 2 - 10, y1 - 42, 21, 13)
    T.rect(img, w // 2 - 12, y1 - 30, 25, 6, TIMBER[1])
    T.hline(img, w // 2 - 12, w // 2 + 12, y1 - 30, TIMBER[3])
    # great hammer hung as a sign
    T.rect(img, w // 2 - 11, ey + 16, 23, 9, IRON[2])
    T.hline(img, w // 2 - 11, w // 2 + 11, ey + 16, IRON[4])
    T.hline(img, w // 2 - 11, w // 2 + 11, ey + 24, IRON[0])
    T.vline(img, w // 2, ey + 25, ey + 36, TIMBER[3])
    T.vline(img, w // 2 - 1, ey + 25, ey + 36, TIMBER[1])
    inlay_line(img, w // 2 - 8, w // 2 + 8, ey + 20)
    light_pool(img, w / 2.0, y1 - 12, 62, strength=0.55, ry=34)
    return finish(img)


def smelter(w=88, h=112, seed=441):
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    rock_h = 16
    ashlar(img, 0, rock_h - 4, w, h - rock_h - 2, seed=seed, bw=11, bh=7)
    sx0, sw0 = 12, 44
    stack_bot = h - 26

    def stack_w(yy):
        t = (yy - rock_h + 2) / float(max(1, stack_bot - rock_h + 2))
        return int(sw0 * (0.60 + 0.40 * t))

    # The stack is soot-blackened fire-brick, laid in its own courses — the
    # old version was the same granite as the wall behind it, so the whole
    # sprite read as flat wall with a fire painted on.
    stack_pts = []
    for yy in range(rock_h - 2, stack_bot):
        cw = stack_w(yy)
        cx0 = sx0 + (sw0 - cw) // 2
        stack_pts.extend((xx, yy) for xx in range(cx0, cx0 + cw))
    course_field(img, stack_pts, ASH, seed=seed + 11, tw=9, th=6,
                 ox=sx0, oy=rock_h - 2)
    for yy in range(rock_h - 2, stack_bot):
        cw = stack_w(yy)
        cx0 = sx0 + (sw0 - cw) // 2
        T.px(img, cx0, yy, ASH[0])
        T.px(img, cx0 + 1, yy, ASH[4])
        T.px(img, cx0 + cw - 1, yy, ASH[0])
        T.px(img, cx0 + cw - 2, yy, ASH[1])
    for hy in (rock_h + 6, rock_h + 30, rock_h + 54):
        cw = stack_w(hy) + 4
        cx0 = sx0 + (sw0 - cw) // 2
        T.rect(img, cx0, hy, cw, 4, IRON[2])
        T.hline(img, cx0, cx0 + cw - 1, hy, IRON[4])
        T.hline(img, cx0, cx0 + cw - 1, hy + 3, IRON[0])
        for sx in range(cx0 + 3, cx0 + cw - 2, 7):
            T.px(img, sx, hy + 1, IRON[0])
    forge_mouth(img, sx0 + 9, h - 54, 26, 28, lit=True, seed=seed + 1,
                ring_ramp=GRANITE)
    # --- tap-hole, pouring stream and mould -------------------------------
    # Previously a flat yellow bar sitting on an iron block, which read as a
    # gold ingot on a crate.  Metal pours: the stream has to leave a tap hole
    # in the stack, narrow as it falls, splash where it lands, and fill the
    # mould as a graded pool with a cooling crust at the rim.
    spx = sx0 + sw0 - 2
    tap_y = h - 42
    T.rect(img, spx - 6, tap_y, 8, 7, GRANITE[1])           # tap-hole surround
    T.hline(img, spx - 6, spx + 1, tap_y, GRANITE[3])
    T.rect(img, spx - 4, tap_y + 2, 5, 4, FIRE[1])
    T.rect(img, spx - 3, tap_y + 3, 3, 2, FIRE[3])
    # clay runner sloping away from the tap
    for k in range(11):
        rx = spx + k
        ry = tap_y + 3 + k // 2
        T.hline(img, rx, rx, ry, ASH[3])
        T.px(img, rx, ry - 1, ASH[4])
        T.px(img, rx, ry + 1, ASH[1])
        T.px(img, rx, ry + 2, ASH[0])
        if k > 1:
            T.px(img, rx, ry, FIRE[4] if k % 2 else FIRE[3])
    # the falling stream: two pixels wide, wobbling, brightest at the core
    pour_x = spx + 11
    mould_y = h - 20
    for yy in range(tap_y + 8, mould_y):
        t = (yy - tap_y - 8) / float(max(1, mould_y - tap_y - 8))
        sway = 1 if t > 0.55 else 0
        T.px(img, pour_x + sway, yy, FIRE[4])
        T.px(img, pour_x + 1 + sway, yy, FIRE[3])
        if t > 0.3:
            T.px(img, pour_x - 1 + sway, yy, FIRE[2])
    # Stone mould, drawn as an open trough seen slightly from above: a back
    # rim, the melt lying in the channel, then a front lip in front of it.
    mw = 27
    mxx = pour_x - 7
    T.rect(img, mxx - 2, mould_y - 4, mw + 4, 13, ASH[2])
    course_field(img, rect_pts(mxx - 2, mould_y - 4, mw + 4, 13), ASH,
                 seed=seed + 13, tw=9, th=6, ox=mxx - 2, oy=mould_y - 4)
    T.hline(img, mxx - 2, mxx + mw + 1, mould_y + 8, ASH[0])
    T.vline(img, mxx - 2, mould_y - 4, mould_y + 8, ASH[0])
    T.vline(img, mxx + mw + 1, mould_y - 4, mould_y + 8, ASH[0])
    T.hline(img, mxx - 2, mxx + mw + 1, mould_y - 4, ASH[4])   # back rim, lit
    T.hline(img, mxx - 2, mxx + mw + 1, mould_y - 3, ASH[3])
    # the melt lying in the channel, hottest where the stream lands
    for i in range(mw - 2):
        xx = mxx + 1 + i
        d = abs(xx - pour_x) / float(mw / 2.0)
        for j in range(5):
            v = 1.05 - d * 0.85 - abs(j - 2) * 0.20
            if v > 0.80:
                c = FIRE[4]
            elif v > 0.58:
                c = FIRE[3]
            elif v > 0.36:
                c = FIRE[2]
            elif v > 0.16:
                c = FIRE[1]
            else:
                c = ASH[1]                                     # cooled crust
            T.px(img, xx, mould_y - 2 + j, c)
    T.hline(img, mxx + 1, mxx + mw - 2, mould_y - 2, FIRE[1])  # shaded far side
    # front lip of the trough, in front of the melt
    T.hline(img, mxx - 2, mxx + mw + 1, mould_y + 3, PALE[1])
    T.hline(img, mxx - 2, mxx + mw + 1, mould_y + 4, PALE[2])
    T.hline(img, mxx - 2, mxx + mw + 1, mould_y + 5, PALE[0])
    for sx in range(mxx + 4, mxx + mw - 2, 9):
        T.vline(img, sx, mould_y + 3, mould_y + 5, PALE[0])
    # splash sparks where the stream hits
    rng2 = random.Random(seed + 7)
    for _ in range(10):
        sx = pour_x + rng2.randrange(-6, 7)
        sy = mould_y - 3 - rng2.randrange(0, 7)
        T.px(img, sx, sy, FIRE[4] if rng2.random() < 0.5 else FIRE[3])
    # a cooled ingot turned out of an earlier pour
    T.rect(img, mxx - 13, h - 13, 11, 4, ASH[3])
    T.hline(img, mxx - 13, mxx - 3, h - 13, ASH[4])
    T.hline(img, mxx - 13, mxx - 3, h - 10, ASH[0])
    T.px(img, mxx - 11, h - 12, FIRE[1])
    light_pool(img, pour_x, mould_y, 40, strength=0.85)
    light_pool(img, sx0 + 22, h - 34, 42, strength=0.6)
    ore_pile(img, 4, h - 22, 16, 12, seed=seed + 2, ore=COPPER, ramp=ASH)
    plinth_row(img, 0, h - 7, w, h=5)
    T.rect(img, 0, h - 2, w, 2, GRANITE[1])
    depths = rough_rock(img, 0, 0, w, rock_h, seed=seed + 3, stalactites=2)
    for i, d in enumerate(depths):
        T.shade_band(img, i, d, 1, 4, strength=2)
    return finish(img)


def ore_store(w=72, h=80, seed=451):
    img, y0, y1 = shell(w, h, seed=seed, rock_h=14)
    aw, ah = 48, 44
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=3, seed=seed + 1)
    for row, (x0, x1) in spans.items():
        T.hline(img, ax + x0, ax + x1, ay + row, GLOOM[0])
    for i, row in enumerate(sorted(spans)[:5]):
        x0, x1 = spans[row]
        T.hline(img, ax + x0, ax + x1, ay + row, GLOOM[2 - min(2, i // 2)])
    T.hline(img, ax + spans[sorted(spans)[-1]][0],
            ax + spans[sorted(spans)[-1]][1], y1 - 1, GLOOM[3])
    crate(img, ax + 3, y1 - 13, 14, 13)
    crate(img, ax + 4, y1 - 26, 12, 13)
    crate(img, ax + 18, y1 - 12, 13, 12)
    ore_pile(img, ax + 32, y1 - 16, 15, 16, seed=seed + 2, ore=COPPER)
    lantern(img, ax + aw // 2 - 3, ay + 6, lit=True, seed=seed + 3, glow_r=30)
    ornament_band(img, 6, y0 + 3, w - 12, style="lozenge", h=7, seed=seed + 4)
    barrel(img, 3, y1 - 15, 10, 15)
    ore_pile(img, w - 15, y1 - 11, 12, 11, seed=seed + 5, ore=GOLD)
    return finish(img)


def anvil_hall(w=112, h=96, seed=461):
    img, y0, y1 = shell(w, h, seed=seed)
    cornice(img, 2, y0 + 1, w - 4, style="chevron", seed=seed)
    for i, ax in enumerate(range(9, w - 28, 32)):
        sp = carve_arch(img, ax, y1 - 40, 26, 40, ring=3, seed=seed + i)
        forge_mouth(img, ax + 5, y1 - 30, 16, 22, lit=(i != 1), seed=seed + i,
                    ring_ramp=GRANITE, glow=False)
        _ = sp
    for i, ax in enumerate(range(14, w - 24, 32)):
        T.rect(img, ax, y1 - 9, 18, 9, TIMBER[1])
        T.hline(img, ax, ax + 17, y1 - 9, TIMBER[3])
        anvil(img, ax + 1, y1 - 20, 16, 11)
    for i, ax in enumerate(range(9, w - 28, 32)):
        if i != 1:
            light_pool(img, ax + 13, y1 - 16, 34, strength=0.6)
    return finish(img)


def workshop_a(w=72, h=88, seed=471):
    img, y0, y1 = shell(w, h, seed=seed, rock_h=14)
    ny = cornice(img, 2, y0 + 1, w - 4, style="cable", seed=seed)
    tool_rack(img, 8, ny + 4, 36, 16, seed=seed + 1)
    T.rect(img, 6, y1 - 16, w - 12, 6, TIMBER[2])            # bench
    T.hline(img, 6, w - 7, y1 - 16, TIMBER[4])
    T.hline(img, 6, w - 7, y1 - 11, TIMBER[0])
    for lx in (9, w - 13):
        T.rect(img, lx, y1 - 10, 4, 10, TIMBER[1])
        T.vline(img, lx + 1, y1 - 10, y1 - 1, TIMBER[3])
    anvil(img, 12, y1 - 27, 15, 11)
    crate(img, w - 26, y1 - 27, 12, 11)
    lantern(img, w - 12, ny + 8, lit=True, seed=seed + 2, glow_r=24)
    slit_window(img, w // 2 - 4, ny + 6, 8, 11, lit=True)
    return finish(img)


def workshop_b(w=72, h=88, seed=481):
    """Gem cutter's shop — cool crystal light instead of forge fire."""
    img, y0, y1 = shell(w, h, seed=seed, rock_h=14)
    ny = cornice(img, 2, y0 + 1, w - 4, style="lozenge", seed=seed)
    niche(img, 8, ny + 4, 22, 26, seed=seed + 1)
    stone_shelf(img, 11, ny + 8, 16, 20, seed=seed + 2, rows=2, item=CRYSTAL)
    T.rect(img, 6, y1 - 18, w - 12, 7, TIMBER[2])
    T.hline(img, 6, w - 7, y1 - 18, TIMBER[4])
    T.hline(img, 6, w - 7, y1 - 12, TIMBER[0])
    for lx in (9, w - 13):
        T.rect(img, lx, y1 - 11, 4, 11, TIMBER[1])
        T.vline(img, lx + 1, y1 - 11, y1 - 1, TIMBER[3])
    rng = random.Random(seed + 3)
    for gx in range(12, w - 18, 9):
        gh = rng.choice([4, 5, 6])
        for k in range(gh):
            half = max(0, (gh // 2) - abs(k - gh // 2))
            T.hline(img, gx - half, gx + half, y1 - 19 - gh + k,
                    CRYSTAL[3] if k < gh // 2 else CRYSTAL[2])
            T.px(img, gx - half, y1 - 19 - gh + k, CRYSTAL[1])
        T.px(img, gx, y1 - 19 - gh + 1, CRYSTAL[4])
    lantern(img, w - 16, ny + 6, lit=True, seed=seed + 4, glow_r=20, cool=True)
    lantern(img, 34, y1 - 34, lit=True, seed=seed + 5, glow_r=17, cool=True)
    return finish(img)


# ===========================================================================
# MINE / DEEP ROADS
# ===========================================================================

def mine_head_a(w=80, h=88, seed=501):
    """Winding head: timber frame and winch wheel over a carved portal."""
    img, y0, y1 = shell(w, h, seed=seed, rock_h=14)
    aw, ah = 34, 36
    ax, ay = w // 2 - aw // 2, y1 - ah
    carve_arch(img, ax, ay, aw, ah, ring=3, seed=seed + 1, key=False)
    receding_rings(img, ax, ay, aw, ah, n=2, step=5)
    timber_frame(img, ax - 6, ay - 22, aw + 12, ah + 22, brace=True)
    # winch wheel
    wx, wy = w // 2, ay - 30
    for k in range(20):
        t = (k - 9.5) / 10.0
        half = int(10 * math.sqrt(max(0.0, 1 - t * t)))
        T.hline(img, wx - half, wx + half, wy + k, IRON[1])
        T.px(img, wx - half, wy + k, IRON[0])
        T.px(img, wx + half, wy + k, IRON[0])
    for k in range(14):
        t = (k - 6.5) / 7.0
        half = int(7 * math.sqrt(max(0.0, 1 - t * t)))
        T.hline(img, wx - half, wx + half, wy + 3 + k, GLOOM[1])
    for a in range(0, 360, 45):
        for r_ in range(9):
            T.px(img, wx + int(math.cos(math.radians(a)) * r_),
                 wy + 10 + int(math.sin(math.radians(a)) * r_), IRON[3])
    T.rect(img, wx - 3, wy + 7, 6, 6, IRON[2])
    chain(img, wx - 1, wy + 20, ay + 4)
    rails(img, 4, w - 5, y1 - 4)
    ore_cart(img, 6, y1 - 20, 20, 15, seed=seed + 2, ore=COPPER)
    lantern(img, ax + aw + 2, ay + 4, lit=True, seed=seed + 3, glow_r=22)
    return finish(img)


def mine_head_b(w=80, h=88, seed=511):
    """Warded portal: iron gate, rune ward stone, guard bracket."""
    img, y0, y1 = shell(w, h, seed=seed, rock_h=14)
    cornice(img, 2, y0 + 1, w - 4, style="rune", seed=seed)
    aw, ah = 38, 40
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=4, seed=seed + 1)
    rows = sorted(spans)
    for row in rows:
        x0, x1 = spans[row]
        for sx in range(x0, x1 + 1):
            if (sx - x0) % 5 == 0:
                T.px(img, ax + sx, ay + row, IRON[2])
                T.px(img, ax + sx + 1, ay + row, IRON[0])
        if (row - rows[0]) % 9 == 0:
            T.hline(img, ax + x0, ax + x1, ay + row, IRON[3])
            T.hline(img, ax + x0, ax + x1, ay + row + 1, IRON[1])
    for k in range(6):                                        # portcullis teeth
        T.px(img, ax + spans[rows[-1]][0] + k * 6, ay + rows[-1] + 1, IRON[4])
    wall_bracket(img, 8, ay + 6, seed=seed + 2)
    wall_bracket(img, w - 18, ay + 6, seed=seed + 3)
    rails(img, 4, w - 5, y1 - 4)
    return finish(img)


def mine_head_c(w=80, h=88, seed=521):
    """Working shaft: ore chute, ladder, props, spoil heap."""
    img, y0, y1 = shell(w, h, seed=seed, rock_h=14, piers=False)
    ax, ay, aw, ah = 8, y1 - 44, 34, 44
    rough_rock(img, ax - 2, ay - 6, aw + 4, 12, seed=seed + 1, jag=6,
               stalactites=0, top_flat=False)
    carve_arch(img, ax, ay, aw, ah, ring=2, ring_ramp=GRANITE, key=False,
               seed=seed + 2)
    timber_frame(img, ax - 4, ay - 4, aw + 8, ah + 4, brace=False)
    # ladder into the dark
    lx = ax + aw // 2 - 4
    for k in range(ah - 8):
        if k % 4 == 0:
            T.hline(img, lx, lx + 8, ay + 8 + k, TIMBER[3])
    T.vline(img, lx, ay + 6, ay + ah - 2, TIMBER[2])
    T.vline(img, lx + 8, ay + 6, ay + ah - 2, TIMBER[2])
    # chute
    cx0 = w - 34
    for k in range(24):
        T.hline(img, cx0 + k // 2, cx0 + 14 + k // 2, y1 - 34 + k, TIMBER[2])
        T.px(img, cx0 + k // 2, y1 - 34 + k, TIMBER[0])
        T.px(img, cx0 + 14 + k // 2, y1 - 34 + k, TIMBER[4])
    ore_pile(img, w - 24, y1 - 12, 20, 12, seed=seed + 3, ore=COPPER)
    lantern(img, ax + 2, ay + 3, lit=True, seed=seed + 4, glow_r=22)
    return finish(img)


def _tunnel(w, h, seed, style):
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    rough_rock(img, 0, 0, w, h - 4, seed=seed, jag=10, stalactites=3)
    T.rect(img, 0, h - 6, w, 6, BASALT[1])
    for i in range(w):
        T.px(img, i, h - 6, BASALT[3])
    aw, ah = w - 22, h - 18
    ax, ay = w // 2 - aw // 2, h - 6 - ah
    spans = arch_spans(aw, ah, 0)
    rows = sorted(spans)
    # Interior: soffit, jamb returns, then dark — never one flat value, or
    # the mouth reads as a hole cut in the sprite.
    for i, row in enumerate(rows):
        x0, x1 = spans[row]
        t = i / float(max(1, len(rows) - 1))
        for xx in range(x0, x1 + 1):
            T.px(img, ax + xx, ay + row, GLOOM[1] if t < 0.32 else GLOOM[0])
        wdt = x1 - x0 + 1
        if wdt > 10 and t > 0.06:
            jamb = max(1, int(wdt * 0.12))
            T.hline(img, ax + x0, ax + x0 + jamb - 1, ay + row,
                    GLOOM[2] if t < 0.55 else GLOOM[1])
            T.hline(img, ax + x1 - jamb + 1, ax + x1, ay + row, GLOOM[1])
    for i, row in enumerate(rows[:6]):
        x0, x1 = spans[row]
        T.hline(img, ax + x0, ax + x1, ay + row, GLOOM[2 - min(2, i // 3)])
    # floor receding into the dark: lit at the mouth, fading back
    floor_n = 10
    for k in range(floor_n):
        row = rows[-1 - k]
        x0, x1 = spans[row]
        inset = int(k * (aw * 0.045))
        if x1 - inset <= x0 + inset:
            break
        t = k / float(floor_n - 1)
        if t < 0.2:
            tone = GRANITE[2]
        elif t < 0.45:
            tone = GRANITE[1]
        elif t < 0.7:
            tone = GRANITE[0]
        else:
            tone = GLOOM[2]
        T.hline(img, ax + x0 + inset, ax + x1 - inset, ay + row, tone)
        if k in (1, 4, 7):
            T.hline(img, ax + x0 + inset, ax + x1 - inset, ay + row, GRANITE[3]
                    if k == 1 else GRANITE[1])
    rng = random.Random(seed + 1)
    for row in rows:                                     # ragged rock lip
        x0, x1 = spans[row]
        for _ in range(2):
            d = rng.choice([0, 0, 1])
            T.px(img, ax + x0 - d, ay + row, BASALT[rng.choice([1, 3])])
            T.px(img, ax + x1 + d, ay + row, BASALT[rng.choice([1, 3])])
        T.px(img, ax + x0 + 1, ay + row, BASALT[0])
        T.px(img, ax + x1 - 1, ay + row, BASALT[0])
    if style == 0:
        # A Deep Road mouth is not a hole: you can see the shoring marching
        # back into it.  Three receding timber ring-frames, each smaller and
        # darker than the last, give the opening depth and stop it reading as
        # a black rectangle — which is what the _b lantern and _c boards do
        # for their variants.
        ring_top = ay + int(ah * 0.30)
        for k, (shrink, dim) in enumerate(((7, 0.74), (13, 0.52),
                                           (18, 0.34))):
            rw = aw - shrink * 2
            if rw < 12:
                break
            rx0 = ax + shrink
            ry0 = ring_top + k * 4
            ry1 = h - 7 - k * 3
            beam = [tuple(int(c * dim) for c in t[:3]) + (255,)
                    for t in TIMBER]
            T.rect(img, rx0, ry0, rw, 4, beam[2])
            T.hline(img, rx0, rx0 + rw - 1, ry0, beam[3])
            T.hline(img, rx0, rx0 + rw - 1, ry0 + 3, beam[0])
            for px_ in (rx0, rx0 + rw - 4):
                T.rect(img, px_, ry0 + 4, 4, ry1 - ry0 - 4, beam[2])
                T.vline(img, px_, ry0 + 4, ry1 - 1, beam[1])
                T.vline(img, px_ + 1, ry0 + 4, ry1 - 1, beam[3])
                T.vline(img, px_ + 3, ry0 + 4, ry1 - 1, beam[0])
            # lagging boards spanning between this ring and the last
            for sx in range(rx0 + 5, rx0 + rw - 5, 6):
                T.vline(img, sx, ry0 - 3, ry0 - 1, beam[1])
        rails(img, 3, w - 4, h - 8)
        for k in range(1, floor_n - 2):                  # rails running in
            row = rows[-1 - k]
            inset = int(k * (aw * 0.045))
            yy = ay + row
            lx = ax + aw // 2 - 8 + inset
            rx = ax + aw // 2 + 7 - inset
            if rx <= lx:
                break
            T.px(img, lx, yy, IRON[3])
            T.px(img, rx, yy, IRON[3])
            if k % 3 == 0:
                T.hline(img, lx, rx, yy, TIMBER[1])
                T.px(img, lx, yy, IRON[4])
                T.px(img, rx, yy, IRON[4])
        timber_frame(img, ax - 4, ay + 6, aw + 8, ah - 2, brace=True)
        # a loaded cart standing on the rails, half out of the mouth; dropped
        # a stop so it sits INSIDE the tunnel's shadow instead of floating
        ore_cart(img, w // 2 - 9, h - 22, 19, 15, seed=seed + 4, ore=COPPER)
        T.shade_band(img, w // 2 - 11, h - 27, 23, 22, strength=1)
        # pit lamp hung off the head timber, which is what lights all of it
        T.vline(img, ax + 9, ay + 8, ay + 13, IRON[2])
        lantern(img, ax + 6, ay + 12, lit=True, seed=seed + 5, glow_r=30)
        light_pool(img, w / 2.0, h - 16, 30, strength=0.35, ry=18)
    elif style == 1:
        receding_rings(img, ax, ay, aw, ah, n=2, step=7, dim=0.5)
        timber_frame(img, ax - 3, ay + 10, aw + 6, ah - 6, brace=False)
        lantern(img, ax - 9, ay + 14, lit=True, seed=seed + 2, glow_r=24)
        for k in range(3):
            T.px(img, w // 2 - 6 + k * 6, ay + 4, GOLD[3])
            T.px(img, w // 2 - 6 + k * 6, ay + 5, GOLD[1])
        ornament_band(img, ax + 4, ay - 4, aw - 8, style="rune", h=6,
                      seed=seed + 3)
    else:
        for k in range(5):
            yy = ay + 12 + k * 7
            T.rect(img, ax - 3, yy, aw + 6, 5, TIMBER[2])
            T.hline(img, ax - 3, ax + aw + 2, yy, TIMBER[4])
            T.hline(img, ax - 3, ax + aw + 2, yy + 4, TIMBER[0])
            for sx in range(ax, ax + aw, 9):
                T.px(img, sx, yy + 2, IRON[3])
        for k in range(9):
            T.px(img, ax + 8 + k, ay + 16 + k, FIRE[1])
            T.px(img, ax + 16 - k, ay + 16 + k, FIRE[1])
    return finish(img)


def tunnel_mouth_a(w=64, h=72, seed=531):
    return _tunnel(w, h, seed, 0)


def tunnel_mouth_b(w=64, h=72, seed=541):
    return _tunnel(w, h, seed, 1)


def tunnel_mouth_c(w=64, h=72, seed=551):
    return _tunnel(w, h, seed, 2)


def support_frame(w=48, h=64, seed=561):
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 4)
    timber_frame(img, 2, 6, w - 4, h - 8, brace=True)
    for k in range(5):
        T.hline(img, 8, w - 9, 14 + k * 9, TIMBER[1])
        T.hline(img, 8, w - 9, 15 + k * 9, TIMBER[3])
    T.rect(img, 4, 0, w - 8, 7, BASALT[2])
    rough_rock(img, 0, 0, w, 8, seed=seed, jag=5, stalactites=1)
    for sx in (5, w - 9):
        T.rect(img, sx, h - 5, 5, 5, GRANITE[2])
        T.hline(img, sx, sx + 4, h - 5, GRANITE[4])
        T.hline(img, sx, sx + 4, h - 1, GRANITE[0])
    lantern(img, w // 2 - 3, 12, lit=True, seed=seed + 1, glow_r=22)
    return finish(img)


def ore_vein_wall(w=64, h=64, seed=571):
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    rough_rock(img, 0, 0, w, h - 3, seed=seed, ramp=BASALT, jag=6,
               stalactites=2)
    T.rect(img, 0, h - 6, w, 6, BASALT[1])
    T.hline(img, 0, w - 1, h - 6, BASALT[3])
    T.hline(img, 0, w - 1, h - 5, BASALT[2])
    ore_vein(img, 3, 6, w - 8, h - 16, seed=seed + 1, ore=GOLD, veins=4, ln=16)
    ore_vein(img, 3, 10, w - 8, h - 20, seed=seed + 2, ore=COPPER, veins=3,
             ln=13)
    # a small crystal cluster growing from a crack
    rng = random.Random(seed + 5)
    ccx, ccy = w - 17, h - 16
    for k in range(4):
        cxx = ccx + rng.randrange(-5, 6)
        ln = rng.randrange(4, 9)
        for j in range(ln):
            half = max(0, (ln - j) // 4)
            for xx in range(cxx - half, cxx + half + 1):
                T.px(img, xx, ccy - j, CRYSTAL[2] if j < ln - 2 else CRYSTAL[1])
            T.px(img, cxx + half, ccy - j, CRYSTAL[3])
        T.px(img, cxx, ccy - ln + 1, CRYSTAL[4])
    light_pool(img, ccx, ccy - 4, 20, strength=0.42, color=LIGHT_COOL)
    for _ in range(16):                              # pick marks
        px_, py = rng.randrange(3, w - 3), rng.randrange(6, h - 12)
        T.px(img, px_, py, BASALT[0])
        T.px(img, px_ + 1, py + 1, BASALT[0])
        T.px(img, px_ + 1, py, BASALT[4])
    light_pool(img, w * 0.35, h * 0.45, w * 0.5, strength=0.2,
               color=(255, 214, 140))
    return finish(img)


def cave_in(w=72, h=64, seed=581):
    img = T.canvas(w, h)
    T.drop_shadow(img, w // 2, h - 2, w // 2 - 2)
    rough_rock(img, 0, 0, w, 20, seed=seed, jag=9, stalactites=3)
    aw, ah = w - 18, h - 24
    ax, ay = w // 2 - aw // 2, h - 4 - ah
    for row, (x0, x1) in arch_spans(aw, ah, 0).items():
        for xx in range(x0, x1 + 1):
            T.px(img, ax + xx, ay + row, GLOOM[0])
    for row, (x0, x1) in arch_spans(aw, ah, 2).items():
        for xx in (x0, x0 + 1, x1 - 1, x1):
            T.px(img, ax + xx, ay + row, BASALT[1])
    timber_frame(img, ax - 4, ay + 6, aw + 8, ah - 4, brace=False)
    # snapped, sagging beams across the mouth
    for k in range(22):
        yy = ay + 16 + int(k * 0.45)
        T.px(img, ax + 2 + k, yy, TIMBER[3])
        T.px(img, ax + 2 + k, yy + 1, TIMBER[1])
        T.px(img, ax + 2 + k, yy + 2, TIMBER[0])
    for k in range(16):
        yy = ay + 30 - int(k * 0.5)
        T.px(img, ax + aw - 4 - k, yy, TIMBER[2])
        T.px(img, ax + aw - 4 - k, yy + 1, TIMBER[0])
    # rubble mound spilling out of the mouth
    rubble(img, 2, h - 32, w - 4, 30, seed=seed + 1, ramp=GRANITE)
    rubble(img, 10, h - 40, w - 26, 34, seed=seed + 2, ramp=BASALT)
    rng = random.Random(seed + 3)
    for _ in range(9):                              # a few big boulders
        bx = 4 + rng.randrange(w - 18)
        by = h - 6 - rng.randrange(2, 26)
        bw2, bh2 = rng.randrange(7, 13), rng.randrange(5, 9)
        for yy in range(by, by + bh2):
            for xx in range(bx, bx + bw2):
                inset = 1 if (yy in (by, by + bh2 - 1)) else 0
                if bx + inset <= xx < bx + bw2 - inset:
                    T.px(img, xx, yy, GRANITE[2])
        T.hline(img, bx + 1, bx + bw2 - 2, by, GRANITE[4])
        T.hline(img, bx + 1, bx + bw2 - 2, by + 1, GRANITE[3])
        T.hline(img, bx + 1, bx + bw2 - 2, by + bh2 - 1, GRANITE[0])
        T.vline(img, bx, by + 1, by + bh2 - 2, GRANITE[0])
        T.vline(img, bx + bw2 - 1, by + 1, by + bh2 - 2, GRANITE[0])
    for _ in range(26):                             # settling dust
        dx, dy = rng.randrange(3, w - 3), rng.randrange(18, h - 8)
        if img.getpixel((dx, dy))[3] >= 200:
            T.px(img, dx, dy, BASALT[4])
    return finish(img)


# ===========================================================================
# CIVIC AND CULTURE
# ===========================================================================

def brewery(w=88, h=96, seed=601):
    img, y0, y1 = shell(w, h, seed=seed)
    ny = cornice(img, 2, y0 + 1, w - 4, style="cable", seed=seed)
    # copper kettle over a fire
    kx, ky, kw = 10, y1 - 42, 34
    # Beaten copper: cylinder shading first so it is a vessel and not an
    # orange slab, then riveted plate seams so it reads as hammered sheet.
    for k in range(26):
        t = k / 25.0
        cw = int(kw * (0.76 + 0.24 * math.sin(math.pi * (0.2 + t * 0.8))))
        cx0 = kx + (kw - cw) // 2
        for i in range(cw):
            u = i / float(max(1, cw - 1))
            idx = 3 - int(abs(u - 0.30) * 4.6)
            if (i + (k // 6) * 3) % 9 == 0:            # vertical plate seam
                idx -= 1
            if k % 6 == 5:                             # hammered course lip
                idx -= 1
            T.px(img, cx0 + i, ky + k, COPPER[_clamp(idx, 0, 4)])
        T.px(img, cx0, ky + k, COPPER[0])
        T.px(img, cx0 + 1, ky + k, COPPER[4])
        T.px(img, cx0 + cw - 1, ky + k, COPPER[0])
        T.px(img, cx0 + cw - 2, ky + k, COPPER[1])
    T.hline(img, kx - 2, kx + kw + 1, ky, COPPER[4])
    T.hline(img, kx - 2, kx + kw + 1, ky + 1, COPPER[3])
    T.hline(img, kx - 2, kx + kw + 1, ky + 2, COPPER[1])
    for hy in (ky + 8, ky + 18):
        T.hline(img, kx + 1, kx + kw - 2, hy, COPPER[4])
        T.hline(img, kx + 1, kx + kw - 2, hy + 1, COPPER[1])
    T.rect(img, kx + kw - 6, ky + 20, 8, 4, BRONZE[3])        # tap
    T.hline(img, kx + kw - 6, kx + kw + 1, ky + 23, BRONZE[0])
    forge_mouth(img, kx + 5, y1 - 16, 24, 16, lit=True, seed=seed + 1,
                ring_ramp=GRANITE, grate=True)
    # barrel stack
    for i, (bx, by) in enumerate(((w - 30, y1 - 16), (w - 17, y1 - 16),
                                  (w - 24, y1 - 31))):
        barrel(img, bx, by, 12, 16, ramp=TIMBER)
    ornament_band(img, w - 34, ny + 4, 30, style="lozenge", h=7, seed=seed + 2)
    lantern(img, w - 12, ny + 14, lit=True, seed=seed + 3, glow_r=24)
    return finish(img)


def meadhall(w=112, h=96, seed=611):
    img, y0, y1 = shell(w, h, seed=seed, piers=False)
    for cxp in (2, w - 12):
        carved_column(img, cxp, y0 + 12, 10, y1 - y0 - 12, seed=seed + cxp,
                      bands=1, capital=9, plinth=8)
    ey = y0 + 1
    T.rect(img, 0, ey, w, 13, PALE[2])
    T.hline(img, 0, w - 1, ey, PALE[4])
    T.hline(img, 0, w - 1, ey + 12, PALE[0])
    ornament_band(img, 4, ey + 3, w - 8, style="chevron", h=7, seed=seed + 1)
    aw, ah = 52, 50
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=4, seed=seed + 2,
                       inner_ramp=GLOOM)
    rows = sorted(spans)
    for i, row in enumerate(rows):
        x0, x1 = spans[row]
        t = i / float(max(1, len(rows) - 1))
        T.hline(img, ax + x0, ax + x1, ay + row,
                GLOOM[1] if t < 0.25 else GLOOM[0])
    floor_y = ay + rows[-1] - 3
    T.hline(img, ax + spans[rows[-1]][0], ax + spans[rows[-1]][1], floor_y,
            GLOOM[3])
    T.hline(img, ax + spans[rows[-1]][0], ax + spans[rows[-1]][1], floor_y + 1,
            GLOOM[2])
    hx = ax + aw // 2
    T.rect(img, hx - 9, floor_y - 5, 19, 6, GRANITE[1])
    T.hline(img, hx - 9, hx + 9, floor_y - 5, GRANITE[3])
    flame(img, hx, floor_y - 5, 17, 22, seed=seed + 3)
    light_pool(img, hx, floor_y - 12, 52, strength=0.72, ry=38)
    for i, (bx, bw2) in enumerate(((ax + 5, 17), (ax + aw - 22, 17))):
        ty = floor_y - 14 + i * 3
        T.rect(img, bx, ty, bw2, 3, GLOOM[4])
        T.hline(img, bx, bx + bw2 - 1, ty, PALE[1])
        T.vline(img, bx + 2, ty + 3, ty + 10, GLOOM[4])
        T.vline(img, bx + bw2 - 3, ty + 3, ty + 10, GLOOM[4])
        T.rect(img, bx - 2, ty + 8, bw2 + 4, 2, GLOOM[4])
        T.hline(img, bx - 2, bx + bw2 + 1, ty + 8, GLOOM[3])
    light_pool(img, ax + aw / 2.0, ay + ah * 0.92, 74, strength=0.5, ry=44)
    for sx in (16, w - 32):
        T.rect(img, sx, ey + 18, 16, 16, TIMBER[2])
        T.hline(img, sx, sx + 15, ey + 18, TIMBER[4])
        for k in range(6):
            T.hline(img, sx + k, sx + 15 - k, ey + 34 + k, TIMBER[2])
        T.rect(img, sx + 5, ey + 23, 6, 6, IRON[3])
        T.px(img, sx + 7, ey + 25, GOLD[3])
        for k in range(5):                       # drinking horn hung beside
            T.px(img, sx - 4, ey + 20 + k, T.MARBLE[2])
            T.px(img, sx - 5, ey + 21 + k, T.MARBLE[3])
        T.px(img, sx - 6, ey + 20, BRONZE[3])
    banner_cloth(img, w // 2 - 6, ey + 15, 13, 22, CLOTH_RED)
    return finish(img)


def barracks(w=96, h=96, seed=621):
    img, y0, y1 = shell(w, h, seed=seed)
    cornice(img, 2, y0 + 1, w - 4, style="tooth", seed=seed)
    aw, ah = 36, 42
    ax, ay = w // 2 - aw // 2, y1 - ah
    spans = carve_arch(img, ax, ay, aw, ah, ring=4, seed=seed + 1)
    rows = sorted(spans)
    for row in rows:                                          # portcullis
        x0, x1 = spans[row]
        for sx in range(x0, x1 + 1):
            if (sx - x0) % 6 == 0:
                T.px(img, ax + sx, ay + row, IRON[3])
                T.px(img, ax + sx + 1, ay + row, IRON[0])
        if (row - rows[0]) % 8 == 0:
            T.hline(img, ax + x0, ax + x1, ay + row, IRON[2])
            T.hline(img, ax + x0, ax + x1, ay + row + 1, IRON[0])
    for i, sx in enumerate((10, 26, w - 40, w - 24)):
        if i in (1, 2):
            continue
        # shield rows flanking the gate
        for j in range(2):
            shx, shy = sx, y1 - 40 + j * 20
            for k in range(15):
                t = k / 14.0
                cw = int(15 * (1.0 - max(0.0, t - 0.55) * 1.6))
                cx0 = shx + (15 - cw) // 2
                T.hline(img, cx0, cx0 + cw - 1, shy + k,
                        IRON[3] if k < 3 else IRON[2])
                T.px(img, cx0, shy + k, IRON[0])
                T.px(img, cx0 + cw - 1, shy + k, IRON[0])
            T.hline(img, shx + 2, shx + 12, shy + 6, GOLD[2])
            T.px(img, shx + 7, shy + 8, GOLD[3])
    for i, rx in enumerate((26, w - 40)):
        for k in range(4):
            T.vline(img, rx + k * 4, y1 - 34, y1 - 4, IRON[2])
            T.vline(img, rx + k * 4 + 1, y1 - 34, y1 - 4, IRON[0])
            for j in range(3):
                T.px(img, rx + k * 4 - 1 + j, y1 - 36 + j, IRON[3])
        T.rect(img, rx - 3, y1 - 4, 20, 4, TIMBER[2])
        T.hline(img, rx - 3, rx + 16, y1 - 4, TIMBER[4])
    wall_bracket(img, 6, ay + 4, seed=seed + 2)
    wall_bracket(img, w - 16, ay + 4, seed=seed + 3)
    return finish(img)


def shrine(w=72, h=96, seed=631):
    """Shrine of the Forge-Father: an anvil altar under an eternal flame."""
    img, y0, y1 = shell(w, h, seed=seed, piers=False)
    cornice(img, 0, y0 + 1, w, style="rune", seed=seed, dull=False)
    aw, ah = 46, 56
    ax, ay = w // 2 - aw // 2, y1 - ah
    carve_arch(img, ax, ay, aw, ah, ring=4, seed=seed + 1)
    for a in range(-62, 63, 15):
        for r_ in range(9, 19):
            px_ = int(w / 2 + math.sin(math.radians(a)) * r_)
            py = int(ay + ah - 26 - math.cos(math.radians(a)) * r_)
            p = img.getpixel((_clamp(px_, 0, w - 1), _clamp(py, 0, h - 1)))
            if p[3] >= 200:
                T.px(img, px_, py, GOLD[1] if r_ % 2 else GOLD[2])
    for k in range(2):                                   # stepped altar
        bw = 34 - k * 6
        bx = w // 2 - bw // 2
        by = y1 - 10 + k * 5
        T.rect(img, bx, by, bw, 6, PALE[2])
        T.hline(img, bx, bx + bw - 1, by, PALE[4])
        T.hline(img, bx, bx + bw - 1, by + 5, PALE[0])
    T.rect(img, w // 2 - 14, y1 - 20, 29, 11, GRANITE[2])
    T.hline(img, w // 2 - 14, w // 2 + 14, y1 - 20, GRANITE[4])
    T.hline(img, w // 2 - 14, w // 2 + 14, y1 - 10, GRANITE[0])
    inlay_line(img, w // 2 - 12, w // 2 + 12, y1 - 16)
    # eternal flame on a bronze stand, high and behind
    T.rect(img, w // 2 - 2, ay + 16, 5, 16, BRONZE[2])
    T.vline(img, w // 2 - 2, ay + 16, ay + 31, BRONZE[1])
    T.vline(img, w // 2 + 2, ay + 16, ay + 31, BRONZE[0])
    brazier(img, w // 2 - 7, ay + 8, 15, 9, lit=True, seed=seed + 2,
            glow_r=40, stand=False, bowl_h=8, flame_h=13)
    light_pool(img, w / 2.0, ay + 18, 38, strength=0.6)
    # the anvil, drawn last so the light does not wash it out
    anvil(img, w // 2 - 11, y1 - 33, 23, 14)
    T.hline(img, w // 2 - 9, w // 2 + 11, y1 - 33, IRON[4])
    for sx in (3, w - 15):
        brazier(img, sx, y1 - 30, 12, 20, lit=True, seed=seed + sx, glow_r=24)
    return finish(img)


def statue_hall(w=96, h=104, seed=641):
    img, y0, y1 = shell(w, h, seed=seed)
    cornice(img, 2, y0 + 1, w - 4, style="fret", seed=seed)
    for i in range(3):
        nx = 5 + i * 30
        nw, nh = 22, 56
        niche(img, nx, y1 - nh, nw, nh, seed=seed + i, ring=3)
        dwarf_statue(img, nx + 2, y1 - nh + 8, nw - 4, nh - 10, ramp=CARVED,
                     seed=seed + i * 7, plinth=False,
                     weapon=("hammer", "axe", "book")[i])
        T.shade_band(img, nx, y1 - nh, nw, 10, strength=1)
        ornament_band(img, nx, y1 - nh - 8, nw, style="chevron", h=5,
                      seed=seed + i)
    for bx in (29, 59):
        brazier(img, bx, y1 - 26, 8, 14, lit=True, seed=seed + bx, glow_r=24)
    return finish(img)


def library(w=88, h=96, seed=651):
    """Hall of tablets — stone records in arched presses, cold crystal light."""
    img, y0, y1 = shell(w, h, seed=seed)
    ny = cornice(img, 2, y0 + 1, w - 4, style="lozenge", seed=seed)
    for i in range(3):
        nx = 6 + i * 26
        nw, nh = 22, 48
        niche(img, nx, y1 - nh, nw, nh, seed=seed + i, ring=2)
        stone_shelf(img, nx + 3, y1 - nh + 6, nw - 6, nh - 10, seed=seed + i,
                    rows=4, item=CRYSTAL)
        T.shade_band(img, nx, y1 - nh, nw, 8, strength=1)
    # lectern with an open tablet
    lx = w - 22
    T.rect(img, lx, y1 - 12, 14, 12, TIMBER[2])
    T.hline(img, lx, lx + 13, y1 - 12, TIMBER[4])
    for k in range(6):
        T.hline(img, lx - 1 + k // 2, lx + 14 - k // 2, y1 - 18 + k, PALE[3])
    T.hline(img, lx, lx + 13, y1 - 18, PALE[4])
    for k in range(3):
        T.hline(img, lx + 2, lx + 11, y1 - 16 + k * 2, PALE[1])
    lantern(img, w - 15, ny + 6, lit=True, seed=seed + 2, glow_r=30, cool=True)
    lantern(img, 8, ny + 6, lit=True, seed=seed + 3, glow_r=26, cool=True)
    return finish(img)


def market_arcade(w=128, h=88, seed=661):
    img, y0, y1 = shell(w, h, seed=seed, rock_h=14)
    ny = cornice(img, 2, y0 + 1, w - 4, style="chevron", seed=seed)
    arcs = arcade(img, 8, y1 - 42, 3, 32, 42, 6, seed=seed + 1, ring=3)
    rng = random.Random(seed + 5)
    for i, (ax, spans) in enumerate(arcs):
        cloth_awning(img, ax - 2, y1 - 30, 36, 7,
                     a=(CLOTH_RED if i != 1 else BRONZE))
        # counter and goods
        T.rect(img, ax + 2, y1 - 12, 28, 5, PALE[2])
        T.hline(img, ax + 2, ax + 29, y1 - 12, PALE[4])
        T.hline(img, ax + 2, ax + 29, y1 - 8, PALE[0])
        if i == 0:
            ore_pile(img, ax + 4, y1 - 20, 12, 8, seed=seed + i, ore=GOLD)
            crate(img, ax + 18, y1 - 21, 11, 9)
        elif i == 1:
            for k in range(4):
                T.rect(img, ax + 5 + k * 6, y1 - 18, 4, 6, IRON[3])
                T.hline(img, ax + 5 + k * 6, ax + 8 + k * 6, y1 - 18, IRON[4])
            barrel(img, ax + 22, y1 - 23, 9, 11)
        else:
            for k in range(5):
                gx = ax + 5 + k * 5
                T.px(img, gx, y1 - 15, CRYSTAL[4])
                T.px(img, gx - 1, y1 - 14, CRYSTAL[3])
                T.px(img, gx + 1, y1 - 14, CRYSTAL[3])
                T.px(img, gx, y1 - 13, CRYSTAL[2])
            crate(img, ax + 18, y1 - 21, 11, 9)
        lantern(img, ax + 14, y1 - 40, lit=True, seed=seed + i, glow_r=24)
        _ = rng
    return finish(img)


def treasury(w=80, h=96, seed=671):
    img, y0, y1 = shell(w, h, seed=seed)
    cornice(img, 2, y0 + 1, w - 4, style="rune", seed=seed, dull=False)
    aw, ah = 42, 46
    ax, ay = w // 2 - aw // 2, y1 - ah
    carve_arch(img, ax, ay, aw, ah, ring=4, seed=seed + 1)
    # round vault door
    vcx, vcy, vr = w // 2, y1 - 22, 17
    for yy in range(vcy - vr, vcy + vr + 1):
        dy = yy - vcy
        half = int(math.sqrt(max(0.0, vr * vr - dy * dy)))
        T.hline(img, vcx - half, vcx + half, yy, IRON[2])
        T.px(img, vcx - half, yy, IRON[0])
        T.px(img, vcx - half + 1, yy, IRON[4])
        T.px(img, vcx + half, yy, IRON[0])
    for rr in (vr - 3, vr - 8):
        for a in range(0, 360, 3):
            px_ = vcx + int(math.cos(math.radians(a)) * rr)
            py = vcy + int(math.sin(math.radians(a)) * rr)
            T.px(img, px_, py, GOLD[3] if (a // 3) % 2 else GOLD[1])
    for a in range(0, 360, 45):
        for r_ in range(4, vr - 3):
            T.px(img, vcx + int(math.cos(math.radians(a)) * r_),
                 vcy + int(math.sin(math.radians(a)) * r_), IRON[1])
    T.rect(img, vcx - 3, vcy - 3, 7, 7, GOLD[3])
    T.hline(img, vcx - 3, vcx + 3, vcy - 3, GOLD[4])
    T.hline(img, vcx - 3, vcx + 3, vcy + 3, GOLD[0])
    coin_heap(img, 6, y1 - 14, 18, 14, seed=seed + 2)
    coin_heap(img, w - 24, y1 - 12, 18, 12, seed=seed + 3)
    for k in range(3):                                        # ingots
        T.rect(img, 10 + k * 7, y1 - 20, 6, 4, GOLD[3])
        T.hline(img, 10 + k * 7, 15 + k * 7, y1 - 20, GOLD[4])
        T.hline(img, 10 + k * 7, 15 + k * 7, y1 - 17, GOLD[0])
    light_pool(img, w / 2.0, y1 - 16, 46, strength=0.42, color=(255, 208, 128))
    return finish(img)


def bathhouse(w=96, h=88, seed=681):
    img, y0, y1 = shell(w, h, seed=seed, rock_h=14)
    ny = cornice(img, 2, y0 + 1, w - 4, style="cable", seed=seed)
    arcade(img, 10, ny + 4, 3, 20, 26, 8, seed=seed + 1, ring=2, key=False)
    # sunken pool
    px0, pw = 10, w - 20
    T.rect(img, px0 - 3, y1 - 26, pw + 6, 4, PALE[3])
    T.hline(img, px0 - 3, px0 + pw + 2, y1 - 26, PALE[4])
    T.hline(img, px0 - 3, px0 + pw + 2, y1 - 23, PALE[0])
    water_basin(img, px0, y1 - 22, pw, 16, seed=seed + 2)
    ornament_band(img, px0, y1 - 30, pw, style="lozenge", h=5, seed=seed + 3)
    for sx in (4, w - 14):
        brazier(img, sx, y1 - 34, 10, 18, lit=True, seed=seed + sx, glow_r=26)
    # steam wisps (hard pixels only)
    rng = random.Random(seed + 4)
    for _ in range(16):
        sx = px0 + rng.randrange(pw)
        sy = y1 - 24 - rng.randrange(2, 9)
        T.px(img, sx, sy, PALE[4])
        if rng.random() < 0.5:
            T.px(img, sx + 1, sy - 1, PALE[3])
    light_pool(img, w / 2.0, y1 - 16, 46, strength=0.3, color=(190, 226, 240))
    return finish(img)


# ===========================================================================
# Registry / build
# ===========================================================================

REGISTRY = [
    # (filename stem, w, h, kind, role, builder)
    ("khaz_facade_a", 64, 96, "hall dwelling: arched door, lit windows",
     "facade", facade_a),
    ("khaz_facade_b", 64, 96, "hall dwelling: recessed porch and balcony",
     "facade", facade_b),
    ("khaz_facade_c", 72, 96, "hall dwelling: twin forge-lit windows",
     "facade", facade_c),
    ("khaz_facade_d", 72, 96, "hall dwelling: ancestor niche beside the door",
     "facade", facade_d),
    ("khaz_facade_e", 80, 96, "hall dwelling: two storeys, double door",
     "facade", facade_e),
    ("khaz_facade_f", 56, 96, "hall dwelling: narrow bay, tall light slit",
     "facade", facade_f),
    ("khaz_facade_g", 64, 96, "hall shopfront: counter under a stone canopy",
     "facade", facade_g),
    ("khaz_facade_h", 72, 96, "grand hall dwelling: columns and pediment",
     "facade", facade_h),

    ("khaz_pillar_a", 28, 96, "fluted floor-to-ceiling column", "column",
     pillar_a),
    ("khaz_pillar_b", 24, 96, "banded column with runic shaft", "column",
     pillar_b),
    ("khaz_pillar_c", 32, 96, "heavy column with fire bracket", "column",
     pillar_c),
    ("khaz_pillar_d", 26, 96, "ancestor pillar carved as a dwarf", "column",
     pillar_d),
    ("khaz_arch_a", 64, 96, "columned passage arch", "column", arch_a),
    ("khaz_arch_b", 80, 96, "great hall arch with braziers", "column", arch_b),
    ("khaz_buttress", 32, 96, "stepped wall buttress with bracket", "column",
     buttress),
    ("khaz_vault_rib", 64, 36, "ceiling vault rib springing across the hall",
     "column", vault_rib),
    ("khaz_brazier_great", 32, 80, "free-standing hall brazier column",
     "column", brazier_great),

    ("khaz_great_gate", 192, 160, "the mountain gate: colossi and iron doors",
     "landmark", great_gate),
    ("khaz_king_hall", 160, 128, "King Thorgrim's pillared audience hall",
     "landmark", king_hall),
    ("khaz_heartfurnace_cold", 144, 136, "the Heartfurnace, dead and grey",
     "landmark", heartfurnace_cold),
    ("khaz_heartfurnace_lit", 144, 136, "the Heartfurnace relit and roaring",
     "landmark", heartfurnace_lit),
    ("khaz_throne_dais", 96, 80, "stone throne on a stepped dais", "landmark",
     throne_dais),
    ("khaz_grand_stair", 128, 96, "grand balustraded stair to an arch",
     "landmark", grand_stair),

    ("khaz_forge_a", 80, 96, "smithy: hooded forge, anvil, tool rack", "forge",
     forge_a),
    ("khaz_forge_b", 80, 96, "armourer: breastplate stand and mail curtain",
     "forge", forge_b),
    ("khaz_forge_c", 80, 96, "weaponsmith: sword rack and grindstone", "forge",
     forge_c),
    ("khaz_forge_d", 80, 96, "master forge with twin fires and gold trim",
     "forge", forge_d),
    ("khaz_smelter", 88, 112, "smelter stack tapping molten metal", "forge",
     smelter),
    ("khaz_ore_store", 72, 80, "vaulted ore store with crates and heaps",
     "forge", ore_store),
    ("khaz_anvil_hall", 112, 96, "arcade of working anvils and forge mouths",
     "forge", anvil_hall),
    ("khaz_workshop_a", 72, 88, "toolwright's workshop bench", "forge",
     workshop_a),
    ("khaz_workshop_b", 72, 88, "gem cutter's workshop, crystal-lit", "forge",
     workshop_b),

    ("khaz_mine_head_a", 80, 88, "winding head: winch wheel over a portal",
     "mine", mine_head_a),
    ("khaz_mine_head_b", 80, 88, "warded mine portal behind an iron gate",
     "mine", mine_head_b),
    ("khaz_mine_head_c", 80, 88, "working shaft with ladder and ore chute",
     "mine", mine_head_c),
    ("khaz_tunnel_mouth_a", 64, 72, "timbered Deep Road tunnel with rails",
     "mine", tunnel_mouth_a),
    ("khaz_tunnel_mouth_b", 64, 72, "rune-warded tunnel with a lantern",
     "mine", tunnel_mouth_b),
    ("khaz_tunnel_mouth_c", 64, 72, "tunnel boarded shut against the deep",
     "mine", tunnel_mouth_c),
    ("khaz_support_frame", 48, 64, "timber pit-prop support frame", "mine",
     support_frame),
    ("khaz_ore_vein_wall", 64, 64, "rock face seamed with gold and crystal",
     "mine", ore_vein_wall),
    ("khaz_cave_in", 72, 64, "collapsed tunnel: rubble and snapped beams",
     "mine", cave_in),

    ("khaz_brewery", 88, 96, "brewery: copper kettle and barrel stack",
     "civic", brewery),
    ("khaz_meadhall", 112, 96, "mead hall spilling firelight from its arch",
     "civic", meadhall),
    ("khaz_barracks", 96, 96, "barracks behind a portcullis, shields and spears",
     "civic", barracks),
    ("khaz_shrine", 72, 96, "shrine of the Forge-Father: anvil altar",
     "civic", shrine),
    ("khaz_statue_hall", 96, 104, "hall of ancestors: three statue niches",
     "civic", statue_hall),
    ("khaz_library", 88, 96, "tablet library in crystal light", "civic",
     library),
    ("khaz_market_arcade", 128, 88, "market arcade of three awninged stalls",
     "civic", market_arcade),
    ("khaz_treasury", 80, 96, "treasury vault door with gold heaps", "civic",
     treasury),
    ("khaz_bathhouse", 96, 88, "carved bathhouse pool under arches", "civic",
     bathhouse),
]


def build_all(verbose=True):
    manifest = []
    for stem, w, h, kind, role, fn in REGISTRY:
        img = fn(w, h)
        name = stem + ".png"
        T.save(img, name, expect_size=(w, h))
        manifest.append({"file": name, "w": w, "h": h, "kind": kind,
                         "role": role})
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                        "manifest_khaz.json")
    with open(path, "w") as fh:
        json.dump(manifest, fh, indent=2)
        fh.write("\n")
    if verbose:
        print(f"wrote manifest_khaz.json ({len(manifest)} entries)")
    return manifest


if __name__ == "__main__":
    build_all()
