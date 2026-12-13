"""Preview of the Sandevistan emblem built from the game's own icons, in the states the HUD would show.

Only what the HUD can really do is imitated: tinted copies of one image, scaled copies behind it at low
opacity (the halo), offset copies (after-images, colour split). No blur, no shaders.
usage: sandy_preview.py <dir with the cut icons> <out.png>
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFont

src, out = sys.argv[1], sys.argv[2]
BG = (13, 13, 16)
BONE, ASH, SOOT = (214, 214, 222), (143, 143, 158), (107, 105, 128)
BLOOD, EMBER, CRIMSON = (247, 41, 51), (237, 92, 77), (204, 31, 46)


def font(size, bold=False):
    for name in (("bahnschrift.ttf",), ("segoeui.ttf",)):
        p = os.path.join(r"C:\Windows\Fonts", name[0])
        if os.path.exists(p):
            f = ImageFont.truetype(p, size)
            if bold:
                try:
                    f.set_variation_by_name("SemiBold Condensed")
                except Exception:
                    pass
            else:
                try:
                    f.set_variation_by_name("Condensed")
                except Exception:
                    pass
            return f
    return ImageFont.load_default()


def load(name, size):
    im = Image.open(os.path.join(src, name + ".png")).convert("RGBA")
    k = size / max(im.size)
    return im.resize((round(im.size[0] * k), round(im.size[1] * k)), Image.BILINEAR)


def tint(im, rgb, alpha=1.0, gain=1.0):
    r, g, b, a = im.split()
    lum = Image.merge("RGB", (r, g, b)).convert("L").point(lambda v: min(255, int(v * gain)))
    col = ImageChops.multiply(Image.new("RGB", im.size, rgb), Image.merge("RGB", (lum, lum, lum)))
    return Image.merge("RGBA", (*col.split(), a.point(lambda v: int(v * alpha))))


def put(sheet, im, cx, cy, scale=1.0):
    if scale != 1.0:
        im = im.resize((round(im.size[0] * scale), round(im.size[1] * scale)), Image.BILINEAR)
    sheet.alpha_composite(im, (round(cx - im.size[0] / 2), round(cy - im.size[1] / 2)))


def emblem(sheet, im, cx, cy, state, gain=1.0):
    if state == "rest":
        put(sheet, tint(im, BONE, 0.38, gain), cx, cy)
    elif state == "ker":
        put(sheet, tint(im, CRIMSON, 0.16, gain), cx - 22, cy)
        put(sheet, tint(im, BLOOD, 0.10, gain), cx, cy, 1.16)
        put(sheet, tint(im, BONE, 0.75, gain), cx, cy)
        put(sheet, tint(im, BLOOD, 0.42, gain), cx, cy)
    else:
        for i, a in enumerate((0.10, 0.20, 0.34)):
            put(sheet, tint(im, CRIMSON if i < 2 else EMBER, a, gain), cx - (3 - i) * 26, cy)
        put(sheet, tint(im, BLOOD, 0.09, gain), cx, cy, 1.36)
        put(sheet, tint(im, BLOOD, 0.20, gain), cx, cy, 1.18)
        if state == "glitch":
            put(sheet, tint(im, CRIMSON, 0.55, gain), cx - 8, cy + 2)
            put(sheet, tint(im, BONE, 0.45, gain), cx + 8, cy - 2)
        put(sheet, tint(im, BLOOD, 1.0, gain), cx, cy, 1.06 if state == "beat" else 1.0)


def label(d, cx, y, head, sub, hot, bar=None):
    f1, f2 = font(21, True), font(17)
    w = d.textlength(head, font=f1)
    d.text((cx - w / 2 + 2, y + 2), head, font=f1, fill=(0, 0, 0))
    d.text((cx - w / 2, y), head, font=f1, fill=EMBER if hot else ASH)
    if sub:
        w = d.textlength(sub, font=f2)
        d.text((cx - w / 2, y + 26), sub, font=f2, fill=SOOT)
    if bar is not None:
        x0, wd = cx - 70, 140
        d.rectangle((x0, y + 52, x0 + wd, y + 54), fill=(60, 58, 70))
        d.rectangle((x0, y + 52, x0 + round(wd * bar), y + 54), fill=BLOOD)


W, H = 1320, 700
sheet = Image.new("RGBA", (W, H), BG + (255,))
d = ImageDraw.Draw(sheet)
cols = [(210, "AT REST", "rest"), (480, "KERENZIKOV DODGE", "ker"), (750, "SANDEVISTAN", "on"),
        (1000, "ON THE BEAT", "beat"), (1200, "GLITCH FRAME", "glitch")]
ft, fs = font(22, True), font(17)
for cx, name, _ in cols:
    w = d.textlength(name, font=fs)
    d.text((cx - w / 2, 22), name, font=fs, fill=SOOT)

# A: the implant
d.text((20, 60), "A", font=font(34, True), fill=BONE)
d.text((20, 100), "the implant", font=fs, fill=ASH)
d.text((20, 120), "itself", font=fs, fill=ASH)
imp = load("cw_system_sandevistanedgerunner", 170)
for cx, _, state in cols:
    emblem(sheet, imp, cx, 190, state)
label(d, 480, 292, "KERENZIKOV  //  -50%", "", False)
label(d, 750, 292, "SANDEVISTAN  //  -85%", "", True, 0.64)
label(d, 1000, 292, "SANDEVISTAN  //  -85%", "", True, 0.58)
label(d, 1200, 292, "S4ND3VI#TAN  //  -85%", "", True, 0.55)

d.line((20, 372, W - 20, 372), fill=(40, 39, 48), width=1)

# B: the runner glyph
d.text((20, 400), "B", font=font(34, True), fill=BONE)
d.text((20, 440), "the game's", font=fs, fill=ASH)
d.text((20, 460), "pictograms", font=fs, fill=ASH)
run, ker = load("sandevistan_buff_icon", 120), load("kerenzikov_buff", 120)
for cx, _, state in cols:
    emblem(sheet, ker if state == "ker" else run, cx, 510, state, 1.0)
label(d, 480, 592, "KERENZIKOV  //  -50%", "", False)
label(d, 750, 592, "SANDEVISTAN  //  -85%", "", True, 0.64)
label(d, 1000, 592, "SANDEVISTAN  //  -85%", "", True, 0.58)
label(d, 1200, 592, "S4ND3VI#TAN  //  -85%", "", True, 0.55)

sheet.convert("RGB").save(out)
print("saved", out, sheet.size)
