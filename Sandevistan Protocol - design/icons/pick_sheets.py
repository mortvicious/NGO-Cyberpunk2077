r"""Pick sheets: every raw picture of every icon, one row per icon, labelled with its seed, idea and hero.

    <ComfyUI python> -I pick_sheets.py            all icons
    <ComfyUI python> -I pick_sheets.py Zero Grit  only those

Writes pick_milestones.png, pick_perks.png, pick_masters.png, pick_dark.png in this folder
(with names: pick_selected_<group>.png, so the full sheets stay).
The picture chosen in picks.json (or the first one) has a yellow frame. Write the seed you like into picks.json,
then run postprocess.py.
"""
import json
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(HERE, "raw")
THUMB = 240
PER_ROW = 9
LABEL = 26


def safe(n):
    return re.sub(r"[^A-Za-z0-9_-]+", "_", n).strip("_")


def font(size):
    for f in ("segoeui.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    cfg = json.load(open(os.path.join(HERE, "prompts.json"), encoding="utf-8"))
    picks_path = os.path.join(HERE, "picks.json")
    picks = json.load(open(picks_path, encoding="utf-8")) if os.path.exists(picks_path) else {}
    want = sys.argv[1:]
    groups = {"milestones": [], "perks": [], "masters": [], "dark": []}
    for icon in cfg["icons"]:
        if want and icon["name"] not in want and safe(icon["name"]) not in want:
            continue
        g = "dark" if icon.get("dark") else {"milestone": "milestones", "perk": "perks", "master": "masters"}[icon["kind"]]
        groups[g].append(icon)
    big, small = font(22), font(15)
    for g, icons in groups.items():
        rows = []
        for icon in icons:
            folder = os.path.join(RAW, safe(icon["name"]))
            if not os.path.isdir(folder):
                continue
            files = []
            for fn in os.listdir(folder):
                m = re.match(re.escape(safe(icon["name"])) + r"_(?:(\w+?)_)?(\d+)\.png$", fn)
                if m:
                    files.append((int(m.group(2)), m.group(1) or "", fn))
            files.sort(key=lambda x: (x[1], x[0]))
            for i in range(0, len(files), PER_ROW):
                rows.append((icon, files[i:i + PER_ROW], i == 0))
        if not rows:
            continue
        h = sum(LABEL + THUMB + 22 for _, _, first in rows) + 10
        sheet = Image.new("RGB", (PER_ROW * THUMB + 20, h), (12, 13, 16))
        d = ImageDraw.Draw(sheet)
        y = 5
        for icon, files, first in rows:
            if first:
                d.text((10, y), f"{icon['name']}  -  {icon['kind']}, {icon['branch']}", font=big, fill=(255, 205, 90))
            y += LABEL
            chosen = picks.get(icon["name"])
            ideas = [{}] + list(icon.get("alts", []))
            for c, (seed, tag, fn) in enumerate(files):
                x = 10 + c * THUMB
                im = Image.open(os.path.join(RAW, safe(icon["name"]), fn)).convert("RGB")
                sheet.paste(im.resize((THUMB - 6, THUMB - 6), Image.LANCZOS), (x + 3, y + 3))
                key = f"{tag}_{seed}" if tag else seed
                if chosen == key or (chosen is None and c == 0 and first):
                    d.rectangle([x, y, x + THUMB - 1, y + THUMB - 1], outline=(255, 205, 90), width=3)
                k = seed - icon["seed"]
                idea = "ABCDEFGH"[k % len(ideas)] if not tag and k >= 0 else tag
                hero = ideas[k % len(ideas)].get("hero", icon.get("hero", "")) if not tag and k >= 0 else ""
                d.text((x + 4, y + THUMB + 2), f"{key}   idea {idea}  {hero}", font=small, fill=(200, 200, 205))
            y += THUMB + 22
        out = os.path.join(HERE, f"pick_{g}.png" if not want else f"pick_selected_{g}.png")
        sheet.save(out)
        print(f"  {os.path.basename(out)}: {len(icons)} icon(s)")


if __name__ == "__main__":
    main()
