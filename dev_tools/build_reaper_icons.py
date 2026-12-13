"""Build System Reaper's icon texture: one atlas image, its part list, and the Lua table that describes it.

Every glyph is baked three ways so the HUD can animate it with nothing but tint, position and opacity:
  <key>            the whole glyph (colour split)
  <key>_b00..b15   the same glyph cut into 16 horizontal bands (filling, the pulse that runs through it,
                   slices torn sideways when it glitches); each band carries one extra row of its
                   neighbours so no seam shows when the emblem is scaled
  <key>_glow       a real soft halo (a blur, which the HUD cannot do at run time), at half size
All of it is white, the HUD tints it bone / blood. Two sets:
  large   (coil, spine, imp1..impe)       for an emblem beside the crosshair or in a margin: scan-line
                                          grain and a brighter rim
  small   (coil_s, spine_s, imp1_s.., brain)   baked at about the size they are shown on the bottom line and
                                          in the equipment panel (the game's UI textures have no smaller
                                          copies of themselves, so a large glyph shown small would crawl)

The atlas image is stored with its colour already multiplied by its alpha, as every UI texture of the
game is: the game adds the texture's colour and only darkens what is behind it by the alpha. An image with
white where it is clear would be drawn as a pale box around every glyph.

Sources (see README): spinal-coil, brain-stem and hood by Lorc, game-icons.net, CC BY 3.0; human-spine from
svgrepo.com (SVG Repo License); the Sandevistan renders are the game's own inventory icons.
usage: build_reaper_icons.py <raster dir> <game icon crops dir> <out dir>
"""
import json
import os
import sys

from PIL import Image, ImageChops, ImageFilter, ImageOps

raster, crops, out = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(out, exist_ok=True)
K = 16
ATLAS_W = 2048
PAD = 3
VERSION = 3
NAME = "reaper_icons_v%d" % VERSION   # a new name whenever the parts change: the HUD's Lua asks for this
#   file first. Parts are only ever added, so an archive of an earlier build (listed in OLDER) still serves
#   every glyph it has: the Lua uses it for those and leaves the newer glyphs out until the game restarts.
OLDER = [2]

COIL, SPINE, BRAIN, HOOD = (os.path.join(raster, n) for n in ("spinal-coil.png", "human-spine.png", "brain-stem.png", "hood.png"))
MODELS = [("imp1", "cw_system_sandevistanc1.png"), ("imp2", "cw_system_sandevistanc2.png"), ("imp3", "cw_system_sandevistanc3.png"),
          ("imp4", "cw_system_sandevistanc4.png"), ("impe", "cw_system_sandevistanedgerunner.png")]
# key, source, kind, width, height (height divisible by K), small
GLYPHS = [("coil", COIL, "flat", 320, 320, False), ("spine", SPINE, "line", 176, 352, False)]
GLYPHS += [(k, os.path.join(crops, f), "render", 224, 224, False) for k, f in MODELS]
GLYPHS += [("coil_s", COIL, "flat", 112, 112, True), ("spine_s", SPINE, "line", 80, 160, True), ("brain", BRAIN, "flat", 112, 112, True)]
GLYPHS += [(k + "_s", os.path.join(crops, f), "render", 112, 112, True) for k, f in MODELS]
GLYPHS += [("hood_s", HOOD, "flat", 112, 112, True)]     # optical camo ("Shroud")
SINCE = {"hood_s": 3}   # the build a glyph first came with (2 when not listed)


