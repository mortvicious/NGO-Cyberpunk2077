# NGO - Next Generation Overhaul (Cyberpunk 2077)

**Status: under development - not on Nexus yet.** For Cyberpunk 2077 **2.5**. Every module is version 0.x or a 1.0
fix; things change often, and much of it is still being proven in play.

## What NGO is

After hundreds of hours in Night City the game stops surprising you: enemies walk into your crosshair one by one, and
the Sandevistan is a button with a cooldown. The quests can't be rewritten, but what happens between them can - how
enemies think, how a fight unfolds, how V's chrome feels in her hands. NGO is a growing set of modules, each adding
something the game did not have, built to feel like it was always there.

- **Native-like, quality first.** NGO uses the game's own systems, animations, effects and screens. When the
  Sandevistan runs, it is the game's own Sandevistan state, so every other mod that reads it keeps working.
- **Enemies with a purpose.** Challenging, aware, true to the lore: fighters who move fast, use cover and each other,
  and punish your mistakes.
- **Harder, but fair.** Challenge from smarter decisions, not from bullet sponges.
- **Depth you can learn.** New systems have rules you can read, master and exploit.
- **You stay in control.** Every module has its own switch, and every number that matters has a slider.
- **Built on the best, not against it.** NGO works with the big enemy AI mods, repairs what broke in them on 2.5, stops
  them overwriting each other, and adds the squad-level thinking none of them has.

The defaults are hard. They come from the author's own playthrough on Very Hard with a large mod list. Every module can
be switched off or tuned down. The author's mod list and settings files are published as a reference:
[`NGO release/author setup/`](NGO%20release/author%20setup/MOD%20LIST.md).

## The route: three enemy AI mods, working together

NGO is built around this combination, and its enemy modules expect it:

