#!/usr/bin/env python3
"""Capital-specific and high-status NPC sheets, in the player's art style.

Uses the NPC toolkit in gen_npc_folk.py (colour-substitution of the
14-colour Mystic Woods player sheet + head-anchored overlays); see that
file's docstring for the technique.  This module adds the court-only
overlays: the Venetian corno ducale, jewelled beard rings, flared gowns and
hanging sleeves.

Run: python3 gen_npc_nobles.py
"""

from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import townstyle as T  # noqa: E402
import gen_npc_folk as B  # noqa: E402  (shared NPC toolkit)

from gen_npc_folk import (  # noqa: E402
    BOOT_BLACK, BOOT_BROWN, BOOT_DARK, BOOT_TAN, BRONZE, CL_ASH, CL_BLUE,
    CL_BROWN, CL_CHARCOAL, CL_CREAM, CL_CRIMSON, CL_FLAX, CL_FOREST,
    CL_GOLD, CL_GREEN, CL_GREY, CL_LEATHER, CL_LINEN, CL_NAVY, CL_OLIVE,
    CL_PLUM, CL_PURPLE, CL_RED, CL_ROSE, CL_RUST, CL_SACK, CL_SKY, CL_SLATE,
    CL_TEAL, CL_UMBER, CL_VIOLET, CL_WHITE, GOLD, GOLD_DEEP, HAIR_AUBURN,
    HAIR_BLACK, HAIR_BROWN, HAIR_CHESTNUT, HAIR_COAL, HAIR_DARKBROWN,
    HAIR_GINGER,
    HAIR_GREY, HAIR_SILVER, HAIR_WHITE, IRON, SKIN_ASHEN, SKIN_BROWN,
    SKIN_DEEP, SKIN_FAIR, SKIN_OLIVE, SKIN_PALE, SKIN_ROSY, SKIN_SOOT,
    SKIN_TAN, SKIN_WEATHERED, STEEL, STEEL_DIM, STRAW, STRAW_DARK, apron,
    beard, brim, collar, coronet, dim, facepaint, feather, hairline,
    headwrap, make, moustache, outline_region, pack, plume, sash, satchel,
    stole, veil,
)

SHEET_SIZE = B.SHEET_SIZE
CELL = B.CELL


# ---------------------------------------------------------------------------
# Court-only overlays
# ---------------------------------------------------------------------------

