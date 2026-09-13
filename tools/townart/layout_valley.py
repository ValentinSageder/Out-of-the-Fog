#!/usr/bin/env python3
"""Respace the farmland towns for the taller buildings of the user's style.

The user's house is roughly twice as tall as the old town art, so in the old
layouts a building standing in front of another hides its door and most of its
facade. This tool moves buildings the minimum needed to keep every door and
most of every facade visible, and nothing else.

Geometry mirrors TownBuilder exactly: buildings and props anchor at their
bottom-centre, decor tiles are centred on their offset, wall runs expand into
segments every WALL_STEP px. Entry order is kept (town_manager persists
building damage by index). Towns are solved one after another; towns already
solved are fixed obstacles for the next, so neighbours never interpenetrate.
Region constraints come from scripts/farmlands.gd: roads, coast and cliffs.

    python3 tools/townart/layout_valley.py --dry-run OUTDIR --baseline REV [--manifest-dir DIR ...]
    python3 tools/townart/layout_valley.py --write --baseline REV [--manifest-dir DIR ...]
    python3 tools/townart/layout_valley.py --render-current OUTDIR [--manifest-dir DIR ...]

--baseline names the git revision whose layout offsets are the starting point,
so re-running after a write never compounds the spreading. Results are written
into the current registry by entry index, which is identical in both.
"""

from __future__ import annotations

import argparse
import json
import math
import os
import re
import subprocess

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
REGISTRY = os.path.join(ROOT, "scripts", "town", "town_registry.gd")
FARMLANDS = os.path.join(ROOT, "scripts", "farmlands.gd")
GENERATED = os.path.join(ROOT, "art", "Towns", "generated")
VALLEY = os.path.join(ROOT, "art", "Towns", "valley")

TOWN_IDS = ["halmstead", "muehlbach", "graufels", "eisenhort", "nebelhafen", "seewacht"]
# Big walled cities first so they keep their shape; villages adapt around them.
TOWN_ORDER = ["muehlbach", "eisenhort", "seewacht", "halmstead", "graufels", "nebelhafen"]
DEPTH_OPTIONS = (1.0, 1.25, 1.5)
CELL = 16
GAP = 8                     # clear walkway kept between footprints
WALL_STEP = 32.0
MAX_ITERS = 500
FACADE_MAX = 0.20           # share of a facade a building in front may cover
# Walls, towers and the gate stay put; the keep may move so it never blocks a road.
FIXED = {"fort_wall_h", "fort_wall_v", "fort_tower", "fort_gate"}
NO_DOOR = {"fort_wall_h", "fort_wall_v", "fort_tower", "well", "market_stall"}
# Door-less buildings whose front must still stay in view.
SHOWN_NO_DOOR = {"well", "market_stall"}
OVER_WATER = {"dock_house"}
# Harbour pieces belong to the fixed coastline and the region's dock corridors:
# they keep their baseline spot however the town is spread.
HARBOUR = {"decor_dock_planks", "decor_canal_edge", "boat_row", "boat_sail", "prop_mooring_pole", "prop_gondola"}
# Narrower spreads tried when walls would otherwise land on a road.
SX_STEP = 0.08
OBSTACLE_DECOR = {"decor_plaza_stone", "decor_field", "decor_field_young"}
MANIFESTS = ("manifest_valley_town.json", "manifest_valley_fort.json", "manifest_valley_special.json",
             "manifest_valley_props.json")
WEIGHTS = {"overlap": 5, "ground": 5, "door": 3, "decor": 2, "facade": 1}
PRIORITY = {"overlap": 0, "ground": 1, "door": 2, "decor": 3, "facade": 4}
DIRS = ((1, 0), (-1, 0), (0, -1), (0, 1), (1, -1), (-1, -1), (1, 1), (-1, 1))

NUM = r"(-?[\d.]+)"
ENTRY_RES = {
    "building": re.compile(r'\{"building": "(?P<id>\w+)", "offset": Vector2\(%s, %s\)\}' % (NUM, NUM)),
    "prop": re.compile(r'\{"prop": "(?P<id>\w+)", "offset": Vector2\(%s, %s\)\}' % (NUM, NUM)),
    "decor": re.compile(r'\{"decor": "(?P<id>\w+)", "offset": Vector2\(%s, %s\)'
                        r'(?:, "repeat": Vector2i\((\d+), (\d+)\))?\}' % (NUM, NUM)),
    "wall_run": re.compile(r'\{"wall_run": true, "from": Vector2\(%s, %s\), "to": Vector2\(%s, %s\)\}'
                           % (NUM, NUM, NUM, NUM)),
}
NPC_RE = re.compile(r'\{"kind": "(?P<kind>\w+)", "name": "(?P<name>[^"]*)", "offset": Vector2\(%s, %s\)'
                    % (NUM, NUM))


# ---------------------------------------------------------------------------
# Parsing
# ---------------------------------------------------------------------------

def matching(src, start, open_ch, close_ch):
    depth = 0
    for i in range(start, len(src)):
        if src[i] == open_ch:
            depth += 1
        elif src[i] == close_ch:
            depth -= 1
            if depth == 0:
                return i
    raise ValueError("unbalanced %s" % open_ch)


def defs_span(src, name):
    m = re.search(r"const %s := \{" % name, src)
    return m.end(), matching(src, m.end() - 1, "{", "}")


def parse_defs(src, name):
    start, end = defs_span(src, name)
    out = {}
    for e in re.finditer(r'"(\w+)": \{([^{}]*)\}', src[start:end]):
        f, d = e.group(2), {}
        sz = re.search(r'"size": Vector2\(%s, %s\)' % (NUM, NUM), f)
        if sz:
            d["size"] = (float(sz.group(1)), float(sz.group(2)))
        fp = re.search(r'"footprint": Rect2\(%s, %s, %s, %s\)' % (NUM, NUM, NUM, NUM), f)
        if fp:
            d["footprint"] = tuple(float(fp.group(i)) for i in range(1, 5))
        out[e.group(1)] = d
    return out


