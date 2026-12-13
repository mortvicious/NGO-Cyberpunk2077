"""Enemy Arsenal's copies.json: the enemy records other mods make as copies of a game record (2026-12-06 18:50).

Reinforcements (both its parts) and others add character records in TweakXL with `$base: Character.<game record>`.
TweakXL makes those copies when the game loads, BEFORE the CET mods run - so what Enemies of NC writes afterwards on the
game record by name (its tier, its brain, abilities, loadouts: archetypeData, rarity, abilities, primaryEquipment, ...)
never reaches the copy, which keeps the game's own. Enemy Arsenal (CET, 3 s after the first frame) copies those fields
from each original onto its copy, except the fields the copying mod sets itself; tags are merged.

This script lists the copies: every TweakXL .yaml / .yml under the game's r6\\tweaks, top-level `Character.X:` records
with a `$base: Character.Y` line. Bases come before their copies. Run it again after installing or removing a mod that
adds enemies, then deploy. Usage: python -I dev_tools\\make_enemy_copies.py
"""
import json
import os
import re
import sys

GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
TWEAKS = os.path.join(GAME, "r6", "tweaks")
TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
from ngo_paths import module  # noqa: E402
OUT = os.path.join(module("NGO - Enemy Arsenal"), "bin", "x64", "plugins", "cyber_engine_tweaks", "mods", "EnemyArsenal", "copies.json")

# Only mods whose copies are street enemies: the others copy game records for vendors, quest people, companions and test
# puppets (MaxTac Merc, Blackwall Suite, Cyber Ghost, Chipware Expansion, Ghxst Shop, Black Ledger's drops, ...), which
# must not take an enemy's brain from Enemies of NC. Add a mod's top folder under r6\tweaks here when it adds enemies as
# copies.
ENEMY_MODS = {"reinforcements_gangvgang", "ReinforcementsSystem", "Law Enforcement Overhaul", "CyberEnemies"}

TOP = re.compile(r"^(Character\.[A-Za-z0-9_]+)\s*:\s*(#.*)?$")
ANY_TOP = re.compile(r"^\S")
CHILD = re.compile(r"^(\s+)([$A-Za-z0-9_]+)\s*:(.*)$")


def scan(path, found, folder):
    try:
        with open(path, "r", encoding="utf-8-sig", errors="replace") as fh:
            lines = fh.read().splitlines()
    except OSError:
        return
    name, indent, base, own = None, None, None, set()

    def close():
        if name and base and base.startswith("Character.") and base != name:
            found[name] = {"name": name, "base": base, "own": sorted(own - {"$base", "$type"}), "mod": folder}

    for line in lines:
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if ANY_TOP.match(line):
            close()
            m = TOP.match(line)
            name, indent, base, own = (m.group(1) if m else None), None, None, set()
            continue
        if name is None:
            continue
        m = CHILD.match(line)
        if not m:
            continue
        if indent is None:
            indent = len(m.group(1))
        if len(m.group(1)) != indent:
            continue
        key, value = m.group(2), m.group(3).strip()
        if key == "$base":
            base = value.split("#")[0].strip().strip("'\"")
        else:
            own.add(key)
    close()


def main():
    found = {}
    for dp, _, fs in os.walk(TWEAKS):
        rel = os.path.relpath(dp, TWEAKS)
        if rel.split(os.sep)[0] not in ENEMY_MODS:
            continue
        for f in fs:
            if f.lower().endswith((".yaml", ".yml")):
                scan(os.path.join(dp, f), found, rel.split(os.sep)[0])
    # bases first: a copy of a copy comes after the copy it is made from
    order, seen = [], set()

    def visit(n, depth=0):
        if n in seen or depth > 20:
            return
        seen.add(n)
        b = found[n]["base"]
        if b in found:
            visit(b, depth + 1)
        order.append(found[n])

    for n in sorted(found):
        visit(n)
    by_mod = {}
    for c in order:
        by_mod[c["mod"]] = by_mod.get(c["mod"], 0) + 1
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"made": "dev_tools\\make_enemy_copies.py", "copies": [{"name": c["name"], "base": c["base"], "own": c["own"]} for c in order]},
                  fh, indent=0)
    print("%d enemy copies listed -> %s" % (len(order), OUT))
    for mod, n in sorted(by_mod.items(), key=lambda kv: -kv[1]):
        print("  %5d  %s" % (n, mod))
    owns = {}
    for c in order:
        for k in c["own"]:
            owns[k] = owns.get(k, 0) + 1
    print("fields the copying mods set themselves:", ", ".join("%s %d" % kv for kv in sorted(owns.items(), key=lambda kv: -kv[1])[:15]))


if __name__ == "__main__":
    sys.exit(main())
