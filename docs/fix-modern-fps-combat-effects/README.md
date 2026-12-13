# NGO - fix for Modern FPS Combat Effects 1.0.0

![version](https://img.shields.io/badge/version-1.0.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Modern FPS Combat Effects ("Immersive hurt feedback") makes enemy hits on V felt: a camera shake and a push for each
kind of hit. On game 2.5 two parts of it fall flat. Light melee hits give no feedback at all, because the attacks it
targets were renamed in 2.5. Bullet hits give feedback so faint (shake 0.15) that it is barely visible. This fix
runs a small companion script right after the mod's own, in the same start-up step, and restores both.

---

## What it does

- **Light melee feedback restored.** The mod adds its light-melee hurt effect to `NPCAttacks.ComboAttack*`, which no
  longer exist on 2.5. The fix adds the same effect (`SmallMeleeStun`) to the 2.5 light attacks:
  `NPCAttacks.QuickAttack`, `QuickMelee`, `QuickAttackStagger`, `QuickAttackBleeding`, `QuickMeleeWithKnockdown`,
  `NPCMeleeAttack` and `SasquatchLightAttackFists`. Each is added once; re-running is safe.
- **Stronger hit feedback.** Camera shake and push for these hit kinds (the mod's values in brackets):

  | Hit kind | Shake | Push |
  |---|---|---|
  | Small calibre - pistols, SMGs, rifles | 0.45 (0.15) | 0.10 (0.05) |
  | Medium calibre - explosive rounds | 0.60 (0.20) | 0.15 (0.08) |
  | Strong calibre | 0.90 (0.60) | 0.20 (0.15) |
  | Heavy machine guns - boss and mech guns | 1.00 (0.80) | 0.50 (0.50) |
  | Light melee | 0.60 (0.30) | 0.25 (0.20) |

  Heavy melee, explosions, grenades and snipers keep the mod's values.
- **Order made reliable.** The mod's `init.lua` (three lines in the original) now runs the mod's own
  `Immersive Effect.lua` and then the fix, in one start-up step. CET's order between two separate mods is not fixed, so
  a separate fix could run before the mod's records exist.
- If the mod's records are missing, the fix prints "original 'Effect' mod not loaded - nothing to fix" and does nothing.
- No TweakDB write is made inside a `pcall` (CET 1.38.1 drops those).

---

## Requirements

| Mod | Why | Link |
|---|---|---|
| **Modern FPS Combat Effects** | the mod this fixes - install it first | [Nexus 20612](https://www.nexusmods.com/cyberpunk2077/mods/20612) |
| Cyber Engine Tweaks 1.38.1 or newer | the mod is a CET mod | [Nexus 107](https://www.nexusmods.com/cyberpunk2077/mods/107) |

Made against Modern FPS Combat Effects 1.0.2 (CET folder `Effect`).

## Install with Vortex

1. Install **Modern FPS Combat Effects** and deploy.
2. With the game closed: Vortex -> Mods -> *Install From File* -> this zip (top level `bin`). Until a release exists,
   make the zip from the contents of `mods/NGO - fix for Modern FPS Combat Effects/`.
3. Vortex reports a file conflict on `Effect\init.lua`. Set the rule **"NGO - fix for Modern FPS Combat Effects loads
   after Modern FPS Combat Effects"**, then deploy.
4. Start the game. CET's log for the mod shows `[HurtFeedbackFix]` lines with how many attacks were added.

To undo: remove the fix in Vortex; Vortex puts the original `init.lua` back. `Modules\HurtFeedbackFix.lua` goes with it.

## Settings

No menu. Tune the feel in the `STRENGTH` table at the top of `Modules\HurtFeedbackFix.lua` (game closed):
`cameraShake` is the screen shake, `impulse` how far the hit pushes the view. Values are absolute. Remove a line to keep
the mod's own value for that hit kind.

## Compatibility and known conflicts

- Works next to the rest of NGO; nothing else in NGO touches these records.
- An update of Modern FPS Combat Effects that changes its `init.lua` is overridden by this file. Check after updates.

## Limits and what is unproven in play

- The records are written as listed (the log counts them). How strong the feedback should feel is taste: the values
  are the author's.
- Not measured: whether every 2.5 light attack of every enemy type is on the list.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\Effect\Effect.log` - CET's log for the mod, with the `[HurtFeedbackFix]`
  lines.

## Credits and permissions

- **Original work:** *Modern FPS Combat Effects* by **ABCdb111** - https://www.nexusmods.com/cyberpunk2077/mods/20612.
- **Permission:** the author's Nexus permissions allow modifying with credit; forks need the author's approval first.
  This package requires the original mod.
- **What changed:** `init.lua` rewritten (it runs the mod's own `Immersive Effect.lua`, then the fix);
  `Modules\HurtFeedbackFix.lua` is new. No other file of the mod is included or changed.
- A courtesy note to the author is planned before upload.

## Source layout

| File | What it does |
|---|---|
| `mods/NGO - fix for Modern FPS Combat Effects/bin/x64/plugins/cyber_engine_tweaks/mods/Effect/init.lua` | Runs the mod, then the fix, in one start-up step |
| `.../Effect/Modules/HurtFeedbackFix.lua` | The light-melee list and the feedback strengths |
| `.../Effect/NGO - credits.txt` | Credits shipped in the zip |