def parse_town(src, tid):
    m = re.search(r'\n\t"%s": \{' % tid, src)
    tend = matching(src, m.end() - 1, "{", "}")
    anchor = re.search(r'"anchor": Vector2\(%s, %s\)' % (NUM, NUM), src[m.end():tend])
    lay = src.index('"layout": [', m.end())
    lay_end = matching(src, lay + len('"layout": '), "[", "]")
    npc = src.index('"npcs": [', m.end())
    npc_end = matching(src, npc + len('"npcs": '), "[", "]")
    entries = []
    for kind, rx in ENTRY_RES.items():
        for e in rx.finditer(src, lay, lay_end):
            entries.append((e.start(), kind, e))
    entries.sort(key=lambda t: t[0])
    lines = [ln for ln in src[lay:lay_end].split("\n") if '"offset"' in ln or '"wall_run"' in ln]
    assert len(lines) == len(entries), f"{tid}: {len(lines)} layout lines, {len(entries)} parsed"
    npcs = list(NPC_RE.finditer(src, npc, npc_end))
    nlines = [ln for ln in src[npc:npc_end].split("\n") if '"offset"' in ln]
    assert len(nlines) == len(npcs), f"{tid}: {len(nlines)} npc lines, {len(npcs)} parsed"
    return {"id": tid, "anchor": (float(anchor.group(1)), float(anchor.group(2))),
            "entries": entries, "npcs": npcs}


def parse_region():
    s = open(FARMLANDS).read()
    names = ["X_MIN", "X_MAX", "Y_MIN", "Y_MAX", "NORTH_GATE_X_FROM", "NORTH_GATE_X_TO", "EAST_GATE_Y_FROM",
             "EAST_GATE_Y_TO", "NE_BLOB_X_FROM", "NE_ALCOVE_X_FROM", "NE_ALCOVE_X_TO", "NE_ALCOVE_Y_TOP",
             "COAST_BELT_X_FROM", "COAST_BELT_X_TO", "COAST_BELT_ROW"]
    c = {n: int(re.search(r"const %s := (-?\d+)" % n, s).group(1)) for n in names}
    wave = [int(v) for v in re.search(r"const COAST_WAVE := \[([^\]]*)\]", s).group(1).split(",")]
    start = s.index("const ROAD_ROUTES := [")
    end = matching(s, start + len("const ROAD_ROUTES := "), "[", "]")
    routes = [[(int(a), int(b)) for a, b in re.findall(r"Vector2i\((-?\d+), (-?\d+)\)", ln)]
              for ln in s[start:end].split("\n")]
    routes = [r for r in routes if r]

    def coast_row(x):
        if c["COAST_BELT_X_FROM"] <= x <= c["COAST_BELT_X_TO"]:
            return c["COAST_BELT_ROW"]
        return 62 + wave[(x >> 2) % len(wave)]

    land, dock, cliff, road = set(), set(), set(), set()
    for x in range(c["X_MIN"], c["X_MAX"] + 1):
        for y in range(c["Y_MIN"], min(coast_row(x), c["Y_MAX"] + 1)):
            land.add((x, y))
    for xs, ys in ((range(-25, -22), range(64, 67)), (range(-12, -10), range(64, 73))):
        for x in xs:
            for y in ys:
                land.add((x, y))
                dock.add((x, y))
    for x in range(c["X_MIN"], c["X_MAX"] + 1):
        if x < c["NORTH_GATE_X_FROM"] or x > c["NORTH_GATE_X_TO"]:
            for y in range(c["Y_MIN"], c["Y_MIN"] + 4):
                cliff.add((x, y))
    for x in range(c["X_MIN"], c["X_MIN"] + 3):
        for y in range(c["Y_MIN"], coast_row(x)):
            cliff.add((x, y))
    for x in range(c["X_MAX"] - 2, c["X_MAX"] + 1):
        for y in range(c["Y_MIN"], coast_row(x)):
            if not (c["EAST_GATE_Y_FROM"] <= y <= c["EAST_GATE_Y_TO"]):
                cliff.add((x, y))
    for x in range(c["NE_BLOB_X_FROM"], c["X_MAX"] + 1):
        bottom = -66 + math.floor((x - c["NE_BLOB_X_FROM"]) / 2.0)
        for y in range(c["Y_MIN"], bottom + 1):
            if not (c["NE_ALCOVE_X_FROM"] <= x <= c["NE_ALCOVE_X_TO"] and y >= c["NE_ALCOVE_Y_TOP"]):
                cliff.add((x, y))

    def stamp(cx, cy):
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                p = (cx + dx, cy + dy)
                if p in land and p not in cliff and p not in dock:
                    road.add(p)
    for route in routes:
        for (ax, ay), (bx, by) in zip(route, route[1:]):
            for x in range(min(ax, bx), max(ax, bx) + 1):
                stamp(x, ay)
            for y in range(min(ay, by), max(ay, by) + 1):
                stamp(bx, y)
            stamp(bx, by)
    return {"land": land, "cliff": cliff, "road": road, "dock": dock}


def load_manifests(paths):
    out = {}
    for p in paths:
        if p and os.path.exists(p):
            for e in json.load(open(p)):
                out[e["id"]] = e
    return out


# ---------------------------------------------------------------------------
# Geometry
# ---------------------------------------------------------------------------

def overlap(a, b):
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]


def inter_area(a, b):
    w = min(a[2], b[2]) - max(a[0], b[0])
    h = min(a[3], b[3]) - max(a[1], b[1])
    return w * h if w > 0 and h > 0 else 0.0


def grow(r, d):
    return (r[0] - d, r[1] - d, r[2] + d, r[3] + d)


def union(a, b):
    return (min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3]))


def shift(r, dx, dy):
    return (r[0] + dx, r[1] + dy, r[2] + dx, r[3] + dy)


def rect_union(rects):
    """[x, y, w, h] rectangles -> their bounding (x, y, w, h)."""
    x0, y0 = min(r[0] for r in rects), min(r[1] for r in rects)
    x1, y1 = max(r[0] + r[2] for r in rects), max(r[1] + r[3] for r in rects)
    return (float(x0), float(y0), float(x1 - x0), float(y1 - y0))


