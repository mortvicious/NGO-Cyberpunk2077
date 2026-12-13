"""Pack the finished perk icons (final\\*.png) into a game archive for Sandevistan Protocol's perk screen.

Run it again whenever an icon in final\\ changes:

    & "C:\\AI\\ComfyUI\\ComfyUI_windows_portable\\python_embeded\\python.exe" -I pack_icons.py

How the game shows a perk icon (game 2.5): a NewPerk record's `perkIcon` names a UIIcon record; that record holds
`atlasResourcePath` (an .inkatlas) and `atlasPartName` (one named rectangle in it). The game's perk atlas
`base\\gameplay\\gui\\common\\icons\\perks\\perks_icons.inkatlas` has three texture slots - 4K (perks_icons.xbm,
3736x1672), 1080p (_1080p.xbm) and 720p (_720p.xbm) - and the screen picks the slot for its resolution. Its textures
are BC7, UI group, gamma, no mip chain, colour multiplied by alpha (white ink: RGB = A, clear = black).

This script does the same for our icons:
  1. reads the game's own perk atlas and textures once (copied to pack\\_game\\, read-only use of the game folder):
     the slot list, the texture settings, and the size of a Reflexes milestone / perk / master icon in every slot;
  2. per slot, scales every icon to the game's size for its kind (our PNGs are 2x the 4K sheet), multiplies the
     colour by alpha, and lays them out on one sheet (pack\\textures\\*.png, part list pack\\sp_perk_icons.parts.json);
  3. WolvenKit 9.1.1 CLI turns each sheet into an .xbm with the game's perk-texture settings (import --keep over
     a copy of the game's texture) and writes the .inkatlas (the game's atlas, with our textures and parts);
  4. packs pack\\SandevistanProtocol_PerkIcons.archive and writes pack\\perk_icons.yaml (one UIIcon record per icon,
     TweakXL);
  5. checks: opens the archive again, compares every texture with its sheet, reads the atlas back and cuts every
     part out of the read-back 4K texture into pack\\preview.png (beside game icons for scale);
  6. copies the archive and the yaml into the mod: Sandevistan Protocol\\archive\\pc\\mod\\ and
     Sandevistan Protocol\\r6\\tweaks\\SandevistanProtocol\\ (skip with --no-mod).

Atlas part name = the file name without .png, '-' as '_' (Pre-aim -> Pre_aim).  UIIcon record =
UIIcon.SandevistanProtocol_<part>.  A perk record uses it as  perkIcon: UIIcon.SandevistanProtocol_Afterstep

usage: pack_icons.py [--src FOLDER] [--no-mod]      (--src: another folder of finished icons, default final)
Nothing is written into the game folder or Vortex.
"""
import argparse
import json
import math
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))            # the project folder
MOD = os.path.join(ROOT, "Sandevistan Protocol")
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
WK = r"C:\Users\user\Mods\Crosstalk\tools\ext\wolvenkit\WolvenKit.CLI.exe"   # WolvenKit 9.1.1 CLI (already used for the HUD icons)
PACK = os.path.join(HERE, "pack")

NAME = "SandevistanProtocol_PerkIcons"                   # the .archive file
REL = os.path.join("sandevistanprotocol", "gui", "perks")  # folder inside the archive
BASE = "sp_perk_icons"                                   # file names inside it
DEPOT = REL + os.sep + BASE                              # depot path without extension
RECORD = "UIIcon.SandevistanProtocol_"

GAME_REL = os.path.join("base", "gameplay", "gui", "common", "icons", "perks")
GAME_BASE = "perks_icons"
# the game's own icon of each kind, measured in every slot to give our icons the same size
REFERENCE = {"milestone": "Reflexes_Left_Milestone_1", "perk": "Reflexes_Left_Perk_2_2", "master": "Reflexes_Master_Perk_3"}
SOURCE_SIZE = {"milestone": (354, 354), "perk": (250, 232), "master": (486, 486)}   # what postprocess.py writes
SHEET_W_4K = 1024    # sheet width at 4K; the other slots scale it with the game's sheet
PAD_4K = 6           # clear pixels around every icon at 4K (no mip chain: keeps neighbours out of the filtering)


