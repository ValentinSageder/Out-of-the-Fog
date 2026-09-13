"""Village and city buildings in the user's "forgotten Valley" style.

Every house-type building of the farmland towns is built from valleystyle's
reproduction of the user's house, varied by facade material, roof and wall
palette, window count, storeys and a shop sign. Bespoke structures without the
house form (chapel, windmill, lighthouse, towers, fortifications, well, stall,
mine, temple, bathhouse) are generated separately.

Each building is written in all eight window x door states plus a burnt
variant to art/Towns/valley/<id><suffix>.png, and described in
manifest_valley_town.json (size, collision footprint, door point).

    python3 tools/townart/gen_valley_town.py --preview DIR   # sheets only
    python3 tools/townart/gen_valley_town.py                 # write art + manifest
"""

from __future__ import annotations

import argparse
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw  # noqa: E402

import valleystyle as V  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.abspath(os.path.join(HERE, "..", "..", "art", "Towns", "valley"))
MANIFEST = os.path.join(HERE, "manifest_valley_town.json")

R = V.ROOFS
# fw/fh: stone-facade width and height in px. Two windows plus the door need
# fw >= 71; a sign over the door needs fh >= 53.
BUILDINGS = {
    # village
    "house_wood_a":   dict(fw=71, fh=59, seed=11),
    "house_wood_b":   dict(fw=71, fh=59, seed=12, palette=R["slate"], walls="sand", chimney=False),
    "house_wood_c":   dict(fw=71, fh=69, seed=13, facade="plaster", palette=R["moss"]),
    "house_stone_a":  dict(fw=87, fh=59, seed=14, palette=R["brown"], walls="lime"),
    "cottage_thatch": dict(fw=71, fh=49, seed=15, facade="planks", palette=R["brown"]),
    "fishmonger":     dict(fw=71, fh=59, seed=16, palette=R["slate"], walls="lime", sign="fish",
                           awning="left", chimney=False),
    "storehouse":     dict(fw=87, fh=49, seed=17, facade="planks", door="double", windows=0, chimney=False),
    "farmhouse":      dict(fw=101, fh=59, seed=18, facade="plaster", palette=R["moss"]),
    "smithy":         dict(fw=87, fh=59, seed=19, palette=R["slate"], sign="anvil"),
    "barn":           dict(fw=117, fh=59, seed=40, facade="planks", door="double", door_size=(34, 38),
                           windows=0, loft=True, chimney=False, palette=R["brown"]),
    "dock_house":     dict(fw=71, fh=49, seed=41, facade="planks", posts=12, chimney=False, palette=R["slate"]),
    # city
    "tavern":         dict(fw=101, fh=89, seed=21, upper_windows=1, palette=R["brown"], sign="mug"),
    "bakery":         dict(fw=87, fh=59, seed=22, walls="sand", sign="bread", awning="left"),
    "warehouse":      dict(fw=117, fh=59, seed=23, facade="planks", door="double", palette=R["slate"], chimney=False),
    "town_hall":      dict(fw=141, fh=89, seed=24, windows=4, upper_windows=1, walls="lime"),
    "guild_hall":     dict(fw=129, fh=89, seed=25, windows=4, upper_windows=1, walls="sand",
                           palette=R["brown"], sign="coin"),
    "manor_a":        dict(fw=101, fh=89, seed=26, upper_windows=1, walls="lime", palette=R["slate"]),
    "manor_b":        dict(fw=101, fh=89, seed=27, upper_windows=1, facade="plaster"),
    "inn":            dict(fw=101, fh=119, seed=28, upper_windows=2, sign="bed"),
    "apothecary":     dict(fw=71, fh=69, seed=29, palette=R["moss"], sign="bottle"),
    "brewery":        dict(fw=101, fh=59, seed=30, walls="sand", palette=R["brown"], sign="barrel"),
    "barracks":       dict(fw=129, fh=59, seed=31, windows=4, palette=R["slate"], sign="sword", chimney=False),
    "stable":         dict(fw=117, fh=59, seed=32, facade="planks", door="double", palette=R["brown"],
                           sign="horseshoe", chimney=False),
    "butcher":        dict(fw=71, fh=59, seed=33, walls="lime", sign="ham", awning="left"),
    "tailor":         dict(fw=71, fh=59, seed=34, facade="plaster", palette=R["slate"], sign="scissors",
                           awning="right", chimney=False),
    "granary":        dict(fw=87, fh=89, seed=35, facade="planks", upper_windows=1, palette=R["brown"],
                           sign="wheat", chimney=False),
    "courthouse":     dict(fw=129, fh=89, seed=36, windows=4, upper_windows=1, walls="lime",
                           palette=R["slate"], sign="scales"),
}