def geometry(bid, defs, manifest):
    if bid in manifest:
        e = manifest[bid]
        w, h, fp = float(e["w"]), float(e["h"]), tuple(float(v) for v in e["footprint"])
        if "footprints" in e:
            fp = rect_union(e["footprints"])
        door = None if bid in NO_DOOR else tuple(e.get("door", (0, 0)))
    else:
        d = defs.get(bid, {})
        w, h = d.get("size", (48.0, 48.0))
        fp = d.get("footprint") or (-w / 2 + 5, -min(26.0, h * 0.3), w - 10, min(26.0, h * 0.3))
        door = None if bid in NO_DOOR else (0.0, 0.0)
    return w, h, fp, door


class Building:
    def __init__(self, order, bid, x, y, geom, fixed, match=None):
        self.order, self.id, self.x, self.y = order, bid, x, y
        self.w, self.h, self.fp, self.door = geom
        self.fixed, self.match, self.attached = fixed, match, []

    def foot(self):
        fx, fy, fw, fh = self.fp
        return (self.x + fx, self.y + fy, self.x + fx + fw, self.y + fy + fh)

    def sprite(self):
        return (self.x - self.w / 2, self.y - self.h, self.x + self.w / 2, self.y)

    def door_rect(self):
        dx, dy = self.door
        return (self.x + dx - 13, self.y + dy - 36, self.x + dx + 13, self.y + dy + 4)

    def facade(self):
        f = self.foot()
        return (f[0], self.y - 0.45 * self.h, f[2], f[3])


def is_mover(o):
    return isinstance(o, Building) and not o.fixed