def wk(*args):
    r = subprocess.run([WK, *args, "-v", "Minimal"], capture_output=True, text=True)
    tail = [l for l in (r.stdout + r.stderr).splitlines() if l.strip() and "%" not in l][-3:]
    if r.returncode not in (0, 3):
        raise SystemExit("WolvenKit %s failed (%d): %s" % (args[0], r.returncode, " | ".join(tail)))
    return tail


def load_json(p):
    with open(p, "r", encoding="utf-8") as fh:
        return json.load(fh)


def save_json(p, doc, indent=None):
    with open(p, "w", encoding="utf-8") as fh:
        json.dump(doc, fh, indent=indent)


def rect_px(part, w, h):
    uv = part["clippingRectInUVCoords"]
    return (round((uv["Right"] - uv["Left"]) * w), round((uv["Bottom"] - uv["Top"]) * h))


# ---------------------------------------------------------------- 1. the game's perk atlas (read once, cached)
def game_template():
    cache = os.path.join(PACK, "_game")
    folder = os.path.join(cache, GAME_REL)
    atlas_json = os.path.join(folder, GAME_BASE + ".inkatlas.json")
    if not os.path.exists(atlas_json):
        shutil.rmtree(cache, ignore_errors=True)
        os.makedirs(cache)
        print("reading the game's perk atlas (once) ...")
        wk("unbundle", os.path.join(GAME, "archive", "pc", "content", "basegame_1_engine.archive"),
           "-o", cache, "--regex", r"perks[\\/]perks_icons")
        for f in os.listdir(folder):
            if f.endswith((".inkatlas", ".xbm")):
                wk("convert", "s", os.path.join(folder, f))
        if not os.path.exists(atlas_json):
            raise SystemExit("the game's perk atlas was not found in basegame_1_engine.archive")
    atlas = load_json(atlas_json)
    slots = []
    for slot in atlas["Data"]["RootChunk"]["slots"]["Elements"]:
        game_path = slot["texture"]["DepotPath"]["$value"]            # base\...\perks_icons_1080p.xbm
        fname = game_path.split("\\")[-1]
        xbm = os.path.join(folder, fname)
        tex = load_json(xbm + ".json")["Data"]["RootChunk"]
        parts = {p["partName"]["$value"]: p for p in slot["parts"]}
        sizes = {k: rect_px(parts[n], tex["width"], tex["height"]) for k, n in REFERENCE.items()}
        slots.append({"game_xbm": xbm, "name": fname.replace(GAME_BASE, BASE)[:-4],
                      "w": tex["width"], "h": tex["height"], "setup": tex["setup"], "sizes": sizes})
    return atlas, slots


# ---------------------------------------------------------------- 2. icons and sheets
def icon_list(src):
    prompts = load_json(os.path.join(HERE, "prompts.json"))
    kinds = {i["name"].replace(" ", "_"): i["kind"] for i in prompts["icons"]}
    order = [i["name"].replace(" ", "_") for i in prompts["icons"]]
    files = sorted(f[:-4] for f in os.listdir(src) if f.lower().endswith(".png"))
    files.sort(key=lambda s: (order.index(s) if s in order else len(order), s))
    icons = []
    for stem in files:
        img = Image.open(os.path.join(src, stem + ".png")).convert("RGBA")
        kind = kinds.get(stem) or next((k for k, s in SOURCE_SIZE.items() if s == img.size), None)
        if kind is None:
            raise SystemExit("%s.png: not in prompts.json and its size %dx%d is no known kind" % (stem, *img.size))
        if img.size != SOURCE_SIZE[kind]:
            print("  note: %s.png is %dx%d, a %s is normally %dx%d (scaled anyway)" % (stem, *img.size, kind, *SOURCE_SIZE[kind]))
        icons.append({"file": stem, "part": stem.replace("-", "_"), "kind": kind, "alpha": img.getchannel("A")})
    if not icons:
        raise SystemExit("no icons in " + src)
    return icons


