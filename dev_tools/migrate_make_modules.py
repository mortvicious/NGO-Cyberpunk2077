r"""NGO migration step (2026-12-13): build mods\NGO - <module>\ - one source folder per Vortex mod - from the old trees.

  python -I dev_tools\migrate_make_modules.py [--force]

Takes the release split (make_ngo_release.py must have just run: NGO release\staging\ is copied whole, credit files
included), and builds mods\NGO - personal (not released)\ from the files the release leaves out plus the Vortex mod
"Local Fixes - Combat and HARDCORE22" (its files that win in the game today; a file it loses is left out and named).
Then proves every old source file is in exactly one module with the same bytes. Refuses if mods\ exists, unless --force
(then mods\ is rebuilt - only before anyone edits there).
"""
import hashlib
import json
import os
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODS = os.path.join(ROOT, "mods")
REL_STAGING = os.path.join(ROOT, "NGO release", "staging")
PKG = os.path.join(ROOT, "Local Fixes - Game 2.5 compatibility")
SP = os.path.join(ROOT, "Sandevistan Protocol")
HC22 = r"C:\Users\user\AppData\Roaming\Vortex\cyberpunk2077\mods\Local Fixes - Combat and HARDCORE22"
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
PERSONAL = "NGO - personal (not released)"
CET = "bin/x64/plugins/cyber_engine_tweaks/mods/"
# what the release leaves out (make_ngo_release.py EXCLUDED) - all of it goes to the personal module
EXCLUDED = [CET + "PreemCyberdeck/", CET + "HumanShield/", CET + "Sandevistan Dodge/", "r6/scripts/LHUD/",
            "r6/scripts/NightCorp/", "r6/scripts/STREETS OF NIGHT CITY/", "r6/scripts/SprintDoorHack/",
            "r6/scripts/LocalFixes_Personal/"]


def sha1(p):
    with open(p, "rb") as f:
        return hashlib.sha1(f.read()).hexdigest()


def walk(base):
    out = []
    for dp, _, fs in os.walk(base):
        for f in fs:
            out.append(os.path.relpath(os.path.join(dp, f), base).replace("\\", "/"))
    return sorted(out)


def copy(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(src, dst)


def main():
    if os.path.exists(MODS):
        if "--force" not in sys.argv:
            sys.exit("mods\\ exists - pass --force to rebuild it (only before anyone edits there)")
        if os.path.isdir(os.path.join(MODS, ".git")):
            sys.exit("mods\\ is a git repository now - not rebuilding it")
        shutil.rmtree(MODS)
    os.makedirs(MODS)
    # 1. the release split, whole
    for name in sorted(os.listdir(REL_STAGING)):
        shutil.copytree(os.path.join(REL_STAGING, name), os.path.join(MODS, name))
    # 2. the personal module
    pdir = os.path.join(MODS, PERSONAL)
    for rel in walk(PKG):
        if any(rel.startswith(e) for e in EXCLUDED):
            copy(os.path.join(PKG, rel), os.path.join(pdir, rel))
    dep = json.load(open(os.path.join(GAME, "vortex.deployment.json"), encoding="utf-8"))
    owner = {f["relPath"].replace("\\", "/").lower(): f["source"] for f in dep["files"]}
    left = []
    for rel in walk(HC22):
        if rel.startswith("__folder_managed_by_vortex"):
            continue
        if owner.get(rel.lower()) == "Local Fixes - Combat and HARDCORE22":
            copy(os.path.join(HC22, rel), os.path.join(pdir, rel))
        else:
            left.append("%s (the game has it from %s)" % (rel, owner.get(rel.lower(), "nobody")))
    # 3. proof: every old source file in exactly one module, same bytes
    mod_files = {}
    for name in os.listdir(MODS):
        for rel in walk(os.path.join(MODS, name)):
            mod_files.setdefault(rel.lower(), []).append((name, rel))
    bad = 0
    for label, base in (("package", PKG), ("Sandevistan", SP)):
        for rel in walk(base):
            hits = mod_files.get(rel.lower(), [])
            if len(hits) != 1:
                print("NOT IN EXACTLY ONE MODULE (%d): %s\\%s" % (len(hits), label, rel))
                bad += 1
            elif sha1(os.path.join(base, rel)) != sha1(os.path.join(MODS, hits[0][0], hits[0][1])):
                print("BYTES DIFFER: %s\\%s" % (label, rel))
                bad += 1
    dup = [k for k, v in mod_files.items() if len(v) > 1 and not k.endswith(".txt")]
    for k in dup:
        print("IN TWO MODULES: %s -> %s" % (k, ", ".join(n for n, _ in mod_files[k])))
    for name in sorted(os.listdir(MODS)):
        print("  %3d files  %s" % (len(walk(os.path.join(MODS, name))), name))
    for l in left:
        print("  left out of the personal module: " + l)
    print("OK - every old source file is in exactly one module, same bytes" if bad == 0 and not dup else "PROBLEMS - read above")


if __name__ == "__main__":
    main()
