"""Turn icon_build\\reaper_icons.png + its part list into a game archive and put it in the source package.

  1. the image (colour already multiplied by alpha) becomes a game texture (.xbm) with the settings of one of the game's own UI atlases
     (WolvenKit "import --keep" over a copy of that atlas: BC7, UI group, no mip chain);
  2. the part list becomes an .inkatlas (the same game atlas, serialised, with our texture and parts);
  3. both are packed as LocalFixes_ReaperIcons.archive (paths localfixes\\reaper\\reaper_icons.*);
  4. the archive goes to mods\\NGO - System Reaper HUD\\archive\\pc\\mod, the Lua table next to the HUD's other Lua files;
  5. check: the archive is opened again and its texture compared with the image.
The game reads archives when it starts, so a new archive needs a restart (not just "Reload all mods").
usage: pack_reaper_icons.py
"""
import json
import os
import shutil
import subprocess
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
from ngo_paths import module  # noqa: E402
WK = r"C:\Users\user\Mods\Crosstalk\tools\ext\wolvenkit\WolvenKit.CLI.exe"
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
PKG = module("NGO - System Reaper HUD")
BUILD = os.path.join(TOOLS, "icon_build")
SRC = os.path.join(TOOLS, "icon_src", "game")
NAME = "LocalFixes_ReaperIcons"
REL = os.path.join("localfixes", "reaper")
with open(os.path.join(BUILD, "reaper_icons.parts.json"), "r", encoding="utf-8") as fh:
    spec = json.load(fh)
BASE = spec["name"]   # the file name inside the archive: it changes with the part list (see build_reaper_icons.py)
DEPOT = "localfixes\\reaper\\" + BASE


def wk(*args):
    r = subprocess.run([WK, *args, "-v", "Minimal"], capture_output=True, text=True)
    tail = [l for l in (r.stdout + r.stderr).splitlines() if l.strip() and "%" not in l][-3:]
    if r.returncode not in (0, 3):
        raise SystemExit("WolvenKit %s failed (%d): %s" % (args[0], r.returncode, " | ".join(tail)))
    return tail


work = os.path.join(BUILD, "work")
pack = os.path.join(BUILD, NAME)
for d in (work, pack):
    shutil.rmtree(d, ignore_errors=True)
raw = os.path.join(work, REL)
os.makedirs(raw)
os.makedirs(os.path.join(pack, REL))

# 1. texture
shutil.copy2(os.path.join(BUILD, "reaper_icons.png"), os.path.join(raw, BASE + ".png"))
shutil.copy2(os.path.join(SRC, "template_ui.xbm"), os.path.join(raw, BASE + ".xbm"))
wk("import", work, "-o", work, "--keep")
xbm = os.path.join(raw, BASE + ".xbm")
wk("convert", "s", xbm)
with open(xbm + ".json", "r", encoding="utf-8") as fh:
    doc = json.load(fh)
root = doc["Data"]["RootChunk"]
setup = root["setup"]
print("texture: %dx%d %s %s mipchain %s gamma %s" % (root["width"], root["height"], setup["group"], setup["compression"], setup["hasMipchain"], setup["isGamma"]))
if setup["group"] != "TEXG_Generic_UI" or setup["hasMipchain"]:
    raise SystemExit("the texture did not take the UI settings")
setup["isStreamable"] = 0   # as the game's own UI atlases
with open(xbm + ".json", "w", encoding="utf-8") as fh:
    json.dump(doc, fh)
os.remove(xbm)
wk("convert", "d", xbm + ".json", "-o", raw)
if not os.path.exists(xbm):
    raise SystemExit("the texture was not rebuilt from its JSON")
shutil.copy2(xbm, os.path.join(pack, REL, BASE + ".xbm"))

# 2. atlas
with open(os.path.join(SRC, "template.inkatlas.json"), "r", encoding="utf-8") as fh:
    atlas = json.load(fh)
parts = []
for p in spec["parts"]:
    l, t, r, b = p["uv"]
    parts.append({
        "$type": "inkTextureAtlasMapper",
        "clippingRectInPixels": {"$type": "Rect", "bottom": 0, "left": 0, "right": 0, "top": 0},
        "clippingRectInUVCoords": {"$type": "RectF", "Bottom": b, "Left": l, "Right": r, "Top": t},
        "partName": {"$type": "CName", "$storage": "string", "$value": p["name"]},
    })
