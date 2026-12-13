"""Build tree_mockup.html (the perk tree's look in a browser) from tree_mockup.template.html.

Embeds the finished icons (icons\\final\\*.png, scaled to the game's 1080p size x2) and the game's own perk-screen
shapes (native_perk_ui\\*.png, cut from perks_new.xbm) as data URLs, so the page is one file that works anywhere.
Run with the ComfyUI Python (it has PIL):
    & "C:\\AI\\ComfyUI\\ComfyUI_windows_portable\\python_embeded\\python.exe" -I make_tree_mockup.py
"""
import base64, io, json, os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
assets = {}


def put(name, path, max_side):
    im = Image.open(path).convert("RGBA")
    if max(im.size) > max_side:
        im.thumbnail((max_side, max_side), Image.LANCZOS)
    buf = io.BytesIO()
    im.save(buf, "PNG", optimize=True)
    assets[name] = "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()


for f in sorted(os.listdir(os.path.join(HERE, "icons", "final"))):
    if f.lower().endswith(".png"):
        put(f[:-4].replace(" ", "_"), os.path.join(HERE, "icons", "final", f), 256)
for f in sorted(os.listdir(os.path.join(HERE, "native_perk_ui"))):
    if f.lower().endswith(".png"):
        put(f[:-4], os.path.join(HERE, "native_perk_ui", f), 640)

src = open(os.path.join(HERE, "tree_mockup.template.html"), encoding="utf-8").read()
assert src.count('"__ASSETS__"') == 1
out = src.replace('"__ASSETS__"', json.dumps(assets))
open(os.path.join(HERE, "tree_mockup.html"), "w", encoding="utf-8").write(out)
print("tree_mockup.html: %d assets, %.1f MB" % (len(assets), len(out) / 1e6))