class Town:
    def __init__(self, parsed, ctx, sx, sy, externals=()):
        self.id, self.anchor, self.region = parsed["id"], parsed["anchor"], ctx["region"]
        self.sx, self.sy = sx, sy
        self.buildings, self.walls, self.props, self.decor, self.runs, self.npcs = [], [], [], [], [], []
        defs, manifest = ctx["defs"], ctx["manifest"]
        for order, (_, kind, e) in enumerate(parsed["entries"]):
            if kind == "building":
                bid = e.group("id")
                self.buildings.append(Building(order, bid, float(e.group(2)) * sx, float(e.group(3)) * sy,
                                               geometry(bid, defs, manifest), bid in FIXED, e))
            elif kind == "prop":
                pid = e.group("id")
                man = manifest.get(pid)
                w, h = (float(man["w"]), float(man["h"])) if man else ctx["pdefs"].get(pid, {}).get("size", (16.0, 16.0))
                bx, by = float(e.group(2)), float(e.group(3))
                kx, ky = (1.0, 1.0) if pid in HARBOUR else (sx, sy)
                self.props.append({"id": pid, "x": bx * kx, "y": by * ky, "bx": bx, "by": by,
                                   "w": w, "h": h, "match": e, "order": order})
            elif kind == "decor":
                did = e.group("id")
                w, h = ctx["ddefs"].get(did, {}).get("size", (32.0, 32.0))
                bx, by = float(e.group(2)), float(e.group(3))
                kx, ky = (1.0, 1.0) if did in HARBOUR else (sx, sy)
                self.decor.append({"id": did, "x": bx * kx, "y": by * ky, "bx": bx, "by": by,
                                   "w": w, "h": h, "rx": int(e.group(4) or 1), "ry": int(e.group(5) or 1),
                                   "match": e, "order": order})
            else:
                fr = (float(e.group(1)) * sx, float(e.group(2)) * sy)
                to = (float(e.group(3)) * sx, float(e.group(4)) * sy)
                self.runs.append({"from": fr, "to": to, "match": e, "order": order})
                self.walls.extend(self._expand(order, fr, to, defs, manifest))
        for index, e in enumerate(parsed["npcs"]):
            self.npcs.append({"name": e.group("name"), "x": float(e.group(3)) * sx,
                              "y": float(e.group(4)) * sy, "bx": float(e.group(3)), "by": float(e.group(4)),
                              "match": e, "index": index})
        self.externals = list(externals)
        for d in self.decor:
            if d["id"] not in HARBOUR:
                self._settle_decor(d)
        self.obstacles = [self.decor_rect(d) for d in self.decor if d["id"] in OBSTACLE_DECOR]
        self._ground_cache = {}
        self._attach()

    @staticmethod
    def _expand(order, fr, to, defs, manifest):
        dx, dy = to[0] - fr[0], to[1] - fr[1]
        length = math.hypot(dx, dy)
        bid = "fort_wall_h" if abs(dx) >= abs(dy) else "fort_wall_v"
        steps = max(1, int(math.floor(length / WALL_STEP + 0.5)))
        ux, uy = (dx / length, dy / length) if length else (1.0, 0.0)
        return [Building(order, bid, fr[0] + ux * WALL_STEP * i, fr[1] + uy * WALL_STEP * i,
                         geometry(bid, defs, manifest), True) for i in range(steps + 1)]

    @staticmethod
    def decor_rect(d):
        return (d["x"] - d["w"] / 2, d["y"] - d["h"] / 2,
                d["x"] - d["w"] / 2 + d["w"] * d["rx"], d["y"] - d["h"] / 2 + d["h"] * d["ry"])

    def _cells(self, rect):
        ax, ay = self.anchor
        return [(cx, cy) for cx in range(math.floor((ax + rect[0]) / CELL), math.floor((ax + rect[2] - 0.01) / CELL) + 1)
                for cy in range(math.floor((ay + rect[1]) / CELL), math.floor((ay + rect[3] - 0.01) / CELL) + 1)]

    def _off_ground(self, rect):
        R = self.region
        return sum(1 for c in self._cells(rect) if c not in R["land"] or c in R["cliff"])

    def _settle_decor(self, d):
        """Pull a ground tile back toward its baseline spot until it lies on open land
        (or as close to that as the baseline itself allows)."""
        x1, y1 = d["x"], d["y"]
        best = None
        for i in range(21):
            t = 1.0 - i / 20.0
            d["x"], d["y"] = d["bx"] + (x1 - d["bx"]) * t, d["by"] + (y1 - d["by"]) * t
            bad = self._off_ground(self.decor_rect(d))
            if best is None or bad < best[0]:
                best = (bad, d["x"], d["y"])
            if bad == 0:
                break
        d["x"], d["y"] = best[1], best[2]

    def road_hits(self):
        """Walls, towers and other fixed pieces (but not the gate) standing on a road."""
        R = self.region
        pieces = self.walls + [b for b in self.buildings if b.fixed and b.id != "fort_gate"]
        return sum(1 for b in pieces if any(c in R["road"] for c in self._cells(b.foot())))

    def _attach(self):
        movable = [b for b in self.buildings if not b.fixed]
        for item in [p for p in self.props if p["id"] not in HARBOUR] + self.npcs:
            best, bd = None, 37.0
            for b in movable:
                f = b.foot()
                d = math.hypot(max(f[0] - item["x"], 0, item["x"] - f[2]), max(f[1] - item["y"], 0, item["y"] - f[3]))
                if d < bd:
                    best, bd = b, d
            if best is not None:
                best.attached.append(item)

    def fixed_blocks(self):
        groups = {}
        for w in self.walls:
            g = groups.get(w.order)
            if g:
                g["foot"], g["sprite"] = union(g["foot"], w.foot()), union(g["sprite"], w.sprite())
                g["base_y"] = max(g["base_y"], w.y)
            else:
                groups[w.order] = {"key": ("run", w.order), "foot": w.foot(), "sprite": w.sprite(),
                                   "base_y": w.y, "door": None}
        return list(groups.values()) + self.externals

    def ground_bad(self, b):
        if b.fixed:
            return False
        key = (b.id, round(b.x, 1), round(b.y, 1))
        if key not in self._ground_cache:
            ax, ay = self.anchor
            f = b.foot()
            R = self.region
            bad = False
            for cx in range(math.floor((ax + f[0]) / CELL), math.floor((ax + f[2] - 0.01) / CELL) + 1):
                for cy in range(math.floor((ay + f[1]) / CELL), math.floor((ay + f[3] - 0.01) / CELL) + 1):
                    p = (cx, cy)
                    if p in R["cliff"] or p in R["road"] or (p not in R["land"] and b.id not in OVER_WATER):
                        bad = True
                        break
                if bad:
                    break
            self._ground_cache[key] = bad
        return self._ground_cache[key]

    def fronts(self):
        return [(f, f.sprite(), f.y) for f in self.buildings] + \
               [(blk, blk["sprite"], blk["base_y"]) for blk in self.fixed_blocks()]

    def violations(self):
        out = []
        blocks = self.fixed_blocks()
        bs = self.buildings
        for i, a in enumerate(bs):
            fa = grow(a.foot(), GAP / 2)
            for b in bs[i + 1:]:
                if not (a.fixed and b.fixed) and overlap(fa, grow(b.foot(), GAP / 2)):
                    out.append(("overlap", a, b))
            if a.fixed:
                continue
            for blk in blocks:
                if overlap(fa, grow(blk["foot"], GAP / 2)):
                    out.append(("overlap", a, blk))
            for ob in self.obstacles:
                if overlap(a.foot(), ob):
                    out.append(("decor", a, ob))
            if self.ground_bad(a):
                out.append(("ground", a, None))
        fronts = self.fronts()
        for b in bs:
            if b.door is None and (b.fixed or b.id not in SHOWN_NO_DOOR):
                continue
            dr, fr = (b.door_rect() if b.door is not None else None), b.facade()
            farea = max(1.0, (fr[2] - fr[0]) * (fr[3] - fr[1]))
            cover = 0.0
            for f, fs, fy in fronts:
                if f is b or fy <= b.y:
                    continue
                if dr is not None and overlap(fs, dr):
                    out.append(("door", f, b))
                cover += inter_area(fs, fr)
            if cover / farea > FACADE_MAX:
                out.append(("facade", b, cover / farea))
        for blk in self.externals:
            if blk["door"] is None:
                continue
            for f in bs:
                if not f.fixed and f.y > blk["base_y"] and overlap(f.sprite(), blk["door"]):
                    out.append(("door", f, blk))
        return out

    def score(self):
        return sum(WEIGHTS[v[0]] for v in self.violations())

    @staticmethod
    def move(b, dx, dy):
        b.x += dx
        b.y += dy
        for item in b.attached:
            item["x"] += dx
            item["y"] += dy

    def top_front(self, b):
        best, area = None, 0.0
        for f, fs, fy in self.fronts():
            if f is b or fy <= b.y:
                continue
            a = inter_area(fs, b.facade())
            if a > area:
                best, area = f, a
        return best

    def candidates(self, v):
        kind, out = v[0], []
        if kind in ("door", "facade"):
            if kind == "door":
                front, behind = v[1], v[2]
                target = behind.door_rect() if isinstance(behind, Building) else behind["door"]
            else:
                behind, front = v[1], self.top_front(v[1])
                if front is None:
                    return out
                target = behind.facade()
            fs = front.sprite() if isinstance(front, Building) else front["sprite"]
            full = []
            if is_mover(front):
                full += [(front, target[0] - fs[2] - 1, 0), (front, target[2] - fs[0] + 1, 0),
                         (front, 0, target[3] - fs[1] + 1)]
            if is_mover(behind):
                full += [(behind, fs[0] - target[2] - 1, 0), (behind, fs[2] - target[0] + 1, 0),
                         (behind, 0, fs[1] - target[3] - 1)]
            for m, dx, dy in full:
                out.append((m, dx, dy))
                if kind == "facade":
                    out += [(m, dx * 0.5, dy * 0.5), (m, dx * 0.75, dy * 0.75)]
        elif kind in ("overlap", "decor"):
            a, b = v[1], v[2]
            if isinstance(b, Building):
                pairs = [(m, (b if m is a else a).foot()) for m in (a, b) if is_mover(m)]
            elif isinstance(b, dict):
                pairs = [(a, b["foot"])] if is_mover(a) else []
            else:
                pairs = [(a, b)] if is_mover(a) else []
            for m, o in pairs:
                f = m.foot()
                out += [(m, o[0] - GAP - f[2], 0), (m, o[2] + GAP - f[0], 0),
                        (m, 0, o[1] - GAP - f[3]), (m, 0, o[3] + GAP - f[1])]
        elif kind == "ground":
            out = [(v[1], ux * r, uy * r) for r in range(16, 177, 16) for ux, uy in DIRS]
        return [(m, round(dx), round(dy)) for m, dx, dy in out]

    @staticmethod
    def vkey(v):
        def k(o):
            if isinstance(o, Building):
                return ("b", o.order, round(o.x), round(o.y))
            if isinstance(o, dict):
                return o["key"]
            return ("x", str(o))
        return (v[0], k(v[1]), k(v[2]) if v[0] != "facade" else None)

    def relax(self):
        stuck = set()
        iters = 0
        for iters in range(1, MAX_ITERS + 1):
            vs = [v for v in self.violations() if self.vkey(v) not in stuck]
            if not vs:
                break
            v = min(vs, key=lambda t: (PRIORITY[t[0]], t[1].y if isinstance(t[1], Building) else 0))
            base = self.score()
            chosen = None
            for m, dx, dy in sorted(self.candidates(v), key=lambda c: abs(c[1]) + 1.4 * abs(c[2])):
                if (dx == 0 and dy == 0) or abs(dx) + abs(dy) > 420:
                    continue
                self.move(m, dx, dy)
                s = self.score()
                self.move(m, -dx, -dy)
                if s < base:
                    chosen = (m, dx, dy)
                    break
            if chosen is None:
                chosen = self._spiral(v, base)
            if chosen is None:
                stuck.add(self.vkey(v))
            else:
                self.move(*chosen)
        self._free_points()
        self._ground_points()
        return iters

    def _movers(self, v):
        kind = v[0]
        if kind == "door":
            cands = [v[2], v[1]]
        elif kind == "facade":
            cands = [v[1], self.top_front(v[1])]
        elif kind in ("overlap", "decor"):
            cands = [v[1], v[2]]
        else:
            cands = [v[1]]
        return [m for m in cands if is_mover(m)]

    def _spiral(self, v, base):
        """Fallback when the direct moves all make things worse: search outward
        around each building involved for any spot that lowers the score."""
        for m in self._movers(v):
            for r in range(16, 257, 16):
                for ux, uy in DIRS:
                    dx, dy = ux * r, uy * r
                    self.move(m, dx, dy)
                    s = self.score()
                    self.move(m, -dx, -dy)
                    if s < base:
                        return (m, dx, dy)
        return None

    def mean_coverage(self):
        fronts = self.fronts()
        covs = []
        for b in self.buildings:
            if b.fixed or (b.door is None and b.id not in SHOWN_NO_DOOR):
                continue
            fr = b.facade()
            farea = max(1.0, (fr[2] - fr[0]) * (fr[3] - fr[1]))
            cover = sum(inter_area(fs, fr) for f, fs, fy in fronts if f is not b and fy > b.y)
            covs.append(min(1.0, cover / farea))
        return sum(covs) / len(covs) if covs else 0.0

    def _free_points(self):
        foots = [grow(b.foot(), 3) for b in self.buildings] + [grow(blk["foot"], 3) for blk in self.fixed_blocks()]
        for item in self.props + self.npcs:
            for _ in range(8):
                hit = next((f for f in foots if f[0] <= item["x"] <= f[2] and f[1] <= item["y"] <= f[3]), None)
                if hit is None:
                    break
                item["y"] = hit[3] + 8

    def _ground_points(self):
        """Props and villagers that ended up in the water or on a cliff walk back
        toward their baseline spot, else to the nearest open land."""
        R = self.region
        foots = [grow(b.foot(), 3) for b in self.buildings] + [grow(blk["foot"], 3) for blk in self.fixed_blocks()]
        ax, ay = self.anchor

        def ok(x, y):
            c = (math.floor((ax + x) / CELL), math.floor((ay + y - 1) / CELL))
            return c in R["land"] and c not in R["cliff"] and \
                not any(f[0] <= x <= f[2] and f[1] <= y <= f[3] for f in foots)

        for item in [p for p in self.props if p["id"] not in HARBOUR] + self.npcs:
            if ok(item["x"], item["y"]):
                continue
            x0, y0 = item["x"], item["y"]
            spots = [(item["bx"] + (x0 - item["bx"]) * (1 - i / 20), item["by"] + (y0 - item["by"]) * (1 - i / 20))
                     for i in range(1, 21)]
            spots += [(x0 + ux * r, y0 + uy * r) for r in range(8, 129, 8) for ux, uy in DIRS]
            item["x"], item["y"] = next((sp for sp in spots if ok(*sp)), (x0, y0))

    def off_ground_points(self):
        R = self.region
        ax, ay = self.anchor
        return [item.get("name", item.get("id")) for item in [p for p in self.props if p["id"] not in HARBOUR] + self.npcs
                if (c := (math.floor((ax + item["x"]) / CELL), math.floor((ay + item["y"] - 1) / CELL))) not in R["land"]
                or c in R["cliff"]]

    def stats(self):
        c = {k: 0 for k in WEIGHTS}
        for v in self.violations():
            c[v[0]] += 1
        foots = [b.foot() for b in self.buildings]
        c["npc_in_wall"] = sum(1 for n in self.npcs
                               if any(f[0] <= n["x"] <= f[2] and f[1] <= n["y"] <= f[3] for f in foots))
        return c

    def extent(self):
        rects = [b.sprite() for b in self.buildings + self.walls]
        rects += [(p["x"] - p["w"] / 2, p["y"] - p["h"], p["x"] + p["w"] / 2, p["y"]) for p in self.props]
        ax, ay = self.anchor
        return (ax + min(r[0] for r in rects), ay + min(r[1] for r in rects),
                ax + max(r[2] for r in rects), ay + max(r[3] for r in rects))

    def global_blocks(self):
        ax, ay = self.anchor
        out = []
        for i, b in enumerate(self.buildings + self.walls):
            out.append({"key": ("ext", self.id, i), "foot": shift(b.foot(), ax, ay),
                        "sprite": shift(b.sprite(), ax, ay), "base_y": b.y + ay,
                        "door": shift(b.door_rect(), ax, ay) if b.door is not None else None})
        return out


