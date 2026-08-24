"""Martial character sheets (family "chars_martial").

Produces (288x480 Mystic Woods layout sheets, see docs/town_expansion/CONTRACTS.md §2d):
  char_knight.png           steel armor, CLOTH_RED helmet plume + cape, sword, gold belt
  char_barbarian.png        broad, bare SKIN_TAN chest, fur pants, wild dark hair, axe, warpaint
  char_barbarian_chief.png  broad, horned helm, CLOTH_BROWN fur cape, bigger axe, warpaint
  char_royal_guard.png      ROOF_BLUE + gold parade uniform, STEEL_LIGHT helmet, halberd

Deterministic: no unseeded randomness (all drawing is explicit; common.py's
helpers use fixed internal seeds).
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as C

# All four rigs share the same total body height (broad only widens), so the
# head top sits at the same y in every standing cell.
TOP_Y = C.FEET_Y - 20  # = 18
CX = C.CENTER_X        # = 24


def _facing(row: int) -> str:
    if row in (C.ROW_FRONT_IDLE, C.ROW_FRONT_WALK, C.ROW_FRONT_ATTACK):
        return "front"
    if row in (C.ROW_SIDE_IDLE, C.ROW_SIDE_WALK, C.ROW_SIDE_ATTACK):
        return "side"
    if row in (C.ROW_BACK_IDLE, C.ROW_BACK_WALK, C.ROW_BACK_ATTACK):
        return "back"
    return "death"


def _bob(row: int, frame: int) -> int:
    """Mirror of the bob offsets draw_character_cell applies per pose."""
    if row in (C.ROW_FRONT_IDLE, C.ROW_SIDE_IDLE, C.ROW_BACK_IDLE):
        return [0, 0, 1, 1, 0, 0][frame % 6]
    if row in (C.ROW_FRONT_WALK, C.ROW_SIDE_WALK, C.ROW_BACK_WALK):
        return [0, 1, 0, 0, 1, 0][frame % 6]
    return 0


def _is_move_row(row: int) -> bool:
    return row in (C.ROW_FRONT_IDLE, C.ROW_SIDE_IDLE, C.ROW_BACK_IDLE,
                   C.ROW_FRONT_WALK, C.ROW_SIDE_WALK, C.ROW_BACK_WALK)


def _is_attack_row(row: int) -> bool:
    return row in (C.ROW_FRONT_ATTACK, C.ROW_SIDE_ATTACK, C.ROW_BACK_ATTACK)


# ---------------------------------------------------------------------------
# Front/back attack fixes.
# common._draw_weapon places strike/follow frames (2..3) for front/back
# facings behind the torso, and axe-head blobs at side-view coordinates,
# which leaves swings invisible and axe heads floating. These helpers clear
# the stray pixels and redraw a connected, visible swing.
# ---------------------------------------------------------------------------

_WEAPON_COLORS = frozenset({C.STEEL[:3], C.STEEL_LIGHT[:3], C.STEEL_DARK[:3],
                            C.BLACK[:3], C.CLOTH_WHITE[:3], C.WOOD[:3]})


def _clear_colors(cell, x0, y0, x1, y1, colors=_WEAPON_COLORS):
    """Erase fully-opaque pixels of the given colors inside a rect (body
    colors survive; any clipped outline is restored by the final outline)."""
    data = cell.load()
    for y in range(max(0, y0), min(cell.height, y1 + 1)):
        for x in range(max(0, x0), min(cell.width, x1 + 1)):
            if data[x, y][3] == 255 and data[x, y][:3] in colors:
                data[x, y] = (0, 0, 0, 0)


def _axe_frontback_fix(cell, facing, frame, big):
    ty = TOP_Y  # attack rows never bob
    if frame == 2:
        _clear_colors(cell, 33, ty + 7, 40, ty + 15)
    else:
        _clear_colors(cell, 31, ty + 12, 38, ty + 19)
    if facing == "front":
        # Draw haft + head on their own outlined overlay so the swing reads
        # as an object crossing IN FRONT of the torso (a bare steel patch on
        # the chest looks like a glitch, not a weapon).
        ov = C.canvas(C.CELL, C.CELL)
        if frame == 2:  # horizontal sweep across the body, head at the tip
            C.hline(ov, 25, 30, ty + 13, C.WOOD)
            if big:
                C.rect(ov, 21, ty + 10, 4, 5, C.STEEL)
                C.vline(ov, 21, ty + 10, ty + 14, C.STEEL_LIGHT)
            else:
                C.rect(ov, 22, ty + 11, 3, 4, C.STEEL)
                C.vline(ov, 22, ty + 11, ty + 14, C.STEEL_LIGHT)
        else:  # follow-through: down-left over the legs
            for x, y in ((29, ty + 13), (28, ty + 14), (27, ty + 15),
                         (26, ty + 16)):
                C.px(ov, x, y, C.WOOD)
            if big:
                C.rect(ov, 22, ty + 14, 4, 4, C.STEEL)
                C.px(ov, 22, ty + 17, C.STEEL_LIGHT)
            else:
                C.rect(ov, 23, ty + 15, 3, 3, C.STEEL)
                C.px(ov, 23, ty + 17, C.STEEL_LIGHT)
        C.outline(ov)
        C.paste(cell, ov, 0, 0)
        if frame == 2:  # motion sparks (unoutlined)
            C.px(cell, 19, ty + 9, C.CLOTH_WHITE)
            C.px(cell, 18, ty + 13, C.CLOTH_WHITE)
        else:
            C.px(cell, 20 if big else 21, ty + 19, C.CLOTH_WHITE)
    else:  # back: axe head peeks around the silhouette
        if frame == 2:
            if big:
                C.rect(cell, 12, ty + 7, 4, 4, C.STEEL)
                C.px(cell, 11, ty + 9, C.CLOTH_WHITE)
            else:
                C.rect(cell, 13, ty + 8, 3, 3, C.STEEL)
                C.px(cell, 12, ty + 10, C.CLOTH_WHITE)
        else:  # over-the-shoulder follow-through
            if big:
                C.rect(cell, 14, ty, 4, 4, C.STEEL)
                C.px(cell, 15, ty + 4, C.STEEL_DARK)
            else:
                C.rect(cell, 15, ty + 1, 3, 3, C.STEEL)


def _sword_frontback_fix(cell, facing, frame):
    ty = TOP_Y
    wc, wd = C.STEEL_LIGHT, C.STEEL_DARK
    if facing == "front":
        if frame == 2:  # horizontal slash carried in front of the torso
            C.hline(cell, 22, 29, ty + 13, wc)
            C.hline(cell, 22, 29, ty + 12, wd)
            C.px(cell, 30, ty + 13, C.GOLD)          # hilt
            C.px(cell, 21, ty + 13, C.CLOTH_WHITE)   # tip flash
            C.px(cell, 20, ty + 11, C.CLOTH_WHITE)
        else:  # follow-through diagonal over the legs
            for x, y in ((28, ty + 14), (27, ty + 15), (26, ty + 16),
                         (25, ty + 17)):
                C.px(cell, x, y, wc)
                C.px(cell, x + 1, y, wc)
            C.px(cell, 24, ty + 18, C.CLOTH_WHITE)
            C.px(cell, 29, ty + 13, C.GOLD)
    else:  # back: blade tip peeks past the left side
        if frame == 2:
            C.hline(cell, 14, 16, ty + 9, wc)
            C.px(cell, 13, ty + 9, C.CLOTH_WHITE)
        else:
            C.px(cell, 17, ty + 2, wc)
            C.px(cell, 16, ty + 1, wc)
            C.px(cell, 15, ty, C.CLOTH_WHITE)


# ---------------------------------------------------------------------------
# Knight — noble steel + red plume/cape
# ---------------------------------------------------------------------------

def knight_spec() -> dict:
    s = C.default_spec()
    s.update({
        "hair_style": "helmet",
        "hat_color": C.STEEL, "hat_dark": C.STEEL_DARK,
        "shirt": C.STEEL, "shirt_dark": C.STEEL_DARK,
        "sleeves": C.STEEL,
        "pants": C.STEEL_DARK, "pants_dark": C.STONE_BLUE_DARK,
        "boots": C.WOOD_DARK,
        "belt": C.GOLD,
        "cape": C.CLOTH_RED, "cape_dark": C.CLOTH_RED_DARK,
        "weapon": "sword",
        "weapon_color": C.STEEL_LIGHT, "weapon_dark": C.STEEL_DARK,
        "handle_color": C.GOLD,
    })
    return s


def knight_post(cell, row, frame):
    facing = _facing(row)
    if facing == "death":
        return cell
    ty = TOP_Y + _bob(row, frame)
    red, redd = C.CLOTH_RED, C.CLOTH_RED_DARK

    if facing == "front":
        # crest plume rising from the helmet crown
        C.rect(cell, CX - 1, ty - 3, 2, 3, red)
        C.px(cell, CX - 1, ty - 1, redd)
        C.px(cell, CX, ty - 3, red)
    elif facing == "side":
        # crest runs front->back along the helmet top, tail trailing behind
        C.hline(cell, 21, 26, ty - 1, red)
        C.hline(cell, 22, 25, ty - 2, red)
        C.px(cell, 21, ty - 1, redd)
        C.vline(cell, 19, ty - 1, ty + 1, red)
        C.vline(cell, 18, ty, ty + 3, red)
        C.px(cell, 18, ty + 3, redd)
    else:  # back
        # full-helm back: cover the exposed skin below the helmet band
        C.rect(cell, 20, ty + 4, 8, 3, C.STEEL)
        C.hline(cell, 20, 27, ty + 6, C.STEEL_DARK)
        # plume crest + tail hanging down the back of the helm
        C.rect(cell, CX - 1, ty - 3, 2, 3, red)
        C.rect(cell, CX - 1, ty, 2, 5, red)
        C.hline(cell, CX - 1, CX, ty + 4, redd)
    if _is_attack_row(row) and facing in ("front", "back") and frame >= 2:
        _sword_frontback_fix(cell, facing, frame)
    C.outline(cell)
    return cell


# ---------------------------------------------------------------------------
# Barbarian — broad, bare chest, fur pants, wild hair, axe, warpaint
# ---------------------------------------------------------------------------

def barbarian_spec() -> dict:
    s = C.default_spec()
    s.update({
        "broad": True,
        "hair": C.HAIR_DARK, "hair_dark": C.CHAR_BLACK,
        "hair_style": "long",
        "shirt": C.SKIN_TAN, "shirt_dark": C.SKIN_DARK,   # bare chest
        "sleeves": C.SKIN_TAN,                             # bare arms
        "pants": C.CLOTH_BROWN, "pants_dark": C.WOOD_DARK,  # fur pants
        "boots": C.WOOD_DARK,
        "weapon": "axe",
        "weapon_color": C.STEEL, "weapon_dark": C.STEEL_DARK,
        "handle_color": C.WOOD,
    })
    return s


def _warpaint(cell, ty, facing):
    """Two CLOTH_RED pixels on the visible face."""
    if facing == "front":
        C.px(cell, CX - 3, ty + 5, C.CLOTH_RED)
        C.px(cell, CX + 3, ty + 5, C.CLOTH_RED)
    elif facing == "side":  # right-facing; cheek slash under the eye
        C.px(cell, CX + 3, ty + 5, C.CLOTH_RED)
        C.px(cell, CX + 1, ty + 5, C.CLOTH_RED)


def _wild_hair(cell, ty, facing):
    """A few dark spikes so the long hair reads unkempt."""
    h = C.HAIR_DARK
    if facing == "front":
        for x in (20, 23, 26):
            C.px(cell, x, ty - 1, h)
        C.px(cell, 28, ty, h)
    elif facing == "side":
        for x in (20, 23, 26):
            C.px(cell, x, ty - 1, h)
    else:  # back
        for x in (20, 22, 25, 27):
            C.px(cell, x, ty - 1, h)
        C.px(cell, 23, ty - 2, h)


def _carried_axe_head(cell, ty, size):
    """Beef up the rig's carried-weapon stub into a readable carried axe:
    lengthen the haft up past the hip and hang a proper head off it.
    Haft sits at x=32 for broad rigs (cx + bw//2 + 2)."""
    C.vline(cell, 32, ty + 9, ty + 14, C.WOOD)
    h = size + 1  # blade height: bigger axe for the chief
    C.rect(cell, 31, ty + 8, 3, h, C.STEEL)
    C.px(cell, 33, ty + 8, C.STEEL_LIGHT)
    C.px(cell, 31, ty + 8 + h - 1, C.STEEL_DARK)
    C.px(cell, 32, ty + 8 + h - 1, C.STEEL_DARK)


def barbarian_post(cell, row, frame):
    facing = _facing(row)
    if facing == "death":
        return cell
    ty = TOP_Y + _bob(row, frame)
    _wild_hair(cell, ty, facing)
    _warpaint(cell, ty, facing)
    # leather baldric across the bare chest (axe strap)
    if facing in ("front", "back"):
        for i in range(5):
            C.px(cell, CX + 2 - i, ty + 9 + i, C.CLOTH_BROWN)
    if _is_move_row(row):
        _carried_axe_head(cell, ty, 2)
    if _is_attack_row(row) and facing in ("front", "back") and frame >= 2:
        _axe_frontback_fix(cell, facing, frame, big=False)
    C.outline(cell)
    return cell


# ---------------------------------------------------------------------------
# Barbarian chief — horned helm, fur cape, bigger axe
# ---------------------------------------------------------------------------

def chief_spec() -> dict:
    s = barbarian_spec()
    s.update({
        "hair_style": "horned",
        "hat_color": C.STEEL_DARK, "hat_dark": C.STONE_BLUE_DARK,
        "cape": C.CLOTH_BROWN, "cape_dark": C.WOOD_DARK,   # fur cape (back view)
        "beard": C.HAIR_DARK,
    })
    return s


# Axe-head tip positions per attack frame, mirroring common._draw_weapon
# (cx=24, cy=TOP_Y; attack rows have no bob).
_AXE_TIPS = {0: (CX + 5, TOP_Y + 2), 1: (CX + 9, TOP_Y + 4),
             2: (CX + 11, TOP_Y + 10), 3: (CX + 8, TOP_Y + 14)}


def chief_post(cell, row, frame):
    facing = _facing(row)
    if facing == "death":
        return cell
    ty = TOP_Y + _bob(row, frame)
    _warpaint(cell, ty, facing)
    # longer horns curving outward
    C.px(cell, 17, ty - 2, C.CLOTH_WHITE)
    C.px(cell, 30, ty - 2, C.CLOTH_WHITE)
    if facing == "back":
        # dark hair spilling below the helmet band
        C.rect(cell, 20, ty + 4, 8, 3, C.HAIR_DARK)
    if _is_move_row(row):
        _carried_axe_head(cell, ty, 3)
    if _is_attack_row(row):
        if facing == "side" or frame < 2:
            # bigger axe: grow the 3x3 rig head into a 4x5 blade
            tx0, ty0 = _AXE_TIPS[frame]
            C.rect(cell, tx0, ty0 - 1, 4, 5, C.STEEL)
            C.vline(cell, tx0 + 3, ty0 - 1, ty0 + 3, C.STEEL_DARK)
            C.px(cell, tx0 + 1, ty0 + 1, C.STEEL_DARK)
        else:
            _axe_frontback_fix(cell, facing, frame, big=True)
    C.outline(cell)
    return cell


# ---------------------------------------------------------------------------
# Royal guard — blue/gold parade uniform, tall halberd
# ---------------------------------------------------------------------------

def guard_spec() -> dict:
    s = C.default_spec()
    s.update({
        "hair_style": "helmet",
        "hat_color": C.STEEL_LIGHT, "hat_dark": C.STEEL_DARK,
        "shirt": C.ROOF_BLUE, "shirt_dark": C.ROOF_BLUE_DARK,
        "sleeves": C.ROOF_BLUE,
        "pants": C.ROOF_BLUE_DARK, "pants_dark": C.STONE_BLUE_DARK,
        "boots": C.WOOD_DARK,
        "belt": C.GOLD,
        "weapon": "halberd",
        "weapon_color": C.STEEL_LIGHT, "weapon_dark": C.STEEL_DARK,
        "handle_color": C.WOOD,
    })
    return s


def _parade_halberd(cell):
    """Full-length upright halberd, planted at the guard's side (x=31).
    Fixed to the ground so it doesn't bob with the idle animation."""
    C.vline(cell, 31, 17, 37, C.WOOD)
    C.px(cell, 31, 37, C.GOLD)                 # butt cap
    C.rect(cell, 30, 17, 3, 3, C.STEEL_LIGHT)  # blade
    C.px(cell, 29, 18, C.STEEL_LIGHT)          # blade hook
    C.vline(cell, 32, 17, 19, C.STEEL_DARK)
    C.px(cell, 31, 15, C.STEEL_LIGHT)          # top spike
    C.px(cell, 31, 16, C.STEEL_LIGHT)
    C.px(cell, 31, 20, C.GOLD)                 # gold collar


def guard_post(cell, row, frame):
    facing = _facing(row)
    if facing == "death":
        return cell
    ty = TOP_Y + _bob(row, frame)
    # gold brow band on the helmet (all facings)
    C.hline(cell, 20, 27, ty + 3, C.GOLD)
    if facing == "front":
        C.px(cell, CX, ty + 9, C.GOLD)   # tunic buttons
        C.px(cell, CX, ty + 11, C.GOLD)
    if facing == "back":
        # full-helm back: cover exposed skin below the helmet
        C.rect(cell, 20, ty + 4, 8, 3, C.STEEL_LIGHT)
        C.hline(cell, 20, 27, ty + 6, C.STEEL_DARK)
    if _is_move_row(row):
        _parade_halberd(cell)
    if _is_attack_row(row):
        # ground the rig's halberd haft + dress it up
        C.vline(cell, 31, TOP_Y + 17, 37, C.WOOD)
        C.px(cell, 31, 37, C.GOLD)
        C.px(cell, 31, TOP_Y + 5, C.GOLD)  # collar under the blade
    C.outline(cell)
    return cell


# ---------------------------------------------------------------------------

SHEETS = [
    ("char_knight.png", knight_spec, knight_post),
    ("char_barbarian.png", barbarian_spec, barbarian_post),
    ("char_barbarian_chief.png", chief_spec, chief_post),
    ("char_royal_guard.png", guard_spec, guard_post),
]


def main() -> None:
    for filename, spec_fn, post in SHEETS:
        sheet = C.build_sheet(spec_fn(), post=post)
        C.save(sheet, filename, expect_size=(C.SHEET_W, C.SHEET_H))


if __name__ == "__main__":
    main()