def fit(im, w, h, margin):
    """im scaled to sit inside w x h with a clear margin, centred"""
    box = im.getchannel("A").getbbox()
    im = im.crop(box)
    k = min((w - 2 * margin) / im.size[0], (h - 2 * margin) / im.size[1])
    im = im.resize((max(1, round(im.size[0] * k)), max(1, round(im.size[1] * k))), Image.LANCZOS)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    canvas.paste(im, ((w - im.size[0]) // 2, (h - im.size[1]) // 2))
    return canvas


def scanlines(lum):
    px = lum.load()
    w, h = lum.size
    for y in range(3, h, 4):
        for x in range(w):
            px[x, y] = int(px[x, y] * 0.74)
    return lum


def straight(im):
    """colour divided by alpha again (the game's own icons come with it multiplied in)"""
    r, g, b, a = im.split()
    px = [c.load() for c in (r, g, b)]
    ap = a.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            v = ap[x, y]
            if 0 < v < 255:
                for c in px:
                    c[x, y] = min(255, int(c[x, y] * 255 / v + 0.5))
    return Image.merge("RGBA", (r, g, b, a))


def premultiplied(im):
    r, g, b, a = im.split()
    return Image.merge("RGBA", (ImageChops.multiply(r, a), ImageChops.multiply(g, a), ImageChops.multiply(b, a), a))


def style(path, kind, w, h, small):
    src = Image.open(path).convert("RGBA")
    if kind == "line":   # thin line art: heavier before it is scaled down, more so for the small one
        a = src.getchannel("A").filter(ImageFilter.MaxFilter(15 if small else 7))
        src = Image.merge("RGBA", (a, a, a, a))
    im = fit(src, w, h, 3 if small else 6)
    alpha = im.getchannel("A")
    if kind == "render":
        gray = ImageOps.autocontrast(straight(im).convert("RGB").convert("L"), cutoff=1)
        gray = gray.filter(ImageFilter.UnsharpMask(radius=1 if small else 2, percent=90, threshold=2))
        floor = 96 if small else 70
        lum = gray.point(lambda v: int(floor + (255 - floor) * (v / 255.0) ** 0.8))
    else:
        solid = alpha.point(lambda v: 255 if v > 128 else 0)
        inner = solid.filter(ImageFilter.MinFilter(3 if small else 7))
        rim = ImageChops.subtract(solid, inner)                     # a rim: 3 px, 1 px on the small ones
        body = 228 if small else 196
        lum = ImageChops.add(Image.new("L", (w, h), body), rim.point(lambda v: (255 - body) if v else 0))
    if not small:
        lum = scanlines(lum)
    return Image.merge("RGBA", (lum, lum, lum, alpha))


def glow(img):
    w, h = img.size
    m = int(round(max(w, h) * 0.2 / 2) * 2)
    big = Image.new("L", (w + 2 * m, h + 2 * m), 0)
    big.paste(img.getchannel("A"), (m, m))
    blur = big.filter(ImageFilter.GaussianBlur(m / 2.4)).point(lambda v: min(255, int(v * 1.5)))
    half = blur.resize((big.size[0] // 2, big.size[1] // 2), Image.LANCZOS)
    white = Image.new("L", half.size, 255)
    return Image.merge("RGBA", (white, white, white, half)), m


parts = []   # (name, image with plain colour, inner box inside the image that is the part itself)
meta = {}
for key, path, kind, w, h, small in GLYPHS:
    img = style(path, kind, w, h, small)
    parts.append((key, img, (0, 0, w, h)))
    bh = h // K
    tall = Image.new("RGBA", (w, h + 2), (0, 0, 0, 0))
    tall.paste(img, (0, 1))
    for i in range(K):
        band = tall.crop((0, i * bh, w, i * bh + bh + 2))            # one neighbour row above and below
        parts.append(("%s_b%02d" % (key, i), band, (0, 1, w, 1 + bh)))
    g, m = glow(img)
    parts.append((key + "_glow", g, (0, 0, g.size[0], g.size[1])))
    meta[key] = {"w": w, "h": h, "k": K, "bh": bh, "gm": m}

# shelf packing, tallest first
order = sorted(range(len(parts)), key=lambda i: -parts[i][1].size[1])
x = y = PAD
row = 0
place = {}
for i in order:
    w, h = parts[i][1].size
    if x + w + PAD > ATLAS_W:
        x, y, row = PAD, y + row + PAD, 0
    place[i] = (x, y)
    x += w + PAD
    row = max(row, h)
need = y + row + PAD
ATLAS_H = 1024 if need <= 1024 else 2048
if need > ATLAS_H:
    raise SystemExit("atlas too small: needs %d rows" % need)
atlas = Image.new("RGBA", (ATLAS_W, ATLAS_H), (0, 0, 0, 0))
rects = []
for i, (name, img, inner) in enumerate(parts):
    px, py = place[i]
    atlas.paste(premultiplied(img), (px, py))
    l, t, r, b = px + inner[0], py + inner[1], px + inner[2], py + inner[3]
    rects.append({"name": name, "px": [l, t, r, b],
                  "uv": [l / ATLAS_W, t / ATLAS_H, r / ATLAS_W, b / ATLAS_H]})
atlas.save(os.path.join(out, "reaper_icons.png"))
with open(os.path.join(out, "reaper_icons.parts.json"), "w", encoding="utf-8") as fh:
    json.dump({"name": NAME, "width": ATLAS_W, "height": ATLAS_H, "parts": rects}, fh, indent=1)

lua = ["-- System Reaper's icon texture (made by dev_tools\\build_reaper_icons.py; do not edit by hand).",
       "-- w / h: the glyph in pixels, k bands of bh pixels each, gm: how far its glow reaches past it.",
       "-- <key>_s: the same glyph baked small, for the bottom line. v: the build a glyph first came with.",
       "-- older: the atlases of earlier builds; one of those, still loaded, serves the glyphs it has.",
       "return {",
       '    atlas = "localfixes\\\\reaper\\\\%s.inkatlas", v = %d,' % (NAME, VERSION),
       "    older = { %s }," % ", ".join('{ atlas = "localfixes\\\\reaper\\\\reaper_icons_v%d.inkatlas", v = %d }' % (v, v) for v in OLDER),
       "    glyphs = {"]
for key, *_ in GLYPHS:
    g = meta[key]
    lua.append("        %s = { w = %d, h = %d, k = %d, bh = %d, gm = %d, v = %d }," % (key, g["w"], g["h"], g["k"], g["bh"], g["gm"], SINCE.get(key, 2)))
lua += ["    },", "}", ""]
with open(os.path.join(out, "reaper_icons.lua"), "w", encoding="utf-8", newline="\n") as fh:
    fh.write("\n".join(lua))

# a look at the result: every whole glyph on the HUD's dark, tinted the way the HUD does (bone at rest,
# blood with its halo when lit); the large set above, the small set below, all at texture size
byname = {p[0]: p[1] for p in parts}


def tinted(img, rgb, k=1.0):
    col = ImageChops.multiply(Image.new("RGB", img.size, rgb), img.convert("RGB"))
    return Image.merge("RGBA", (*col.split(), img.getchannel("A").point(lambda v: int(v * k))))


sets = [[g for g in GLYPHS if not g[5]], [g for g in GLYPHS if g[5]]]
cell = [max(g[3] + 2 * meta[g[0]]["gm"] for g in s) + 16 for s in sets]
rowh = [max(g[4] + 2 * meta[g[0]]["gm"] for g in s) + 16 for s in sets]
sheet = Image.new("RGBA", (max(len(s) * c for s, c in zip(sets, cell)) + 20, 2 * sum(rowh) + 20), (13, 13, 16, 255))
top = 10
for s, cw, rh in zip(sets, cell, rowh):
    for n, (key, _, _, w, h, _) in enumerate(s):
        gl = byname[key + "_glow"].resize((w + 2 * meta[key]["gm"], h + 2 * meta[key]["gm"]), Image.BILINEAR)
        for rowi, (rgb, ga) in enumerate((((214, 214, 222), 0.0), ((247, 41, 51), 0.9))):
            cx, cy = 10 + n * cw + cw // 2, top + rowi * rh + rh // 2
            if ga:
                sheet.alpha_composite(tinted(gl, rgb, ga), (cx - gl.size[0] // 2, cy - gl.size[1] // 2))
            sheet.alpha_composite(tinted(byname[key], rgb), (cx - w // 2, cy - h // 2))
    top += 2 * rh
sheet.convert("RGB").save(os.path.join(out, "reaper_icons_preview.png"))
print("atlas %s %dx%d, %d parts, %d rows used" % (NAME, ATLAS_W, ATLAS_H, len(parts), need))
for key in meta:
    print("  %-8s %s" % (key, meta[key]))