def to_local(blocks, anchor):
    ax, ay = anchor
    return [{"key": b["key"], "foot": shift(b["foot"], -ax, -ay), "sprite": shift(b["sprite"], -ax, -ay),
             "base_y": b["base_y"] - ay, "door": shift(b["door"], -ax, -ay) if b["door"] else None}
            for b in blocks]


def width_ratio(parsed, ctx):
    rs = [ctx["manifest"][e.group("id")]["w"] / ctx["defs"][e.group("id")]["size"][0]
          for _, kind, e in parsed["entries"]
          if kind == "building" and e.group("id") in ctx["manifest"] and e.group("id") in ctx["defs"]]
    return sum(rs) / len(rs) if rs else 1.0


def solve(src, ctx, log=print):
    parsed = {tid: parse_town(src, tid) for tid in TOWN_IDS}
    externals, results = [], {}
    for tid in TOWN_ORDER:
        p = parsed[tid]
        wr = width_ratio(p, ctx)
        local = to_local(externals, p["anchor"])
        base_hits = Town(p, ctx, 1.0, 1.0, local).road_hits()
        sx_options = [wr - SX_STEP * k for k in range(int((wr - 1.0) / SX_STEP) + 1)] + [1.0]
        log(f"\n== {tid}: width ratio {wr:.2f}; walls/towers on roads at baseline: {base_hits}")
        best = None
        for sx in sx_options:
            for sy in DEPTH_OPTIONS:
                t = Town(p, ctx, sx, sy, local)
                # A wall or tower on a road counts like an overlap; hits the baseline
                # already had weigh the same in every option.
                hits = t.road_hits()
                if best is not None and hits > best[0][0]:
                    continue
                iters = t.relax()
                st = t.stats()
                e = t.extent()
                cov = t.mean_coverage()
                # Among equally clean options keep the most room (the art grew in both
                # directions); coverage only matters in whole 10% steps.
                rank = (hits + st["overlap"] + st["ground"], st["door"], st["facade"] + st["decor"],
                        len(t.off_ground_points()), int(cov * 10), -(sx * sy), (e[2] - e[0]) * (e[3] - e[1]))
                log(f"   sx={sx:.2f} sy={sy:<4} iters={iters:3d} road hits {hits} {st} "
                    f"off-ground {len(t.off_ground_points())} facade cover {cov:.0%} extent {e[2] - e[0]:.0f}x{e[3] - e[1]:.0f}")
                if best is None or rank < best[0]:
                    best = (rank, (sx, sy), t)
        results[tid] = best[2]
        externals += best[2].global_blocks()
        log(f"   chosen sx={best[1][0]:.2f} sy={best[1][1]}")
    return parsed, results


