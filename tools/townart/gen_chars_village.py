#!/usr/bin/env python3
"""Village character sheets (CONTRACTS.md section 2d).

Outputs into art/Towns/generated/ (each exactly 288x480, Mystic Woods layout):
    char_farmer_m.png       straw-hat farmer, pitchfork, green shirt + apron
    char_farmer_f.png       long blonde hair, red dress + white apron, rock toss
    char_miner_m.png        leather cap w/ gold lamp, pickaxe, sooty grey shirt
    char_fisher_f.png       teal rain hood, rod, blue clothes
    char_villager_elder.png grey long hair + beard, staff, brown robe
                            w/ rope belt (per CONTRACTS section 2d)

Local workarounds (common.py left untouched):
  - default_spec()'s "female" flag is not consumed by the rig, so dress/robe
    silhouettes are added here via post hooks (_skirt) + a re-outline pass.
  - "cap"/"helmet"/"hood" hair styles leave bare skin on the back of the head
    in side/back views; _head_backfill covers it with hair or hood fabric.

Deterministic: every random source is seeded. Run: python3 gen_chars_village.py
"""

import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
from common import (
    ASH, CHAR_GREY, CLOTH_BLUE, CLOTH_BLUE_DARK, CLOTH_BROWN, CLOTH_GREEN,
    CLOTH_GREEN_DARK, CLOTH_GREY, CLOTH_RED, CLOTH_RED_DARK,
    CLOTH_WHITE, CENTER_X, FEET_Y, GOLD, GOLD_LIGHT, HAIR_BROWN, HAIR_BLONDE,
    HAIR_DARK, HAIR_GREY, HAIR_RED, SKIN, SKIN_DARK, SKIN_TAN, STEEL,
    STEEL_DARK, STONE, STONE_DARK, THATCH,
    THATCH_DARK, THATCH_LIGHT, WATER_DARK, WATER_LIGHT,
    WOOD, WOOD_DARK, WOOD_LIGHT, WOOD_PLANK,
    hline, outline, px, rect,
)

SHEET_SIZE = (common.SHEET_W, common.SHEET_H)

# Standard body (no broad/short): head 8 + torso 7 + legs 5 = 20 px tall.
TOP_Y = FEET_Y - 20
HEAD_W = 10
HX = CENTER_X - HEAD_W // 2          # head left edge x = 19

ROW_PLAN = [
    ("front", "idle"), ("side", "idle"), ("back", "idle"),
    ("front", "walk"), ("side", "walk"), ("back", "walk"),
    ("front", "attack"), ("side", "attack"), ("back", "attack"),
    ("front", "death"),
]


def _facing_pose(row):
    return ROW_PLAN[row]


def _bob(pose, frame):
    """Mirror of the bob table inside common.draw_character_cell."""
    if pose == "idle":
        return [0, 0, 1, 1, 0, 0][frame % 6]
    if pose == "walk":
        return [0, 1, 0, 0, 1, 0][frame % 6]
    return 0


# ---------------------------------------------------------------------------
# Post-process helpers (run per cell AFTER the rig + its outline pass)
# ---------------------------------------------------------------------------

def _head_backfill(cell, row, frame, color, dark, from_dy=3):
    """Cover the bare skin the rig leaves on the back of the head for
    cap/helmet/hood styles: fill below the headgear on back views and the
    rear (left) sliver on side views. Interior pixels only."""
    facing, pose = _facing_pose(row)
    if pose == "death":
        return cell
    top = TOP_Y + _bob(pose, frame)
    if facing == "back":
        rect(cell, HX, top + from_dy, HEAD_W, 8 - from_dy, color)
        hline(cell, HX, HX + HEAD_W - 1, top + 7, dark)
    elif facing == "side":
        rect(cell, HX, top + from_dy, 3, 7 - from_dy, color)
        px(cell, HX, top + 6, dark)
    return cell


