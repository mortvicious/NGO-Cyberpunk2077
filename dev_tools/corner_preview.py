"""A mock-up of System Reaper's bottom-right corner with the time-slow emblem on the bottom line.

Not a screenshot: it lays the real glyphs from the icon atlas out with the HUD's own numbers (2560x1440,
text scale 0.65, panel lift 70) on a dark stand-in for the game, with a stand-in font. It shows sizes and
places, not the game's exact look.
usage: corner_preview.py <icon_build dir> <out png>
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

build, out = sys.argv[1], sys.argv[2]
atlas = np.asarray(Image.open(os.path.join(build, "reaper_icons.png")).convert("RGBA")).astype(np.float32) / 255.0
with open(os.path.join(build, "reaper_icons.parts.json"), encoding="utf-8") as fh:
    PARTS = {p["name"]: p["px"] for p in json.load(fh)["parts"]}

BONE, ASH, SOOT = (0.84, 0.84, 0.87), (0.56, 0.56, 0.62), (0.42, 0.41, 0.50)
BLOOD, CRIMSON, EMBER = (0.97, 0.16, 0.20), (0.80, 0.12, 0.18), (0.93, 0.36, 0.30)
MAIN, DIM, FAINT = (0.80, 0.81, 0.84), (0.50, 0.51, 0.56), (0.26, 0.22, 0.30)

W, H = 2560, 1440
SC = 0.65
SMALL, GAP, IX, IY = int(38 * SC), int(46 * SC), 150, 170
S = SC / 0.6 * 0.8
LIFT = 70


def font(size):
    for name in ("bahnschrift.ttf", "arialbd.ttf"):
        try:
            f = ImageFont.truetype(os.path.join(r"C:\Windows\Fonts", name), size)
            try:
                f.set_variation_by_name("SemiBold SemiCondensed")
            except Exception:
                pass
            return f
        except Exception:
            continue
    return ImageFont.load_default()


FONT = font(SMALL)


def scene(w, h):
    """a dim street at night: not the game, just something that is not flat black"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    base = 0.05 + 0.05 * (yy / h) + 0.03 * np.sin(xx / 97.0) * np.sin(yy / 61.0)
    img = np.stack([base * 0.9, base * 0.95, base * 1.25], axis=2)
    rng = np.random.default_rng(7)
    for _ in range(9):
        cx, cy, r = rng.uniform(0, w), rng.uniform(0, h * 0.7), rng.uniform(40, 150)
        glow = np.exp(-((xx - cx) ** 2 + (yy - cy) ** 2) / (2 * r * r))[..., None]
        img += glow * np.array(rng.choice([[0.10, 0.05, 0.02], [0.02, 0.07, 0.09], [0.08, 0.02, 0.06]]), dtype=np.float32)
    return np.clip(img, 0, 1)


class Canvas:
    def __init__(self, x0, y0, w, h):
        self.x0, self.y0, self.w, self.h = x0, y0, w, h
        self.px = scene(w, h)

    def glyph(self, part, cx, cy, height, tint, opacity=1.0, below=0.0):
        """a part of the atlas, its middle at screen cx / cy, scaled to that height: drawn as the game
        draws a UI texture (its colour added, what is behind darkened by its alpha).
        below: only the part under this share of its height (a level that has filled up to there)"""
        l, t, r, b = PARTS[part]
        src = atlas[t:b, l:r]
        k = height / (b - t)
        gw, gh = max(1, round((r - l) * k)), max(1, round((b - t) * k))
        im = Image.fromarray((src * 255).astype(np.uint8), "RGBA").resize((gw, gh), Image.BILINEAR)
        a = np.asarray(im).astype(np.float32) / 255.0
        a[:int(gh * below)] = 0
        x, y = round(cx - gw / 2) - self.x0, round(cy - gh / 2) - self.y0
        xs, ys = max(0, x), max(0, y)
        xe, ye = min(self.w, x + gw), min(self.h, y + gh)
        if xe <= xs or ye <= ys:
            return
        a = a[ys - y:ye - y, xs - x:xe - x]
        dst = self.px[ys:ye, xs:xe]
        self.px[ys:ye, xs:xe] = a[..., :3] * np.array(tint, dtype=np.float32) * opacity + dst * (1 - a[..., 3:4] * opacity)

    def rect(self, x, y, w, h, tint, opacity=1.0):
        x, y = round(x) - self.x0, round(y) - self.y0
        self.px[max(0, y):y + h, max(0, x):x + w] = (np.array(tint, dtype=np.float32) * opacity
                                                     + self.px[max(0, y):y + h, max(0, x):x + w] * (1 - opacity))

    def text(self, s, right, bottom, tint, f=None):
        """right-aligned, like every label in that corner; returns its width"""
        f = f or FONT
        im = Image.fromarray((np.clip(self.px, 0, 1) * 255).astype(np.uint8), "RGB")
        d = ImageDraw.Draw(im)
        wpx = d.textlength(s, font=f)
        x, y = right - wpx - self.x0, bottom - self.y0 - f.size
        d.text((x + 3, y + 3), s, font=f, fill=(0, 0, 0))
        d.text((x, y), s, font=f, fill=tuple(int(c * 255) for c in tint))
        self.px = np.asarray(im).astype(np.float32) / 255.0
        return wpx

    def image(self):
        return Image.fromarray((np.clip(self.px, 0, 1) * 255).astype(np.uint8), "RGB")


