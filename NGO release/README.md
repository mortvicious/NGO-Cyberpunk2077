# NGO release folder

Nexus-ready packages of the player's mods, split one module per zip. Built by
`python -I dev_tools\make_ngo_release.py` from the working folders (read only):

- `Local Fixes - Game 2.5 compatibility\`
- `Sandevistan Protocol\`

**NGO's route (2026-12-13):** Enemies of Night City + Combat Revolution + Much Better AI. The Combat Evolved branch
is dropped and `Local Fixes - Combat Evolved patch\` is not read. Mods whose fixes we may not ship are listed in
`INCOMPATIBLE.md`, with the simple fix a user can make where there is one.

**The build changes no mod file** (the player: the mods are still being built). It splits, adds credit / licence
files, zips, verifies. Debug switches, logs, the probe and the generated lists (`balance.json`, `copies.json`,
`weapons.json`) are still inside, as in the working copy - clean them in the sources before the real upload (see
`CHECKLIST.md`). The working copy and its Vortex deploy are untouched; nothing is written to the game folder.

Run the build again after every change; it rebuilds `staging\`, `upload\` and `held - ask the author first\` and
rewrites `MANIFEST.txt`. A new file in a source folder stops the build until it is placed in a package in the
script's `PACKAGES` list (or in `EXCLUDED`).

| Folder / file | What |
|---|---|
| `upload\` | Own work + credited fixes of other authors' files (13 zips) |
| `held - ask the author first\` | The HUD Painter preset, until DJ_Kovrik says yes |
| `staging\` | The folder tree of each zip |
| `INCOMPATIBLE.md` | Incompatible mods: why, and the simple fix where there is one (for the Nexus page) |
| `credits\CREDITS.md` | Master credit list for the Nexus pages |
| `MANIFEST.txt` | Every zip and its files |
| `CHECKLIST.md` | Done / needs permission / needs rework / player decisions |
| `ABOUT - why NGO exists.md` | Nexus page text: why NGO exists, philosophy, modules, balance and how to play |
| `author setup\` | The author's mod list (`MOD LIST.md`) and settings files (`configs\`), from `python -I dev_tools\collect_author_setup.py` (reads the game folder, writes only here) |

## Packages

| Zip | Needed for NGO to work? | Needs |
|---|---|---|
| NGO - Enemy Tactics | **Yes** - the script core | redscript, RED4ext, CET, Codeware, TweakXL, Native Settings UI |
| NGO - Enemy Tactics MBAI bridge | **Yes** | Enemy Tactics, Much Better AI, Enemies of NC, Combat Revolution |
| NGO - fix for Combat Revolution | **Yes** (CR is broken on 2.5 without it) | Combat Revolution (AI only) |
| NGO - fix for Enemies of Night City | **Yes** (EONC crashes on 2.5 without it) | Enemies of Night City |
| NGO - fix for Much Better AI | **Yes** (flanks / roles off next to Immersive Shooting AI) | Much Better AI |
| NGO - System Reaper HUD | No | Enemy Tactics (its scripts) |
| NGO - Boss Fights | No | Enemy Tactics (its scripts) |
| NGO - Enemy Arsenal | No | CET, TweakXL |
| NGO - Weapon Balance | No | CET, TweakXL |
| NGO - Sprint FX | No | CET, Codeware |
| NGO - Sandevistan | No | redscript, RED4ext, Codeware, TweakXL, Input Loader, Mod Settings |
| NGO - fix for Modern FPS Combat Effects | Only with that mod | Modern FPS Combat Effects |
| NGO - fix for Give Em Guns | Only with that mod | Give 'Em Guns |

Each fix overwrites one file of the original mod: Vortex rule "load after" the original.

**NGO - Enemy Tactics also carries `EONC_DetectionStandalone` (CET, no menu)** - say so on the mod page. With Enemies of
Night City loaded it does nothing. Without it, it applies Enemies of NC's detection tuning on its own: detection
speeds 800 / 1300 / 1800 (relaxed / alerted / combat), a 60 m detection curve, side vision detecting at 0.6 of the forward
rate and never narrower than 100 deg, squad join 0.8 s, second call 1.3 s, first round 0.1 s, arms turning 360 deg/s.
So a player without Enemies of NC gets faster, sharper enemy detection than the game's. To opt out, delete that one
folder (`bin\x64\plugins\cyber_engine_tweaks\mods\EONC_DetectionStandalone`); the numbers are constants at the top of
its `init.lua`.

Offline check in the build: Enemy Tactics, Sprint FX and Sandevistan each compile alone with only the game and the
frameworks; all upload packages compile together.
