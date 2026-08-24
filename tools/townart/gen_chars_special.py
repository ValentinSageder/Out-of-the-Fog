"""Generator: special / noble character sheets for the town expansion.

Writes the five 288x480 Mystic-Woods-layout sheets (CONTRACTS.md §2d):
  char_merchant.png           pack + staff, purple/gold clothes, red cap
  char_venetian_noble.png     doge: white/gold robes, corno cap (post pixels)
  char_dwarf.png              short+broad, braided beard w/ gold rings, hammer
  char_emperor.png            crown, crimson mantle w/ gold trim, cape
  char_noble_drachenstein.png blue/silver elegant noble, silver-grey hair

Run: python3 tools/townart/gen_chars_special.py
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common


# ---------------------------------------------------------------------------
# Private helpers (post-processing runs per finished 48x48 cell)
# ---------------------------------------------------------------------------

_FRONT_ROWS = (common.ROW_FRONT_IDLE, common.ROW_FRONT_WALK,
               common.ROW_FRONT_ATTACK)
_SIDE_ROWS = (common.ROW_SIDE_IDLE, common.ROW_SIDE_WALK,
              common.ROW_SIDE_ATTACK)
_BACK_ROWS = (common.ROW_BACK_IDLE, common.ROW_BACK_WALK,
              common.ROW_BACK_ATTACK)


def _row_facing(row: int) -> str:
    if row in _FRONT_ROWS:
        return "front"
    if row in _SIDE_ROWS:
        return "side"
    if row in _BACK_ROWS:
        return "back"
    return "death"


def _row_bob(row: int, frame: int) -> int:
    """Mirror of the bob offsets applied inside draw_character_cell."""
    if row in (common.ROW_FRONT_IDLE, common.ROW_SIDE_IDLE,
               common.ROW_BACK_IDLE):
        return [0, 0, 1, 1, 0, 0][frame % 6]
    if row in (common.ROW_FRONT_WALK, common.ROW_SIDE_WALK,
               common.ROW_BACK_WALK):
        return [0, 1, 0, 0, 1, 0][frame % 6]
    return 0


def _geom(spec, row, frame):
    """cx, hx (head left), top_y (head top incl. bob), ty (torso top),
    bw, torso_h, head_w, head_h for this cell."""
    bw, torso_h, leg_h, head_w, head_h = common._body_metrics(spec)
    top_y = common.FEET_Y - (head_h + torso_h + leg_h) + _row_bob(row, frame)
    cx = common.CENTER_X
    return (cx, cx - head_w // 2, top_y, top_y + head_h, bw, torso_h,
            head_w, head_h)


def _cover_back_head(cell, hx, top_y, head_w, color, dark):
    """The rig leaves bare skin under caps/crowns on back rows — cover it."""
    common.rect(cell, hx, top_y + 3, head_w, 3, color)
    common.hline(cell, hx, hx + head_w - 1, top_y + 5, dark)


# ---------------------------------------------------------------------------
# Merchant — brown backpack + bedroll, staff, purple/gold clothes, red cap
# ---------------------------------------------------------------------------

def merchant_spec() -> dict:
    s = common.default_spec()
    s.update(
        hair=common.HAIR_BROWN, hair_dark=common.HAIR_DARK,
        hair_style="cap",
        hat_color=common.CLOTH_RED, hat_dark=common.CLOTH_RED_DARK,
        shirt=common.CLOTH_PURPLE, shirt_dark=common.STONE_BLUE_DARK,
        sleeves=common.CLOTH_PURPLE,
        apron=common.GOLD, belt=common.GOLD,
        pants=common.CLOTH_BROWN, pants_dark=common.WOOD_DARK,
        boots=common.WOOD_DARK,
        pack=common.WOOD,
        weapon="staff", weapon_color=common.WOOD_LIGHT,
        weapon_dark=common.WOOD_DARK, handle_color=common.WOOD,
    )
    return s


def merchant_post(spec):
    def post(cell, row, frame):
        facing = _row_facing(row)
        if facing == "death":
            return cell
        cx, hx, top_y, ty, bw, torso_h, head_w, head_h = _geom(spec, row,
                                                               frame)
        if facing == "back":
            _cover_back_head(cell, hx, top_y, head_w, spec["hat_color"],
                             spec["hat_dark"])
            # big centered backpack with flap + bedroll on top
            common.rect(cell, cx - 4, ty, 8, torso_h - 1, common.WOOD)
            common.hline(cell, cx - 4, cx + 3, ty + 1, common.WOOD_DARK)
            common.hline(cell, cx - 4, cx + 3, ty + torso_h - 2,
                         common.WOOD_DARK)
            common.px(cell, cx, ty + 2, common.GOLD)  # buckle
            common.rect(cell, cx - 5, ty - 2, 10, 2, common.CLOTH_RED_DARK)
            common.px(cell, cx - 5, ty - 2, common.CLOTH_RED)
            common.px(cell, cx + 4, ty - 2, common.CLOTH_RED)
        elif facing == "side":
            # bedroll above the side-view pack (pack sits at tx-4)
            common.rect(cell, cx - bw // 2 - 4, ty - 3, 5, 2,
                        common.CLOTH_RED_DARK)
        common.outline(cell)
        return cell
    return post


# ---------------------------------------------------------------------------
# Venetian noble — doge-style white/gold robes, corno ducale cap
# ---------------------------------------------------------------------------

def venetian_spec() -> dict:
    s = common.default_spec()
    s.update(
        hair=common.HAIR_GREY, hair_dark=common.STEEL_DARK,
        hair_style="cap",
        hat_color=common.GOLD, hat_dark=common.GOLD_DARK,
        shirt=common.CLOTH_WHITE, shirt_dark=common.MARBLE_DARK,
        sleeves=common.CLOTH_WHITE,
        apron=common.GOLD, belt=common.GOLD_DARK,
        pants=common.CLOTH_WHITE, pants_dark=common.MARBLE_DARK,
        boots=common.GOLD_DARK,
        weapon=None,
    )
    return s


def venetian_post(spec):
    hat, hatd, hatl = common.GOLD, common.GOLD_DARK, common.GOLD_LIGHT

    def post(cell, row, frame):
        facing = _row_facing(row)
        if facing == "death":
            return cell
        cx, hx, top_y, ty, bw, torso_h, head_w, head_h = _geom(spec, row,
                                                               frame)
        if facing in ("front", "back"):
            if facing == "back":
                _cover_back_head(cell, hx, top_y, head_w, hat, hatd)
            # corno dome rising from the cap
            common.rect(cell, cx - 2, top_y - 1, 5, 1, hat)
            common.rect(cell, cx - 1, top_y - 2, 3, 1, hat)
            common.px(cell, cx, top_y - 3, hatl)
        else:  # side (right-facing): horn leans toward the back (left)
            common.rect(cell, hx, top_y - 1, 5, 1, hat)
            common.rect(cell, hx, top_y - 2, 3, 1, hat)
            common.px(cell, hx + 1, top_y - 3, hatl)
        common.outline(cell)
        return cell
    return post


# ---------------------------------------------------------------------------
# Dwarf — short + broad, long braided beard with gold rings, war hammer
# ---------------------------------------------------------------------------

def dwarf_spec() -> dict:
    s = common.default_spec()
    s.update(
        short=True, broad=True,
        hair=common.HAIR_RED, hair_dark=common.HAIR_DARK,
        hair_style="short",
        beard=common.HAIR_RED,
        shirt=common.WOOD_LIGHT, shirt_dark=common.WOOD,
        sleeves=common.WOOD_LIGHT,
        belt=common.GOLD,
        pants=common.WOOD_DARK, pants_dark=common.HAIR_DARK,
        boots=common.HAIR_DARK,
        weapon="hammer", weapon_color=common.STEEL,
        weapon_dark=common.STEEL_DARK, handle_color=common.WOOD,
    )
    return s


def dwarf_post(spec):
    beard = spec["beard"]
    band = common.GOLD_LIGHT

    def post(cell, row, frame):
        facing = _row_facing(row)
        if facing == "death":
            return cell
        cx, hx, top_y, ty, bw, torso_h, head_w, head_h = _geom(spec, row,
                                                               frame)
        dark = spec["hair_dark"]
        if facing == "front":
            # big full-width beard mass tapering to a point over the chest
            common.hline(cell, hx, hx + head_w - 1, top_y + 6, beard)
            common.rect(cell, hx + 1, top_y + 7, head_w - 2, 2, beard)
            common.rect(cell, hx + 2, top_y + 9, head_w - 4, 1, beard)
            common.rect(cell, cx - 2, top_y + 10, 4, 1, beard)
            common.hline(cell, cx - 1, cx, top_y + 11, dark)
            # two hanging braids with gold rings and dark tips
            for bx in (cx - 4, cx + 3):
                common.rect(cell, bx, top_y + 10, 2, 3, beard)
                common.rect(cell, bx, top_y + 11, 2, 1, band)
                common.rect(cell, bx, top_y + 13, 2, 1, dark)
        elif facing == "side":
            # jutting side beard + one braid
            common.rect(cell, cx, top_y + 8, 5, 2, beard)
            common.hline(cell, cx + 1, cx + 3, top_y + 9, dark)
            common.rect(cell, cx + 2, top_y + 10, 2, 3, beard)
            common.rect(cell, cx + 2, top_y + 11, 2, 1, band)
            common.px(cell, cx + 2, top_y + 12, dark)
            common.px(cell, cx + 3, top_y + 12, dark)
        common.outline(cell)
        return cell
    return post


# ---------------------------------------------------------------------------
# Emperor — crown, crimson mantle with gold trim, cape, grey beard, no weapon
# ---------------------------------------------------------------------------

def emperor_spec() -> dict:
    s = common.default_spec()
    s.update(
        hair=common.HAIR_GREY, hair_dark=common.STEEL_DARK,
        hair_style="crown",
        beard=common.HAIR_GREY,
        shirt=common.CLOTH_RED, shirt_dark=common.CLOTH_RED_DARK,
        sleeves=common.CLOTH_RED,
        apron=common.GOLD, belt=common.GOLD,
        pants=common.CLOTH_RED_DARK, pants_dark=common.HAIR_DARK,
        boots=common.GOLD_DARK,
        cape=common.CLOTH_RED, cape_dark=common.CLOTH_RED_DARK,
        weapon=None,
    )
    return s


def emperor_post(spec):
    def post(cell, row, frame):
        facing = _row_facing(row)
        if facing == "death":
            return cell
        cx, hx, top_y, ty, bw, torso_h, head_w, head_h = _geom(spec, row,
                                                               frame)
        tx = cx - bw // 2
        if facing == "back":
            _cover_back_head(cell, hx, top_y, head_w, spec["hair"],
                             spec["hair_dark"])
            # gold hem on the cape
            common.hline(cell, tx - 1, tx + bw, ty + torso_h + 1,
                         common.GOLD_DARK)
        else:
            # gold collar line on the mantle
            common.hline(cell, tx, tx + bw - 1, ty, common.GOLD_DARK)
            if facing == "front":
                common.px(cell, cx, top_y, common.CLOTH_RED)  # crown jewel
        common.outline(cell)
        return cell
    return post


# ---------------------------------------------------------------------------
# Noble of Drachenstein — blue/silver, long silver-grey hair, silver cape
# ---------------------------------------------------------------------------

def drachenstein_spec() -> dict:
    s = common.default_spec()
    s.update(
        hair=common.HAIR_GREY, hair_dark=common.STEEL_DARK,
        hair_style="long",
        shirt=common.CLOTH_BLUE, shirt_dark=common.CLOTH_BLUE_DARK,
        sleeves=common.CLOTH_BLUE,
        apron=common.STEEL_LIGHT, belt=common.STEEL,
        pants=common.STONE_BLUE, pants_dark=common.STONE_BLUE_DARK,
        boots=common.STEEL_DARK,
        cape=common.STEEL_LIGHT, cape_dark=common.STEEL_DARK,
        weapon=None,
    )
    return s


def drachenstein_post(spec):
    def post(cell, row, frame):
        facing = _row_facing(row)
        if facing in ("front", "side"):
            cx, hx, top_y, ty, bw, torso_h, head_w, head_h = _geom(
                spec, row, frame)
            tx = cx - bw // 2
            # silver collar trim on the doublet
            common.hline(cell, tx, tx + bw - 1, ty, common.STEEL_LIGHT)
            common.outline(cell)
        return cell
    return post


# ---------------------------------------------------------------------------

SHEETS = (
    ("char_merchant.png", merchant_spec, merchant_post),
    ("char_venetian_noble.png", venetian_spec, venetian_post),
    ("char_dwarf.png", dwarf_spec, dwarf_post),
    ("char_emperor.png", emperor_spec, emperor_post),
    ("char_noble_drachenstein.png", drachenstein_spec, drachenstein_post),
)


def main() -> int:
    for filename, spec_fn, post_fn in SHEETS:
        spec = spec_fn()
        post = post_fn(spec) if post_fn else None
        sheet = common.build_sheet(spec, post=post)
        common.save(sheet, filename,
                    expect_size=(common.SHEET_W, common.SHEET_H))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
