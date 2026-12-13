# NGO - Weapon Balance 0.5.0

![version](https://img.shields.io/badge/version-0.5.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Stack a few weapon mods on top of an overhaul and the new guns quietly get weak. The game makes a bullet's damage
from the gun's damage per second and its rhythm. Most gun mods make their gun faster by taking time off the vanilla
gun's time between shots. When another mod (HARDCORE22, for one) has already cut that same time, the two stack to zero
or below, the game's floor takes over - and each bullet now hits for about half of what the gun it is built on does.
Weapon Balance measures every modded gun against its vanilla base, as that base stands in your install, and brings it
back in line. It also fixes three HARDCORE22 changes that misfire on game 2.5.

---

## What it does

### Modded guns balanced against their base gun

Once per game session, 1 s after the first frame, and again whenever a setting changes:

1. It reads its gun list (`balance.json`): for each modded gun, the vanilla gun it is built on, its class, the
   author's own time between shots, and the author's "character" - how much harder or softer per bullet the author
   made it than its base (both measured without HARDCORE22).
2. It measures the gun and its base gun **live**, from their stats as every mod left them.
3. **Fire rate:** when the gun now fires faster than both its author and its base gun meant, its time between shots
   goes back to the faster of the two, never below 0.05 s.
4. **Damage per bullet:** at least the base gun's x the author's character, held to a band of 0.90-1.35x of the base
   gun, x the class slider. It only raises guns, unless *Trim the strongest* is on. Marksman, precision and sniper
   rifles keep their own damage (only their class slider applies).

It adds two stat modifiers of its own to each modded gun (one on damage per second, one on the time between shots)
and only ever changes their values; off means x1.0 and +0. Enemy Arsenal's plain copies of the same guns get them
too, so a gun V picks up from an enemy is balanced the same. What an enemy deals with a gun comes from separate enemy
data and is not touched.

**A gun takes new numbers when it is made: load a save after a change.**

The shipped list covers 62 guns of the author's weapon mods (33 pistols, 8 SMGs, 7 assault rifles, 4 shotguns, 3
precision, 3 sniper, 2 marksman, 2 revolvers). A gun you do not have is skipped.

### HARDCORE22 fixes

Three of HARDCORE22's writes hit the wrong thing on game 2.5. Each fix swaps a record of this mod in for HARDCORE22's,
**only where HARDCORE22's write is there** - without HARDCORE22 nothing happens. Off puts HARDCORE22's back.

- **Androids keep their dash.** HARDCORE22's +450 health for androids overwrote their dash ability. On: both, the dash
  and the +450.
- **EMP grenade deals electric damage.** HARDCORE22 turned the EMP's 55 electric into 100 physical, so its bonus
  against machines multiplied nothing. On: 100 electric.
- **SMG gore as HARDCORE22 meant.** HARDCORE22 meant SMGs to dismember as little as pistols (x0.05) but misspelled the
  entry, so the game ignored it. On: x0.05.

Not fixable from here: HARDCORE22's missing cyberpsycho boss level curve (inside its archive).

---

## Requirements

