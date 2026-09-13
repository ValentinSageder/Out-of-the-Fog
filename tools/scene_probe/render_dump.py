"""Composite a scene_sprite_dump.gd JSON dump back into a PNG.

Usage:
    python3 tools/scene_probe/render_dump.py DUMP.json OUT.png [--crop X0 Y0 X1 Y1] [--scale S]
        [--skip REGEX] [--bg R G B]

Draw order follows Godot's 2D rules closely enough for art review: z index,
then y-sort group (in tree order), then global y inside a group, then tree order.
TileMapLayers draw as one item, or per cell when the layer is y-sorted.
"""

import argparse
import json
import math
import os
import re

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FLIP_H, FLIP_V, TRANSPOSE = 1 << 12, 1 << 13, 1 << 14

_cache = {}


def texture(path):
    if path not in _cache:
        fs = os.path.join(ROOT, path[len("res://"):]) if path.startswith("res://") else path
        _cache[path] = Image.open(fs).convert("RGBA") if path and os.path.exists(fs) else None
    return _cache[path]


def modulated(img, mod):
    r, g, b, a = mod
    if (r, g, b, a) == (1, 1, 1, 1):
        return img
    bands = img.split()
    out = [band.point(lambda v, f=f: int(round(min(255, v * f)))) for band, f in zip(bands, (r, g, b, a))]
    return Image.merge("RGBA", out)


def paste(canvas, img, xform, local_x, local_y, crop, scale):
    """Draw img whose top-left sits at (local_x, local_y) in the item's local space."""
    a, b, c, d, ox, oy = xform
    x0, y0 = crop[0], crop[1]
    if abs(b) < 1e-6 and abs(c) < 1e-6 and a > 0 and d > 0:
        w, h = img.size
        dw, dh = max(1, int(round(w * a * scale))), max(1, int(round(h * d * scale)))
        if (dw, dh) != (w, h):
            img = img.resize((dw, dh), Image.NEAREST)
        px = int(math.floor((ox + local_x * a - x0) * scale + 0.5))
        py = int(math.floor((oy + local_y * d - y0) * scale + 0.5))
        _clipped(canvas, img, px, py)
        return
    # General affine: local (u, v) -> world (a*u + c*v + ox, b*u + d*v + oy).
    w, h = img.size
    corners = [(local_x + u * w, local_y + v * h) for u in (0, 1) for v in (0, 1)]
    world = [((a * u + c * v + ox - x0) * scale, (b * u + d * v + oy - y0) * scale) for u, v in corners]
    minx, miny = math.floor(min(p[0] for p in world)), math.floor(min(p[1] for p in world))
    maxx, maxy = math.ceil(max(p[0] for p in world)), math.ceil(max(p[1] for p in world))
    det = a * d - b * c
    if abs(det) < 1e-9:
        return
    ia, ib, ic, id_ = d / det, -b / det, -c / det, a / det
    # canvas pixel (X, Y) -> world ((X + minx)/scale + x0, ...) -> local -> image pixel.
    s = 1.0 / scale
    tx = (minx * s + x0) - ox
    ty = (miny * s + y0) - oy
    coeffs = (ia * s, ic * s, ia * tx + ic * ty - local_x, ib * s, id_ * s, ib * tx + id_ * ty - local_y)
    out = img.transform((maxx - minx, maxy - miny), Image.AFFINE, coeffs, resample=Image.NEAREST)
    _clipped(canvas, out, minx, miny)


def _clipped(canvas, img, px, py):
    cw, ch = canvas.size
    left, top = max(0, -px), max(0, -py)
    right, bottom = min(img.width, cw - px), min(img.height, ch - py)
    if right <= left or bottom <= top:
        return
    canvas.alpha_composite(img.crop((left, top, right, bottom)), (px + left, py + top))


