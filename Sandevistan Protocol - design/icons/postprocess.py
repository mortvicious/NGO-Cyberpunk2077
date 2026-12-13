r"""Turn raw generated pictures into game-style perk icons.

    <ComfyUI python> -I postprocess.py            all icons in prompts.json
    <ComfyUI python> -I postprocess.py Afterstep  only the named icons (several allowed)

Reads   raw\<Icon_Name>\<Icon_Name>_<seed>.png   (what generate.py saved)
Writes  final\<Icon_Name>.png                    the picked variant (picks.json; default: the first seed)
        final\variants\<Icon_Name>_<seed>.png    every variant, finished the same way
        contact_sheet.png                         picked icons beside the game's own icons
        variants_sheet.png                        every variant with its seed, to choose from

What "finished" means: white ink (RGB 255,255,255) on a transparent background, alpha taken from the
ink's brightness with a threshold (no grey haze, no dark fringe), frame lines near the edges removed,
the drawing trimmed and scaled so it fills FILL of the icon, centred, at 2x the game's 4K sheet size.

Needs numpy and Pillow - ComfyUI's own python has both.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "raw")
FINAL = os.path.join(HERE, "final")
VARIANTS = os.path.join(FINAL, "variants")
GAME = os.path.join(HERE, "..", "native_perk_icons", "reflexes")

SIZES = {"milestone": (354, 354), "perk": (250, 232), "master": (486, 486)}   # 2x of 177 / 125x116 / 243

# Tuning - change here, rerun.
FILL = 0.90        # the drawing's longer side as a share of the icon's side. Measured on the game's 17
                   # Reflexes icons (speed lines included): 0.83-0.97, most 0.88-0.95. The design doc said ~0.80.
THRESHOLD = 0.45   # ink brightness (0..1, after the background is taken out) where alpha is half
SOFTNESS = 0.12    # half-width of the soft edge around the threshold; smaller = harder edge
DESPECKLE = 3      # median filter size before the threshold (odd; 1 = off)
EDGE_CLEAR = 0.02  # share of each side cleared outright (kills frames hugging the edge)
FRAME_BAND = 0.12  # rows / columns this far in are checked for frame lines ...
FRAME_COVER = 0.45  # ... and cleared when ink covers more than this share of them
TRIM = 0.004       # share of ink mass ignored at each side when measuring the drawing (stray specks)

KIND_OF_GAME_ICON = {"Milestone": "milestone", "Master": "master"}


def safe(name):
    return name.replace(" ", "_").replace("/", "_")


def ink_alpha(img):
    """Grey picture -> alpha 0..1 of the ink. Works for white-on-black and black-on-white."""
    g = np.asarray(img.convert("L"), dtype=np.float32) / 255.0
    h, w = g.shape
    r = max(2, int(min(h, w) * 0.03))
    ring = np.concatenate([g[:r].ravel(), g[-r:].ravel(), g[:, :r].ravel(), g[:, -r:].ravel()])
    if np.median(ring) > 0.5:          # light background: ink is dark, turn it round
        g = 1.0 - g
        ring = 1.0 - ring
    bg = float(np.percentile(ring, 90))  # background level, haze included
    g = np.clip((g - bg) / max(1e-3, 1.0 - bg), 0.0, 1.0)
    if DESPECKLE > 1:
        g = np.asarray(Image.fromarray((g * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(DESPECKLE)),
                       dtype=np.float32) / 255.0
    lo, hi = THRESHOLD - SOFTNESS, THRESHOLD + SOFTNESS
    t = np.clip((g - lo) / max(1e-3, hi - lo), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)     # smoothstep: crisp edge, still anti-aliased


def remove_frame(a):
    h, w = a.shape
    e = max(1, int(min(h, w) * EDGE_CLEAR))
    a[:e] = 0
    a[-e:] = 0
    a[:, :e] = 0
    a[:, -e:] = 0
    bh, bw = int(h * FRAME_BAND), int(w * FRAME_BAND)
    solid = a > 0.5
    for y in list(range(bh)) + list(range(h - bh, h)):
        if solid[y].mean() > FRAME_COVER:
            a[max(0, y - 2):y + 3] = 0
    for x in list(range(bw)) + list(range(w - bw, w)):
        if solid[:, x].mean() > FRAME_COVER:
            a[:, max(0, x - 2):x + 3] = 0
    return a


def bbox(a):
    """Box of the ink, ignoring TRIM of the ink mass on each side."""
    total = a.sum()
    if total <= 0:
        return None
    rows, cols = np.cumsum(a.sum(axis=1)), np.cumsum(a.sum(axis=0))
    y0 = int(np.searchsorted(rows, total * TRIM))
    y1 = int(np.searchsorted(rows, total * (1 - TRIM))) + 1
    x0 = int(np.searchsorted(cols, total * TRIM))
    x1 = int(np.searchsorted(cols, total * (1 - TRIM))) + 1
    return x0, y0, x1, y1


def finish(src, kind):
    tw, th = SIZES[kind]
    a = remove_frame(ink_alpha(Image.open(src)))
    box = bbox(a)
    out = Image.new("RGBA", (tw, th), (255, 255, 255, 0))
    if box is None:
        return out
    x0, y0, x1, y1 = box
    crop = Image.fromarray((a * 255).astype(np.uint8)).crop((x0, y0, x1, y1))
    s = min(tw * FILL / crop.width, th * FILL / crop.height)
    nw, nh = max(1, round(crop.width * s)), max(1, round(crop.height * s))
    crop = crop.resize((nw, nh), Image.LANCZOS)
    alpha = Image.new("L", (tw, th), 0)
    alpha.paste(crop, ((tw - nw) // 2, (th - nh) // 2))
    out.putalpha(alpha)
    return out


def font(size):
    for f in ("segoeui.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


BG = (16, 19, 24, 255)
CELL_PAD = 18


def on_dark(icon, box):
    cell = Image.new("RGBA", box, BG)
    cell.alpha_composite(icon, ((box[0] - icon.width) // 2, (box[1] - icon.height) // 2))
    return cell


def sheet(rows, path, title):
    """rows: list of (row label, [(cell label, RGBA icon), ...])."""
    f_title, f_lab, f_row = font(30), font(15), font(20)
    cw = max(max(i.width for _, i in cells) for _, cells in rows if cells) + CELL_PAD * 2
    ch = max(max(i.height for _, i in cells) for _, cells in rows if cells) + CELL_PAD * 2
    ncol = max(len(c) for _, c in rows)
    W = cw * ncol + 40
    H = 70 + sum(ch + 60 for _ in rows)
    img = Image.new("RGBA", (W, H), (10, 12, 15, 255))
    d = ImageDraw.Draw(img)
    d.text((20, 18), title, font=f_title, fill=(235, 235, 235, 255))
    y = 70
    for label, cells in rows:
        d.text((20, y), label, font=f_row, fill=(240, 200, 80, 255))
        y += 30
        for i, (lab, icon) in enumerate(cells):
            x = 20 + i * cw
            img.alpha_composite(on_dark(icon, (cw - 6, ch)), (x, y))
            d.text((x + 4, y + ch - 2), lab, font=f_lab, fill=(170, 175, 185, 255))
        y += ch + 30
    img.convert("RGB").save(path)


def game_icons():
    out = {"milestone": [], "perk": [], "master": []}
    for fn in sorted(os.listdir(GAME)):
        if not fn.endswith(".png") or fn.startswith("_"):
            continue
        kind = next((k for t, k in KIND_OF_GAME_ICON.items() if t in fn), "perk")
        im = Image.open(os.path.join(GAME, fn)).convert("RGBA")
        # The exported game icons carry premultiplied colour (RGB = alpha); show them as white ink.
        im = Image.merge("RGBA", (*[Image.new("L", im.size, 255)] * 3, im.getchannel("A")))
        out[kind].append((fn[len("Reflexes_"):-4], im.resize((im.width * 2, im.height * 2), Image.LANCZOS)))
    return out


def main(only):
    cfg = json.load(open(os.path.join(HERE, "prompts.json"), encoding="utf-8"))
    picks_path = os.path.join(HERE, "picks.json")
    picks = json.load(open(picks_path, encoding="utf-8")) if os.path.exists(picks_path) else {}
    os.makedirs(VARIANTS, exist_ok=True)
    picked = {"milestone": [], "perk": [], "master": []}
    var_rows = []
    done = 0
    for icon in cfg["icons"]:
        name, kind = icon["name"], icon["kind"]
        if only and name not in only and safe(name) not in only:
            continue
        folder = os.path.join(RAW, safe(name))
        raws = sorted(f for f in os.listdir(folder) if f.lower().endswith(".png")) if os.path.isdir(folder) else []
        if not raws:
            if only:
                print(f"  -- {name}: no raw pictures yet ({folder})")
            continue
        cells = []
        for fn in raws:
            img = finish(os.path.join(folder, fn), kind)
            img.save(os.path.join(VARIANTS, fn))
            cells.append((fn[len(safe(name)) + 1:-4], img))
        want = str(picks.get(name, ""))
        choice = next((c for c in cells if c[0] == want), cells[0])
        choice[1].save(os.path.join(FINAL, safe(name) + ".png"))
        picked[kind].append((f"{name} ({choice[0]})", choice[1]))
        var_rows.append((f"{name}  -  {kind}, picked seed {choice[0]}", cells))
        done += 1
        print(f"  ok {name}: {len(cells)} variant(s), picked {choice[0]} -> final\\{safe(name)}.png  {SIZES[kind][0]}x{SIZES[kind][1]}")
    if not done:
        print("Nothing to do.")
        return
    game = game_icons()
    rows = []
    for kind in ("milestone", "perk", "master"):
        if picked[kind]:
            rows.append((f"{kind.upper()} - ours", picked[kind]))
            rows.append((f"{kind.upper()} - the game's", game[kind][:max(4, len(picked[kind]))]))
    sheet(rows, os.path.join(HERE, "contact_sheet.png"), "Sandevistan Protocol icons vs the game's Reflexes icons (2x)")
    sheet(var_rows, os.path.join(HERE, "variants_sheet.png"), "All variants - put the seed you like in picks.json")
    print(f"Done: {done} icon(s). Sheets: contact_sheet.png, variants_sheet.png")


if __name__ == "__main__":
    main(set(sys.argv[1:]))
