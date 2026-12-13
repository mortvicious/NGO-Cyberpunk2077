# NGO - Next Generation Overhaul: credits (master list)

For the Nexus pages. Each zip also carries its own `NGO - credits.txt` inside its mod folder, written by
`dev_tools\make_ngo_release.py`.

## Third-party code and assets inside NGO zips

| What | Where | Author | Licence / permission | Link |
|---|---|---|---|---|
| `GameUI.lua` | System Reaper HUD, Sprint FX | psiberx | MIT (licence file shipped next to it) | https://github.com/psiberx/cp2077-cet-kit |
| `Cron.lua` (inside Give 'Em Guns' `init.lua`) | fix for Give 'Em Guns | psiberx | MIT (licence file shipped) | https://github.com/psiberx/cp2077-cet-kit |
| Spinal coil, Brain stem, Hood glyphs | System Reaper HUD icon archive | Lorc | CC BY 3.0, modified | https://game-icons.net/ |
| Human spine glyph | System Reaper HUD icon archive | SVG Repo | SVG Repo licence - **check the glyph's page** | https://www.svgrepo.com/page/licensing/ |
| Sandevistan icon crops | System Reaper HUD icon archive | CD PROJEKT RED | Fan content guidelines | https://cdprojektred.com/fan-content/ |
| Perk icons (20 + 3 dark forms) | NGO - Sandevistan | AI-generated (FLUX.2 klein 9B, local ComfyUI), finished by hand | Model licence: Non-Commercial - see checklist | https://huggingface.co/black-forest-labs/FLUX.2-klein-9B |

**Lorc credit line (copy as is):** "Spinal coil", "Brain stem" and "Hood" icons by Lorc, https://game-icons.net/,
licensed under CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/). Modified: recoloured, resized, combined.

## Tier B - other authors' files, allowed with credit (in `upload\`)

| Package | Original mod | Author | Their permissions |
|---|---|---|---|
| NGO - fix for Combat Revolution | Combat Revolution (Only AI) - https://www.nexusmods.com/cyberpunk2077/mods/20225 | ABCdb111 | modify / upload with credit, forks ask |
| NGO - fix for Enemies of Night City | Enemies of Night City - https://www.nexusmods.com/cyberpunk2077/mods/8467 | viperc48 (also credit Scissors, SDO) | modify with credit, forks ask |
| NGO - fix for Modern FPS Combat Effects | Modern FPS Combat Effects - https://www.nexusmods.com/cyberpunk2077/mods/20612 | ABCdb111 | modify with credit, forks ask |
| NGO - fix for Much Better AI | Much Better AI - https://www.nexusmods.com/cyberpunk2077/mods/31402 | 0nlyQ | modify, upload, forks with credit |
| NGO - fix for Give Em Guns | Give 'Em Guns - https://www.nexusmods.com/cyberpunk2077/mods/22200 | Charred Dusk | free use (credit anyway) |

## Held until the author says yes in writing (in `held - ask the author first\`)

| Package | Original mod | Author |
|---|---|---|
| NGO - HUD Painter preset System Reaper | HUD Painter (link to fill in) | DJ_Kovrik |

Mods whose fixes NGO does not ship are in `..\INCOMPATIBLE.md`.

## Requirements / works with (no files of theirs shipped)

Frameworks: redscript (jac3km4), RED4ext (WopsS), Cyber Engine Tweaks (yamashi and team), Codeware, TweakXL,
ArchiveXL (psiberx), Mod Settings, Input Loader (jackhumbert), Native Settings UI, RedFileSystem, RedFunctions.

Enemy mods NGO is built around: Much Better AI (0nlyQ), Enemies of Night City (viperc48), Combat Revolution
(ABCdb111), Immersive Shooting AI, Cyber Enemies. Optional: Sandevistan Addons,
Chrome Stride, Running Man, HARDCORE22, Gunsensical, Stay Dead, Preem Bodycam.
