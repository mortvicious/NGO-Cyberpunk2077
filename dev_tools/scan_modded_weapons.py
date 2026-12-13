"""List the weapons that mods add, for Enemy Arsenal (the module that puts them into enemy hands).

Reads every TweakXL file installed in the game (G\\r6\\tweaks\\**\\*.yaml) and keeps the records that are whole
weapons: a record whose $base is a vanilla weapon preset (Items.Preset_*) and that has a display name. Weapon
parts, scopes, magazines and the mods' own inline records are based on parts, so they fall out by themselves.

The result goes into the package, as the list the module reads at load:
  mods\\NGO - Enemy Arsenal\\bin\\...\\mods\\EnemyArsenal\\weapons.json
Each weapon's type is NOT decided here - the module asks the game for it at load (itemType), so a weapon whose
mod was removed, or that turns out not to be a gun, is simply skipped and named in arsenal_log.txt.

Run it again after installing or removing a weapon mod, then deploy.
usage: python -I dev_tools\\scan_modded_weapons.py [--print]
"""
import json
import os
import re
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
from ngo_paths import ROOT, module  # noqa: E402
PKG = ROOT   # the project root (printed paths are relative to it)
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
TWEAKS = os.path.join(GAME, "r6", "tweaks")
OUT = os.path.join(module("NGO - Enemy Arsenal"), "bin", "x64", "plugins", "cyber_engine_tweaks", "mods", "EnemyArsenal", "weapons.json")

# our own files, and the mods that only move vanilla records around (their records are vanilla weapons, not new ones)
SKIP_DIRS = {"localfixes", "moreLowLevelWeapons".lower(), "any gun any attachment", "giveemguns"}

TOP = re.compile(r"^([A-Za-z0-9_]+\.[A-Za-z0-9_.]+):\s*$")
BASE = re.compile(r"^\s+\$base:\s*([A-Za-z0-9_.]+)\s*$")
PRESET = re.compile(r"^Items\.Preset_[A-Za-z0-9_]+$")


def blocks(text):
    """Every top-level record in a TweakXL file, as (name, its lines)."""
    name, body = None, []
    for line in text.splitlines():
        m = TOP.match(line)
        if m:
            if name:
                yield name, body
            name, body = m.group(1), []
        elif name is not None:
            if line and not line[0].isspace():   # something else at column 0: the record ended
                yield name, body
                name, body = None, []
            else:
                body.append(line)
    if name:
        yield name, body


def is_weapon(name, body):
    if not name.startswith("Items."):
        return False
    if "_inline" in name or name.endswith("_prt"):
        return False
    base, named = None, False
    for line in body:
        m = BASE.match(line)
        if m:
            base = m.group(1)
        elif re.match(r"^\s+displayName:", line):
            named = True
    return bool(base) and bool(PRESET.match(base)) and named


def main():
    if not os.path.isdir(TWEAKS):
        sys.exit("not found: " + TWEAKS)
    found, by_source = {}, {}
    for dirpath, dirnames, files in os.walk(TWEAKS):
        rel = os.path.relpath(dirpath, TWEAKS)
        top = (rel.split(os.sep)[0] if rel != "." else ".").lower()
        if top in SKIP_DIRS:
            dirnames[:] = []
            continue
        for f in files:
            if not f.lower().endswith((".yaml", ".yml")):
                continue
            path = os.path.join(dirpath, f)
            try:
                with open(path, "r", encoding="utf-8", errors="ignore") as fh:
                    text = fh.read()
            except OSError:
                continue
            source = rel if rel != "." else f
            for name, body in blocks(text):
                if is_weapon(name, body) and name not in found:
                    found[name] = source
                    by_source.setdefault(source, []).append(name)
    weapons = [{"record": r, "source": found[r]} for r in sorted(found)]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        json.dump({"weapons": weapons}, fh, indent=1)
        fh.write("\n")
    print("%d weapons from %d mods -> %s" % (len(weapons), len(by_source), os.path.relpath(OUT, PKG)))
    for source in sorted(by_source, key=lambda s: (-len(by_source[s]), s)):
        print("  %-42s %d" % (source[:42], len(by_source[source])))
    if "--print" in sys.argv:
        for w in weapons:
            print("   ", w["record"])


if __name__ == "__main__":
    main()
