# NGO - fix for Enemies of Night City 1.0.0

![version](https://img.shields.io/badge/version-1.0.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Enemies of Night City was built for game 2.12-2.2x. On game 2.5 with Cyber Engine Tweaks 1.38.1 it does nothing at
all: one record it edits was removed in 2.5, the first missing list crashes its loader, the crash stops every module,
and CET hides the real error. This fix is a rewritten copy of its loader (`init.lua`) that skips what no longer
exists, so the rest of Enemies of Night City runs - and it adds a few safety switches for the setups NGO is built on.
Enemies of Night City's own module files are not touched.

---

## What it does

The original loader runs Enemies of Night City's modules in turn. The fixed one runs the same modules, in the same
order, with these changes (all in memory - its module files stay as they are):

1. **No `pcall` around the modules.** They are compiled with `loadstring` and called directly. CET 1.38.1 silently
   drops TweakDB writes made inside a `pcall` (CET issue #1081), and real errors now show file and line.
2. **Lists that no longer exist are skipped.** Its `addToList` helper crashed on a list removed in 2.5 (for example
   `Items.Base_Nova_inline9.statModifiers`). Now it notes the list and moves on.
3. **Writes of a missing value are skipped** instead of crashing (a source value that 2.5 no longer has).
4. **A report:** everything skipped goes to `eonc_fix_report.txt`.
5. **Combat Revolution's movement kept** (`KEEP_COMBAT_REVOLUTION_MOVEMENT`, on). Enemies of Night City runs after
   TweakXL and would overwrite Combat Revolution's strafe and dodge tuning (strafe cooldown 3 s -> 8 s, evade 0.1 s ->
   8 s, strafing only within 3 m). With this on, Combat Revolution's values for the 8 movement / dodge entries both mods
   edit are put back after Enemies of Night City loads. Everything else of Enemies of Night City stays.
6. **Strafe Tuning wins.** If *Strafe Tuning* (in *NGO - Enemy Tactics MBAI bridge*) is installed, its sliders are
   applied again after Enemies of Night City.
7. **Reflected death hacks routed through Fenix Rebirth** (`ROUTE_DEATH_HACKS_TO_PHOENIX`, on). Enemies of Night City
   bounces System Reset / Suicide back at V with an instant kill that bypasses Fenix Rebirth (straight to the vanilla
   death screen). Its three death-hack actions now apply a harmless marker instead; a script in *NGO - Enemy Tactics*
   (`EoncPhoenixBridge.reds`) turns the marker into a normal Fenix Rebirth rebirth - or Enemies of Night City's
   original kill when Fenix Rebirth is off, blocked or not installed.
8. **Cyber Enemies survives *Reload all mods*** (`KEEP_CYBER_ENEMIES_ON_RELOAD`, on). Cyber Enemies adds its abilities
   once per game start; a CET reload runs Enemies of Night City again, which rewrote 256 of the 260 ability lists Cyber
   Enemies added to. A reload now keeps the named Cyber Enemies entries that are in a list when Enemies of Night City
   rewrites it, each once. Nothing changes on a clean start.
9. The loader returns its module table, so other mods can detect it with `GetMod("Enemies of NC")`.

---

## Requirements

| Mod | Why | Link |
|---|---|---|
| **Enemies of Night City** | the mod this fixes - install it first | [Nexus 8467](https://www.nexusmods.com/cyberpunk2077/mods/8467) |
| Cyber Engine Tweaks 1.38.1 or newer | Enemies of Night City is a CET mod | [Nexus 107](https://www.nexusmods.com/cyberpunk2077/mods/107) |
| **NGO - Enemy Tactics** | needed while death-hack routing (point 7) is on - see below | [this repo](../enemy-tactics/README.md) |

Enemies of Night City's own requirements apply (Native Settings UI for its menu, and so on). Optional: Combat
Revolution (point 5), Cyber Enemies (point 8), Fenix Rebirth (point 7), *NGO - Enemy Tactics MBAI bridge* (point 6).

**Without NGO - Enemy Tactics, switch death-hack routing off.** The marker that replaces the instant kill does nothing
on its own; without the script it would make Enemies of Night City's reflected death hacks harmless. Set
`ROUTE_DEATH_HACKS_TO_PHOENIX = false` at the top of `init.lua` (game closed). TODO: make this automatic.

Tested with Enemies of Night City PL.Beta.1.8.8.Hotfix on game 2.5.

## Install with Vortex

1. Install **Enemies of Night City** and deploy.
2. With the game closed: Vortex -> Mods -> *Install From File* -> this zip (top level `bin`). Until a release exists,
   make the zip from the contents of `mods/NGO - fix for Enemies of Night City/`.
3. Vortex reports a file conflict on `Enemies of NC\init.lua`. Set the rule **"NGO - fix for Enemies of Night City
   loads after Enemies of Night City"**, then deploy.
4. Start the game. CET's log for Enemies of Night City should end with `Enemies of Night City loaded` and lines that
   start with `[EONC fix]`.

To undo: remove the fix in Vortex; Vortex puts the original `init.lua` back.

## Settings

No menu of its own; Enemies of Night City's own menu works as before (its slider callbacks run through the fixed
loader too). Three switches at the top of `init.lua`, all on by default:

| Switch | Off means |
|---|---|
| `KEEP_COMBAT_REVOLUTION_MOVEMENT` | Enemies of Night City's own strafe and dodge values win |
| `ROUTE_DEATH_HACKS_TO_PHOENIX` | Enemies of Night City's instant kill everywhere |
| `KEEP_CYBER_ENEMIES_ON_RELOAD` | a CET reload drops Cyber Enemies' abilities until the next game start |

Edit them with the game closed.

## Compatibility and known conflicts

- **Combat Revolution:** see point 5. Its loader on game 2.5 has its own problems; a fix for it is not public yet.
- **Much Better AI:** Enemies of Night City rewrites a movement list Much Better AI checks, which switches Much Better
  AI's footwork off. *NGO - Enemy Tactics MBAI bridge* repairs that.
- **Enhanced Detection Memory:** Enemies of Night City's "V lost" pushes fire later with it (it holds V's position
  30 s).
- **An update of Enemies of Night City** that changes its `init.lua` will be overridden by this file. Check the fix
  again after any update.

## Limits and what is unproven in play

- Seen working: Enemies of Night City's modules load and apply on game 2.5 in every session since 2026-11-28 (the
  report lists what was skipped), and the rest of NGO was tuned on top of it.
