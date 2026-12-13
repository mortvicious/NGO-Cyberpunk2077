r"""Compare a style pass with the current picks: one row per icon - the picked picture, then every picture of that style.

    <ComfyUI python> -I compare_style.py stencil
    <ComfyUI python> -I compare_style.py stencil_mix stencil_plain     (several styles: all their pictures)

Writes compare_<style>.png (two icons per row). Pick a style version in picks.json as e.g. "Zero": "stencil_3104".
"""
import json
import os
import re
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pick_sheets import HERE, RAW, font, safe  # noqa: E402

THUMB = 230
PER_ICON = 4
PAIRS = 2


def main():
    styles = sys.argv[1:] or ["stencil"]
    cfg = json.load(open(os.path.join(HERE, "prompts.json"), encoding="utf-8"))
    picks = json.load(open(os.path.join(HERE, "picks.json"), encoding="utf-8"))
    cells = []
    for icon in cfg["icons"]:
        n = safe(icon["name"])
        folder = os.path.join(RAW, n)
        pick = picks.get(icon["name"], icon["seed"])
        row = [(f"{n}_{pick}.png", f"picked {pick}")]
        alt = "|".join(re.escape(x) for x in styles)
        styled = sorted(f for f in os.listdir(folder) if re.match(re.escape(n) + "_(" + alt + r")_\d+\.png$", f))
        row += [(f, f[len(n) + 1:-4]) for f in styled]
        cells.append((icon["name"], row[:PER_ICON]))
    big, small = font(20), font(15)
    gap = 20
    w = PAIRS * (PER_ICON * THUMB + gap) + 10
    rows = (len(cells) + PAIRS - 1) // PAIRS
    h = rows * (THUMB + 50) + 10
    sheet = Image.new("RGB", (w, h), (12, 13, 16))
    d = ImageDraw.Draw(sheet)
    for i, (name, row) in enumerate(cells):
        x0 = 10 + (i % PAIRS) * (PER_ICON * THUMB + gap)
        y = 5 + (i // PAIRS) * (THUMB + 50)
        d.text((x0, y), name, font=big, fill=(255, 205, 90))
        for c, (fn, label) in enumerate(row):
            p = os.path.join(RAW, safe(name), fn)
            if not os.path.exists(p):
                continue
            x = x0 + c * THUMB
            sheet.paste(Image.open(p).convert("RGB").resize((THUMB - 6, THUMB - 6), Image.LANCZOS), (x + 3, y + 27))
            if c == 0:
                d.rectangle([x, y + 24, x + THUMB - 1, y + 24 + THUMB - 1], outline=(255, 205, 90), width=3)
            d.text((x + 4, y + 27 + THUMB - 4), label, font=small, fill=(200, 200, 205))
    out = os.path.join(HERE, f"compare_{'_'.join(styles)}.png")
    sheet.save(out)
    print(f"  {os.path.basename(out)}: {len(cells)} icon(s)")


if __name__ == "__main__":
    main()
