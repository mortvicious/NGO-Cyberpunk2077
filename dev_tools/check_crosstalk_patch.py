"""Would Crosstalk's radio patch still fit the reaper.lua in the source package?

Crosstalk's tools/patch_reaper.py puts two marked blocks into reaper.lua, each before a line it finds by its
exact text. Its own --dry looks at the file in the game folder; this looks at the package's file, before a
deploy: both lines must be there exactly once, and taking the blocks out and putting them in again must give
the same file (so the blocks sit where the patch would put them).
usage: check_crosstalk_patch.py
"""
import importlib.util
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ngo_paths import module  # noqa: E402

TOOL = r"C:\Users\user\Mods\Crosstalk\tools\patch_reaper.py"
LUA = os.path.join(module("NGO - System Reaper HUD"), "bin", "x64", "plugins", "cyber_engine_tweaks", "mods", "CombatAwareness", "reaper.lua")
spec = importlib.util.spec_from_file_location("patch_reaper", TOOL)
p = importlib.util.module_from_spec(spec)
spec.loader.exec_module(p)
text = io.open(LUA, encoding="utf-8", newline="").read().replace("\r\n", "\n")
clean = p.strip(text)
for anchor in (p.BUILD_AT, p.UPDATE_AT):
    n = clean.count(anchor + "\n")
    if n != 1:
        sys.exit("NOT OK: this line is there %d times, not once:\n%s" % (n, anchor))
again = clean.replace(p.BUILD_AT + "\n", p.BUILD + p.BUILD_AT + "\n").replace(p.UPDATE_AT + "\n", p.UPDATE + p.UPDATE_AT + "\n")
if p.BEGIN not in text:
    print("OK: both lines are there once; the radio blocks are not in this file (the patch would add them)")
elif again != text:
    sys.exit("NOT OK: the radio blocks are not where the patch would put them")
else:
    print("OK: both lines are there once and the radio blocks sit where the patch puts them")
