"""Notable-character sheets: merchant, venetian noble, dwarf, emperor,
noble Drachenstein. Five 288x480 Mystic-Woods-layout sheets built on the
shared rig in common.py, with per-character post passes for signature
details (doge cap, braided beard beads, gold cape hems, robes...).

Deterministic; python3 gen_chars_notables.py from tools/townart.
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import common as C

# ---------------------------------------------------------------------------
# Rig geometry mirror (read-only; matches common.draw_character_cell math)
# ---------------------------------------------------------------------------

ROW_FACING = {0: "front", 1: "side", 2: "back", 3: "front", 4: "side",
              5: "back", 6: "front", 7: "side", 8: "back", 9: "death"}
ROW_POSE = {0: "idle", 1: "idle", 2: "idle", 3: "walk", 4: "walk", 5: "walk",
            6: "attack", 7: "attack", 8: "attack", 9: "death"}


def _bob(row: int, frame: int) -> int:
    pose = ROW_POSE[row]
    if pose == "idle":
        return [0, 0, 1, 1, 0, 0][frame % 6]
    if pose == "walk":
        return [0, 1, 0, 0, 1, 0][frame % 6]
    return 0


def geom(spec: dict, row: int, frame: int) -> dict:
    """Positions of head/torso/legs inside a 48x48 cell for this frame."""
    bw, torso_h, leg_h, head_w, head_h = C._body_metrics(spec)
    top_y = C.FEET_Y - (head_h + torso_h + leg_h) + _bob(row, frame)
    cx = C.CENTER_X
    return {
        "cx": cx, "hx": cx - head_w // 2, "top_y": top_y,
        "head_w": head_w, "head_h": head_h,
        "tx": cx - bw // 2, "ty": top_y + head_h, "bw": bw,
        "torso_h": torso_h, "leg_h": leg_h,
        "legs_y": top_y + head_h + torso_h,
        "facing": ROW_FACING[row], "pose": ROW_POSE[row],
    }


def clear_rect(cell, x, y, w, h) -> None:
    """Erase a region to full transparency (for fixing rig overdraw)."""
    for yy in range(int(y), int(y + h)):
        for xx in range(int(x), int(x + w)):
            if 0 <= xx < cell.width and 0 <= yy < cell.height:
                cell.putpixel((xx, yy), (0, 0, 0, 0))


def fill_back_head(cell, g, color, shade) -> None:
    """The rig leaves the back of the head skin-colored under caps/crowns/
    helmets; cover it so the back view reads correctly."""
    hx, top_y, head_w = g["hx"], g["top_y"], g["head_w"]
    C.rect(cell, hx, top_y + 3, head_w, 4, color)
    C.hline(cell, hx, hx + head_w - 1, top_y + 6, shade)


# ---------------------------------------------------------------------------
# 1. Traveling merchant — green jacket + cap, backpack, walking staff
# ---------------------------------------------------------------------------

def build_merchant() -> None:
    spec = C.default_spec()
    spec.update({
        "hair": C.HAIR_BROWN, "hair_dark": C.HAIR_DARK,
        "hair_style": "cap",
        "hat_color": C.CLOTH_GREEN, "hat_dark": C.CLOTH_GREEN_DARK,
        "shirt": C.CLOTH_GREEN, "shirt_dark": C.CLOTH_GREEN_DARK,
        "pants": C.CLOTH_BROWN, "pants_dark": C.WOOD_DARK,
        "boots": C.WOOD_DARK,
        "belt": C.GOLD,
        "pack": C.WOOD_LIGHT,
        "weapon": "staff",
        "weapon_color": C.WOOD_LIGHT, "weapon_dark": C.WOOD_DARK,
        "handle_color": C.WOOD,
    })

    def post(cell, row, frame):
        if row == 9:
            return cell
        g = geom(spec, row, frame)
        hx, top_y, tx, ty = g["hx"], g["top_y"], g["tx"], g["ty"]
        torso_h = g["torso_h"]
        if g["facing"] == "back":
            fill_back_head(cell, g, C.HAIR_BROWN, C.HAIR_DARK)
            if ROW_POSE[row] != "attack":
                # detach the pack from the head: hair row above, dark flap
                C.rect(cell, tx + 1, ty - 1, 5, 1, C.HAIR_BROWN)
                C.hline(cell, tx + 1, tx + 5, ty, C.WOOD_DARK)
        elif g["facing"] == "side" and ROW_POSE[row] != "attack":
            # cap tail draping down the back of the head
            C.vline(cell, hx, top_y + 3, top_y + 5, C.CLOTH_GREEN)
            C.vline(cell, hx + 1, top_y + 3, top_y + 4, C.CLOTH_GREEN)
            # pack: cut it free of the head and restore the torso edge
            clear_rect(cell, tx - 4, ty - 1, 4, 1)
            C.px(cell, tx, ty - 1, spec["skin"])
            C.vline(cell, tx, ty, ty + torso_h - 2, C.CLOTH_GREEN)
            C.hline(cell, tx - 4, tx - 1, ty, C.WOOD_DARK)      # flap
            C.hline(cell, tx - 4, tx - 1, ty + 3, C.WOOD_DARK)  # strap
        if ROW_POSE[row] != "attack":
            # tall planted walking staff in the right hand (extends the
            # rig's small hip-stick at the same column: reads as one pole)
            sx = g["cx"] + g["bw"] // 2 + 2
            C.vline(cell, sx, ty - 2, C.FEET_Y - 1, C.WOOD)
            C.px(cell, sx, ty - 3, C.GOLD)          # brass knob
            C.px(cell, sx, C.FEET_Y - 6, C.WOOD_DARK)    # grip wrap
        C.outline(cell)
        return cell

    sheet = C.build_sheet(spec, post)
    C.save(sheet, "char_merchant.png", expect_size=(C.SHEET_W, C.SHEET_H))


# ---------------------------------------------------------------------------
# 2. Venetian noble — purple + gold doge robes, corno ducale cap
# ---------------------------------------------------------------------------

def build_venetian_noble() -> None:
    spec = C.default_spec()
    spec.update({
        "hair": C.HAIR_GREY, "hair_dark": C.CLOTH_GREY,
        "hair_style": "cap",
        "hat_color": C.CLOTH_PURPLE, "hat_dark": C.STONE_BLUE_DARK,
        "shirt": C.CLOTH_PURPLE, "shirt_dark": C.STONE_BLUE_DARK,
        "sleeves": C.CLOTH_WHITE,          # ermine cuffs
        "pants": C.CLOTH_PURPLE, "pants_dark": C.STONE_BLUE_DARK,
        "boots": C.WOOD_DARK,
        "belt": C.GOLD,
        "weapon": None,
    })

    def post(cell, row, frame):
        if row == 9:
            return cell
        g = geom(spec, row, frame)
        hx, top_y, head_w = g["hx"], g["top_y"], g["head_w"]
        cx, ty, legs_y, leg_h = g["cx"], g["ty"], g["legs_y"], g["leg_h"]
        if g["facing"] == "back":
            fill_back_head(cell, g, C.HAIR_GREY, C.CLOTH_GREY)
        # corno ducale: gold band along the cap brim + rear horn bump
        C.hline(cell, hx, hx + head_w - 1, top_y + 2, C.GOLD)
        if g["facing"] == "side":   # faces right; horn points up-back (left)
            C.px(cell, hx + 1, top_y - 1, C.CLOTH_PURPLE)
            C.px(cell, hx + 2, top_y - 1, C.CLOTH_PURPLE)
            C.px(cell, hx + 2, top_y - 2, C.CLOTH_PURPLE)
            # cap draping down the back of the head
            C.vline(cell, hx, top_y + 3, top_y + 5, C.CLOTH_PURPLE)
            C.vline(cell, hx + 1, top_y + 3, top_y + 4, C.CLOTH_PURPLE)
        else:
            C.rect(cell, cx - 1, top_y - 2, 2, 2, C.CLOTH_PURPLE)
        # gold trim column down the robe front
        if g["facing"] == "front":
            C.vline(cell, cx, ty + 1, ty + 3, C.GOLD)
        # floor-length robe skirt over the legs, gold hem, feet peeking
        if g["facing"] == "side":
            C.rect(cell, cx - 4, legs_y, 8, leg_h - 2, C.CLOTH_PURPLE)
            C.hline(cell, cx - 4, cx + 3, legs_y + leg_h - 3, C.GOLD)
        else:
            C.rect(cell, cx - 4, legs_y, 9, leg_h - 2, C.CLOTH_PURPLE)
            C.hline(cell, cx - 4, cx + 4, legs_y + leg_h - 3, C.GOLD)
        C.outline(cell)
        return cell

    sheet = C.build_sheet(spec, post)
    C.save(sheet, "char_venetian_noble.png",
           expect_size=(C.SHEET_W, C.SHEET_H))


# ---------------------------------------------------------------------------
# 3. Dwarf — short + broad, steel helmet, braided red beard, hammer
# ---------------------------------------------------------------------------

def build_dwarf() -> None:
    spec = C.default_spec()
    spec.update({
        "hair": C.HAIR_RED, "hair_dark": C.HAIR_DARK,
        "hair_style": "helmet",
        "hat_color": C.STEEL, "hat_dark": C.STEEL_DARK,
        "beard": C.HAIR_RED,
        "shirt": C.CLOTH_BROWN, "shirt_dark": C.WOOD_DARK,
        "sleeves": C.STEEL,               # mail sleeves
        "pants": C.CLOTH_BROWN, "pants_dark": C.WOOD_DARK,
        "boots": C.WOOD_DARK,
        "belt": C.WOOD_DARK,
        "weapon": "hammer",
        "weapon_color": C.STEEL, "weapon_dark": C.STEEL_DARK,
        "handle_color": C.WOOD,
        "broad": True, "short": True,
    })

    def post(cell, row, frame):
        if row == 9:
            return cell
        g = geom(spec, row, frame)
        hx, head_w, cx, ty = g["hx"], g["head_w"], g["cx"], g["ty"]
        top_y = g["top_y"]
        if g["facing"] == "front":
            # beard flows over the chest, split into two braids with beads
            C.rect(cell, hx + 1, ty, head_w - 2, 1, C.HAIR_RED)
            for bx in (hx + 2, hx + head_w - 3):
                C.vline(cell, bx, ty + 1, ty + 2, C.HAIR_RED)
                C.px(cell, bx, ty + 3, C.GOLD)         # 2 gold beads
            C.px(cell, cx, ty + 1, C.HAIR_DARK)        # braid parting
        elif g["facing"] == "side":
            C.vline(cell, cx + 2, ty, ty + 1, C.HAIR_RED)
            C.px(cell, cx + 2, ty + 2, C.GOLD)
        else:  # back: helmet covers the whole skull
            C.rect(cell, hx + 1, top_y + 4, head_w - 2, 3, C.STEEL)
            C.hline(cell, hx + 1, hx + head_w - 2, top_y + 6, C.STEEL_DARK)
        if ROW_POSE[row] == "attack" and g["facing"] in ("front", "back"):
            # the rig anchors the hammer head to side-swing coordinates on
            # frames 2/3; for front/back it floats detached — remove it and
            # (front strike) re-seat it on the end of the swing.
            hand_y = top_y + 11
            if frame == 2:
                clear_rect(cell, 34, top_y + 9, 5, 5)
                if g["facing"] == "front":
                    C.rect(cell, 22, top_y + 12, 3, 3, C.STEEL)
                    C.px(cell, 23, top_y + 13, C.STEEL_DARK)
            elif frame == 3:
                clear_rect(cell, 31, top_y + 13, 5, 5)
                if g["facing"] == "front":
                    C.rect(cell, 24, hand_y + 6, 3, 3, C.STEEL)
                    C.px(cell, 25, hand_y + 7, C.STEEL_DARK)
        C.outline(cell)
        return cell

    sheet = C.build_sheet(spec, post)
    C.save(sheet, "char_dwarf.png", expect_size=(C.SHEET_W, C.SHEET_H))


# ---------------------------------------------------------------------------
# 4. Emperor — crown, white + gold garb, crimson mantle, ornate gold sword
# ---------------------------------------------------------------------------

def build_emperor() -> None:
    spec = C.default_spec()
    spec.update({
        "hair": C.HAIR_GREY, "hair_dark": C.CLOTH_GREY,
        "hair_style": "crown",
        "beard": C.HAIR_GREY,
        "shirt": C.CLOTH_WHITE, "shirt_dark": C.MARBLE_DARK,
        "pants": C.CLOTH_WHITE, "pants_dark": C.MARBLE_DARK,
        "boots": C.GOLD_DARK,
        "belt": C.GOLD,
        "cape": C.CLOTH_RED, "cape_dark": C.CLOTH_RED_DARK,
        "weapon": "sword",
        "weapon_color": C.GOLD_LIGHT, "weapon_dark": C.GOLD,
        "handle_color": C.GOLD_DARK,
    })

    def post(cell, row, frame):
        if row == 9:
            return cell
        g = geom(spec, row, frame)
        tx, ty, bw, torso_h = g["tx"], g["ty"], g["bw"], g["torso_h"]
        cx = g["cx"]
        if g["facing"] == "back":
            fill_back_head(cell, g, C.HAIR_GREY, C.CLOTH_GREY)
            # gold hem along the bottom of the crimson mantle
            C.hline(cell, tx - 1, tx + bw, ty + torso_h + 2, C.GOLD)
        elif g["facing"] == "front":
            # mantle draped over the shoulders + gold clasp and trim
            C.hline(cell, tx, tx + bw - 1, ty, C.CLOTH_RED)
            for sx in (tx, tx + bw - 1):
                C.px(cell, sx, ty + 1, C.CLOTH_RED)
                C.px(cell, sx, ty + 2, C.CLOTH_RED_DARK)
            C.px(cell, cx, ty, C.GOLD)                 # clasp
            C.vline(cell, cx, ty + 1, ty + 4, C.GOLD)  # trim column
        else:  # side: mantle flowing behind (faces right; behind = left)
            C.rect(cell, tx - 2, ty, 2, torso_h + 2, C.CLOTH_RED)
            C.vline(cell, tx - 2, ty, ty + torso_h + 1, C.CLOTH_RED_DARK)
            C.hline(cell, tx - 2, tx - 1, ty + torso_h + 2, C.GOLD)
            C.px(cell, cx + 3, ty, C.GOLD)             # clasp
        C.outline(cell)
        return cell

    sheet = C.build_sheet(spec, post)
    C.save(sheet, "char_emperor.png", expect_size=(C.SHEET_W, C.SHEET_H))


# ---------------------------------------------------------------------------
# 5. Noble Drachenstein — silver-blue house colors, long blonde hair, sword
# ---------------------------------------------------------------------------

def build_noble_drachenstein() -> None:
    spec = C.default_spec()
    spec.update({
        "hair": C.HAIR_BLONDE, "hair_dark": C.THATCH_DARK,
        "hair_style": "long",
        "shirt": C.ROOF_BLUE, "shirt_dark": C.ROOF_BLUE_DARK,
        "pants": C.STONE_BLUE, "pants_dark": C.STONE_BLUE_DARK,
        "boots": C.STEEL_DARK,
        "belt": C.STEEL_LIGHT,
        "cape": C.ROOF_BLUE, "cape_dark": C.ROOF_BLUE_DARK,
        "weapon": "sword",
        "weapon_color": C.STEEL_LIGHT, "weapon_dark": C.STEEL_DARK,
        "handle_color": C.WOOD_DARK,
    })

    def post(cell, row, frame):
        if row == 9:
            return cell
        g = geom(spec, row, frame)
        tx, ty, bw, torso_h = g["tx"], g["ty"], g["bw"], g["torso_h"]
        cx = g["cx"]
        if g["facing"] == "back":
            # silver hem on the blue cape
            C.hline(cell, tx - 1, tx + bw, ty + torso_h + 2, C.STEEL_LIGHT)
        elif g["facing"] == "front":
            # silver pauldrons on both shoulders
            C.rect(cell, tx - 1, ty, 2, 2, C.STEEL_LIGHT)
            C.rect(cell, tx + bw - 1, ty, 2, 2, C.STEEL_LIGHT)
            C.px(cell, cx, ty, C.STEEL_LIGHT)          # collar clasp
            C.px(cell, cx, ty + 1, C.STEEL_LIGHT)
        else:  # side
            C.rect(cell, cx + bw // 2 - 2, ty, 2, 2, C.STEEL_LIGHT)
        C.outline(cell)
        return cell

    sheet = C.build_sheet(spec, post)
    C.save(sheet, "char_noble_drachenstein.png",
           expect_size=(C.SHEET_W, C.SHEET_H))


# ---------------------------------------------------------------------------

def main() -> None:
    build_merchant()
    build_venetian_noble()
    build_dwarf()
    build_emperor()
    build_noble_drachenstein()


if __name__ == "__main__":
    main()
