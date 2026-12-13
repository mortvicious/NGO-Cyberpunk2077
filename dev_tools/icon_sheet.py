"""Cut named parts out of uncooked .inkatlas textures and lay them out on one dark sheet.

usage: icon_sheet.py <uncook dir> <out dir> <part-name-regex> [<part-name-regex> ...]
Each part is shown as the game ships it, then tinted bone (at rest) and blood (lit), on a HUD-dark ground.
"""
import json
import os
import re
import sys

from PIL import Image, ImageChops, ImageDraw

root, out = sys.argv[1], sys.argv[2]
wanted = [re.compile(p, re.I) for p in sys.argv[3:]]
os.makedirs(out, exist_ok=True)


def val(x):
    if isinstance(x, dict):
        if "$value" in x:
            return x["$value"]
        if "DepotPath" in x:
            return val(x["DepotPath"])
    return x


def slots(node):
    """every dict that has both a texture and parts"""
    if isinstance(node, dict):
        if "parts" in node and "texture" in node:
            yield node
        for v in node.values():
            yield from slots(v)
    elif isinstance(node, list):
        for v in node:
            yield from slots(v)


def find(name):
    for dp, _, fs in os.walk(root):
        for f in fs:
            if f.lower() == name.lower():
                return os.path.join(dp, f)
    return None


found = []
for dp, _, fs in os.walk(root):
    for f in fs:
        if not f.endswith(".inkatlas.json"):
            continue
        with open(os.path.join(dp, f), "r", encoding="utf-8") as fh:
            doc = json.load(fh)
        best = None
        for s in slots(doc):
            tex = str(val(s.get("texture")) or "")
            if not tex or tex == "0":
                continue
            png = find(os.path.splitext(os.path.basename(tex.replace("\\", "/")))[0] + ".png")
            if png and (best is None or os.path.getsize(png) > os.path.getsize(best[1])):
                best = (s, png)
        if not best:
            print("no texture found for", f)
            continue
        s, png = best
        img = Image.open(png).convert("RGBA")
        W, H = img.size
        names = []
        for p in s["parts"]:
            nm = str(val(p.get("partName")))
            names.append(nm)
            if not any(r.search(nm) for r in wanted):
                continue
            uv = p["clippingRectInUVCoords"]
            box = (round(uv["Left"] * W), round(uv["Top"] * H), round(uv["Right"] * W), round(uv["Bottom"] * H))
            crop = img.crop(box)
            crop.save(os.path.join(out, nm + ".png"))
            found.append((nm, crop, f.replace(".inkatlas.json", "")))
            print("part %-36s %4dx%-4d from %s (%dx%d)" % (nm, crop.size[0], crop.size[1], os.path.basename(png), W, H))
        print("atlas %s: %d parts" % (f, len(names)))

if not found:
    raise SystemExit("no parts matched")


def tinted(im, rgb):
    r, g, b, a = im.split()
    lum = Image.merge("RGB", (r, g, b)).convert("L")
    solid = Image.new("RGB", im.size, rgb)
    col = ImageChops.multiply(solid, Image.merge("RGB", (lum, lum, lum)))
    return Image.merge("RGBA", (*col.split(), a))


CELL, PAD, LABEL = 200, 18, 34
cols = 3
sheet = Image.new("RGB", (cols * (CELL + PAD) + PAD + 250, len(found) * (CELL + PAD + LABEL) + PAD), (13, 13, 16))
d = ImageDraw.Draw(sheet)
for i, (nm, crop, atlas) in enumerate(found):
    y = PAD + i * (CELL + PAD + LABEL)
    k = min(CELL / crop.size[0], CELL / crop.size[1])
    im = crop.resize((max(1, round(crop.size[0] * k)), max(1, round(crop.size[1] * k))), Image.LANCZOS)
    for c, v in enumerate((im, tinted(im, (214, 214, 222)), tinted(im, (247, 41, 51)))):
        x = PAD + c * (CELL + PAD)
        sheet.paste(v, (x + (CELL - v.size[0]) // 2, y + (CELL - v.size[1]) // 2), v)
    d.text((PAD + cols * (CELL + PAD), y + 20), nm, fill=(214, 214, 222))
    d.text((PAD + cols * (CELL + PAD), y + 40), atlas, fill=(143, 143, 158))
    d.text((PAD + cols * (CELL + PAD), y + 60), "%dx%d px in the atlas" % crop.size, fill=(143, 143, 158))
    d.text((PAD, y + CELL + 6), "as shipped", fill=(107, 105, 128))
    d.text((PAD + CELL + PAD, y + CELL + 6), "bone (at rest)", fill=(107, 105, 128))
    d.text((PAD + 2 * (CELL + PAD), y + CELL + 6), "blood (lit)", fill=(107, 105, 128))
sheet.save(os.path.join(out, "sheet.png"))
print("sheet:", os.path.join(out, "sheet.png"), sheet.size)