- [Enemies of Night City](https://www.nexusmods.com/cyberpunk2077/mods/8467) - effective enemies: real chrome, loadouts
  by tier, tactics.
- [Combat Revolution (Only AI)](https://www.nexusmods.com/cyberpunk2077/mods/20225) - aggressive enemies: eager
  chasing, frequent dodges and strafes.
- [Much Better AI](https://www.nexusmods.com/cyberpunk2077/mods/31402) - game sense: footwork, flanks, squad roles, a
  proper stealth game.

Immersive Shooting AI and Cyber Enemies sit well on top. Combat Evolved replaces all three and is not compatible (see
below).

## Modules

| Module | Version | What it does |
|---|---|---|
| [NGO - Enemy Tactics](docs/enemy-tactics/README.md) | 0.9.0 | Squad-level enemy AI: breaches, flanks, duels, pursuit, blinks and 20+ techniques, each with its switch and numbers. |
| [NGO - Enemy Tactics MBAI bridge](docs/enemy-tactics-mbai-bridge/README.md) | 0.9.0 | Glue between Much Better AI, Enemies of Night City and Combat Revolution data, plus in-game strafe and dodge sliders. |
| [NGO - Boss Fights](docs/boss-fights/README.md) | 0.5.0 | Boss-specific tuning: Oda's timers and health, small bosses, fight log. |
| [NGO - Enemy Arsenal](docs/enemy-arsenal/README.md) | 0.6.0 | Modded weapons in the hands of Enemies of Night City's enemies; copied enemies follow their originals. |
| [NGO - Weapon Balance](docs/weapon-balance/README.md) | 0.5.0 | Modded guns' damage and fire rate measured against their vanilla base and brought back in line. |
| [NGO - Sprint FX](docs/sprint-fx/README.md) | 0.5.0 | Screen effects and camera feel for V's sprint and Chrome Stride's burst. |
| [NGO - System Reaper HUD](docs/system-reaper-hud/README.md) | 0.9.0 | The System Reaper HUD: combat awareness, boss bar, sight shapes, Sandevistan meters, two designs and palettes. |
| [NGO - Sandevistan](docs/sandevistan/README.md) | 0.3.0 | V's Sandevistan reworked as learnable dark craft: Overdrive / Phase / Distortion, a 20-perk tree, bodily feel. |
| [NGO - Night Vision](docs/night-vision/README.md) | 0.1.0 | Eight optic modes on one key (night, thermal, fusion, chrome scan, net view, echo, deep scan) with power and adaptive gain. |
| [NGO - fix for Enemies of Night City](docs/fix-enemies-of-night-city/README.md) | 1.0.0 | Enemies of Night City's loader rewritten for game 2.5 / CET 1.38.1. |
| [NGO - fix for Give Em Guns](docs/fix-give-em-guns/README.md) | 1.0.0 | Give 'Em Guns' pool setup moved out of a pcall so its TweakDB writes land. |
| [NGO - fix for Modern FPS Combat Effects](docs/fix-modern-fps-combat-effects/README.md) | 1.0.0 | Modern FPS Combat Effects' loader rewritten for game 2.5 / CET 1.38.1. |
| [NGO - fix for Much Better AI](docs/fix-much-better-ai/README.md) | 1.0.0 | Much Better AI keeps its flanks and roles beside Immersive Shooting AI. |

**Held back:** a few pieces are not in this repository yet - a credited fix awaiting confirmation, a HUD preset
awaiting its author's permission, and the author's personal fixes. Note for the route: on game 2.5 / CET 1.38.1
Combat Revolution's own loader fails or loses its data writes; our rewrite of it is the held fix, published as soon as
the credit question is settled. Until then Combat Revolution's data part may not apply in full.

## Install basics

- **One Vortex mod per module.** Add each module's zip to Vortex and name the mod exactly as the module (for example
  `NGO - Enemy Tactics`); the staging folder then carries the module's name.
- Install and deploy **with the game closed**.
- Each **fix** overwrites one file of the original mod: give it the Vortex rule "load after" that mod.
- For the enemy side, start with NGO - Enemy Tactics, the MBAI bridge and the fixes for Enemies of Night City and Much
  Better AI, on top of the three route mods. Everything else is optional; each page lists what it needs.
- Frameworks used across NGO: [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511),
  [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380),
  [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107) (1.38.1),
  [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780),
  [TweakXL](https://www.nexusmods.com/cyberpunk2077/mods/4197),
  [Native Settings UI](https://www.nexusmods.com/cyberpunk2077/mods/3518),
  [Mod Settings](https://www.nexusmods.com/cyberpunk2077/mods/4885),
  [Input Loader](https://www.nexusmods.com/cyberpunk2077/mods/4575). Not every module needs all of them.

## Incompatible mods

These misbehave on game 2.5 or next to NGO. Details, and the simple fix where there is one:
[INCOMPATIBLE.md](NGO%20release/INCOMPATIBLE.md).

- **Combat Evolved** - its own enemy AI replaces the three mods NGO is built on. Use one or the other.
- **Shoot with Human Shields** - an outdated override fails every frame and causes stutter (a one-line user fix).
- **Streets of Night City** - its citizen reactions crash the game about 2 minutes after a load (a one-line user fix).
- **Sandevistan Dodge** - its hold key does not start the Sandevistan on 2.5 with CET 1.38.1.
- **Preem Cyberdeck** - a save made with the deck open keeps V from sliding after a load.
- **Limited HUD** - its fades can pile up and freeze the game.
- **NightCorp BlackOps Cyberware** - the Eye of Ra scanner can crash in big fights.
- **Sprint Door Hack** - can crash right after a load.

## Credits

NGO stands on other modders' work: Much Better AI (0nlyQ), Enemies of Night City (viperc48), Combat Revolution
(ABCdb111), Immersive Shooting AI, Cyber Enemies, and the frameworks that make it possible. Every credited author,
licence and permission: [CREDITS.md](NGO%20release/credits/CREDITS.md). Each zip also carries its own
`NGO - credits.txt`.

## For modders

### Layout

| Path | What |
|---|---|
| `mods/NGO - <name>/` | One folder per module, **exactly what Vortex installs** (`archive/`, `bin/`, `r6/` at its top) |
| `docs/<slug>/` | Each module's page (`README.md`) and `CHANGELOG.md` |
| `modules.json` | The module list: name, slug, version, public or held |
| `dev_tools/ngo.py` | The one tool: `check` (compile the scripts; `--bare` also each module alone), `deploy` (game closed), `test` (every offline test), `zip` (Vortex zips) |
| `NGO release/` | Release notes: incompatible mods, credits, checklist, the author's setup |
| `* - design/` | Design notes, mockups and work files for the Sandevistan and Night Vision modules |

Usage: `python -I dev_tools\ngo.py check | deploy | test | zip [module]`. The game and Vortex folders are set at the
top of the script; point them at yours. Internal names (`LocalFixes_Game25`, `LF*` classes, settings keys, the
`SandevistanProtocol` module) are kept on purpose: saved settings and saves depend on them.

### Reporting a bug

Open an issue here with your mod list, what you did, and these logs:

- CET: `bin\x64\plugins\cyber_engine_tweaks\scripting.log` and `gamelog.log`
- redscript: `r6\logs\` (and the compile error, if the game said scripts failed)
- RED4ext: `red4ext\logs\`
- A crash: the newest folder in `%LOCALAPPDATA%\REDEngine\ReportQueue`; a freeze: `r6\storages\LocalFixes\status_flood.log`
- The module's own log - each module page names it under "Logs for bug reports"

### Versioning

- Each module has its own [semver](https://semver.org/) version in `modules.json`; `0.x` means under development.
- Every change that ships bumps the version and adds a line to that module's `docs/<slug>/CHANGELOG.md`.
- Release tags are `<slug>-v<version>` (for example `sandevistan-v0.3.0`); 0.x releases are marked as pre-releases.

## Licence

Licence: to be decided - until a LICENSE file is added, all rights are reserved; third-party parts keep their own
licences (see credits).
