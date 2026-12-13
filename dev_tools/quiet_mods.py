"""Switch off the notification sounds of Cyberbane and Stay Dead (Night City Nemesis) in Mod Settings' file.

Only these four values are touched, in <game>\\red4ext\\plugins\\mod_settings\\user.ini:
  [CyberbaneSettings]               phoneSound = false        (Message tone)
                                    apexArrivalSound = false  (Apex squad arrival horn)
  [NightCityNemesis.NcnSettings]    popupVolume = 0.000000    (Pop-up volume)
                                    arrivalVolume = 0.000000  (Arrival sound volume)
The file is rewritten in place after a copy is kept in Documents\\CP2077_mod_backups.

Mod Settings reads the file when the game starts and writes it whenever settings are accepted in the game's
menu. So: a change made here while the game runs takes effect at the next start, and is lost if a Mod
Settings option is changed in the game before then (run this again, or flip the switches in the menu).
usage: quiet_mods.py [--dry] [--undo]
"""
import datetime
import os
import re
import shutil
import subprocess
import sys

INI = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077\red4ext\plugins\mod_settings\user.ini"
BACKUPS = r"C:\Users\user\Documents\CP2077_mod_backups"
QUIET = {
    "CyberbaneSettings": {"phoneSound": "false", "apexArrivalSound": "false"},
    "NightCityNemesis.NcnSettings": {"popupVolume": "0.000000", "arrivalVolume": "0.000000"},
}
LOUD = {
    "CyberbaneSettings": {"phoneSound": "true", "apexArrivalSound": "true"},
    "NightCityNemesis.NcnSettings": {"popupVolume": "1.000000", "arrivalVolume": "1.000000"},
}
dry = "--dry" in sys.argv
want = LOUD if "--undo" in sys.argv else QUIET

with open(INI, "rb") as fh:
    raw = fh.read()
nl = b"\r\n" if b"\r\n" in raw else b"\n"
lines = raw.split(nl)
section, changed, seen = None, [], set()
for i, line in enumerate(lines):
    text = line.decode("utf-8", "replace")
    m = re.match(r"^\s*\[(.+?)\]\s*$", text)
    if m:
        section = m.group(1)
        continue
    keys = want.get(section)
    if not keys:
        continue
    m = re.match(r"^(\s*)([A-Za-z0-9_]+)(\s*=\s*)(.*?)(\s*)$", text)
    if not m or m.group(2) not in keys:
        continue
    key, old, new = m.group(2), m.group(4), keys[m.group(2)]
    seen.add((section, key))
    if old != new:
        lines[i] = (m.group(1) + key + m.group(3) + new + m.group(5)).encode("utf-8")
        changed.append("[%s] %s: %s -> %s" % (section, key, old, new))
    else:
        print("already   [%s] %s = %s" % (section, key, old))

missing = [(s, k) for s, ks in want.items() for k in ks if (s, k) not in seen]
for s, k in missing:
    print("NOT FOUND [%s] %s (the mod writes it when its settings are first accepted)" % (s, k))
for c in changed:
    print(("would set " if dry else "set       ") + c)

running = "Cyberpunk2077.exe" in subprocess.run(
    ["tasklist", "/FI", "IMAGENAME eq Cyberpunk2077.exe"], capture_output=True, text=True).stdout
if changed and not dry:
    os.makedirs(BACKUPS, exist_ok=True)
    keep = os.path.join(BACKUPS, "mod_settings user.ini " + datetime.datetime.now().strftime("%Y-%m-%d %H%M%S") + ".ini")
    shutil.copy2(INI, keep)
    data = nl.join(lines)
    with open(INI, "r+b") as fh:
        fh.seek(0)
        fh.write(data)
        fh.truncate()
    print("written   %s (%d bytes; copy of the old file: %s)" % (INI, len(data), keep))
if running:
    print("the game is running: this takes effect at its next start, and only if no Mod Settings option is "
          "changed in the game before then")
