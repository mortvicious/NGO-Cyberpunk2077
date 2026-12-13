"""Make Weapon Balance's list (balance.json) from the installed weapon mods. Read-only on the game.

For every weapon Enemy Arsenal's weapons.json lists (made by scan_modded_weapons.py), this works out what the weapon
mod's author made of it, measured against the vanilla gun it is built on, with HARDCORE22 and Gunsensical left OUT:
  - character: the author's damage per bullet / the vanilla base gun's damage per bullet (both without HARDCORE22 / Gunsensical)
  - cycle:     the author's time between shots (vanilla base + the mod's own change)
  - class:     pistol / revolver / smg / rifle / shotgun / lmg / marksman / precision / sniper / other
The module (WeaponBalance\\init.lua) measures the rest LIVE in the game - the base gun and the weapon as they stand,
HARDCORE22 and anything else included - and sets each weapon's fire rate and damage from these numbers.

The game's formula (base_weapon.tweak, items 518-671):
  DamagePerHit = DPS * (Mag * CycleTimeBase + ReloadTimeBase + ReloadEndTimeBase) / (Mag * ProjectilesPerShotBase)
tweak_model.py reads the game's own .tweak sources and every installed TweakXL yaml to compute it offline.

Run again after installing or removing a weapon mod (after scan_modded_weapons.py), then deploy.
usage: python -I dev_tools\\make_weapon_balance.py [--print]
"""
import json
import os
import subprocess
import sys
import time

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
from ngo_paths import module  # noqa: E402
CET = os.path.join("bin", "x64", "plugins", "cyber_engine_tweaks", "mods")
WEAPONS = os.path.join(module("NGO - Enemy Arsenal"), CET, "EnemyArsenal", "weapons.json")      # input
OUT = os.path.join(module("NGO - Weapon Balance"), CET, "WeaponBalance", "balance.json")

CLASS = {
    "pistol": ["Unity", "Liberty", "Nue", "Lexington", "Silverhand", "Kenshin", "Omaha", "Yukimura", "Chao", "Kappa",
               "Grit", "Malorian"],
    "revolver": ["Overture", "Burya", "Nova", "Quasar", "Crusher_Revolver"],
    "smg": ["Saratoga", "Pulsar", "Shingen", "Senkoh", "Guillotine", "Dian", "Warden", "Buzzsaw"],
    "rifle": ["Copperhead", "Ajax", "Kyubi", "Masamune", "Umbra", "Sidewinder", "Hercules"],
    "shotgun": ["Igla", "Pozhar", "Crusher", "Carnage", "Tactician", "Zhuo", "Testera", "Satara"],
    "lmg": ["Defender", "Ma70", "MA70", "Hmg"],
    "precision": ["Ashura", "Sor22", "Achilles", "Kolac", "Rasetsu", "Palica"],
    "sniper": ["Nekomata", "Grad"],
}
FAMILY_CLASS = {f: c for c, fams in CLASS.items() for f in fams}
MARKSMAN_FROM = 3.0   # an AR / SMG made more than 3x its base per bullet is a marksman rifle (SR-25, SVCh)


def measure():
    """this process, with or without HARDCORE22 + Gunsensical (LF_NO_HC22) - one JSON line per weapon on stdout"""
    sys.path.insert(0, TOOLS)
    import tweak_model as M
    listed = json.load(open(WEAPONS, encoding="utf-8"))["weapons"]
    out = {}
    for w in listed:
        rec = w["record"]
        ref = M.base_of(rec)
        while ref and M.base_of(ref):
            ref = M.base_of(ref)
        s, _ = M.stats_of(rec)
        r, _ = M.stats_of(ref) if ref else ({}, [])
        out[rec] = {"ref": ref, "w": s, "r": r, "wd": M.dph(s), "rd": M.dph(r) if ref else 0.0}
    json.dump(out, sys.stdout)


def run(no_hc22):
    env = dict(os.environ)
    env.pop("LF_NO_HC22", None)
    if no_hc22:
        env["LF_NO_HC22"] = "1"
    res = subprocess.run([sys.executable, "-I", os.path.abspath(__file__), "--measure"], env=env,
                         capture_output=True, text=True, check=True)
    return json.loads(res.stdout)


def family(ref):
    # Items.Preset_Unity_Default -> Unity ; Items.Preset_Silverhand_3516 -> Silverhand
    name = (ref or "").split(".")[-1]
    if name.startswith("Preset_"):
        name = name[len("Preset_"):]
    return name.split("_")[0]


def main():
    author = run(True)
    now = run(False)
    rows = []
    for rec, a in author.items():
        n = now[rec]
        fam = family(a["ref"])
        cls = FAMILY_CLASS.get(fam, "other")
        character = a["wd"] / a["rd"] if a["rd"] > 0 else 1.0
        if cls in ("rifle", "smg") and character > MARKSMAN_FROM:
            cls = "marksman"
        rows.append({
            "record": rec, "ref": a["ref"], "class": cls, "family": fam,
            "character": round(character, 3),
            "cycle": round(a["w"]["CycleTimeBase"], 4),
            # for the log only: what the offline model expects in the game today
            "expect": {"ref_dph": round(n["rd"], 1), "dph": round(n["wd"], 1),
                       "cycle": round(n["w"]["CycleTimeBase"], 4), "ref_cycle": round(n["r"]["CycleTimeBase"], 4)},
        })
    rows.sort(key=lambda r: (r["class"], r["record"]))
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"made": time.strftime("%Y-%m-%d %H:%M"), "weapons": rows}, f, indent=1)
    print(f"{len(rows)} weapons -> {OUT}")
    if "--print" in sys.argv:
        for r in rows:
            e = r["expect"]
            print(f'{r["class"]:9} {r["record"][6:]:28} {r["family"]:11} char {r["character"]:5.2f} cyc {r["cycle"]:5.2f} | now {e["dph"]:6.1f} base {e["ref_dph"]:6.1f} cyc {e["cycle"]:5.2f}/{e["ref_cycle"]:4.2f}')


if __name__ == "__main__":
    if "--measure" in sys.argv:
        measure()
    else:
        main()
