r"""Copy the player's current mod settings and mod list into NGO release\author setup (2026-12-13).

Reads only (game folder, the game's user settings); writes only into NGO release\author setup\ (rebuilt each run):
  configs\<game-relative path>   every mod settings file found by the rules below, copied as it is
  configs\UserSettings.json      the game's own settings (difficulty and the rest)
  MOD LIST.md                    the mods Vortex has deployed (= enabled in the deployed profile), with Nexus links
  CONFIG FILES.md                which files were copied, and which were skipped and why

Left out on purpose: logs, generated data (lists made from this install, "original" snapshots), backups
("before-..."), defaults / cache / card files of Redscript Config Framework, translations, other authors' HUD Painter
presets, save-like data (ChromePit save, Preem Cyberdeck's generated darknet), and the dropped Combat Evolved branch's
settings. Run while the game is closed or open (it only reads): python -I dev_tools\collect_author_setup.py
"""
import datetime
import fnmatch
import json
import os
import re
import shutil

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOLS)
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
OUT = os.path.join(ROOT, "NGO release", "author setup")
USER_SETTINGS = os.path.join(os.environ.get("LOCALAPPDATA", ""), "CD Projekt Red", "Cyberpunk 2077", "UserSettings.json")
CET = "bin/x64/plugins/cyber_engine_tweaks/mods/"
NEXUS = "https://www.nexusmods.com/cyberpunk2077/mods/"

# (folder under the game, file patterns, how deep)
TAKE = [
    (CET, ["config.json", "config_new.json", "settings.json", "settings-v2.json", "preferences.json", "userconfig.json",
           "userConfig.json", "Settings.json", "preset.json", "presets.json", "UltraPlusConfig.ini", "*.ini"], 4),
    ("r6/storages/", ["*.json"], 3),
    ("red4ext/plugins/", ["*.ini"], 2),
]
SKIP = [  # (pattern on the game-relative path, reason)
    ("*/localization/*", "translation"),
    ("*/UltraPlus/config/debug.ini", "debug switches of Ultra Plus"),
    ("*.before*", "backup"), ("*before-*", "backup"),
    ("*_original.json", "snapshot of values before a change"),
    ("*/EnemyArsenal/copies.json", "generated from this install"), ("*/EnemyArsenal/weapons.json", "generated from this install"),
    ("*/WeaponBalance/balance.json", "generated from this install"),
    ("*/EnemyTactics/config_ce_profile.json", "Combat Evolved branch (dropped)"),
    ("*/RedscriptConfigFramework/CombatEvolved*", "Combat Evolved branch (dropped)"),
    ("*/RedscriptConfigFramework/DigitalVixenCore*", "Combat Evolved branch (dropped)"),
    ("*.defaults.json", "defaults"), ("*.cached.json", "cache"), ("*.card.json", "menu card"),
    ("*/HUDPainter/DEFAULT.json", "HUD Painter's own preset"), ("*/HUDPainter/Yet Another Recolor.json", "another author's preset"),
    ("*/ChromePit/*", "save data"), ("*/PreemCyberdeck/seed.json", "generated data"),
    ("*/PreemCyberdeck/darknet.json", "generated data"), ("*/PreemCyberdeck/fixer.json", "generated data"),
    ("*/CyberGhost/shop/*", "mod content"), ("*/nativeInteractions/*", "mod content"), ("*/Shift/resources/*", "mod presets"),
    ("*/FenixMantisBlade/desc.json", "mod content"), ("*/WeatherSwitcher/Resources/*", "mod content"),
    ("*/NoShootingDelay/buffer.json", "runtime data"), ("*/AudioXL/sounds/*", "sound lists"),
    ("*/legacy_migration_v1.json", "migration marker"), ("*/Data/*", None),   # None: decided by KEEP_DATA below
]
KEEP_DATA = ["*/Enemies of NC/Data/config_new.json", "*/data/settings.json"]


def rel(p):
    return os.path.relpath(p, GAME).replace("\\", "/")


def skip_reason(r):
    if any(fnmatch.fnmatch(r, k) for k in KEEP_DATA):
        return None
    for pat, why in SKIP:
        if fnmatch.fnmatch(r, pat):
            return why or "mod data"
    return None