STATES = [("day", False, ""), ("day", True, "_open"),
          ("night", False, "_night"), ("night", True, "_night_open"),
          ("grey", False, "_grey"), ("grey", True, "_grey_open"),
          ("purple", False, "_purple"), ("purple", True, "_purple_open")]

FOOTPRINT_DEPTH = 20
CHAR = [(22, 18, 18), (40, 34, 33), (60, 52, 50), (86, 77, 73), (114, 105, 99)]
EMBER = [(188, 58, 28, 255), (232, 120, 34, 255)]


def build(bid, state="day", door_open=False):
    opts = dict(BUILDINGS[bid])
    fw, fh = opts.pop("fw"), opts.pop("fh")
    return V.building(fw, fh, state=state, door_open=door_open, **opts)


def burnt(img, seed):
    """Charred ruin in the user's idiom: black outline and silhouette kept,
    every material charred by value, holes in the roof, embers."""
    out = img.copy()
    px = out.load()
    W, H = out.size
    rng = random.Random(seed)
    for y in range(H):
        for x in range(W):
            c = px[x, y]
            if c[3] == 0 or c[:3] == (0, 0, 0):
                continue
            lum = (c[0] * 3 + c[1] * 6 + c[2]) // 10
            idx = 0 if lum < 30 else 1 if lum < 60 else 2 if lum < 95 else 3 if lum < 140 else 4
            px[x, y] = CHAR[idx] + (c[3],)
    roof_bottom = img.info.get("geom", {}).get("ridge_end", int(H * 0.42))
    for _ in range(max(3, W // 22)):
        hx = rng.randrange(W // 5, W - W // 5)
        hy = rng.randrange(max(6, H // 12), max(H // 12 + 1, roof_bottom))
        hw, hh = rng.randrange(4, 9), rng.randrange(3, 6)
        for yy in range(hy, min(H, hy + hh)):
            for xx in range(hx, min(W, hx + hw)):
                if px[xx, yy][3] == 255:
                    px[xx, yy] = (0, 0, 0, 0)
    snap = out.copy().load()
    for y in range(H):
        for x in range(W):
            if snap[x, y][3] == 255 and snap[x, y][:3] != (0, 0, 0):
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < W and 0 <= ny < H and snap[nx, ny][3] == 0:
                        px[x, y] = (0, 0, 0, 255)
                        break
    for _ in range(max(10, W * H // 700)):
        x, y = rng.randrange(W), rng.randrange(int(H * 0.3), H)
        if px[x, y][3] == 255 and px[x, y][:3] != (0, 0, 0):
            px[x, y] = EMBER[rng.randrange(2)]
    return out


def variants(bid):
    imgs = {suffix: build(bid, st, op) for st, op, suffix in STATES}
    imgs["_burnt"] = burnt(imgs[""], seed=BUILDINGS[bid]["seed"] + 100)
    return imgs


def manifest_entry(bid, img):
    """Size, collision footprint and door point, relative to the sprite's
    bottom-centre as TownBuilding places it."""
    g = img.info["geom"]
    base_y = g["facade_bottom"] + 1 - g["h"]
    fw = g["facade_w"]
    return {"id": bid, "w": g["w"], "h": g["h"],
            "footprint": [-(fw // 2), base_y - FOOTPRINT_DEPTH, fw, FOOTPRINT_DEPTH],
            "door": [0, base_y], "states": True}


def sheet(items, scale, cols, bg=(64, 77, 38, 255)):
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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", help="write preview sheets here instead of art")
    args = ap.parse_args()
    if args.preview:
        os.makedirs(args.preview, exist_ok=True)
        day = [(bid, build(bid)) for bid in BUILDINGS]
        sheet(day, 2, 9).convert("RGB").save(os.path.join(args.preview, "valley_town_day2.png"))
        v = variants("bakery")
        order = ["", "_open", "_night", "_night_open", "_grey", "_grey_open",
                 "_purple", "_purple_open", "_burnt"]
        sheet([(k or "day", v[k]) for k in order], 2, 9).convert("RGB").save(
            os.path.join(args.preview, "valley_town_states2.png"))
        for bid, im in day:
            e = manifest_entry(bid, im)
            print(f"  {bid:15s} {e['w']:3d}x{e['h']:<3d} footprint {e['footprint']} door {e['door']}")
        print("skipped signs:", getattr(V.building, "skipped_signs", []))
        return
    os.makedirs(OUT_DIR, exist_ok=True)
    entries = []
    for bid in BUILDINGS:
        imgs = variants(bid)
        for suffix, im in imgs.items():
            im.save(os.path.join(OUT_DIR, f"{bid}{suffix}.png"))
        entries.append(manifest_entry(bid, imgs[""]))
    with open(MANIFEST, "w") as fh:
        json.dump(entries, fh, indent=1)
    print("wrote", len(BUILDINGS) * 9, "files to", OUT_DIR, "and", MANIFEST)


if __name__ == "__main__":
    main()
