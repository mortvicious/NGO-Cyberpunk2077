"""(2026-12-05 21:30) Much Better AI's melee capabilities on, main profile (the player: "build + charge jump, berserk").

  CapabilityChargeJump  false -> true   directs charge jumps for equipped enemies (Mantis Blades, Gorilla Arms)
  CapabilityBerserk     false -> true   grants and directs Berserk on eligible heavy melee enemies (HeavyMeleeT2 / T3)

Both are MBAI's own defaults (settingsManager.lua); this install had them off. Its capability doctrine stays on with
optical camo and tech charge as before. MBAI writes this file from its menu, so: refuses while the game runs. Backs the
file up into Documents\\CP2077_mod_backups first. The file is not a Vortex hard link (written in place anyway).
usage: python -I dev_tools\\mbai_melee_caps.py [--wait]   (--wait: wait for the game to close first)"""
import json
import os
import shutil
import subprocess
import sys
import time

GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
CFG = os.path.join(GAME, r"bin\x64\plugins\cyber_engine_tweaks\mods\MuchBetterAI\settings.json")
BACKUPS = r"C:\Users\user\Documents\CP2077_mod_backups"
WANT = {"CapabilityChargeJump": True, "CapabilityBerserk": True}


def running():
    out = subprocess.run(["tasklist", "/FI", "IMAGENAME eq Cyberpunk2077.exe"], capture_output=True, text=True).stdout
    return "Cyberpunk2077.exe" in out


if "--wait" in sys.argv:
    while running():
        time.sleep(2)
    time.sleep(3)
if running():
    sys.exit("the game is running: nothing written")
raw = open(CFG, encoding="utf-8").read()
data = json.loads(raw)
os.makedirs(BACKUPS, exist_ok=True)
bak = os.path.join(BACKUPS, "MuchBetterAI.settings." + time.strftime("%Y%m%d-%H%M%S") + ".json")
shutil.copy2(CFG, bak)
for k, v in WANT.items():
    assert k in data, k
    print(f"{k}: {data[k]} -> {v}")
    data[k] = v
# in place, the same compact form MBAI writes
with open(CFG, "w", encoding="utf-8", newline="") as f:
    f.write(json.dumps(data, separators=(",", ":")))
check = json.load(open(CFG, encoding="utf-8"))
print("written, backup " + bak + (" - verified" if all(check[k] == v for k, v in WANT.items()) else " - NOT VERIFIED"))
