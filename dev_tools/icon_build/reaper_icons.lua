-- System Reaper's icon texture (made by dev_tools\build_reaper_icons.py; do not edit by hand).
-- w / h: the glyph in pixels, k bands of bh pixels each, gm: how far its glow reaches past it.
-- <key>_s: the same glyph baked small, for the bottom line. v: the build a glyph first came with.
-- older: the atlases of earlier builds; one of those, still loaded, serves the glyphs it has.
return {
    atlas = "localfixes\\reaper\\reaper_icons_v3.inkatlas", v = 3,
    older = { { atlas = "localfixes\\reaper\\reaper_icons_v2.inkatlas", v = 2 } },
    glyphs = {
        coil = { w = 320, h = 320, k = 16, bh = 20, gm = 64, v = 2 },
        spine = { w = 176, h = 352, k = 16, bh = 22, gm = 70, v = 2 },
        imp1 = { w = 224, h = 224, k = 16, bh = 14, gm = 44, v = 2 },
        imp2 = { w = 224, h = 224, k = 16, bh = 14, gm = 44, v = 2 },
        imp3 = { w = 224, h = 224, k = 16, bh = 14, gm = 44, v = 2 },
        imp4 = { w = 224, h = 224, k = 16, bh = 14, gm = 44, v = 2 },
        impe = { w = 224, h = 224, k = 16, bh = 14, gm = 44, v = 2 },
        coil_s = { w = 112, h = 112, k = 16, bh = 7, gm = 22, v = 2 },
        spine_s = { w = 80, h = 160, k = 16, bh = 10, gm = 32, v = 2 },
        brain = { w = 112, h = 112, k = 16, bh = 7, gm = 22, v = 2 },
        imp1_s = { w = 112, h = 112, k = 16, bh = 7, gm = 22, v = 2 },
        imp2_s = { w = 112, h = 112, k = 16, bh = 7, gm = 22, v = 2 },
        imp3_s = { w = 112, h = 112, k = 16, bh = 7, gm = 22, v = 2 },
        imp4_s = { w = 112, h = 112, k = 16, bh = 7, gm = 22, v = 2 },
        impe_s = { w = 112, h = 112, k = 16, bh = 7, gm = 22, v = 2 },
        hood_s = { w = 112, h = 112, k = 16, bh = 7, gm = 22, v = 3 },
    },
}
