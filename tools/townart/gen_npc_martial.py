#!/usr/bin/env python3
"""Fighters, guards and raiders, in the player's exact art style.

Uses the NPC toolkit that lives in gen_npc_folk.py (colour-substitution of the
14-colour Mystic Woods player sheet + head-anchored overlays); see that file's
docstring for the technique.  This module adds the martial-only overlays:
helmets with nasal bars and visor slits, pauldrons and horned war-helms.

Run: python3 gen_npc_martial.py
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import townstyle as T  # noqa: E402
import gen_npc_folk as B  # noqa: E402  (shared NPC toolkit)

from gen_npc_folk import (  # noqa: E402
    BOOT_BLACK, BOOT_BROWN, BOOT_DARK, BOOT_TAN, BRONZE, CL_ASH, CL_BLUE,
    CL_BROWN, CL_CHARCOAL, CL_CRIMSON, CL_FLAX, CL_FOREST, CL_GOLD, CL_GREEN,
    CL_GREY, CL_LEATHER, CL_LINEN, CL_NAVY, CL_OLIVE, CL_RED, CL_RUST,
    CL_SACK, CL_SLATE, CL_UMBER, CL_WHITE, FUR, FUR_DARK, FUR_PALE,
    GOLD, GOLD_DEEP,
    HAIR_BLACK, HAIR_BROWN, HAIR_CHESTNUT, HAIR_COAL, HAIR_DARKBROWN,
    HAIR_FLAX, HAIR_GINGER, HAIR_SANDY, IRON, SKIN_BROWN, SKIN_DEEP,
    SKIN_FAIR, SKIN_OLIVE, SKIN_PALE, SKIN_ROSY, SKIN_TAN, SKIN_WEATHERED,
    STEEL, STEEL_DIM, beard, brim, coronet, dim, facepaint, feather,
    hairline, headwrap, horns, knot, make, moustache, outline_region, plume,
    sash, satchel, stole, swap_band,
)

SHEET_SIZE = B.SHEET_SIZE
CELL = B.CELL

# Faces shut inside a great helm: the "skin" of a closed-helm figure.
SHADOW_FACE = ((78, 78, 88), (54, 54, 64), (34, 34, 42))


# ---------------------------------------------------------------------------
# Martial-only overlays
# ---------------------------------------------------------------------------

def nasal(color, dark=None):
    """Vertical nose guard down the face -- front and side only."""
    d2 = dark or T.tint(color, 0.66)

    def op(ctx):
        if ctx.facing == "back":
            return
        x = ctx.cx + (3 if ctx.facing == "side" else 0)
        for i in range(4):
            T.px(ctx.cell, x, ctx.top + 6 + i, color if i < 3 else d2)
    return op


def visor(slit=(206, 210, 220, 255)):
    """Eye slit of a closed great helm."""
    def op(ctx):
        if ctx.facing == "back":
            return
        y = ctx.top + 8
        if ctx.facing == "side":
            a, b = ctx.cx, ctx.cx + 4
        else:
            a, b = ctx.cx - 3, ctx.cx + 3
        T.hline(ctx.cell, a, b, y, T.C_BLACK)
        T.hline(ctx.cell, a, b, y - 1, slit)
    return op


def helm_rim(color, y_off=5, width=6):
    """Bright band around the brow of a helmet."""
    def op(ctx):
        y = ctx.top + y_off
        T.hline(ctx.cell, ctx.cx - width, ctx.cx + width, y, color)
    return op


def pauldrons(light, dark):
    """Metal shoulder caps -- widen the silhouette of an armoured figure."""
    def op(ctx):
        if ctx.prone:
            return
        y = ctx.top + 13
        if ctx.facing == "side":
            xs = [(ctx.cx - 4, ctx.cx - 2)]
        else:
            xs = [(ctx.cx - 5, ctx.cx - 3), (ctx.cx + 3, ctx.cx + 5)]
        for a, b in xs:
            T.hline(ctx.cell, a, b, y, light)
            T.hline(ctx.cell, a, b, y + 1, dark)
            outline_region(ctx.cell, a - 2, y - 2, b + 2, y + 3)
    return op


def bare_arms(skin_light, skin_mid):
    """Repaint the sleeve pixels as skin -- a bare-armed brawler."""
    def op(ctx):
        if ctx.prone:
            return
        s = ctx.spec
        B.swap_band(ctx.cell, ctx.top + 13, ctx.top + 16,
                    (s["_shirt"][0], s["_shirt"][1]), (skin_light, skin_mid))
    return op


def scar(color=(150, 74, 62, 255)):
    def op(ctx):
        if ctx.facing == "back":
            return
        x = ctx.cx + (3 if ctx.facing == "side" else 2)
        for i in range(3):
            T.px(ctx.cell, x, ctx.top + 7 + i, color)
    return op


# ---------------------------------------------------------------------------
# Roster
# ---------------------------------------------------------------------------

def roster():
    R = []

    def add(name, kind, img):
        R.append((name, kind, img))

    add("char_knight", "closed steel great helm, red cloak", make(
        HAIR_COAL, SHADOW_FACE, STEEL, CL_SLATE, boots=BOOT_BLACK,
        hang=CL_RED, blade=(226, 230, 238, 255),
        ops=[headwrap(STEEL + (255,), dim(STEEL + (255,), 0.66), depth=12,
                      lift=1, rim=False),
             visor(), helm_rim(dim(STEEL + (255,), 0.6)),
             plume(CL_RED + (255,), height=4),
             pauldrons(STEEL + (255,), dim(STEEL + (255,), 0.62)),
             sash(GOLD + (255,))]))

    add("char_barbarian", "bare-chested axeman in a fur mantle", make(
        HAIR_COAL, SKIN_TAN, SKIN_TAN[1], CL_UMBER, boots=BOOT_DARK,
        hang=FUR_PALE, blade=IRON + (255,),
        ops=[facepaint(CL_CRIMSON + (255,), rows=(8, 10)),
             beard(HAIR_COAL + (255,), dim(HAIR_COAL + (255,), 0.7),
                   length=3),
             sash(CL_LEATHER + (255,))]))

    add("char_barbarian_chief", "horned war-helm and fur mantle", make(
        HAIR_COAL, SKIN_WEATHERED, SKIN_WEATHERED[1], CL_UMBER,
        boots=BOOT_DARK, hang=FUR_DARK, blade=IRON + (255,),
        ops=[headwrap(IRON + (255,), dim(IRON + (255,), 0.6), depth=6),
             horns(), helm_rim(BRONZE + (255,), y_off=5, width=5),
             bare_arms(SKIN_WEATHERED[0] + (255,), SKIN_WEATHERED[1] + (255,)),
             beard(HAIR_COAL + (255,), dim(HAIR_COAL + (255,), 0.7),
                   length=4),
             facepaint(CL_RED + (255,), rows=(8, 10))]))

    add("char_royal_guard", "blue and gold parade guard", make(
        HAIR_BROWN, SKIN_FAIR, CL_NAVY, CL_BLUE, boots=BOOT_BLACK,
        hang=CL_NAVY, blade=(226, 230, 238, 255),
        ops=[headwrap(STEEL + (255,), dim(STEEL + (255,), 0.66), depth=7),
             nasal(dim(STEEL + (255,), 0.72)),
             plume(GOLD + (255,), height=3),
             helm_rim(GOLD + (255,), y_off=6, width=5),
             sash(GOLD + (255,)),
             stole(GOLD + (255,), GOLD_DEEP + (255,))]))

    add("char_militia", "levy militiaman, iron skullcap and gambeson", make(
        HAIR_SANDY, SKIN_ROSY, CL_FLAX, CL_UMBER, boots=BOOT_BROWN,
        blade=IRON + (255,),
        ops=[headwrap(IRON + (255,), dim(IRON + (255,), 0.6), depth=5),
             nasal(dim(IRON + (255,), 0.7)),
             hairline(HAIR_SANDY, dim(HAIR_SANDY, 0.7)),
             sash(CL_LEATHER + (255,))]))

    add("char_city_guard", "kettle helm over a blue tabard", make(
        HAIR_DARKBROWN, SKIN_OLIVE, CL_BLUE, CL_SLATE, boots=BOOT_BLACK,
        blade=(226, 230, 238, 255),
        ops=[headwrap(IRON + (255,), dim(IRON + (255,), 0.6), depth=5),
             brim(6, 4, light=STEEL + (255,), dark=dim(STEEL + (255,), 0.6),
                  droop=1),
             stole(CL_WHITE + (255,), dim(CL_WHITE + (255,), 0.7)),
             moustache()]))

    add("char_archer", "green-hooded archer with a feather", make(
        HAIR_CHESTNUT, SKIN_FAIR, CL_OLIVE, CL_UMBER, boots=BOOT_BROWN,
        hang=CL_FOREST, blade=(150, 104, 58, 255),
        ops=[headwrap(CL_FOREST + (255,), dim(CL_FOREST + (255,), 0.58),
                      depth=10, lift=1),
             feather(CL_LINEN + (255,)),
             sash(CL_LEATHER + (255,)),
             satchel(CL_LEATHER + (255,), dim(CL_LEATHER + (255,), 0.7))]))

    add("char_mercenary", "scarred sellsword in a red bandana", make(
        HAIR_BLACK, SKIN_BROWN, CL_CHARCOAL, CL_UMBER, boots=BOOT_BLACK,
        blade=IRON + (255,),
        ops=[headwrap(CL_RUST + (255,), dim(CL_RUST + (255,), 0.6), depth=5),
             knot(CL_RUST + (255,), dim(CL_RUST + (255,), 0.6)),
             hairline(HAIR_BLACK, dim(HAIR_BLACK, 0.7)),
             beard(HAIR_BLACK + (255,), dim(HAIR_BLACK + (255,), 0.7),
                   length=2),
             scar(),
             pauldrons(CL_LEATHER + (255,), dim(CL_LEATHER + (255,), 0.6))]))

    add("char_barbarian_raider", "flaxen-maned raider, blue warpaint", make(
        HAIR_FLAX, SKIN_ROSY, SKIN_ROSY[1], FUR, boots=BOOT_TAN,
        long_hair=True, blade=IRON + (255,),
        ops=[bare_arms(SKIN_ROSY[0] + (255,), SKIN_ROSY[1] + (255,)),
             facepaint((62, 108, 176, 255), rows=(8, 9)),
             beard(HAIR_FLAX + (255,), dim(HAIR_FLAX + (255,), 0.66),
                   length=3),
             sash(CL_BROWN + (255,))]))

    add("char_squire", "young squire in an oversized red tabard", make(
        HAIR_BROWN, SKIN_PALE, CL_RED, CL_SLATE, boots=BOOT_BROWN,
        shrink=1, blade=(226, 230, 238, 255),
        ops=[stole(CL_WHITE + (255,), dim(CL_WHITE + (255,), 0.7)),
             sash(CL_LEATHER + (255,))]))

    return R


def main():
    built = []
    for name, kind, img in roster():
        T.save(img, name + ".png", expect_size=SHEET_SIZE, allow_soft=True)
        built.append((name, kind, "martial"))
    return built


if __name__ == "__main__":
    main()