def _straw_brim(cell, row, frame):
    """Widen the cap into a straw sun-hat: extended dark under-brim +
    light straw highlight on the crown; hair fills the back of the head."""
    facing, pose = _facing_pose(row)
    if pose == "death":
        return cell
    cell = _head_backfill(cell, row, frame, HAIR_BROWN, HAIR_DARK)
    top = TOP_Y + _bob(pose, frame)
    hline(cell, HX - 2, HX + HEAD_W + 1, top + 2, THATCH_DARK)
    hline(cell, HX + 1, HX + 3, top, THATCH_LIGHT)
    outline(cell)                     # outline the widened brim ends
    return cell


def _skirt(cell, row, frame, color, dark, depth=3):
    """Paint a skirt/robe block over the hip rows so legs read as a dress."""
    facing, pose = _facing_pose(row)
    if pose == "death":
        return cell
    legs_y = TOP_Y + _bob(pose, frame) + 15
    if facing in ("front", "back"):
        rect(cell, CENTER_X - 4, legs_y, 8, depth, color)
        hline(cell, CENTER_X - 4, CENTER_X + 3, legs_y + depth - 1, dark)
    else:
        rect(cell, CENTER_X - 3, legs_y, 6, depth, color)
        hline(cell, CENTER_X - 3, CENTER_X + 2, legs_y + depth - 1, dark)
    outline(cell)
    return cell


def _rock_toss(cell, row, frame):
    """Unarmed attack flavor: a small thrown stone on strike frames."""
    facing, pose = _facing_pose(row)
    if pose != "attack" or frame < 2:
        return cell
    spots = {
        ("front", 2): (17, 31), ("front", 3): (13, 34),
        ("side", 2): (33, 25), ("side", 3): (38, 28),
        ("back", 2): (17, 15), ("back", 3): (13, 12),
    }
    x, y = spots[(facing, frame)]
    rect(cell, x, y, 2, 2, STONE)
    px(cell, x + 1, y + 1, STONE_DARK)
    if frame == 2:                    # little motion fleck behind the stone
        px(cell, x + (3 if facing == "side" else -2), y + 1, CLOTH_WHITE)
    outline(cell)
    return cell


def _miner_lamp(cell, row, frame):
    """Gold head-lamp on the helmet front (front + side rows)."""
    facing, pose = _facing_pose(row)
    if pose == "death" or facing == "back":
        return cell
    y = TOP_Y + _bob(pose, frame) + 1
    if facing == "front":
        rect(cell, CENTER_X - 1, y, 2, 1, GOLD_LIGHT)
        rect(cell, CENTER_X - 1, y + 1, 2, 1, GOLD)
    else:                              # side faces right
        rect(cell, HX + HEAD_W - 3, y, 2, 1, GOLD_LIGHT)
        rect(cell, HX + HEAD_W - 3, y + 1, 2, 1, GOLD)
    return cell


def _apron_backfix(cell, row, frame, shirt, shirt_dark, has_belt=False):
    """The rig paints the apron on every facing; repaint the strip with
    shirt fabric on back views so the apron stays front-wear only."""
    facing, pose = _facing_pose(row)
    if pose == "death" or facing != "back":
        return cell
    ty = TOP_Y + _bob(pose, frame) + 8          # torso top
    strip_h = 4 if has_belt else 5              # keep the belt row intact
    rect(cell, CENTER_X - 2, ty + 1, 4, strip_h, shirt)
    hline(cell, CENTER_X - 2, CENTER_X + 1, ty + 6, shirt_dark)
    return cell


def _erase(cell, x0, y0, x1, y1):
    """Clear a rect (inclusive) to transparent."""
    for y in range(int(y0), int(y1) + 1):
        for x in range(int(x0), int(x1) + 1):
            if 0 <= x < cell.width and 0 <= y < cell.height:
                cell.putpixel((x, y), (0, 0, 0, 0))


