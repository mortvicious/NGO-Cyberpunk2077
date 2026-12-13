# NGO - fix for Much Better AI 1.0.0

![version](https://img.shields.io/badge/version-1.0.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Much Better AI steps aside when Immersive Shooting AI is installed. It then switches off everything that needs its
own line-of-fire test: fireteam flanks, suppressors and protector moves - and with them the flash thrown ahead of a
flanker and the smoke for an advancing ally. Its menu still shows them as on. If you want both mods - Immersive
Shooting AI deciding who hits, Much Better AI deciding how the squad moves - this one-line fix gives you both.

---

## What it does

It replaces Much Better AI's `Core\Compatibility.reds` with a copy in which `MBAI_ISAIInstalled()` always answers
`false`. Much Better AI then keeps its flanks, suppressors and protector moves next to Immersive Shooting AI.

What else that answer decides: Much Better AI's own accuracy and firing cadence (its *Marksmanship* feature). Those
run only with *Marksmanship* switched on. **Keep Much Better AI's Marksmanship off** while this fix is installed, so
Immersive Shooting AI alone decides who hits. With it on, both mods would decide accuracy.

The rest of the file is Much Better AI's own (its Combat Evolved check is unchanged).

---

## Requirements

| Mod | Why | Link |
|---|---|---|
| **Much Better AI** | the mod this fixes - install it first | [Nexus 31402](https://www.nexusmods.com/cyberpunk2077/mods/31402) |
| Immersive Shooting AI | the reason for the fix (without it, the fix changes nothing) | [Nexus 22782](https://www.nexusmods.com/cyberpunk2077/mods/22782) |
| redscript | the file is a script | [Nexus 1511](https://www.nexusmods.com/cyberpunk2077/mods/1511) |

Made against Much Better AI 3.2.

## Install with Vortex

1. Install **Much Better AI** and deploy.
2. With the game closed: Vortex -> Mods -> *Install From File* -> this zip (top level `r6`). Until a release exists,
   make the zip from the contents of `mods/NGO - fix for Much Better AI/`.
3. Vortex reports a file conflict on `r6\scripts\MuchBetterAI\Core\Compatibility.reds`. Set the rule **"NGO - fix for
   Much Better AI loads after Much Better AI"**, then deploy.
4. In Much Better AI's settings, check that **Marksmanship is off**.

To undo: remove the fix in Vortex; Vortex puts Much Better AI's own file back.

## Settings

None. The one rule: keep Much Better AI's *Marksmanship* off.

## Compatibility and known conflicts

- **Immersive Shooting AI:** keeps deciding accuracy, as long as Marksmanship is off.
- **NGO - Enemy Tactics MBAI bridge:** its `bridge_report.txt` says whether Much Better AI still steps aside, and warns
  when Marksmanship is on.
- **A Much Better AI update** that changes `Compatibility.reds` is overridden by this file. Check after updates.

## Limits and what is unproven in play

- The fix has been in the author's setup since 2026-11-30, and the bridge's report confirms Much Better AI no longer
  steps aside.
- Not measured in play: how often each fireteam move (flank, suppress, protect) fires, compared with Much Better AI
  stepping aside.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\MBAIBridge\bridge_report.txt` (with the MBAI bridge installed) - Much
  Better AI's live settings and whether it steps aside.
- `r6\logs\redscript_rCURRENT.log` - if the game shows a script error at start.

## Credits and permissions

- **Original work:** *Much Better AI* by **0nlyQ** - https://www.nexusmods.com/cyberpunk2077/mods/31402.
- **Permission:** the author's Nexus permissions allow modifying, uploading and forks, with credit.
- **What changed:** `Core\Compatibility.reds` - `MBAI_ISAIInstalled()` returns `false`, plus a comment block explaining
  why. No other file of Much Better AI is included or changed.
- A courtesy note to the author is planned before upload.

## Source layout

| File | What it does |
|---|---|
| `mods/NGO - fix for Much Better AI/r6/scripts/MuchBetterAI/Core/Compatibility.reds` | The replaced file |
| `.../Core/NGO - credits.txt` | Credits shipped in the zip |
