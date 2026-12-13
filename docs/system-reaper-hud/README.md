# NGO - System Reaper HUD 0.9.0

**Status: under development - not on Nexus yet.** Part of the NGO series for Cyberpunk 2077 2.5.

A dark cyber-assassin HUD drawn over Preem Bodycam's overlay. It shows what the game's HUD keeps from you: who is
noticing V before combat starts, what each enemy can really see (on the minimap), the target's range and state, a boss
bar, the Sandevistan meters, V's health on the whole HUD. It is built for one rule: fewer words, more information,
nothing that blinks for no reason. It moves the game's own HUD parts out of its way and puts them back when it is off.
It began as the author's own HUD and stays an optional module.

## Features

### System Reaper, the bodycam design
- Replaces Preem Bodycam's text overlay while the bodycam is active (its camera, sway and screen effects stay).
- **New generation** (default): a sigil with REAPER, mode and session clock; three tiles (KILLS / FIELD / STEALTH, with
  a 10-segment stealth meter); one rotating SITREP line that goes away when it is quiet.
- **TARGET** card: range in large type, who it is, level and arms, two thin bars, state and bearing, one tactical hint;
  a roster of the rest of the field with a state diamond and range.
- **LAST CONTACT**, **INTAKE** (items, eddies and experience as flat lines; the game's loot / money / XP pop-ups are
  hidden meanwhile) and **WIRE** (Stay Dead's big cards printed as a few flat lines).
- A **comms bay** for calls and text messages.
- **Kill count** (LEDGER / KILLS) kept in the save, per faction; seeded once from They Will Remember when it is
  installed.
- **Time-slow emblem**: a spine glyph that turns from bone to red by how much time is slowed (Sandevistan, Kerenzikov,
  focus). Choices: spinal coil (default), drawn spine, spine in profile, your installed Sandevistan's icon, or off.
- **Shroud** for optical camo: a hooded glyph that empties as the camo drains, the seconds left, who can still see V
  through it; the rest of the design fades to a ghost of itself.
- Smooth: blocks fade in and out, bars glide to their values, a new target cross-fades.
- Two other designs are kept: Arasaka (animated, threat matrix) and Militech (military recon). The first-generation
  System Reaper ("legacy") is under Archived.

### Pieces around it
- **Attention indicator**: orange arcs round the crosshair pointing at NPCs whose attention on V is growing, brighter
  and wider as it grows - like the damage arcs, but before combat.
- **Bodycam compass** (top centre): bearing, the tracked objective with distance and short text, V's vehicle, red ticks
  toward anyone noticing V, and the street and area (with Street Location System).
- **Minimap feed**: in a vehicle a stable feed; on foot it breaks up with link errors while V moves and locks on again
  after she stands still. The time and district under the minimap are re-lettered to match.
- **Equipment & RAM panel** (bottom right): RAM bar, three weapon slots, magazine, grenade and healing charges, a heart
  trace that reacts to sprinting and fights, and a brain-stem glyph that fills with RAM.
- **Vitals on the whole HUD**: at 50 % health or less the whole HUD layer takes an amber cast and flicks yellow; at
  25 % or less it turns red and keeps dropping out and coming back.
- **Boss bar**: small, top centre: name, health, the game's threshold marks, tier and range, live tags (MASK, CAMO,
  SANDEVISTAN, BURST, HEALING, IMMUNE). It glitches on every hit. The game's own long boss bar is hidden while it is up.
- **Sandevistan meters** (with [NGO - Sandevistan](../sandevistan/README.md)): Overdrive, Phase, Distortion in System
  Reaper's style; the Sandevistan mod's own bars step aside.
- **Enemy sight on the minimap**: each enemy's real sense shapes drawn on its minimap marker as thin outlines, instead
  of the game's one fixed cone.
- **Marks**: members of the factions you choose (default: anyone hostile, Arasaka) get a map pin or an outline, through
  walls if you want.

### Making room
While System Reaper is up, other HUD parts are moved, scaled or hidden so nothing sits on it: the call window, Songbird's
call, the health bar and status icons, loot and quest pop-ups, hotkey hints, and from other mods QuickHack's console
text, Stay Dead's cards and Cyberbane's threat bars. They go back when the design is off. Each part can be set to Auto /
Leave / Hide.

### Two palettes
**Bone and crimson** (Reaper's own) or **Night City** (the game HUD's own colours; follows HUD Painter when it is
installed). The compass, minimap feed and panel follow the design's colours.