- Not proven in play: a reflected death hack actually caught by Fenix Rebirth in a fight; Cyber Enemies' entries
  kept across a reload (the log line says how many were kept).
- What Enemies of Night City meant to do with a skipped list or value is lost on 2.5. The report names each one.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\Enemies of NC\eonc_fix_report.txt` - the lists and writes skipped.
- `bin\x64\plugins\cyber_engine_tweaks\mods\Enemies of NC\Enemies of NC.log` - CET's log for the mod, with the
  `[EONC fix]` lines.

## Credits and permissions

- **Original work:** *Enemies of Night City* by **viperc48** - https://www.nexusmods.com/cyberpunk2077/mods/8467.
  Enemies of Night City also credits **Scissors** and **SDO**; so does this fix.
- **Permission:** the author's Nexus permissions allow modifying with credit; forks need the author's approval first.
  This package contains a modified copy of one file (`init.lua`) and requires the original mod.
- **What changed:** the loader (`init.lua`) rewritten for game 2.5 / CET 1.38.1 - points 1-9 above. No other file of
  Enemies of Night City is included or changed.
- A courtesy note to the author is planned before upload.

## Source layout

| File | What it does |
|---|---|
| `mods/NGO - fix for Enemies of Night City/bin/x64/plugins/cyber_engine_tweaks/mods/Enemies of NC/init.lua` | The rewritten loader |
| `.../Enemies of NC/NGO - credits.txt` | Credits shipped in the zip |

Its partner script, `EoncPhoenixBridge.reds`, ships in *NGO - Enemy Tactics* (`r6/scripts/LocalFixes_Game25/`).
Offline test: `dev_tools/test_enc_loader.lua`.