# ---------------------------------------------------------------------------
# Writing
# ---------------------------------------------------------------------------

def fmt(v):
    return str(int(round(v)))


def write_registry(src, results, manifest):
    """Write solved offsets into `src` (the current registry) by entry index,
    and point every manifest building's definition at its new art."""
    reps = []
    for tid, t in results.items():
        cur = parse_town(src, tid)

        def entry(order, kind, ident=None):
            _, k, e = cur["entries"][order]
            assert k == kind, f"{tid}#{order}: {k} != {kind}"
            assert ident is None or e.group("id") == ident, f"{tid}#{order}: {e.group('id')} != {ident}"
            return e

        for b in t.buildings:
            e = entry(b.order, "building", b.id)
            reps.append((e.start(), e.end(), '{"building": "%s", "offset": Vector2(%s, %s)}' % (b.id, fmt(b.x), fmt(b.y))))
        for p in t.props:
            e = entry(p["order"], "prop", p["id"])
            reps.append((e.start(), e.end(), '{"prop": "%s", "offset": Vector2(%s, %s)}' % (p["id"], fmt(p["x"]), fmt(p["y"]))))
        for d in t.decor:
            e = entry(d["order"], "decor", d["id"])
            rep = ', "repeat": Vector2i(%d, %d)' % (d["rx"], d["ry"]) if e.group(4) else ""
            reps.append((e.start(), e.end(),
                         '{"decor": "%s", "offset": Vector2(%s, %s)%s}' % (d["id"], fmt(d["x"]), fmt(d["y"]), rep)))
        for r in t.runs:
            e = entry(r["order"], "wall_run")
            reps.append((e.start(), e.end(), '{"wall_run": true, "from": Vector2(%s, %s), "to": Vector2(%s, %s)}'
                         % (fmt(r["from"][0]), fmt(r["from"][1]), fmt(r["to"][0]), fmt(r["to"][1]))))
        for n in t.npcs:
            e = cur["npcs"][n["index"]]
            assert e.group("name") == n["name"], f"{tid} npc {n['index']}: {e.group('name')} != {n['name']}"
            new = re.sub(r'"offset": Vector2\([^)]*\)', '"offset": Vector2(%s, %s)' % (fmt(n["x"]), fmt(n["y"])),
                         e.group(0))
            reps.append((e.start(), e.end(), new))
    rewire_defs(src, reps, "BUILDING_DEFS", manifest, ("building",))
    rewire_defs(src, reps, "PROP_DEFS", manifest, ("prop",))
    rewire_defs(src, reps, "DECOR_DEFS", manifest, ("decor",))
    reps.sort(key=lambda r: r[0], reverse=True)
    for (s0, e0, _), (s1, e1, _) in zip(reps[1:], reps):
        assert e0 <= s1, "overlapping replacements"
    out = src
    for s, e, text in reps:
        out = out[:s] + text + out[e:]
    if "const VALLEY_DIR" not in out:
        m = re.search(r'const ART_DIR := "[^"]*"\n', out)
        out = out[:m.end()] + 'const VALLEY_DIR := "res://art/Towns/valley/"\n' + out[m.end():]
    return out


