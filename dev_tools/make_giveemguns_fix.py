"""Remake our copy of Give 'Em Guns' loader from the mod's own file.

Give 'Em Guns calls every step of its start inside cal(), which is a pcall. One of those steps writes to TweakDB
(PoolController.de_iconify_weapon clones each modded weapon into a version an enemy may carry), and CET 1.38.1
drops TweakDB writes made inside a pcall without raising anything (CET issue #1081) - so the mod logged
"Failed to clone ..." for every weapon and handed out nothing. Our copy calls that one step straight.

Run this after a Give 'Em Guns update, then deploy. It fails loudly if the line it changes is no longer there,
which means the loader was rewritten and the fix has to be looked at again.
usage: python -I dev_tools\\make_giveemguns_fix.py [--diff]
"""
import datetime
import glob
import os
import shutil
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
from ngo_paths import ROOT, module  # noqa: E402
PKG = ROOT   # the project root (printed paths are relative to it)
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
STAGING = r"C:\Users\user\AppData\Roaming\Vortex\cyberpunk2077\mods"
REL = os.path.join("bin", "x64", "plugins", "cyber_engine_tweaks", "mods", "GiveEmGuns", "init.lua")
GAME_SRC = os.path.join(GAME, REL)   # only when the mod is not in Vortex staging
DST = os.path.join(module("NGO - fix for Give Em Guns"), REL)
BACKUPS = r"C:\Users\user\Documents\CP2077_mod_backups"

OLD = "    cal(function () Pools.initialize() end)"
NEW = """    -- (Local Fixes, 2026-12-03) NOT inside cal(): cal is a pcall, and CET 1.38.1 drops every TweakDB write made
    -- inside a pcall without an error (CET issue #1081). Pools.initialize() is the one step here that writes -
    -- it clones each modded weapon into a version an enemy may carry (PoolController.de_iconify_weapon) - so
    -- inside the pcall it logged "Failed to clone ..." for every weapon and the mod handed out nothing. Called
    -- straight, the clones are made. Everything else is left exactly as Charred Dusk wrote it.
    Pools.initialize()"""
HEAD = ("-- (Local Fixes - Game 2.5 compatibility) A copy of Give 'Em Guns' own loader with one change: the step that\n"
        "-- writes to TweakDB is called outside pcall. See the comment at Pools.initialize() below. Nothing else differs.\n"
        "-- Needs a Vortex rule: \"NGO - fix for Give Em Guns\" loads AFTER \"Give Em Guns\".\n"
        "-- Remake this file from the mod's own after a Give 'Em Guns update (dev_tools\\make_giveemguns_fix.py).\n\n")


def source():
    """the author's file in Give 'Em Guns' Vortex staging folder (the game holds our copy once deployed)"""
    found = sorted(glob.glob(os.path.join(STAGING, "Give Em Guns*", REL)))
    if len(found) > 1:
        sys.exit("more than one Give 'Em Guns in staging - remove the old one first:\n  " + "\n  ".join(found))
    if found:
        return found[0]
    print("Give 'Em Guns is not in Vortex staging - reading the game's file: " + GAME_SRC)
    return GAME_SRC


def main():
    SRC = source()
    if not os.path.exists(SRC):
        sys.exit("Give 'Em Guns is not installed: " + SRC)
    with open(SRC, "r", encoding="utf-8") as fh:
        text = fh.read()
    if text.startswith("-- (Local Fixes"):
        sys.exit("the source file is already our copy - reinstall Give 'Em Guns in Vortex, or restore the mod's own "
                 "(see " + BACKUPS + "): " + SRC)
    if text.count(OLD) != 1:
        sys.exit("the line we change is not in the loader exactly once - look at it by hand:\n  " + OLD)
    made = HEAD + text.replace(OLD, NEW)
    if "--diff" in sys.argv:
        print(NEW)
        return
    os.makedirs(os.path.dirname(DST), exist_ok=True)
    os.makedirs(BACKUPS, exist_ok=True)
    stamp = datetime.datetime.now().strftime("%Y%m%d_%H%M")
    keep = os.path.join(BACKUPS, "GiveEmGuns_init_original_%s.lua" % stamp)
    if not os.path.exists(keep):
        shutil.copy2(SRC, keep)
    with open(DST, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(made)
    print("written: %s (%d bytes)" % (os.path.relpath(DST, PKG), len(made)))
    print("the mod's own file kept at: %s" % keep)


if __name__ == "__main__":
    main()