### Tools
Buttons (and CET hotkeys): cancel stuck combat (resets every enemy locked onto V), unblock the phone (removes stuck
phone / menu locks), clear police heat (needs NCPD Duty Expansion), write a status report, hide / show the whole HUD.

## Images

Screenshots from the game are still to come.

## Requirements

- Cyberpunk 2077 **2.5**
- [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107) - the HUD is CET Lua
- [Native Settings UI](https://www.nexusmods.com/cyberpunk2077/mods/3518) - the settings menu (without it, edit
  `config.json` in the mod folder)
- [Preem Bodycam](https://www.nexusmods.com/cyberpunk2077/mods/38309) - **the designs draw only while its overlay is up**
  (no overlay, no design). The compass and the panel can be set to show without it.
- [NGO - Enemy Tactics](../enemy-tactics/README.md) - carries the HUD's script half (attention, enemy intel, sight
  shapes, boss bar) and with it redscript, RED4ext, Codeware and TweakXL.

Optional: [Street Location System](https://www.nexusmods.com/cyberpunk2077/mods/32912) (street line on the compass),
[HUD Painter](https://www.nexusmods.com/cyberpunk2077/mods/14935) (Night City colours follow it),
[They Will Remember](https://www.nexusmods.com/cyberpunk2077/mods/19747) (seeds the kill count),
[Stay Dead](https://www.nexusmods.com/cyberpunk2077/mods/37844) (WIRE cards),
[NCPD Duty Expansion](https://www.nexusmods.com/cyberpunk2077/mods/21547) (clear police heat),
[NGO - Sandevistan](../sandevistan/README.md) (the meters), [NGO - Night Vision](../night-vision/README.md).

## Install (Vortex)

1. Close the game.
2. Install NGO - Enemy Tactics and Preem Bodycam first.
3. Add the module's zip to Vortex. Name the mod exactly **NGO - System Reaper HUD** (staging folder = module name).
4. Enable and deploy.

No load-order rules: it replaces no file of another mod.

**Conflicts and notes:**
- **Limited HUD**: switch its minimap module off - System Reaper's minimap feed owns the minimap. Limited HUD is also on
  NGO's [incompatible list](../../NGO%20release/INCOMPATIBLE.md) (a freeze risk).
- The HUD Painter preset that turns the game's own HUD bone and crimson is held back until its author agrees.

## Settings

**Settings -> Mods -> System Reaper HUD** (Native Settings UI). Saved to `config.json` in the mod folder. A change in
the menu applies at once.

**Main page**

| Subcategory | What is there |
|---|---|
| General | HUD (show / hide this HUD / hide everything), design (System Reaper by default; Arasaka, Militech, or Preem Bodycam's own), only while Preem Bodycam is active, HUD in third person, text size, palette, System Reaper colours, time-slow emblem, Shroud, make room for System Reaper, **Show advanced settings** |
| Pieces - what is drawn | Attention indicator (and fully alerted enemies), compass and its street / objective / vehicle / attention parts, minimap feed, equipment & RAM, RAM brain, vitals, boss bar (and hide the game's), real sight shapes on the minimap (and hide the game's cone) |
| Sandevistan meters | On / off (with NGO - Sandevistan) |
| Marks - tracked factions | No marks / map pin / outline, outline colour, through walls, tracking range, hide the panel while Night Vision is on, anyone hostile |

**Behind "Show advanced settings"** (added at the bottom of the tab)

- *Advanced*: Vitals thresholds, Attention indicator (minimum attention, range, ring size, opacity), Bodycam compass
  (text length, opacity, size, height), Minimap feed (timings, STREAM LIVE block), Equipment & RAM panel (opacity,
  size, gap), System Reaper (THE MARK height, emblem place and size, emblem at rest, minimap time and place, Shroud
  ghost), Sandevistan meters (place, offset, at rest), Marks and factions to track, Other HUD parts (Auto / Leave / Hide
  each), Enemy sight on the minimap (range, opacity, colour), Tools.
- *Debug*: write status report; sight-shape calibration (map scale, direction, mirror, log).
- *Archived*: System Reaper generation (legacy / new), backing shade (legacy only), equipment panel only with the
  bodycam.

CET hotkeys (CET overlay -> Bindings -> CombatAwareness): cancel stuck combat, write status report, clear police heat,
unblock phone, hide / show the whole HUD.

## Compatibility

- Built to sit on **Preem Bodycam**; it follows its overlay, and stays up in third-person view when *HUD in third
  person* is on.
- Nothing of the game's HUD or of another mod is edited: other HUD parts are only moved, scaled or faded, and put back
  on a CET reload.
- Knows Stay Dead, Cyberbane, QuickHack's console, They Will Remember, HUD Painter, Street Location System, NCPD Duty
  Expansion, NGO - Sandevistan, NGO - Night Vision and Preem Night Vision; without them those parts simply do nothing.
- Lua is never handed short-lived game objects (a crash of that kind was fixed on 2026-12-01): every game read goes
  through a script helper that returns numbers and strings.

## Limits and what is unproven

- In daily use by the author since 2026-11-30: the System Reaper design, compass, minimap feed, panel, Shroud, vitals.
- **Not yet confirmed in play**: where the Sandevistan meters sit on screen, the boss bar's look, the look of the sight
  shapes on the minimap, the Night Vision panel hand-over, the decluttered menu of 2026-12-13.
- The HUD needs NGO - Enemy Tactics for its script half, so installing the HUD also installs Enemy Tactics' enemy AI
  (every Enemy Tactics module can be switched off in its own menu).
- Without Preem Bodycam the designs do not draw at all.
- The HUD answers no questions from other mods yet, so NGO - Night Vision's *Follow System Reaper HUD* falls back to its
  Reaper look.
- `combat_awareness.log` is always written; it has no switch yet.
- Text sizes and placement were tuned at 2560 x 1440; other resolutions are not tested.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\CombatAwareness\combat_awareness.log` - HUD state; a design that stays off
  the screen for 5 s says why ("design: not drawn for 5 s - ...").
- `status_report.txt` in the same folder (the *Write status report* button) for a stuck phone or wanted level.
- CET's `bin\x64\plugins\cyber_engine_tweaks\scripting.log` for Lua errors.
- Your screen resolution, the design and palette, and whether Preem Bodycam was active.

## Credits

- **psiberx** - `GameUI.lua` from cp2077-cet-kit (MIT, licence file shipped next to it); Codeware, TweakXL.
- **Lorc** - "Spinal coil", "Brain stem" and "Hood" icons, https://game-icons.net/, licensed under
  [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Modified: recoloured, resized, combined.
- **SVG Repo** - "Human spine" glyph, under the SVG Repo licence.
- **CD PROJEKT RED** - the Sandevistan pictures are crops of the game's own inventory icons, used under the fan content
  guidelines.
- **Preem Bodycam**'s author - the overlay this HUD is drawn on, and its visual language.
- Frameworks: Cyber Engine Tweaks (yamashi and team), Native Settings UI.
- Full NGO credits: [CREDITS.md](../../NGO%20release/credits/CREDITS.md).

## Source layout

Source: [`mods/NGO - System Reaper HUD/`](../../mods/NGO%20-%20System%20Reaper%20HUD/) - exactly what Vortex installs.
All Lua is in `bin/x64/plugins/cyber_engine_tweaks/mods/CombatAwareness/` (the folder name is kept for saved settings).

| File | What |
|---|---|
| `init.lua` | Settings, menu, attention indicator, tools and hotkeys, the main loop |
| `corpcam.lua`, `reaper_ng.lua`, `reaper.lua` | The bodycam designs: chooser, System Reaper new generation, legacy System Reaper (and its shared parts) |
| `compass.lua`, `feed.lua`, `bodyhud.lua` | Compass, minimap feed, equipment & RAM panel |
| `hudfit.lua` | Making room: moves the game's and other mods' HUD parts |
| `vitals.lua`, `bossbar.lua`, `spmeters.lua`, `cones.lua`, `shroud.lua` | Vitals, boss bar, Sandevistan meters, sight-shape settings, Shroud |
| `tally.lua`, `intake.lua`, `wire.lua` | Kill count, INTAKE lines, WIRE cards |
| `emblem.lua`, `reaper_icons.lua`, `inkutil.lua`, `GameUI.lua` | Glyphs, drawing helpers and palettes, game UI state (psiberx, MIT) |
| `archive/pc/mod/LocalFixes_ReaperIcons.archive` | The HUD's icon texture |

The script half is in NGO - Enemy Tactics: `r6/scripts/LocalFixes_Game25/CombatAwareness.reds`, `VisionCones.reds`,
`CorpIntel.reds`, `BossBar.reds`. Offline tests: `python -I dev_tools\ngo.py test` (the HUD tests must end
`ALL PASSED`). Changes: [CHANGELOG.md](CHANGELOG.md).