def rewire_defs(src, reps, table, manifest, kinds):
    """Point every `table` entry that has new art at VALLEY_DIR, with the
    manifest's size, footprint, window states and (windmill) blades + hub."""
    start, end = defs_span(src, table)
    for e in re.finditer(r'"(\w+)": \{([^{}]*)\}', src[start:end]):
        did, body = e.group(1), e.group(2)
        man = manifest.get(did)
        if man is None or man.get("kind", "building") not in kinds:
            continue
        body = re.sub(r'"texture": [^,]+', '"texture": VALLEY_DIR + "%s.png"' % did, body)
        if '"burnt"' in body:
            body = re.sub(r'"burnt": [^,]+', '"burnt": VALLEY_DIR + "%s_burnt.png"' % did, body)
        if table == "DECOR_DEFS":
            old = re.search(r'"size": Vector2\(%s, %s\)' % (NUM, NUM), body)
            assert (float(old.group(1)), float(old.group(2))) == (man["w"], man["h"]), f"{did}: decor size changed"
        body = re.sub(r'"size": Vector2\([^)]*\)', '"size": Vector2(%d, %d)' % (man["w"], man["h"]), body)
        items = {}
        if "footprints" in man:
            # Solid parts with a passable gap between them; "footprint" is their overall base.
            items["footprint"] = "Rect2(%d, %d, %d, %d)" % tuple(int(round(v)) for v in rect_union(man["footprints"]))
            items["footprints"] = "[%s]" % ", ".join("Rect2(%d, %d, %d, %d)" % tuple(int(round(v)) for v in r)
                                                    for r in man["footprints"])
        elif "footprint" in man:
            items["footprint"] = "Rect2(%d, %d, %d, %d)" % tuple(int(round(v)) for v in man["footprint"])
        if man.get("states"):
            items["states"] = "true"
        if "hub" in man:
            # Odd-sized sails centre on a half pixel; keep the exact value.
            items["hub"] = "Vector2(%s, %s)" % tuple("%g" % float(v) for v in man["hub"])
            for key, name in (("blades", "_blades.png"), ("blades_burnt", "_blades_burnt.png")):
                if os.path.exists(os.path.join(VALLEY, did + name)):
                    items[key] = 'VALLEY_DIR + "%s%s"' % (did, name)
        for key, value in items.items():
            pat = r'"%s": (?:VALLEY_DIR \+ "[^"]*"|Rect2\([^)]*\)|Vector2\([^)]*\)|true|false|\[[^\]]*\])' % key
            item = '"%s": %s' % (key, value)
            body = re.sub(pat, item, body) if re.search(pat, body) else body + ", " + item
        reps.append((start + e.start(2), start + e.end(2), body))


# ---------------------------------------------------------------------------
# Rendering
# ---------------------------------------------------------------------------

_img_cache = {}


def sprite_img(name, new, extra_dirs=()):
    key = (name, new)
    if key not in _img_cache:
        paths = ([os.path.join(VALLEY, name + ".png")] + [os.path.join(d, name + ".png") for d in extra_dirs]
                 if new else []) + [os.path.join(GENERATED, name + ".png")]
        _img_cache[key] = next((Image.open(p).convert("RGBA") for p in paths if os.path.exists(p)), None)
    return _img_cache[key]


def cell_colour(R, p):
    if p in R["cliff"]:
        return (88, 84, 80, 255)
    if p in R["road"]:
        return (150, 118, 80, 255)
    if p not in R["land"]:
        return (44, 88, 132, 255)
    return None


def render(town, new_art, extra_dirs, marks=True):
    ext = town.extent()
    ax, ay = town.anchor
    pad = 60
    x0, y0 = ext[0] - pad, ext[1] - pad
    W, H = int(ext[2] - ext[0] + 2 * pad), int(ext[3] - ext[1] + 2 * pad)
    img = Image.new("RGBA", (W, H), (64, 77, 38, 255))
    d = ImageDraw.Draw(img)
    for cx in range(math.floor(x0 / CELL), math.floor((x0 + W) / CELL) + 1):
        for cy in range(math.floor(y0 / CELL), math.floor((y0 + H) / CELL) + 1):
            col = cell_colour(town.region, (cx, cy))
            if col:
                d.rectangle([cx * CELL - x0, cy * CELL - y0, cx * CELL - x0 + CELL - 1, cy * CELL - y0 + CELL - 1], fill=col)
    for dec in town.decor:
        im = sprite_img(dec["id"], False)
        if im is not None:
            for ix in range(dec["rx"]):
                for iy in range(dec["ry"]):
                    img.alpha_composite(im, (int(ax + dec["x"] + ix * dec["w"] - im.width / 2 - x0),
                                             int(ay + dec["y"] + iy * dec["h"] - im.height / 2 - y0)))
    draws = [(b.y, b.id, b.x) for b in town.buildings + town.walls] + [(p["y"], p["id"], p["x"]) for p in town.props]
    for y, name, x in sorted(draws, key=lambda t: t[0]):
        im = sprite_img(name, new_art, extra_dirs)
        if im is not None:
            img.alpha_composite(im, (int(ax + x - im.width / 2 - x0), int(ay + y - im.height - y0)))
    for n in town.npcs:
        px, py = ax + n["x"] - x0, ay + n["y"] - y0
        d.rectangle([px - 2, py - 2, px + 2, py + 2], fill=(255, 255, 255, 255), outline=(0, 0, 0, 255))
    if marks:
        for v in town.violations():
            if v[0] == "door" and isinstance(v[2], Building):
                r, col = v[2].door_rect(), (255, 40, 40, 255)
            elif v[0] in ("overlap", "ground"):
                r, col = v[1].foot(), (255, 0, 255, 255)
            elif v[0] == "facade":
                r, col = v[1].facade(), (255, 200, 0, 255)
            else:
                continue
            d.rectangle([ax + r[0] - x0, ay + r[1] - y0, ax + r[2] - x0, ay + r[3] - y0], outline=col, width=2)
    return img


