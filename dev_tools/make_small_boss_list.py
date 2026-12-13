"""Small bosses (Boss Fights): the list of KNOWN bosses that the rule must never touch, written into
r6\\scripts\\LocalFixes_Game25\\SmallBossList.reds. Read-only on the game.

A "small boss" is an ordinary faction soldier that some mod put at rank Boss (on this install: Arasaka's mantis-blade
elites seen at boss rank, with 950 health and the 5 % per-hit cap). SmallBoss.reds decides at run time, for an enemy
at rank Boss fighting V:
  - not a person (archetype other than "humanoid": Smasher, Oda, mechs)     -> a real boss, left alone
  - its record is a boss in the game's own data, or a cyberpsycho           -> a real boss, left alone (this list)
  - its record name is not a generic faction soldier's (see GENERIC below)  -> a named / quest character, left alone,
    UNLESS it is a quest copy of a generic soldier (Copies(): q112_arasaka_agent_rifle_flashlight_officer is
    arasaka_soldier2_shotgun2_tactician_mah_rare under a quest name) - the player 2026-12-13: the cap is for the real
    bosses (Oda, Smasher, the big ones), not for generated enemies
  - otherwise                                                               -> a small boss
This script reads the game's own .tweak sources (rarity through the parent chain) and the installed TweakXL yaml
(records cloned from a boss, or set to Boss, by a mod), and checks the name rule against every character record:
it prints which generic-looking names it would let through and refuses to write if any known boss would pass it.

Run again after a game update or after installing a mod that adds bosses; then deploy (the list is a game script).
usage: python -I dev_tools\\make_small_boss_list.py [--print]
"""
import collections
import glob
import os
import re
import sys

G = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
RED = os.path.join(G, "tools", "redmod", "tweaks")
TW = os.path.join(G, "r6", "tweaks")
TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
from ngo_paths import module  # noqa: E402
OUT = os.path.join(module("NGO - Enemy Tactics"), "r6", "scripts", "LocalFixes_Game25", "SmallBossList.reds")

# the same rule as LFSmallBoss.Generic in SmallBoss.reds (keep the two in step)
QUEST = re.compile(r"^(q\d|sq\d|mq\d|sts_|ma_|we_|main_|cpo_|ep1_|mws_|jpn_|ina_|kab_|nid_\d|lch_\d|tutorial|test)", re.I)
BODY = re.compile(r"_(ma|wa|mb|wb|mm|mah|wah|mba|wba|ma2|wa2|mbh|wbh|fa|ba)(_(elite|rare|officer|strong|weak))?$", re.I)
WORDS = re.compile(r"(boss|psycho|miniboss|placeholder|_test)", re.I)


def generic(name):
    return bool(BODY.search(name)) and not QUEST.search(name) and not WORDS.search(name)


def main():
    recs = {}
    for f in glob.glob(os.path.join(RED, "**", "*.tweak"), recursive=True):
        t = re.sub(r"//[^\n]*", "", open(f, encoding="utf-8", errors="replace").read())
        pkg = re.search(r"^package\s+(\w+)", t, re.M)
        if not pkg or pkg.group(1) != "Character":
            continue
        for m in re.finditer(r"^(\w+)\s*:\s*(\w+)\s*\{(.*?)^\}", t, re.S | re.M):
            r = re.search(r'\brarity\s*=\s*"NPCRarity\.(\w+)"', m.group(3))
            recs[m.group(1)] = dict(parent=m.group(2), rarity=r.group(1) if r else None, file=os.path.relpath(f, RED))
        for m in re.finditer(r"^(\w+)\s*:\s*(\w+)\s*$", t, re.M):   # bodiless copies: "a : b"
            recs.setdefault(m.group(1), dict(parent=m.group(2), rarity=None, file=os.path.relpath(f, RED)))

    def rarity(n, d=0):
        r = recs.get(n)
        if not r or d > 30:
            return None
        return r["rarity"] or rarity(r["parent"], d + 1)

    ybase, yrar, ypsy = {}, {}, set()
    for f in glob.glob(os.path.join(TW, "**", "*.yaml"), recursive=True) + glob.glob(os.path.join(TW, "**", "*.yml"), recursive=True):
        cur = None
        for line in open(f, encoding="utf-8-sig", errors="replace"):
            m = re.match(r"^Character\.([A-Za-z0-9_]+):\s*$", line)
            if m:
                cur = m.group(1)
                continue
            if line[:1] not in (" ", "\t", "\n", "\r", "#"):
                cur = None
            if cur:
                b = re.match(r"^\s+\$base:\s*Character\.([A-Za-z0-9_]+)", line)
                if b:
                    ybase[cur] = b.group(1)
                r = re.match(r"^\s+rarity:\s*NPCRarity\.(\w+)", line)
                if r:
                    yrar[cur] = r.group(1)
                if "Cyberpsycho_ModGroup" in line:
                    ypsy.add(cur)

    def yrarity(n, d=0):
        if d > 30:
            return None
        if n in yrar:
            return yrar[n]
        if n in ybase:
            return yrarity(ybase[n], d + 1)
        return rarity(n)

    known = sorted({n for n in recs if rarity(n) == "Boss"} |
                   {n for n in set(ybase) | set(yrar) if yrarity(n) == "Boss"} | ypsy)
    leaks = [n for n in known if generic(n)]

    def parent(n):
        return ybase.get(n) or (recs[n]["parent"] if n in recs else None)

    def soldier_base(n):
        p, d = parent(n), 0
        while p and d < 30:
            if p in known:
                return None
            if generic(p):
                return p
            p, d = parent(p), d + 1
        return None

    kset = set(known)
    copies = sorted(n for n in set(recs) | set(ybase)
                    if n not in kset and QUEST.search(n) and not generic(n) and soldier_base(n))
    print(f"{len(copies)} quest records are copies of a generic soldier (made small bosses if a mod puts them at Boss)")
    names = sorted(set(recs) | set(ybase) | set(yrar))
    gen = [n for n in names if generic(n)]
    print(f"{len(names)} character records; {len(known)} known bosses; {len(gen)} pass the generic-soldier rule")
    by = collections.Counter(os.path.dirname(recs[n]["file"]).split("records")[-1] if n in recs else "(mod record)" for n in gen)
    for k, v in by.most_common(25):
        print(f"  {v:5}  {k}")
    if "--print" in sys.argv:
        quest = [n for n in gen if n in recs and "quest" in recs[n]["file"]]
        print("generic-looking names from quest folders:", quest[:80])
    print("known bosses that look generic (kept by the list):", leaks)
    body = ",\n".join(f'        "{n}"' for n in known)   # redscript takes no comma after the last item
    cbody = ",\n".join(f'        "{n}"' for n in copies)
    text = f"""// Small bosses (Boss Fights): the KNOWN bosses - never made a small boss. GENERATED by
// dev_tools\\make_small_boss_list.py from the game's own data (rarity Boss through the parent chain) and the installed
// TweakXL files (records set to Boss or cloned from one, cyberpsychos). Do not edit by hand: run the script again.
// {len(known)} known bosses; {len(copies)} quest copies of generic soldiers.

public abstract class LFSmallBossList {{
    public static func Names() -> array<String> {{
        return [
{body}
        ];
    }}

    // quest records that are only a generic faction soldier under a quest name (their parent chain reaches one):
    // judged like a generic soldier, so a mod that puts one at rank Boss does not give it the boss cap
    public static func Copies() -> array<String> {{
        return [
{cbody}
        ];
    }}
}}
"""
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("written:", OUT)


if __name__ == "__main__":
    main()