def frame_image(path, src, flip_h=False, flip_v=False, transpose=False):
    tex = texture(path)
    if tex is None:
        return None
    x, y, w, h = (int(round(v)) for v in src)
    img = tex.crop((x, y, x + w, y + h))
    if transpose:
        img = img.transpose(Image.TRANSPOSE)
    if flip_h:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    if flip_v:
        img = img.transpose(Image.FLIP_TOP_BOTTOM)
    return img


def draw_list(items, skip):
    """Flatten the dump into (sort_key, draw) pairs."""
    out = []
    for it in items:
        if skip and skip.search(it["name"]):
            continue
        group = it["root"] if it["root"] != -1 else it["order"]
        if it["kind"] == "sprite":
            out.append(((it["z"], group, it["key_y"] if it["root"] != -1 else 0.0, it["order"], 0), it, None))
        elif it["y_sort"]:
            for n, cell in enumerate(it["cells"]):
                wy = it["xform"][5] + cell[8]
                out.append(((it["z"], it["group_for_cells"], wy, it["order"], n), it, cell))
        else:
            out.append(((it["z"], group, it["key_y"] if it["root"] != -1 else 0.0, it["order"], 0), it, "all"))
    out.sort(key=lambda t: t[0])
    return out


def bounds(items):
    xs, ys = [], []
    for it in items:
        a, b, c, d, ox, oy = it["xform"]
        if it["kind"] == "sprite":
            x, y, w, h = it["rect"]
            pts = [(x, y), (x + w, y + h)]
        else:
            pts = [(cell[0], cell[1]) for cell in it["cells"][:1] + it["cells"][-1:]]
            if it["cells"]:
                pts += [(min(c[0] for c in it["cells"]), min(c[1] for c in it["cells"])),
                        (max(c[0] + c[5] for c in it["cells"]), max(c[1] + c[6] for c in it["cells"]))]
        for u, v in pts:
            xs.append(a * u + c * v + ox)
            ys.append(b * u + d * v + oy)
    return min(xs), min(ys), max(xs), max(ys)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dump")
    ap.add_argument("out")
    ap.add_argument("--crop", nargs=4, type=float)
    ap.add_argument("--scale", type=float, default=1.0)
    ap.add_argument("--skip", help="regex of node names to leave out")
    ap.add_argument("--bg", nargs=3, type=int, default=(20, 20, 24))
    args = ap.parse_args()
    items = json.load(open(args.dump))["items"]
    crop = args.crop or bounds(items)
    size = (int(math.ceil((crop[2] - crop[0]) * args.scale)), int(math.ceil((crop[3] - crop[1]) * args.scale)))
    canvas = Image.new("RGBA", size, tuple(args.bg) + (255,))
    skip = re.compile(args.skip) if args.skip else None
    missing = set()
    for _, it, cell in draw_list(items, skip):
        if it["kind"] == "sprite":
            img = frame_image(it["path"], it["src"], *it["flip"])
            if img is None:
                missing.add(it["path"])
                continue
            x, y, w, h = it["rect"]
            if img.size != (int(round(w)), int(round(h))):
                img = img.resize((max(1, int(round(w))), max(1, int(round(h)))), Image.NEAREST)
            paste(canvas, modulated(img, it["mod"]), it["xform"], x, y, crop, args.scale)
            continue
        cells = it["cells"] if cell == "all" else [cell]
        for cx, cy, pi, rx, ry, rw, rh, flags, _ in cells:
            path = it["paths"][pi]
            img = frame_image(path, (rx, ry, rw, rh), bool(flags & (FLIP_H | 1)), bool(flags & (FLIP_V | 2)),
                              bool(flags & TRANSPOSE))
            if img is None:
                missing.add(path)
                continue
            paste(canvas, modulated(img, it["mod"]), it["xform"], cx, cy, crop, args.scale)
    canvas.convert("RGB").save(args.out)
    print(f"{args.out}: {size[0]}x{size[1]} world crop {[round(v) for v in crop]}"
          + (f"; missing textures: {sorted(missing)}" if missing else ""))


if __name__ == "__main__":
    main()