slots = atlas["Data"]["RootChunk"]["slots"]["Elements"]
for i, slot in enumerate(slots):
    # the same texture for every screen-resolution slot, so no screen is left without one
    slot["parts"] = parts
    slot["slices"] = []
    slot["texture"] = {"DepotPath": {"$type": "ResourcePath", "$storage": "string", "$value": DEPOT + ".xbm"}, "Flags": "Soft"}
ink = os.path.join(raw, BASE + ".inkatlas")
with open(ink + ".json", "w", encoding="utf-8") as fh:
    json.dump(atlas, fh)
wk("convert", "d", ink + ".json", "-o", raw)
if not os.path.exists(ink):
    raise SystemExit("the atlas was not built from its JSON")
shutil.copy2(ink, os.path.join(pack, REL, BASE + ".inkatlas"))
print("atlas: %d parts in %d slots" % (len(parts), len(slots)))

# 3. archive
archive = os.path.join(BUILD, NAME + ".archive")
if os.path.exists(archive):
    os.remove(archive)
wk("pack", pack, "-o", BUILD)
if not os.path.exists(archive):
    raise SystemExit("no archive was written")
print("archive: %s (%d bytes)" % (archive, os.path.getsize(archive)))

# 4. into the package
dst = os.path.join(PKG, "archive", "pc", "mod")
os.makedirs(dst, exist_ok=True)
shutil.copy2(archive, os.path.join(dst, NAME + ".archive"))
shutil.copy2(os.path.join(BUILD, "reaper_icons.lua"),
             os.path.join(PKG, "bin", "x64", "plugins", "cyber_engine_tweaks", "mods", "CombatAwareness", "reaper_icons.lua"))
print("package: archive\\pc\\mod\\%s.archive and CombatAwareness\\reaper_icons.lua written" % NAME)

# 5. open the archive again
check = os.path.join(BUILD, "check")
shutil.rmtree(check, ignore_errors=True)
os.makedirs(check)
wk("unbundle", archive, "-o", check)
got = sorted(os.path.relpath(os.path.join(dp, f), check) for dp, _, fs in os.walk(check) for f in fs)
print("in the archive:", got)
want = sorted([os.path.join(REL, BASE + ".inkatlas"), os.path.join(REL, BASE + ".xbm")])
if got != want:
    raise SystemExit("the archive does not hold exactly the two files")
os.makedirs(os.path.join(check, "png"))   # the exporter wants its output folder to exist
wk("export", os.path.join(check, REL, BASE + ".xbm"), "--outpath", os.path.join(check, "png"), "--uext", "png", "--gamepath", GAME)
wk("convert", "s", os.path.join(check, REL, BASE + ".inkatlas"))
with open(os.path.join(check, REL, BASE + ".inkatlas.json"), "r", encoding="utf-8") as fh:
    back = json.load(fh)
slot0 = back["Data"]["RootChunk"]["slots"]["Elements"][0]
names = [p["partName"]["$value"] for p in slot0["parts"]]
print("read back: texture %s, %d parts (%s ... %s)" % (slot0["texture"]["DepotPath"]["$value"], len(names), names[0], names[-1]))
if len(names) != len(parts) or slot0["texture"]["DepotPath"]["$value"] != DEPOT + ".xbm":
    raise SystemExit("the atlas read back from the archive is not what was written")

from PIL import Image, ImageChops
import numpy as np
a = Image.open(os.path.join(BUILD, "reaper_icons.png")).convert("RGBA")
pngs = [os.path.join(dp, f) for dp, _, fs in os.walk(os.path.join(check, "png")) for f in fs if f.endswith(".png")]
b = Image.open(pngs[0]).convert("RGBA")
diff = float(np.asarray(ImageChops.difference(a.getchannel("A"), b.getchannel("A"))).mean())
print("texture read back: %dx%d, mean alpha difference to the source image %.3f (0-255)" % (b.size[0], b.size[1], diff))
if a.size != b.size or diff > 2.0:
    raise SystemExit("the packed texture does not match the source image")
# the game adds a UI texture's colour as it is: where the texture is clear its colour has to be black
arr = np.asarray(b).astype(np.int32)
stray = float(arr[..., :3].max(axis=2)[arr[..., 3] == 0].mean())
print("colour where the packed texture is clear: mean %.2f of 255 (0 = none)" % stray)
if stray > 3.0:
    raise SystemExit("the packed texture is not multiplied by its alpha: every glyph would sit in a pale box")
print("OK")