def _fix_pick(cell, row, frame):
    """The rig's axe/hammer/pickaxe head blob is placed for side swings;
    on front/back attack strike (f2) and back follow (f3) it floats
    disconnected right of the body. Erase the orphan and redraw a pick
    head that reads as part of the swing."""
    facing, pose = _facing_pose(row)
    if pose != "attack" or facing not in ("front", "back"):
        return cell
    top = TOP_Y
    cx = CENTER_X
    if frame == 2:
        # orphan blob at (cx+11, top+10) 3x3 (+shade+outline)
        _erase(cell, cx + 9, top + 8, cx + 15, top + 14)
        # swipe goes left behind the torso; show the pick head emerging
        y0 = top + 11 if facing == "front" else top + 7
        rect(cell, cx - 10, y0, 3, 3, STEEL)
        px(cell, cx - 8, y0 + 2, STEEL_DARK)
        px(cell, cx - 12, y0 + 1, CLOTH_WHITE)      # motion fleck
        outline(cell)
    elif frame == 3 and facing == "back":
        # follow-through: blade arcs up-left behind the head; the blob
        # sits orphaned at the hip. Move the head up over the shoulder.
        _erase(cell, cx + 7, top + 13, cx + 12, top + 18)
        rect(cell, cx + 6, top + 4, 3, 3, STEEL)
        px(cell, cx + 8, top + 6, STEEL_DARK)
        px(cell, cx + 5, top + 7, WOOD)             # haft link to stub
        outline(cell)
    return cell


_SOOT_CACHE = {}


def _soot_offsets(facing):
    """Deterministic soot smudge offsets, stable per facing so the
    animation does not flicker (offsets track the body bob)."""
    if facing not in _SOOT_CACHE:
        rng = random.Random("soot-" + facing)
        offs = []
        while len(offs) < 11:
            dx = rng.randrange(-5, 6)
            dy = rng.randrange(3, 19)
            if (dx, dy) not in offs:
                offs.append((dx, dy))
        _SOOT_CACHE[facing] = offs
    return _SOOT_CACHE[facing]


def _sootify(cell, row, frame, spec):
    """Grime the miner: smudge shirt/pants pixels to char/ash, skin to
    dark skin. Interior pixels only, so no re-outline needed."""
    facing, pose = _facing_pose(row)
    if pose == "death":
        return cell
    base = TOP_Y + _bob(pose, frame)
    dirty = {spec["shirt"][:3], spec["pants"][:3]}
    # NOTE: seed with a str, not a tuple — tuple seeds go through Python's
    # per-process salted hash() and break run-to-run determinism.
    rng = random.Random("sootpick-" + facing)
    for i, (dx, dy) in enumerate(_soot_offsets(facing)):
        x, y = CENTER_X + dx, base + dy
        if not (0 <= x < cell.width and 0 <= y < cell.height):
            continue
        c = cell.getpixel((x, y))
        if c[3] != 255:
            continue
        if c[:3] in dirty:
            px(cell, x, y, ASH if rng.random() < 0.3 else CHAR_GREY)
        elif c[:3] == spec["skin"][:3]:
            px(cell, x, y, SKIN_DARK)
    return cell


# ---------------------------------------------------------------------------
# Character specs
# ---------------------------------------------------------------------------

def farmer_m():
    s = common.default_spec()
    s.update({
        "skin": SKIN_TAN, "skin_dark": SKIN_DARK,
        "hair": HAIR_BROWN, "hair_dark": HAIR_DARK,
        "hair_style": "cap", "hat_color": THATCH, "hat_dark": THATCH_DARK,
        "shirt": CLOTH_GREEN, "shirt_dark": CLOTH_GREEN_DARK,
        "apron": WOOD_LIGHT,                 # brown work apron
        "pants": WOOD_DARK, "pants_dark": HAIR_DARK, "boots": HAIR_DARK,
        "belt": WOOD_DARK,
        "weapon": "pitchfork", "weapon_color": STEEL,
        "weapon_dark": STEEL_DARK, "handle_color": WOOD,
    })

    def post(cell, row, frame):
        cell = _apron_backfix(cell, row, frame, CLOTH_GREEN,
                              CLOTH_GREEN_DARK, has_belt=True)
        return _straw_brim(cell, row, frame)

    return s, post


