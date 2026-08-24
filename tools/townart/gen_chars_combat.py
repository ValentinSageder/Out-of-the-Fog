#!/usr/bin/env python3
"""Combat character sheets (CONTRACTS.md section 2d, 288x480 Mystic Woods layout):

  char_knight.png           steel armor, red helmet plume, sword, red cape
  char_barbarian.png        fur/leather browns, broad, wild hair, axe
  char_barbarian_chief.png  broad, horned helm, bright big-axe colors, warpaint
  char_royal_guard.png      halberd, blue tunic + gold trim + steel helmet

Deterministic output: all texture flecks are pure hashes of pixel coords,
no unseeded random anywhere.
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C

SHEET_SIZE = (C.SHEET_W, C.SHEET_H)  # 288x480

# facing per sheet row (row 9 = death, drawn front-ish; no decorations there)
ROW_FACING = {0: "front", 1: "side", 2: "back", 3: "front", 4: "side",
              5: "back", 6: "front", 7: "side", 8: "back", 9: "death"}


# ---------------------------------------------------------------------------
# private helpers (this file only — common.py must stay untouched)
# ---------------------------------------------------------------------------

def _top_center(cell):
    """Topmost opaque pixel scanning the 5 center columns.

    For standing poses this is the black outline pixel right above the
    head/helmet, so decorations can anchor to it regardless of idle/walk bob.
    """
    for y in range(C.CELL):
        for x in range(C.CENTER_X - 2, C.CENTER_X + 3):
            if cell.getpixel((x, y))[3] == 255:
                return y
    return None


def _fur_flecks(cell, shirt_color, light, dark, row, frame):
    """Turn a flat shirt into shaggy fur via deterministic per-pixel hashing."""
    data = cell.load()
    for y in range(C.CELL):
        for x in range(C.CELL):
            if data[x, y] == shirt_color:
                h = (x * 7 + y * 13 + row * 3 + frame * 5) % 11
                if h == 0:
                    data[x, y] = light
                elif h == 4:
                    data[x, y] = dark


def _plume_front(cell, ymin):
    """Vertical red crest on top of the helmet (front/back views)."""
    cx = C.CENTER_X
    # overwrite the old helmet-top outline row so plume fuses with the helmet
    C.rect(cell, cx - 1, ymin - 3, 1, 4, C.CLOTH_RED)
    C.rect(cell, cx, ymin - 3, 1, 4, C.CLOTH_RED_DARK)
    C.px(cell, cx - 1, ymin - 4, C.CLOTH_RED)


def _plume_side(cell, ymin):
    """Crest arcing from brow back over the helmet (right-facing side view)."""
    cx = C.CENTER_X
    for x, y in ((cx + 2, ymin), (cx + 2, ymin - 1), (cx + 1, ymin - 1),
                 (cx + 1, ymin - 2), (cx, ymin - 2), (cx - 1, ymin - 2),
                 (cx - 2, ymin - 1), (cx - 3, ymin - 1)):
        C.px(cell, x, y, C.CLOTH_RED)
    C.px(cell, cx - 3, ymin, C.CLOTH_RED_DARK)
    C.px(cell, cx - 4, ymin, C.CLOTH_RED_DARK)


def _sword_swing_overlay(cell, ymin, frame):
    """Front/back attack frame 2: the rig draws the horizontal slash BEHIND
    the torso, so redraw a readable blade sweeping out to the right."""
    if frame != 2:
        return
    cx = C.CENTER_X
    cy = ymin + 1  # head top
    for x in range(cx + 5, cx + 11):
        C.px(cell, x, cy + 12, C.STEEL_LIGHT)
        C.px(cell, x, cy + 11, C.STEEL_DARK)
    C.px(cell, cx + 4, cy + 12, C.WOOD_DARK)      # gripping hand/hilt
    C.px(cell, cx + 11, cy + 12, C.CLOTH_WHITE)   # blade tip flash
    C.px(cell, cx + 9, cy + 8, C.CLOTH_WHITE)     # swing-arc pixels
    C.px(cell, cx + 11, cy + 10, C.CLOTH_WHITE)


def _axe_haft_overlay(cell, ymin, frame, handle):
    """Front/back attack: connect the rig's floating axe-head blob to the
    hands with a diagonal haft (frames 2 and 3 need it)."""
    cx = C.CENTER_X
    cy = ymin + 1
    if frame == 2:
        pts = ((cx + 5, cy + 13), (cx + 6, cy + 12), (cx + 7, cy + 12),
               (cx + 8, cy + 11), (cx + 9, cy + 11), (cx + 10, cy + 10))
    elif frame == 3:
        pts = ((cx + 6, cy + 13), (cx + 7, cy + 13), (cx + 7, cy + 14))
    else:
        return
    for x, y in pts:
        C.px(cell, x, y, handle)


# ---------------------------------------------------------------------------
# per-character post-processors
# ---------------------------------------------------------------------------

def _post_knight(cell, row, frame):
    facing = ROW_FACING[row]
    if facing == "death":
        return cell
    ymin = _top_center(cell)
    if ymin is None:
        return cell
    cx = C.CENTER_X
    if facing in ("front", "back"):
        _plume_front(cell, ymin)
        if row in (6, 8):
            _sword_swing_overlay(cell, ymin, frame)
    else:
        _plume_side(cell, ymin)
        # trailing red cape behind the torso (back = left when facing right)
        ty = ymin + 9  # torso top: outline(1) + head_h(8)
        C.vline(cell, cx - 6, ty, ty + 5, C.CLOTH_RED)
        C.px(cell, cx - 6, ty + 6, C.CLOTH_RED_DARK)
        C.px(cell, cx - 5, ty + 6, C.CLOTH_RED_DARK)
    C.outline(cell)
    return cell


def _post_barbarian(cell, row, frame):
    _fur_flecks(cell, C.WOOD_LIGHT, C.WOOD_PLANK, C.WOOD_DARK, row, frame)
    facing = ROW_FACING[row]
    if facing == "death":
        return cell
    ymin = _top_center(cell)
    if ymin is None:
        return cell
    cx = C.CENTER_X
    hair = C.HAIR_BROWN
    # wild hair: stray tufts poking past the outline
    C.px(cell, cx - 3, ymin, hair)   # overwrite outline -> ragged top
    C.px(cell, cx + 2, ymin, hair)
    if facing in ("front", "back"):
        C.px(cell, cx - 6, ymin + 2, hair)
        C.px(cell, cx + 5, ymin + 3, hair)
        C.px(cell, cx - 6, ymin + 5, hair)
        C.px(cell, cx + 5, ymin + 6, hair)
    else:  # side: mane spills off the back of the head (left)
        C.px(cell, cx - 7, ymin + 3, hair)
        C.px(cell, cx - 7, ymin + 6, hair)
        C.px(cell, cx - 7, ymin + 9, C.HAIR_DARK)
    if row in (6, 8):
        _axe_haft_overlay(cell, ymin, frame, C.WOOD)
    C.outline(cell)
    return cell


def _post_chief(cell, row, frame):
    _fur_flecks(cell, C.WOOD, C.WOOD_LIGHT, C.WOOD_DARK, row, frame)
    facing = ROW_FACING[row]
    if facing == "death":
        return cell
    ymin = _top_center(cell)
    if ymin is None:
        return cell
    cx = C.CENTER_X
    # beefier horns than the rig default: one extra step out + up per side
    for hx_off in (-7, 6):
        C.px(cell, cx + hx_off, ymin, C.CLOTH_WHITE)
        C.px(cell, cx + hx_off, ymin - 1, C.CLOTH_WHITE)
    # red warpaint: vertical stripes running down from under the eyes
    if facing == "front":
        for sx in (-2, 2):
            C.px(cell, cx + sx, ymin + 6, C.EMBER_RED)
            C.px(cell, cx + sx, ymin + 7, C.EMBER_RED)
    elif facing == "side":
        C.px(cell, cx + 2, ymin + 6, C.EMBER_RED)
        C.px(cell, cx + 2, ymin + 7, C.EMBER_RED)
    if row in (6, 8):
        _axe_haft_overlay(cell, ymin, frame, C.WOOD_DARK)
    C.outline(cell)
    return cell


def _post_guard(cell, row, frame):
    facing = ROW_FACING[row]
    if facing == "death":
        return cell
    ymin = _top_center(cell)
    if ymin is None:
        return cell
    cx = C.CENTER_X
    ty = ymin + 9  # torso top row
    if facing in ("front", "back"):
        # gold epaulettes on the tunic shoulders
        C.px(cell, cx - 5, ty, C.GOLD)
        C.px(cell, cx + 4, ty, C.GOLD)
    else:
        C.px(cell, cx + 4, ty, C.GOLD)
    C.outline(cell)
    return cell


# ---------------------------------------------------------------------------
# specs
# ---------------------------------------------------------------------------

def _knight_spec():
    s = C.default_spec()
    s.update({
        "hair": C.STEEL, "hair_dark": C.STEEL_DARK,   # death frames read as helm
        "hair_style": "helmet",
        "hat_color": C.STEEL, "hat_dark": C.STEEL_DARK,
        "shirt": C.STEEL, "shirt_dark": C.STEEL_DARK,  # steel cuirass
        "sleeves": C.STEEL,
        "pants": C.STEEL_DARK, "pants_dark": C.STONE_BLUE_DARK,
        "boots": C.STONE_BLUE_DARK,
        "belt": C.WOOD_DARK,
        "cape": C.CLOTH_RED, "cape_dark": C.CLOTH_RED_DARK,
        "weapon": "sword",
        "weapon_color": C.STEEL_LIGHT, "weapon_dark": C.STEEL_DARK,
        "handle_color": C.WOOD_DARK,
    })
    return s


def _barbarian_spec():
    s = C.default_spec()
    s.update({
        "skin": C.SKIN_TAN, "skin_dark": C.SKIN_DARK,
        "hair": C.HAIR_BROWN, "hair_dark": C.HAIR_DARK,
        "hair_style": "long",                          # wild mane via post
        "shirt": C.WOOD_LIGHT, "shirt_dark": C.WOOD,   # light fur pelt
        "sleeves": C.WOOD_LIGHT,
        "pants": C.CLOTH_BROWN, "pants_dark": C.WOOD_DARK,
        "boots": C.WOOD_DARK,
        "belt": C.WOOD_DARK,
        "weapon": "axe",
        "weapon_color": C.STEEL, "weapon_dark": C.STEEL_DARK,
        "handle_color": C.WOOD,
        "broad": True,
    })
    return s


def _chief_spec():
    s = C.default_spec()
    s.update({
        "skin": C.SKIN_TAN, "skin_dark": C.SKIN_DARK,
        "hair": C.HAIR_DARK, "hair_dark": C.HAIR_DARK,
        "hair_style": "horned",
        "hat_color": C.STEEL_DARK, "hat_dark": C.STONE_BLUE_DARK,
        "shirt": C.WOOD, "shirt_dark": C.WOOD_DARK,    # dark fur pelt
        "sleeves": C.WOOD,
        "pants": C.CLOTH_BROWN, "pants_dark": C.WOOD_DARK,
        "boots": C.WOOD_DARK,
        "belt": C.GOLD,
        "weapon": "axe",
        # brighter, heavier-reading blade = the "bigger axe"
        "weapon_color": C.STEEL_LIGHT, "weapon_dark": C.STEEL,
        "handle_color": C.WOOD_DARK,
        "broad": True,
    })
    return s


def _guard_spec():
    s = C.default_spec()
    s.update({
        "hair": C.STEEL, "hair_dark": C.STEEL_DARK,
        "hair_style": "helmet",
        "hat_color": C.STEEL, "hat_dark": C.STEEL_DARK,
        "shirt": C.CLOTH_BLUE, "shirt_dark": C.CLOTH_BLUE_DARK,  # Hohenfels blue
        "sleeves": C.CLOTH_BLUE,
        "pants": C.STONE_BLUE, "pants_dark": C.STONE_BLUE_DARK,
        "boots": C.WOOD_DARK,
        "belt": C.GOLD,                                # gold trim sash
        "weapon": "halberd",
        "weapon_color": C.STEEL_LIGHT, "weapon_dark": C.STEEL_DARK,
        "handle_color": C.WOOD,
    })
    return s


# ---------------------------------------------------------------------------

def main() -> int:
    jobs = [
        ("char_knight.png", _knight_spec(), _post_knight),
        ("char_barbarian.png", _barbarian_spec(), _post_barbarian),
        ("char_barbarian_chief.png", _chief_spec(), _post_chief),
        ("char_royal_guard.png", _guard_spec(), _post_guard),
    ]
    for filename, spec, post in jobs:
        sheet = C.build_sheet(spec, post=post)
        C.save(sheet, filename, expect_size=SHEET_SIZE)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
