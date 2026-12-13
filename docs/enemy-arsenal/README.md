# NGO - Enemy Arsenal 0.6.0

![version](https://img.shields.io/badge/version-0.6.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Weapon mods add guns for V. Enemies never see them: an enemy draws its weapon from the loadout its character record
points at, and those loadouts list only vanilla weapons. Enemy Arsenal puts the modded guns into the loadouts enemies
really use - including the ones Enemies of Night City builds itself - so the street carries the same new guns you do.
It also fixes a quieter problem: enemies that other mods add as copies of a game enemy fought with the game's
original kit, because Enemies of Night City never reached them.

---

## What it does

### Modded weapons in enemy hands

Once per game session, 3 s after the first frame (every other mod has written by then), and again whenever a setting
changes:

1. It reads its weapon list (`weapons.json`) and asks the game for each weapon's type. A weapon whose mod is not
   installed, or that is not a gun, is skipped.
2. It makes a **plain copy** of each weapon: same stats and look, but the iconic tag, iconic modifier and iconic
   quality are dropped, so an enemy never drops an iconic. Quality rolls like any other drop.
3. It walks the character records, reads each loadout **as it stands after every mod** (so Enemies of Night City's own
   loadouts are found), and appends its own entries to every loadout pool whose weapons are of the same kind. The
   entries keep the pool's own slot and draw conditions (a sniper pool keeps the sniper conditions).
4. The weight is computed so modded weapons take the share you set (25 % by default: about one enemy in four), with 2
   different modded weapons per kind of enemy. The choice per enemy type stays the same from session to session.

It never removes or replaces anything of the game's or another mod's. Its entries are additions named `LFArsenal.*`,
so switching off takes them back out at once.

**Left alone:** anything that is not a human (every boss with its own fight - Oda, Smasher, Sasquatch - and all
drones, mechs and turrets), MaxTac (own switch, off), dual-wield pools, and loadouts that hold one fixed weapon. Gang
leaders and quest officers that Enemies of Night City promotes to boss rank stay human and do get modded guns.

**Weapon kinds:** rifles / SMGs / shotguns / machine guns, precision and sniper rifles, handguns and revolvers are on.
Blades and blunt weapons are off by default: enemy melee animations are made for a few vanilla weapons, so a modded
blade can look wrong.

The shipped `weapons.json` lists 62 guns found in the TweakXL files of the author's weapon mods. A gun you do not
have installed is simply not used. Your own weapon mods are not picked up unless they are in the list (see Limits).

### Copied enemies follow their original

Reinforcements (both parts), Law Enforcement Overhaul and Cyber Enemies add enemies as TweakXL copies of a game
enemy. TweakXL makes those copies when the game loads, before CET mods run - so what Enemies of Night City then writes
on the game enemy (tier, brain, abilities, loadouts) never reaches the copy. 585 street enemies fought with the game's
own kit.

With this on, each copy takes these fields from its original: archetype, rarity, abilities, primary and secondary
equipment, equipment items, stat modifiers and stat modifier groups. Fields the copying mod sets itself stay as that
mod made them; tags are merged. It runs before the weapons pass, so copies share the loadouts it fills. Off puts the
values back.

The list is `copies.json` (585 copies), made from the enemy mods of the author's install.

---

## Requirements

| Mod | Why | Link |
|---|---|---|
| Cyber Engine Tweaks 1.38.1 or newer | this is a CET mod | [Nexus 107](https://www.nexusmods.com/cyberpunk2077/mods/107) |
| TweakXL | its base records in `arsenal.yaml` | [Nexus 4197](https://www.nexusmods.com/cyberpunk2077/mods/4197) |
| Native Settings UI | the menu (without it, edit `config.json`) | [Nexus 3518](https://www.nexusmods.com/cyberpunk2077/mods/3518) |
| Weapon mods | the guns it hands out (TweakXL weapon mods based on a vanilla gun) | - |

Does not need *NGO - Enemy Tactics*. Works best with:

| Mod | Why | Link |
|---|---|---|
| Enemies of Night City | its loadouts and tiers are the ones filled | [Nexus 8467](https://www.nexusmods.com/cyberpunk2077/mods/8467) |
| NGO - Weapon Balance | its balance goes onto Enemy Arsenal's copies too, so a gun V picks up from an enemy is balanced the same | [this repo](../weapon-balance/README.md) |
| Reinforcements, Law Enforcement Overhaul, Cyber Enemies | the copied enemies | [21532](https://www.nexusmods.com/cyberpunk2077/mods/21532), [24243](https://www.nexusmods.com/cyberpunk2077/mods/24243), [10135](https://www.nexusmods.com/cyberpunk2077/mods/10135), [30585](https://www.nexusmods.com/cyberpunk2077/mods/30585) |

## Install with Vortex

1. With the game closed: Vortex -> Mods -> *Install From File* -> this zip (top level `bin` and `r6`). Until a release
   exists, make the zip from the contents of `mods/NGO - Enemy Arsenal/`.
2. No file of another mod is replaced, so no load-order rule is needed. It waits 3 s after the first frame, so every
   mod has written first.
3. Read `arsenal_log.txt` after the first load: how many loadouts now carry modded weapons.

## Settings

*Settings -> Mods -> Enemy Arsenal*, saved in `EnemyArsenal/config.json`. New values apply to enemies spawned after
the change.

| Where | Settings |
|---|---|
| Modded weapons in enemy hands | Enemies use the weapon mods, modded weapon share (%), **Show advanced settings** |
| Compatibility | Copied enemies follow their original |
| Advanced - Weapon kinds, MaxTac | Weapons per loadout, rifles / SMGs / shotguns, precision and sniper rifles, handguns and revolvers, blades and blunt weapons, MaxTac |
| Debug | Write `arsenal_log.txt` |

`exclude.txt` in the mod's folder (one weapon record per line) keeps a weapon out of enemy hands.

## Compatibility and known conflicts

- **Give 'Em Guns** does the same job from the other side: it keys its gun lists to vanilla loadouts, which most
  Enemies of Night City enemies no longer use. Both can run together. If you use Give 'Em Guns on CET 1.38.1, also
  install *NGO - fix for Give Em Guns*, or it hands out nothing.
- **Night City Nemesis** wraps the same equipment function as Give 'Em Guns; its signature weapons still run.
- **More Low Level Weapons** edits only vanilla enemy pools, which Enemies of Night City's enemies never read; no
  conflict.
- No record a weapon mod writes was found touched by Enemies of Night City, Combat Revolution, Cyber Enemies, Much
  Better AI, Immersive Shooting AI or NGO (checked on the author's install).

## Limits and what is unproven in play

- **The lists are from the author's install.** `weapons.json` (62 guns) and `copies.json` (585 copies) were generated
  by `dev_tools/scan_modded_weapons.py` and `dev_tools/make_enemy_copies.py` over the author's mods. A weapon mod or
  enemy mod you have that is not in them is not picked up. Rerun the tools against your own install after adding or
  removing such a mod. A generic in-game scan is not built yet.
- **Seen in play:** after the item-type fix of 2026-12-04, 864 loadouts carried modded weapons.
- **Not proven:** whether a modded gun in enemy hands always looks and sounds right; whether the 25 % share feels right;
  the copied-enemy pass (built 2026-12-06) in play.
- The log is on by default; it will be off by default before release.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\EnemyArsenal\arsenal_log.txt` - what was found, touched and skipped, with
  timing (a hitch 3 s after a load would show here).
- `bin\x64\plugins\cyber_engine_tweaks\mods\EnemyArsenal\EnemyArsenal.log` - CET's log for this mod.
- `bin\x64\plugins\cyber_engine_tweaks\mods\EnemyArsenal\config.json` and `exclude.txt`.

## Credits and permissions

All code here is NGO's own. `weapons.json` and `copies.json` list **record names** of weapons and enemies that other
mods add (read from their TweakXL files); none of their files is included. Enemy mods named: Reinforcements System and
Reinforcements Gang Vs Gang, Law Enforcement Overhaul, Cyber Enemies - credit to their authors for the enemies.

## Source layout

Everything lives in `mods/NGO - Enemy Arsenal/`.

| File | What it does |
|---|---|
| `bin/x64/plugins/cyber_engine_tweaks/mods/EnemyArsenal/init.lua` | The menu, the copied-enemy pass, the weapons pass (TweakDB writes outside `pcall`, from `onUpdate`), `arsenal_log.txt` |
| `.../EnemyArsenal/weapons.json` | The weapon list (record names) - generated |
| `.../EnemyArsenal/copies.json` | Copied enemies and their originals, with the fields the copying mod sets itself - generated |
| `.../EnemyArsenal/NGO - credits.txt` | Credits shipped in the zip |
| `r6/tweaks/LocalFixes/arsenal.yaml` | Four equipment bases (rifle, sniper, melee, sidearm slot and draw conditions) and the pool-entry base its entries are cloned from |

Generators: `dev_tools/scan_modded_weapons.py`, `dev_tools/make_enemy_copies.py`. Offline test:
`dev_tools/test_enemy_arsenal.lua`.