def farmer_f():
    s = common.default_spec()
    s.update({
        "skin": SKIN, "skin_dark": SKIN_DARK,
        "hair": HAIR_BLONDE, "hair_dark": THATCH_DARK,
        "hair_style": "long",
        "shirt": CLOTH_RED, "shirt_dark": CLOTH_RED_DARK,
        "apron": CLOTH_WHITE,
        "pants": CLOTH_RED_DARK, "pants_dark": HAIR_DARK,  # dress reading
        "boots": WOOD_DARK,
        "female": True,
    })

    def post(cell, row, frame):
        cell = _apron_backfix(cell, row, frame, CLOTH_RED, CLOTH_RED_DARK)
        cell = _skirt(cell, row, frame, CLOTH_RED, CLOTH_RED_DARK)
        return _rock_toss(cell, row, frame)

    return s, post


def miner_m():
    s = common.default_spec()
    s.update({
        "skin": SKIN_TAN, "skin_dark": SKIN_DARK,
        "hair": HAIR_BROWN, "hair_dark": HAIR_DARK,
        "hair_style": "helmet",                      # leather work cap
        "hat_color": WOOD, "hat_dark": WOOD_DARK,
        "shirt": CLOTH_GREY, "shirt_dark": STONE_DARK,
        "pants": WOOD_DARK, "pants_dark": HAIR_DARK, "boots": HAIR_DARK,
        "belt": CLOTH_BROWN,
        "beard": HAIR_BROWN,
        "weapon": "pickaxe", "weapon_color": STEEL,
        "weapon_dark": STEEL_DARK, "handle_color": WOOD,
    })

    def post(cell, row, frame):
        cell = _head_backfill(cell, row, frame, HAIR_BROWN, HAIR_DARK,
                              from_dy=4)
        cell = _miner_lamp(cell, row, frame)
        cell = _fix_pick(cell, row, frame)
        return _sootify(cell, row, frame, s)

    return s, post


def fisher_f():
    s = common.default_spec()
    s.update({
        "skin": SKIN, "skin_dark": SKIN_DARK,
        "hair": HAIR_RED, "hair_dark": HAIR_DARK,
        "hair_style": "hood",                        # teal rain hood
        "hat_color": WATER_LIGHT, "hat_dark": WATER_DARK,
        "shirt": CLOTH_BLUE, "shirt_dark": CLOTH_BLUE_DARK,
        "pants": CLOTH_BLUE, "pants_dark": CLOTH_BLUE_DARK,
        "boots": WOOD_DARK,
        "belt": WOOD_DARK,
        "weapon": "rod", "weapon_color": WOOD_PLANK,
        "weapon_dark": WOOD_DARK, "handle_color": WOOD_LIGHT,
        "female": True,
    })

    def post(cell, row, frame):
        return _head_backfill(cell, row, frame, WATER_LIGHT,
                              WATER_DARK, from_dy=4)

    return s, post


def villager_elder():
    s = common.default_spec()
    s.update({
        "skin": SKIN, "skin_dark": SKIN_DARK,
        "hair": HAIR_GREY, "hair_dark": ASH,     # warm grey, not blue-grey
        "hair_style": "long",
        "beard": HAIR_GREY,
        # Brown robe per CONTRACTS section 2d: full-body CLOTH_BROWN with
        # WOOD_DARK shading; the _skirt post extends it over the legs so
        # the whole figure reads as one floor-length robe.
        "shirt": CLOTH_BROWN, "shirt_dark": WOOD_DARK,
        "pants": CLOTH_BROWN, "pants_dark": WOOD_DARK,
        "boots": HAIR_DARK,
        "belt": THATCH_DARK,                         # rope belt
        "weapon": "staff", "weapon_color": WOOD_LIGHT,
        "weapon_dark": WOOD_DARK, "handle_color": WOOD,
    })

    def post(cell, row, frame):
        return _skirt(cell, row, frame, CLOTH_BROWN, WOOD_DARK,
                      depth=4)

    return s, post


CHARACTERS = [
    ("char_farmer_m.png", farmer_m),
    ("char_farmer_f.png", farmer_f),
    ("char_miner_m.png", miner_m),
    ("char_fisher_f.png", fisher_f),
    ("char_villager_elder.png", villager_elder),
]


def main():
    for filename, factory in CHARACTERS:
        spec, post = factory()
        sheet = common.build_sheet(spec, post=post)
        common.save(sheet, filename, expect_size=SHEET_SIZE)


if __name__ == "__main__":
    main()
