# NGO - fix for Give Em Guns 1.0.0

![version](https://img.shields.io/badge/version-1.0.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Give 'Em Guns lets enemies carry the guns your weapon mods add. On Cyber Engine Tweaks 1.38.1 it hands out nothing:
the start-up step that makes enemy-ready copies of each modded weapon runs inside a `pcall`, and CET 1.38.1 silently
drops every TweakDB write made inside one. The log fills with "Failed to clone ..." for every weapon. This fix is a
copy of Give 'Em Guns' loader with that one step called directly. Nothing else differs.

---

## What it does

In Give 'Em Guns' `init.lua`, every start-up step runs inside the mod's `cal()` helper, which is a `pcall`.
`Pools.initialize()` is the one step that writes to TweakDB: it clones each modded weapon into a version an enemy may
carry. The fix calls `Pools.initialize()` outside `cal()`. Every other line is exactly as Charred Dusk wrote it.

Result: the clones are made, and Give 'Em Guns fills its gun lists as intended.

---

## Requirements

| Mod | Why | Link |
|---|---|---|
| **Give 'Em Guns** | the mod this fixes - install it first | [Nexus 22200](https://www.nexusmods.com/cyberpunk2077/mods/22200) |
| Cyber Engine Tweaks 1.38.1 | the CET version with the `pcall` problem | [Nexus 107](https://www.nexusmods.com/cyberpunk2077/mods/107) |

Give 'Em Guns' own requirements apply. Made against Give 'Em Guns 2.0.0.

## Install with Vortex

1. Install **Give 'Em Guns** and deploy.
2. With the game closed: Vortex -> Mods -> *Install From File* -> this zip (top level `bin`). Until a release exists,
   make the zip from the contents of `mods/NGO - fix for Give Em Guns/`.
3. Vortex reports a file conflict on `GiveEmGuns\init.lua`. Set the rule **"NGO - fix for Give Em Guns loads after
   Give Em Guns"**, then deploy.
4. Start the game. `GiveEmGuns.log` should no longer list "Failed to clone" lines.

To undo: remove the fix in Vortex; Vortex puts the original `init.lua` back.

## Settings

None of its own. Give 'Em Guns' menu works as before.

## Compatibility and known conflicts

- **Enemies of Night City:** Give 'Em Guns keys its gun lists to vanilla loadout records, and Enemies of Night City
  points most enemies at loadouts of its own. So even with this fix, Give 'Em Guns reaches few of Enemies of Night
  City's enemies. *NGO - Enemy Arsenal* covers those from the other side; both can run together.
- **Night City Nemesis** wraps the same equipment function; its wrap is the outer one, so its signature weapons still
  run.
- **A Give 'Em Guns update** that changes its `init.lua` is overridden by this file. Remake the fix after any update
  (`dev_tools/make_giveemguns_fix.py` rebuilds it from the mod's own file).

## Limits and what is unproven in play

- Seen: after the fix, Give 'Em Guns' log shows no "Failed to clone" lines at game start.
- Not proven in play: how often enemies of a given setup draw Give 'Em Guns' weapons - that depends on Give 'Em Guns'
  own settings and on which loadouts your enemies use.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\GiveEmGuns\GiveEmGuns.log` - Give 'Em Guns' own log ("Initialized!",
  and any "Failed to clone" lines).

## Credits and permissions

- **Original work:** *Give 'Em Guns* by **Charred Dusk** - https://www.nexusmods.com/cyberpunk2077/mods/22200.
- **Permission:** the author's file says it is provided as is and free to use, with no attribution needed. It is
  credited anyway.
- **What changed:** one line moved - `Pools.initialize()` is called directly instead of inside `cal()` - plus a
  comment block at the top and next to the call explaining why. No other file of Give 'Em Guns is included or changed.
- The package also carries an MIT licence file for psiberx's `Cron.lua` (cp2077-cet-kit). TODO: the shipped
  `init.lua` does not appear to contain `Cron.lua` code; confirm, and drop the licence file or point it at the right
  file.

## Source layout

| File | What it does |
|---|---|
| `mods/NGO - fix for Give Em Guns/bin/x64/plugins/cyber_engine_tweaks/mods/GiveEmGuns/init.lua` | Give 'Em Guns' loader with the one change |
| `.../GiveEmGuns/NGO - credits.txt` | Credits shipped in the zip |
| `.../GiveEmGuns/LICENSE - psiberx (MIT).txt` | MIT licence text (see the TODO above) |

Generator: `dev_tools/make_giveemguns_fix.py`.