def bottom_line(c, key, tall, glow, combat, name, pct, charge):
    """the line itself, the emblem left of it, the readout left of that"""
    right, base = W - IX, H - IY
    line = "REAPER-NET  ::  HARVEST IN PROGRESS" if combat else "REAPER-NET  ::  SILENT RUNNING"
    lw = c.text(line, right, base, CRIMSON if combat else ASH)
    hgt = int(int(GAP) * 2.9 * tall)
    l, t, r, b = PARTS[key]
    gw = (r - l) * hgt / (b - t)
    gr = right - lw - int(26 * S)
    cx, cy = gr - gw / 2, base + int(4 * S) - hgt / 2
    gl = PARTS[key + "_glow"]
    gm = (gl[3] - gl[1]) * 2 - (b - t)            # the halo part is stored at half size, with a margin all round
    c.glyph(key + "_glow", cx, cy, hgt * (1 + gm / (b - t)), BLOOD, 0.95 * glow * glow)
    c.glyph(key, cx, cy, hgt, BONE, 0.55)
    c.glyph(key, cx, cy, hgt, BLOOD, glow)
    tx = gr - gw - int(18 * S)
    c.text("%s  //  %s" % (name, pct), tx, base, EMBER if glow > 0.42 else ASH)
    if charge is not None:
        bw = int(150 * S)
        c.rect(tx - bw, base + int(7 * S), bw, 3, SOOT, 0.55)
        c.rect(tx - bw, base + int(7 * S), int(bw * charge), 3, BLOOD, 1.0)


def panel(c, ram, ram_max):
    """the equipment panel above the line, with the RAM brain"""
    x, y0 = W - IX, H - (IY + GAP + LIFT)
    c.text("GRN 2    MED 3", x, y0, DIM)
    c.text("MAG 12 | 240", x, y0 - GAP, MAIN)
    for i, (nm, tint) in enumerate((("MALORIAN ARMS 3516", MAIN), ("ERRATA", DIM), ("GUTS", DIM))):
        c.text(nm, x, y0 - GAP * (4 - i), tint)
    ram_y = y0 - GAP * 5 - int(6 * S)
    c.text("RAM %d/%d" % (ram, ram_max), x, ram_y, MAIN)
    seg_w, seg_h, seg_gap = int(14 * S), int(22 * S), int(5 * S)
    seg_x0 = x - int(SMALL * 6.2)
    for i in range(ram_max):
        c.rect(seg_x0 - seg_w - i * (seg_w + seg_gap), ram_y - int(4 * S) - seg_h, seg_w, seg_h,
               MAIN if (ram_max - i) <= ram else FAINT, 0.95 if (ram_max - i) <= ram else 0.45)
    c.text("VITALS", x, ram_y - int(GAP * 1.6), MAIN)
    ecg_w = 40 * max(3, int(7 * S))
    by = ram_y - int(GAP * 1.6) - int(SMALL * 0.55)
    for i in range(40):
        ph = (i % 13)
        dy = {5: -14, 6: 9, 7: -4}.get(ph, 0)
        c.rect(seg_x0 - ecg_w + i * max(3, int(7 * S)), by + dy, 4, 3, MAIN, 0.15 + 0.85 * (i / 40) ** 1.6)
    hgt = int(GAP * 2.9)
    bx = seg_x0 - max(ecg_w, ram_max * (seg_w + seg_gap)) - int(22 * S) - hgt / 2
    bcy = ram_y + int(4 * S) - hgt / 2
    c.glyph("brain", bx, bcy, hgt, FAINT, 0.6)
    c.glyph("brain", bx, bcy, hgt, MAIN, 0.95, below=1 - ram / ram_max)   # the level rises from the stem up


rows = [("Spinal coil, Sandevistan running (in a fight)", "coil_s", 1.0, 0.78, True, "SANDEVISTAN", "-85%", 0.64, True),
        ("Spine, Sandevistan running", "spine_s", 1.3, 0.78, False, "SANDEVISTAN", "-85%", 0.64, False),
        ("Sandevistan (installed model), Kerenzikov dodge: time at half speed, so it only warms", "impe_s", 1.0, 0.35, False, "KERENZIKOV", "-50%", None, False)]
X0, CW = 1500, 1000
strips = []
label = font(18)
for title, key, tall, glow, combat, name, pct, charge, with_panel in rows:
    top = 900 if with_panel else 1130
    c = Canvas(X0, top, CW, 1330 - top)
    if with_panel:
        panel(c, 6, 8)
    bottom_line(c, key, tall, glow, combat, name, pct, charge)
    im = c.image()
    d = ImageDraw.Draw(im)
    d.text((14, 10), title, font=label, fill=(150, 150, 160))
    strips.append(im)
sheet = Image.new("RGB", (CW, sum(s.size[1] for s in strips) + 6 * (len(strips) - 1)), (0, 0, 0))
y = 0
for s in strips:
    sheet.paste(s, (0, y))
    y += s.size[1] + 6
sheet.save(out)
print("mock-up %dx%d -> %s" % (sheet.size[0], sheet.size[1], out))