def collect():
    taken, skipped = [], []
    for base, pats, depth in TAKE:
        top = os.path.join(GAME, base)
        for dp, dirs, fs in os.walk(top):
            if rel(dp).count("/") - base.rstrip("/").count("/") >= depth:
                dirs[:] = []
            for f in fs:
                if not any(fnmatch.fnmatch(f, p) for p in pats):
                    continue
                full = os.path.join(dp, f)
                r = rel(full)
                if os.path.getsize(full) > 1_000_000:
                    skipped.append((r, "over 1 MB"))
                    continue
                why = skip_reason(r)
                (skipped.append((r, why)) if why else taken.append(r))
    return sorted(set(taken)), sorted(set(skipped))


NEW = re.compile(r"^(.*?) (\d{2,6}) (\S+) (\d{4}-\d\d-\d\dT\d\d-\d\dZ) \w+$")
OLD = re.compile(r"^(.*?)-(\d{2,6})-(.+)-(\d{10})$")


def parse(src):
    m = NEW.match(src)
    if m:
        return m.group(1).strip(), m.group(2), m.group(3)
    m = OLD.match(src)
    if m:
        return m.group(1).strip(), m.group(2), m.group(3).replace("-", ".")
    return src, "", ""


def mod_list():
    d = json.load(open(os.path.join(GAME, "vortex.deployment.json"), encoding="utf-8"))
    count = {}
    for f in d["files"]:
        count[f["source"]] = count.get(f["source"], 0) + 1
    when = datetime.datetime.fromtimestamp(d["deploymentTime"] / 1000).strftime("%Y-%m-%d %H:%M")
    rows = []
    for src, n in count.items():
        name, mid, ver = parse(src)
        rows.append((name.lower(), name, mid, ver, n, src))
    rows.sort()
    lines = ["# Author's mod list", "",
             "The mods Vortex had deployed into the game on %s (= enabled in the deployed profile): %d mods. "
             "Made by `dev_tools\\collect_author_setup.py` from the game's `vortex.deployment.json`. "
             "Names and versions are Vortex's; a mod without a Nexus ID is a local one (NGO's own, or installed by hand)."
             % (when, len(rows)), "",
             "| # | Mod | Nexus | Version | Files |", "|---|---|---|---|---|"]
    for i, (_, name, mid, ver, n, src) in enumerate(rows, 1):
        link = "[%s](%s%s)" % (mid, NEXUS, mid) if mid else "-"
        lines.append("| %d | %s | %s | %s | %d |" % (i, name.replace("|", "/"), link, ver or "-", n))
    return "\n".join(lines) + "\n", len(rows)


def main():
    out = os.path.abspath(OUT)
    assert out.startswith(os.path.join(os.path.abspath(ROOT), "NGO release") + os.sep), out
    if os.path.isdir(out):
        shutil.rmtree(out)
    os.makedirs(os.path.join(out, "configs"))
    taken, skipped = collect()
    for r in taken:
        dst = os.path.join(out, "configs", r.replace("/", os.sep))
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy2(os.path.join(GAME, r.replace("/", os.sep)), dst)
    have_us = os.path.isfile(USER_SETTINGS)
    if have_us:
        shutil.copy2(USER_SETTINGS, os.path.join(out, "configs", "UserSettings.json"))
    text, n_mods = mod_list()
    with open(os.path.join(out, "MOD LIST.md"), "w", encoding="utf-8") as fh:
        fh.write(text)
    lines = ["# Config files copied", "", "Copied as they are from the game folder on %s. Paths are relative to the game folder."
             % datetime.datetime.now().strftime("%Y-%m-%d %H:%M"), ""]
    lines += ["- `%s`" % r for r in taken]
    if have_us:
        lines.append("- `UserSettings.json` (the game's own settings, from %%LOCALAPPDATA%%\\CD Projekt Red\\Cyberpunk 2077)")
    lines += ["", "## Skipped", ""] + ["- `%s` - %s" % (r, why) for r, why in skipped]
    with open(os.path.join(out, "CONFIG FILES.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    print("author setup: %d config files (+ UserSettings.json: %s), %d skipped, %d mods in the list -> %s"
          % (len(taken), "yes" if have_us else "not found", len(skipped), n_mods, out))


if __name__ == "__main__":
    main()