def build_sheet(icons, slot, scale):
    """Shelf layout, tallest first; returns the premultiplied sheet and the part rectangles in pixels."""
    pad = max(2, round(PAD_4K * scale))
    width = int(math.ceil(SHEET_W_4K * scale / 4.0)) * 4
    placed = sorted(icons, key=lambda i: (-slot["sizes"][i["kind"]][1], i["part"]))
    x = y = pad
    row_h = 0
    rects = {}
    for ic in placed:
        w, h = slot["sizes"][ic["kind"]]
        if x + w + pad > width:
            x, y, row_h = pad, y + row_h + pad, 0
        rects[ic["part"]] = (x, y, w, h)
        x += w + pad
        row_h = max(row_h, h)
    height = int(math.ceil((y + row_h + pad) / 4.0)) * 4   # BC7 works in 4x4 blocks
    alpha = Image.new("L", (width, height), 0)
    for ic in icons:
        x, y, w, h = rects[ic["part"]]
        alpha.paste(ic["alpha"].resize((w, h), Image.LANCZOS), (x, y))
    # white ink, colour multiplied by alpha, as the game's own perk textures
    sheet = Image.merge("RGBA", (alpha, alpha, alpha, alpha))
    return sheet, rects


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--src", default=os.path.join(HERE, "final"))
    ap.add_argument("--no-mod", action="store_true", help="build in pack\\ only, do not copy into the mod")
    args = ap.parse_args()
    src = os.path.abspath(args.src)
    if not os.path.exists(WK):
        raise SystemExit("WolvenKit CLI not found: " + WK)

    atlas, slots = game_template()
    icons = icon_list(src)
    print("%d icons from %s" % (len(icons), src))

    for d in ("textures", "work", NAME, "check"):
        shutil.rmtree(os.path.join(PACK, d), ignore_errors=True)
    os.makedirs(os.path.join(PACK, "textures"))
    work = os.path.join(PACK, "work", REL)
    os.makedirs(work)
    arc_src = os.path.join(PACK, NAME, REL)
    os.makedirs(arc_src)

    layout = {"archive": NAME + ".archive", "atlas": DEPOT + ".inkatlas", "slots": []}
    for slot in slots:
        scale = slot["w"] / float(slots[0]["w"])
        sheet, rects = build_sheet(icons, slot, scale)
        slot["sheet"], slot["rects"], slot["W"], slot["H"] = sheet, rects, sheet.size[0], sheet.size[1]
        sheet.save(os.path.join(PACK, "textures", slot["name"] + ".png"))
        sheet.save(os.path.join(work, slot["name"] + ".png"))
        shutil.copy2(slot["game_xbm"], os.path.join(work, slot["name"] + ".xbm"))   # settings template
        layout["slots"].append({"texture": DEPOT.replace(BASE, slot["name"]) + ".xbm",
                                "width": sheet.size[0], "height": sheet.size[1],
                                "parts": {k: list(v) for k, v in sorted(rects.items())}})
        print("sheet %-18s %4dx%-4d  milestone %s  perk %s  master %s" % (
            slot["name"], sheet.size[0], sheet.size[1], *("%dx%d" % slot["sizes"][k] for k in ("milestone", "perk", "master"))))
    layout["icons"] = [{"part": i["part"], "kind": i["kind"], "record": RECORD + i["part"]} for i in icons]
    save_json(os.path.join(PACK, BASE + ".parts.json"), layout, indent=1)

    # ------------------------------------------------------------ 3. textures and atlas through WolvenKit
    wk("import", os.path.join(PACK, "work"), "-o", os.path.join(PACK, "work"), "--keep")
    for slot in slots:
        xbm = os.path.join(work, slot["name"] + ".xbm")
        wk("convert", "s", xbm)
        doc = load_json(xbm + ".json")
        root = doc["Data"]["RootChunk"]
        if (root["width"], root["height"]) != (slot["W"], slot["H"]):
            raise SystemExit("%s: WolvenKit kept the template's size %dx%d" % (slot["name"], root["width"], root["height"]))
        root["setup"] = dict(slot["setup"])     # exactly the game's perk-texture settings
        save_json(xbm + ".json", doc)
        os.remove(xbm)
        wk("convert", "d", xbm + ".json", "-o", work)
        if not os.path.exists(xbm):
            raise SystemExit("the texture was not rebuilt from its JSON: " + slot["name"])
        shutil.copy2(xbm, os.path.join(arc_src, slot["name"] + ".xbm"))
        s = root["setup"]
        print("texture %-18s %s, %s, gamma %s, mip chain %s" % (slot["name"], s["compression"], s["group"], s["isGamma"], s["hasMipchain"]))

    root = atlas["Data"]["RootChunk"]
    for slot, el in zip(slots, root["slots"]["Elements"]):
        parts = []
        for ic in icons:   # the order of prompts.json
            x, y, w, h = slot["rects"][ic["part"]]
            parts.append({
                "$type": "inkTextureAtlasMapper",
                "clippingRectInPixels": {"$type": "Rect", "bottom": 0, "left": 0, "right": 0, "top": 0},
                "clippingRectInUVCoords": {"$type": "RectF", "Bottom": (y + h) / slot["H"], "Left": x / slot["W"],
                                           "Right": (x + w) / slot["W"], "Top": y / slot["H"]},
                "partName": {"$type": "CName", "$storage": "string", "$value": ic["part"]},
            })
        el["parts"] = parts
        el["slices"] = []
        el["texture"] = {"DepotPath": {"$type": "ResourcePath", "$storage": "string",
                                       "$value": DEPOT.replace(BASE, slot["name"]) + ".xbm"}, "Flags": "Soft"}
    ink = os.path.join(work, BASE + ".inkatlas")
    save_json(ink + ".json", atlas)
    wk("convert", "d", ink + ".json", "-o", work)
    if not os.path.exists(ink):
        raise SystemExit("the atlas was not built from its JSON")
    shutil.copy2(ink, os.path.join(arc_src, BASE + ".inkatlas"))
    print("atlas: %d parts in each of %d slots (%s)" % (len(icons), len(slots), root["textureResolution"]))

    # ------------------------------------------------------------ 4. archive and UIIcon records
    archive = os.path.join(PACK, NAME + ".archive")
    if os.path.exists(archive):
        os.remove(archive)
    wk("pack", os.path.join(PACK, NAME), "-o", PACK)
    if not os.path.exists(archive):
        raise SystemExit("no archive was written")
    print("archive: %s (%d bytes)" % (archive, os.path.getsize(archive)))

    yaml = ["# Sandevistan Protocol - perk icons. Written by Sandevistan Protocol - design\\icons\\pack_icons.py; do not edit.",
            "# A perk record shows one with  perkIcon: %s<part>" % RECORD, ""]
    for ic in icons:
        yaml += ["%s%s:" % (RECORD, ic["part"]), "  $type: gamedataUIIcon_Record",
                 "  atlasResourcePath: '%s.inkatlas'" % DEPOT, "  atlasPartName: %s" % ic["part"], ""]
    with open(os.path.join(PACK, "perk_icons.yaml"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(yaml))

    # ------------------------------------------------------------ 5. open the archive again
    check = os.path.join(PACK, "check")
    os.makedirs(check)
    wk("unbundle", archive, "-o", check)
    got = sorted(os.path.relpath(os.path.join(dp, f), check) for dp, _, fs in os.walk(check) for f in fs)
    want = sorted([os.path.join(REL, BASE + ".inkatlas")] + [os.path.join(REL, s["name"] + ".xbm") for s in slots])
    print("in the archive:", ", ".join(os.path.basename(g) for g in got))
    if got != want:
        raise SystemExit("the archive does not hold exactly the atlas and its %d textures" % len(slots))
    wk("convert", "s", os.path.join(check, REL, BASE + ".inkatlas"))
    back = load_json(os.path.join(check, REL, BASE + ".inkatlas.json"))["Data"]["RootChunk"]["slots"]["Elements"]
    out_png = os.path.join(check, "png")
    os.makedirs(out_png)
    for slot, el in zip(slots, back):
        path = el["texture"]["DepotPath"]["$value"]
        names = [p["partName"]["$value"] for p in el["parts"]]
        if path != DEPOT.replace(BASE, slot["name"]) + ".xbm" or names != [i["part"] for i in icons]:
            raise SystemExit("the atlas read back from the archive is not what was written (%s)" % slot["name"])
        wk("export", os.path.join(check, REL, slot["name"] + ".xbm"), "--outpath", out_png, "--uext", "png", "--gamepath", GAME)
        got_png = [os.path.join(dp, f) for dp, _, fs in os.walk(out_png) for f in fs if f == slot["name"] + ".png"]
        if not got_png:
            raise SystemExit("the texture %s could not be read back" % slot["name"])
        b = np.asarray(Image.open(got_png[0]).convert("RGBA")).astype(np.int32)
        a = np.asarray(slot["sheet"]).astype(np.int32)
        if a.shape != b.shape:
            raise SystemExit("%s read back as %dx%d" % (slot["name"], b.shape[1], b.shape[0]))
        diff = float(np.abs(a[..., 3] - b[..., 3]).mean())
        stray = float(b[..., :3].max(axis=2)[b[..., 3] == 0].mean()) if (b[..., 3] == 0).any() else 0.0
        over = float(np.clip(b[..., :3].max(axis=2) - b[..., 3], 0, None).mean())
        print("read back %-18s alpha difference %.3f (0-255), colour where clear %.2f, colour above alpha %.2f" % (
            slot["name"], diff, stray, over))
        if diff > 2.0:
            raise SystemExit("the packed texture does not match its sheet")
        if stray > 3.0 or over > 3.0:
            raise SystemExit("the packed texture is not multiplied by its alpha (edges would glow)")
        slot["back"] = Image.open(got_png[0]).convert("RGBA")
        slot["back_parts"] = el["parts"]
    print("read back: %d parts in every slot, textures point to %s*.xbm" % (len(icons), DEPOT))

    # preview: every part cut by its UVs out of the read-back 4K texture, on the perk screen's dark grey
    s0 = slots[0]
    W, H = s0["back"].size
    cell = max(max(s) for s in s0["sizes"].values()) + 16
    cols = 6
    game_png = os.path.join(os.path.dirname(HERE), "native_perk_icons", "reflexes")
    extra = [f for f in ("Reflexes_Left_Milestone_1.png", "Reflexes_Left_Perk_2_2.png", "Reflexes_Master_Perk_3.png")
             if os.path.exists(os.path.join(game_png, f))]
    n = len(s0["back_parts"]) + len(extra)
    prev = Image.new("RGBA", (cols * cell, int(math.ceil(n / float(cols))) * cell), (24, 26, 30, 255))
    tiles = []
    for p in s0["back_parts"]:
        uv = p["clippingRectInUVCoords"]
        box = (round(uv["Left"] * W), round(uv["Top"] * H), round(uv["Right"] * W), round(uv["Bottom"] * H))
        tiles.append((s0["back"].crop(box), (230, 230, 230)))
    for f in extra:   # the game's icons as cut from its 4K sheet: the same scale as ours
        tiles.append((Image.open(os.path.join(game_png, f)).convert("RGBA"), (200, 170, 60)))
    for i, (t, tint) in enumerate(tiles):
        a = t.getchannel("A")
        ink = Image.new("RGBA", t.size, tint + (255,))
        ink.putalpha(a)
        cx, cy = (i % cols) * cell + cell // 2, (i // cols) * cell + cell // 2
        prev.alpha_composite(ink, (cx - t.size[0] // 2, cy - t.size[1] // 2))
    prev.save(os.path.join(PACK, "preview.png"))
    print("preview: pack\\preview.png (parts cut out of the packed 4K texture; the game's icons in gold, last)")

    # ------------------------------------------------------------ 6. into the mod
    if args.no_mod:
        print("OK (pack\\ only, the mod was not changed)")
        return
    dst = os.path.join(MOD, "archive", "pc", "mod")
    os.makedirs(dst, exist_ok=True)
    shutil.copy2(archive, os.path.join(dst, NAME + ".archive"))
    tw = os.path.join(MOD, "r6", "tweaks", "SandevistanProtocol")
    os.makedirs(tw, exist_ok=True)
    shutil.copy2(os.path.join(PACK, "perk_icons.yaml"), os.path.join(tw, "perk_icons.yaml"))
    print("mod: archive\\pc\\mod\\%s.archive and r6\\tweaks\\SandevistanProtocol\\perk_icons.yaml written" % NAME)
    print("OK")


if __name__ == "__main__":
    main()
