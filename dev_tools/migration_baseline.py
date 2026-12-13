r"""NGO migration (2026-12-13): prove the game gets the same bytes before and after the switch from the Local Fixes
package to one Vortex mod per NGO module.

  python -I dev_tools\migration_baseline.py take      -> migration\baseline.json (game closed or open; reads only)
  python -I dev_tools\migration_baseline.py compare   -> every baseline file: same bytes in the game? which mod owns it now?

The baseline holds every file Vortex's deployment record gives to one of OUR entries (OURS below), and every file our
entries stage that another mod won (so a conflict that flips after the switch shows up), with its SHA-1 in the game.
Files our deploy tools wrote into the game since Vortex last deployed (in staging, not yet in the record) are taken too.
"""
import hashlib
import json
import os
import sys

GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
STAGING = r"C:\Users\user\AppData\Roaming\Vortex\cyberpunk2077\mods"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "migration", "baseline.json")
OURS = ["Local Fixes - Game 2.5 compatibility", "Sandevistan Protocol", "Local Fixes - Combat and HARDCORE22"]


def sha1(p):
    h = hashlib.sha1()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def record():
    d = json.load(open(os.path.join(GAME, "vortex.deployment.json"), encoding="utf-8"))
    return {f["relPath"].lower(): (f["relPath"], f["source"]) for f in d["files"]}


def staged(mod):
    base = os.path.join(STAGING, mod)
    out = []
    for dp, _, fs in os.walk(base):
        for f in fs:
            rel = os.path.relpath(os.path.join(dp, f), base)
            if f.startswith("__folder_managed_by_vortex") or rel.lower().startswith("fomod"):
                continue
            out.append(rel)
    return out


def take():
    rec = record()
    files = {}
    for key, (rel, src) in rec.items():
        if src in OURS:
            files[key] = {"rel": rel, "owner": src}
    for mod in OURS:
        for rel in staged(mod):
            key = rel.lower()
            if key not in files:
                files[key] = {"rel": rel, "owner": rec[key][1] if key in rec else "(not in Vortex's record: " + mod + " via our deploy tool)",
                              "staged_by": mod}
            else:
                files[key].setdefault("staged_by", mod)
    for key, f in files.items():
        p = os.path.join(GAME, f["rel"])
        f["sha1"] = sha1(p) if os.path.isfile(p) else None
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    json.dump({"files": files}, open(OUT, "w", encoding="utf-8"), indent=1, sort_keys=True)
    by = {}
    for f in files.values():
        by[f["owner"]] = by.get(f["owner"], 0) + 1
    print("baseline: %d files -> %s" % (len(files), OUT))
    for k, v in sorted(by.items(), key=lambda x: -x[1]):
        print("  %4d  %s" % (v, k))


def compare():
    base = json.load(open(OUT, encoding="utf-8"))["files"]
    rec = record()
    same = diff = gone = 0
    owners = {}
    for key, f in sorted(base.items()):
        p = os.path.join(GAME, f["rel"])
        now = sha1(p) if os.path.isfile(p) else None
        owner = rec[key][1] if key in rec else "(not in record)"
        owners[owner] = owners.get(owner, 0) + 1
        if now == f["sha1"]:
            same += 1
        elif now is None:
            gone += 1
            print("GONE     %s (was %s)" % (f["rel"], f["owner"]))
        else:
            diff += 1
            print("CHANGED  %s (was %s, now %s)" % (f["rel"], f["owner"], owner))
    print("same %d, changed %d, gone %d of %d" % (same, diff, gone, len(base)))
    for k, v in sorted(owners.items(), key=lambda x: -x[1]):
        print("  owner now %4d  %s" % (v, k))
    print("ALL EQUAL" if diff == 0 and gone == 0 else "DIFFERENCES - read above")


if __name__ == "__main__":
    {"take": take, "compare": compare}[sys.argv[1] if len(sys.argv) > 1 else "take"]()