| Mod | Why | Link |
|---|---|---|
| Cyber Engine Tweaks 1.38.1 or newer | this is a CET mod | [Nexus 107](https://www.nexusmods.com/cyberpunk2077/mods/107) |
| TweakXL | its records in `weapon_balance.yaml` | [Nexus 4197](https://www.nexusmods.com/cyberpunk2077/mods/4197) |
| Native Settings UI | the menu (without it, edit `config.json`) | [Nexus 3518](https://www.nexusmods.com/cyberpunk2077/mods/3518) |
| Weapon mods | the guns it balances | - |

Works with, not required: **HARDCORE22** ([Nexus 12569](https://www.nexusmods.com/cyberpunk2077/mods/12569)) - the
fixes and the stacking it corrects; **NGO - Enemy Arsenal** ([this repo](../enemy-arsenal/README.md)) - its copies
carry the same balance. Does not need *NGO - Enemy Tactics*.

## Install with Vortex

1. With the game closed: Vortex -> Mods -> *Install From File* -> this zip (top level `bin` and `r6`). Until a release
   exists, make the zip from the contents of `mods/NGO - Weapon Balance/`.
2. No file of another mod is replaced, so no load-order rule is needed. It applies 1 s after the first frame, after
   every mod and before Enemy Arsenal makes its copies (3 s).
3. Load a save, then read `balance_log.txt`.

## Settings

*Settings -> Mods -> Weapon Balance*, saved in `WeaponBalance/config.json`. Load a save after a change.

| Where | Settings |
|---|---|
| Modded guns | Balance the modded guns, put the fire rate back, HARDCORE22 fixes, **Show advanced settings** |
| Advanced - Fire-rate floor and damage band | Fastest time between shots (0.05 s), band weakest (0.90), band strongest (1.35), trim the strongest (off) |
| Advanced - Damage by kind of gun | Pistols, revolvers, SMGs, assault rifles, shotguns, marksman, precision, sniper and .50 rifles (each x0.5-2.0) |
| Advanced - HARDCORE22 fixes one by one | Androids keep their dash, EMP electric, SMG gore |
| Debug | Write `balance_log.txt` |
| Archived | Machine guns, anything else - the shipped list has no gun of these kinds, so today they change nothing |

## Compatibility and known conflicts

- **HARDCORE22 v2:** expected and corrected for. Its fixes act only where its writes are found.
- **Gunsensical:** its yaml is left out of the "vanilla base" when the list is generated, like HARDCORE22, so the base
  is what the weapon authors saw. In the game the live base (with Gunsensical) is measured.
- **Other weapon-stat mods:** the live measurement follows whatever they set on the base gun.

## Limits and what is unproven in play

- **The list is from the author's install.** `balance.json` was generated offline (`dev_tools/make_weapon_balance.py`
  with `dev_tools/tweak_model.py`, after `dev_tools/scan_modded_weapons.py`). Without a matching list, only the
  HARDCORE22 fixes apply to your guns. Rerun the tools after adding or removing a weapon mod. A generic in-game list is
  not built yet.
- **Seen in play:** on the author's install, 61 of 62 guns set (44 hit harder per bullet, 29 fire rates put back).
- **Not proven:** that the new values reach guns already made before a load; that CET gives every inline record's
  name; the armour factor used in the model (inferred); shotgun pellet maths; how the guns feel.
- The log is on by default; it will be off by default before release.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\WeaponBalance\balance_log.txt` - one line per gun: damage per bullet
  before -> after against its base, and the summary.
- `bin\x64\plugins\cyber_engine_tweaks\mods\WeaponBalance\WeaponBalance.log` - CET's log for this mod.
- `bin\x64\plugins\cyber_engine_tweaks\mods\WeaponBalance\config.json`.

## Credits and permissions

All code here is NGO's own. `balance.json` lists **record names** of guns that other weapon mods add, with numbers
measured from their TweakXL files; none of their files is included. The three HARDCORE22 fixes correct writes of
**HARDCORE22** by its author and act only where HARDCORE22 is installed.

## Source layout

Everything lives in `mods/NGO - Weapon Balance/`.

| File | What it does |
|---|---|
| `bin/x64/plugins/cyber_engine_tweaks/mods/WeaponBalance/init.lua` | The menu, the live measurement, the two modifiers per gun, the HARDCORE22 swaps (TweakDB writes outside `pcall`), `balance_log.txt` |
| `.../WeaponBalance/balance.json` | Per gun: base gun, class, author's time between shots and character - generated |
| `.../WeaponBalance/NGO - credits.txt` | Credits shipped in the zip |
| `r6/tweaks/LocalFixes/weapon_balance.yaml` | The two modifier bases each gun gets a copy of, and the three HARDCORE22 replacement records |

Generators: `dev_tools/scan_modded_weapons.py`, `dev_tools/make_weapon_balance.py`, `dev_tools/tweak_model.py`.
Offline test: `dev_tools/test_weapon_balance.lua`.