def render_overview(results, region, scale=4):
    towns = list(results.values())
    exts = [t.extent() for t in towns]
    x0, y0 = min(e[0] for e in exts) - 200, min(e[1] for e in exts) - 200
    x1, y1 = max(e[2] for e in exts) + 200, max(e[3] for e in exts) + 200
    W, H = int((x1 - x0) / scale), int((y1 - y0) / scale)
    img = Image.new("RGBA", (W, H), (64, 77, 38, 255))
    d = ImageDraw.Draw(img)
    for cx in range(math.floor(x0 / CELL), math.floor(x1 / CELL) + 1):
        for cy in range(math.floor(y0 / CELL), math.floor(y1 / CELL) + 1):
            col = cell_colour(region, (cx, cy))
            if col:
                d.rectangle([(cx * CELL - x0) / scale, (cy * CELL - y0) / scale,
                             (cx * CELL - x0 + CELL) / scale, (cy * CELL - y0 + CELL) / scale], fill=col)
    palette = [(230, 80, 80), (80, 200, 230), (240, 210, 80), (170, 110, 230), (120, 230, 120), (240, 150, 60)]
    for t, col in zip(towns, palette):
        ax, ay = t.anchor
        for b in t.buildings + t.walls:
            s, f = b.sprite(), b.foot()
            d.rectangle([(ax + s[0] - x0) / scale, (ay + s[1] - y0) / scale, (ax + s[2] - x0) / scale,
                         (ay + s[3] - y0) / scale], outline=col + (160,))
            d.rectangle([(ax + f[0] - x0) / scale, (ay + f[1] - y0) / scale, (ax + f[2] - x0) / scale,
                         (ay + f[3] - y0) / scale], fill=col + (255,))
        e = t.extent()
        d.text(((e[0] - x0) / scale, (e[1] - y0) / scale - 12), t.id, fill=col + (255,))
    return img


# ---------------------------------------------------------------------------
# Driver
# ---------------------------------------------------------------------------

def git_show(rev):
    return subprocess.run(["git", "show", "%s:scripts/town/town_registry.gd" % rev], cwd=ROOT,
                          capture_output=True, text=True, check=True).stdout


def make_ctx(src, manifest_dirs):
    paths = [os.path.join(d, n) for d in [HERE] + list(manifest_dirs) for n in MANIFESTS]
    return {"defs": parse_defs(src, "BUILDING_DEFS"), "pdefs": parse_defs(src, "PROP_DEFS"),
            "ddefs": parse_defs(src, "DECOR_DEFS"), "manifest": load_manifests(paths), "region": parse_region()}


def cross_town_hits(results):
    items = list(results.items())
    hits = []
    for i, (a, ta) in enumerate(items):
        for b, tb in items[i + 1:]:
            fa = [x["foot"] for x in ta.global_blocks()]
            fb = [x["foot"] for x in tb.global_blocks()]
            n = sum(1 for p in fa for q in fb if overlap(p, q))
            if n:
                hits.append((a, b, n))
    return hits


def main():
    ap = argparse.ArgumentParser()
    mode = ap.add_mutually_exclusive_group(required=True)
    mode.add_argument("--dry-run", metavar="OUTDIR")
    mode.add_argument("--write", action="store_true")
    mode.add_argument("--render-current", metavar="OUTDIR")
    ap.add_argument("--baseline", help="git revision whose layout offsets are the starting point")
    ap.add_argument("--manifest-dir", action="append", default=[])
    args = ap.parse_args()
    current = open(REGISTRY).read()

    if args.render_current:
        ctx = make_ctx(current, args.manifest_dir)
        results = {tid: Town(parse_town(current, tid), ctx, 1.0, 1.0) for tid in TOWN_IDS}
        os.makedirs(args.render_current, exist_ok=True)
        for tid, t in results.items():
            print(f"{tid:11s} {t.stats()}  facade cover {t.mean_coverage():.0%}")
            render(t, True, args.manifest_dir).convert("RGB").save(
                os.path.join(args.render_current, f"current_{tid}.png"))
        render_overview(results, ctx["region"]).convert("RGB").save(
            os.path.join(args.render_current, "current_overview.png"))
        print("cross-town footprint collisions:", cross_town_hits(results) or "none")
        return

    if not args.baseline:
        ap.error("--dry-run and --write need --baseline REV")
    base = git_show(args.baseline)
    ctx = make_ctx(base, args.manifest_dir)
    print(f"baseline {args.baseline}; manifest ids: {len(ctx['manifest'])}; road cells: {len(ctx['region']['road'])}")
    _, results = solve(base, ctx)
    if args.write:
        out = write_registry(current, results, ctx["manifest"])
        with open(REGISTRY, "w") as fh:
            fh.write(out)
        for tid in TOWN_IDS:
            parse_town(out, tid)
        print("registry rewritten")
        return
    os.makedirs(args.dry_run, exist_ok=True)
    for tid, t in results.items():
        render(t, True, args.manifest_dir).convert("RGB").save(os.path.join(args.dry_run, f"layout_{tid}_after.png"))
    render_overview(results, ctx["region"]).convert("RGB").save(os.path.join(args.dry_run, "layout_overview.png"))
    print("\ncross-town footprint collisions:", cross_town_hits(results) or "none")
    json.dump({tid: {"sx": round(t.sx, 2), "sy": t.sy, "stats": t.stats(), "cover": round(t.mean_coverage(), 4),
                     "road_hits": t.road_hits(), "off_ground": t.off_ground_points(),
                     "offsets": [[b.order, round(b.x), round(b.y)] for b in t.buildings]}
               for tid, t in results.items()},
              open(os.path.join(args.dry_run, "layout_summary.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