def corno(light, dark):
    """Corno ducale: the doge's soft cap with its horn swept up at the back."""
    def op(ctx):
        cx, top = ctx.cx, ctx.top
        back = -1 if ctx.facing != "back" else 1
        x = cx + back * 4
        for i in range(4):                       # the horn
            T.px(ctx.cell, x + back * (i // 2), top - i, light)
            T.px(ctx.cell, x + back * (i // 2) + back, top - i, dark)
        T.hline(ctx.cell, cx - 5, cx + 5, top - 1, light)
        T.hline(ctx.cell, cx - 5, cx + 5, top, dark)
        outline_region(ctx.cell, cx - 7, top - 6, cx + 7, top + 2)
    return op


def beard_rings(color=GOLD, rows=(11, 13)):
    """Gold rings braided into a dwarf beard."""
    def op(ctx):
        if ctx.facing == "back":
            return
        for i, r in enumerate(rows):
            y = ctx.top + r
            if ctx.facing == "side":
                T.px(ctx.cell, ctx.cx + 1, y, color)
            else:
                T.px(ctx.cell, ctx.cx - 1 - i, y, color)
                T.px(ctx.cell, ctx.cx + 1 + i, y, color)
    return op


def skirt(light, dark, width=4, y_off=17):
    """Flared hem just above the feet -- a gown rather than trousers."""
    def op(ctx):
        if ctx.prone:
            return
        y = ctx.top + y_off
        T.hline(ctx.cell, ctx.cx - width, ctx.cx + width, y, light)
        T.hline(ctx.cell, ctx.cx - width + 1, ctx.cx + width - 1, y - 1, light)
        T.hline(ctx.cell, ctx.cx - width, ctx.cx + width, y + 1, dark)
        outline_region(ctx.cell, ctx.cx - width - 2, y - 2,
                       ctx.cx + width + 2, y + 3)
    return op


def hem(color, y_off=16):
    """Single bright trim line across the robe."""
    def op(ctx):
        if ctx.prone:
            return
        T.hline(ctx.cell, ctx.cx - 4, ctx.cx + 4, ctx.top + y_off, color)
    return op


def chain(color=GOLD, dark=GOLD_DEEP):
    """Chain of office across the chest."""
    def op(ctx):
        if ctx.prone:
            return
        if ctx.facing == "back":
            return
        y = ctx.top + 13
        T.px(ctx.cell, ctx.cx - 2, y, color)
        T.px(ctx.cell, ctx.cx + 2, y, color)
        T.px(ctx.cell, ctx.cx, y + 1, color)
        T.px(ctx.cell, ctx.cx, y + 2, dark)
    return op


def hat_band(color, y_off=3, width=5):
    def op(ctx):
        T.hline(ctx.cell, ctx.cx - width, ctx.cx + width, ctx.top + y_off,
                color)
    return op


# ---------------------------------------------------------------------------
# Roster
# ---------------------------------------------------------------------------

def roster():
    R = []

    def add(name, kind, img):
        R.append((name, kind, img))

    add("char_merchant", "travelling merchant, purple coat and pack", make(
        HAIR_DARKBROWN, SKIN_DEEP, CL_PURPLE, CL_UMBER, boots=BOOT_BROWN,
        hang=CL_PLUM, blade=(150, 104, 58, 255),
        ops=[headwrap(CL_RED + (255,), dim(CL_RED + (255,), 0.6), depth=5),
             hairline(HAIR_DARKBROWN, dim(HAIR_DARKBROWN, 0.7)),
             beard(HAIR_DARKBROWN + (255,), dim(HAIR_DARKBROWN + (255,), 0.7),
                   length=2),
             sash(GOLD + (255,)),
             pack(CL_LEATHER + (255,), dim(CL_LEATHER + (255,), 0.7))]))

    add("char_venetian_noble", "the doge: corno ducale and gold brocade", make(
        HAIR_SILVER, SKIN_PALE, CL_CREAM, CL_GOLD, boots=BOOT_DARK,
        hang=CL_CRIMSON, blade=GOLD + (255,),
        ops=[headwrap(CL_CRIMSON + (255,), dim(CL_CRIMSON + (255,), 0.6),
                      depth=5),
             corno(CL_CRIMSON + (255,), dim(CL_CRIMSON + (255,), 0.6)),
             stole(GOLD + (255,), GOLD_DEEP + (255,)),
             hem(GOLD_DEEP + (255,)),
             chain()]))

    add("char_dwarf", "stout dwarf, ringed braid and iron cap", make(
        HAIR_GINGER, SKIN_ROSY, CL_RUST, CL_UMBER, boots=BOOT_DARK,
        shrink=(2, 4), blade=IRON + (255,),
        ops=[headwrap(IRON + (255,), dim(IRON + (255,), 0.6), depth=5),
             beard(HAIR_GINGER + (255,), dim(HAIR_GINGER + (255,), 0.68),
                   length=4),
             beard_rings(),
             sash(CL_LEATHER + (255,))]))

    add("char_emperor", "crowned emperor in crimson and gold", make(
        HAIR_GREY, SKIN_FAIR, CL_CRIMSON, CL_GOLD, boots=BOOT_BLACK,
        hang=CL_RED, blade=GOLD + (255,),
        ops=[coronet(points=3, lift=0),
             beard(HAIR_GREY + (255,), dim(HAIR_GREY + (255,), 0.7),
                   length=4),
             stole(GOLD + (255,), GOLD_DEEP + (255,)),
             hem(GOLD + (255,)),
             chain()]))

    add("char_noble_drachenstein", "silver-haired noble in blue and steel",
        make(HAIR_SILVER, SKIN_PALE, CL_NAVY, CL_SLATE, boots=BOOT_BLACK,
             hang=CL_BLUE, blade=(226, 230, 238, 255),
             ops=[collar(STEEL + (255,), dim(STEEL + (255,), 0.66)),
                  stole(STEEL + (255,), dim(STEEL + (255,), 0.62)),
                  moustache(),
                  chain(STEEL + (255,), dim(STEEL + (255,), 0.6))]))

    add("char_gondolier", "gondolier in a ribboned straw hat", make(
        HAIR_BLACK, SKIN_TAN, CL_WHITE, CL_CHARCOAL, boots=BOOT_DARK,
        blade=(150, 104, 58, 255),
        ops=[headwrap(STRAW + (255,), STRAW_DARK + (255,), depth=4),
             brim(6, 3, light=STRAW + (255,), dark=STRAW_DARK + (255,),
                  droop=0),
             hat_band(CL_RED + (255,), y_off=2, width=4),
             hairline(HAIR_BLACK, dim(HAIR_BLACK, 0.7)),
             sash(CL_RED + (255,))]))

    add("char_doge_councillor", "councillor in scarlet with a black cap", make(
        HAIR_GREY, SKIN_PALE, CL_RED, CL_CRIMSON, boots=BOOT_BLACK,
        hang=CL_CRIMSON, blade=GOLD + (255,),
        ops=[headwrap(CL_CHARCOAL + (255,), dim(CL_CHARCOAL + (255,), 0.6),
                      depth=6),
             beard(HAIR_GREY + (255,), dim(HAIR_GREY + (255,), 0.7),
                   length=3),
             collar(CL_WHITE + (255,), dim(CL_WHITE + (255,), 0.72)),
             chain()]))

    add("char_dwarf_smith", "soot-stained dwarf smith in a leather apron",
        make(HAIR_CHESTNUT, SKIN_SOOT, CL_SLATE, CL_CHARCOAL, boots=BOOT_DARK,
             shrink=(2, 4), blade=IRON + (255,),
             ops=[headwrap(CL_CHARCOAL + (255,),
                           dim(CL_CHARCOAL + (255,), 0.6), depth=5),
                  beard(HAIR_COAL + (255,), dim(HAIR_COAL + (255,), 0.7),
                        length=4),
                  beard_rings(BRONZE + (255,)),
                  apron(CL_LEATHER, dim(CL_LEATHER, 0.6)),
                  facepaint((70, 62, 58, 255), rows=(7, 8))]))

    add("char_dwarf_king", "crowned dwarf king, white braid and purple",
        make(HAIR_WHITE, SKIN_ROSY, CL_PURPLE, CL_PLUM, boots=BOOT_DARK,
             shrink=(2, 4), hang=CL_PURPLE, blade=GOLD + (255,),
             ops=[coronet(points=3, lift=0),
                  beard(HAIR_WHITE + (255,), dim(HAIR_WHITE + (255,), 0.74),
                        length=4),
                  beard_rings(),
                  chain(),
                  hem(GOLD + (255,))]))

    add("char_noble_falkenrath", "falcon-house noble in green and silver",
        make(HAIR_CHESTNUT, SKIN_FAIR, CL_FOREST, CL_OLIVE, boots=BOOT_DARK,
             hang=CL_GREEN, blade=(226, 230, 238, 255),
             ops=[headwrap(CL_FOREST + (255,), dim(CL_FOREST + (255,), 0.56),
                           depth=5),
                  brim(5, 3, light=CL_FOREST + (255,),
                       dark=dim(CL_FOREST + (255,), 0.56), droop=0),
                  feather(CL_LINEN + (255,)),
                  hairline(HAIR_CHESTNUT, dim(HAIR_CHESTNUT, 0.7)),
                  collar(STEEL + (255,), dim(STEEL + (255,), 0.66)),
                  chain(STEEL + (255,), dim(STEEL + (255,), 0.6))]))

    add("char_court_lady", "court lady in a violet gown and rose veil", make(
        HAIR_AUBURN, SKIN_PALE, CL_VIOLET, CL_VIOLET, boots=BOOT_DARK,
        hang=CL_ROSE, blade=GOLD + (255,),
        ops=[coronet(color=GOLD, deep=GOLD_DEEP, points=3),
             skirt(CL_VIOLET + (255,), dim(CL_VIOLET + (255,), 0.66)),
             collar(CL_CREAM + (255,), dim(CL_CREAM + (255,), 0.74))]))

    return R


def main():
    built = []
    for name, kind, img in roster():
        T.save(img, name + ".png", expect_size=SHEET_SIZE, allow_soft=True)
        built.append((name, kind, "noble"))
    return built


if __name__ == "__main__":
    main()
