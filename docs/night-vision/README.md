# NGO - Night Vision 0.1.0

**Status: under development - not on Nexus yet.** Part of the NGO series for Cyberpunk 2077 2.5. Built on
2026-12-13; **nothing in it is proven in play yet.**

Eight optic modes on one key: normal, night, thermal, fusion, chrome scan, net view, echo and deep scan. The optics run
on a charge, the night picture adapts to the light around V, and the overlay draws only what enhanced optics could
know: who has a line on V and who is merely aware, how visible V is in the dark, where shots came from, the heat that
gives away chrome, a cloak or a hot barrel. Two overlay designs (System Reaper's look or the game's own Kiroshi optics
UI) in two palettes, and almost every piece can be switched off or recoloured. It replaces Preem Night Vision for
players of the NGO series.

## Features

### Eight modes, one key
**F4** steps through the modes; **hold F4** (0.5 s) to go straight back to normal vision. Each switch takes about
0.3 s, with a short glitch and a blip. Any mode can be taken out of the cycle.

| Mode | What it shows | Why |
|---|---|---|
| Normal | Nothing but the charge meter | The optics are off |
| Night | An amplified picture with adaptive gain; marks on who has a line on V | Darkness is the problem it solves |
| Thermal | A dark, cold world with warm bodies outlined; heat columns, cloaked enemies, guns that just fired | Heat is the one thing a cloak or a wall leaks |
| Fusion | The night picture with heat outlines on top | Night shows the room, heat shows who is in it |
| Chrome scan | Rings and implant codes on chromed bodies (for example `SAN RUN` for a running Sandevistan), through walls at short range | Implants give themselves away |
| Net view | Cameras, turrets and access points with their links; a netrunner tracing V, with a line to V | The net is a map of who can reach V |
| Echo | Sound sources through walls (shots, steps, alarms, voices, doors) as ripples, and a compass lit by what is heard off screen | Sound has a direction before it has a place |
| Deep scan | At most 3 floating data windows (looked-at target, most dangerous, nearest), one-line tags for the rest; windows fold away in combat, sprinting or slowed time | Detail without clutter |

### Power
- The optics run on a charge from 0 to 100. Every mode drains it at its own rate (night 0.5 a second up to deep scan
  2.5), and each switch into a mode costs 3.
- It refills (3 a second) after 1.5 s of rest.
- Below 25 the meter warns. Below 15 the optics will not start: the key only gives a short "CHARGING nn/100" glitch.
- At 0 the optics collapse with a hard glitch and drop to normal vision.
- The whole power system can be switched off.

### Adaptive gain
- In night vision the amplification follows the light around V: it drops fast when it gets brighter (about 0.2 s) and
  comes back slowly in the dark (about 1.5 s). Floor x1, ceiling x4 by default.
- The light reading uses the time of day (with dusk and dawn), rain, being indoors, nearby light devices within 14 m,
  and V's own muzzle flash (which clamps the gain at once).
- When the gain ducks, the overlay says so (GUARD / LIGHT GUARD) and dims with it: the overlay is never brighter while
  the optic protects itself.
- Street lights that are not game entities cannot be read.

### The overlay
- **Marks by knowledge, not by faction**: who has a line on V now, who is aware of her but cannot see her, who has not
  noticed. Off-screen enemies with a line on V get an edge marker at their bearing.
- **LINES count** (how many can shoot V right now) and **SEEN** (how exposed V is, with how dark it is around her).
- **Shot and hit bearings** on a ring round the crosshair, including misses and shots only heard.
- **Rangefinder**: metres to what the crosshair rests on.
- In thermal: chrome signatures (Sandevistan, Kerenzikov, netrunner), cloaks seen as heat, hot barrels, bleeding bodies.
- **Boot and shutdown** read as hardware calibrating (thermal includes a sensor shutter flash). Marks fade in only when
  the picture can be trusted.
- **Glitches that mean something**: the overlay jolts when V is hit, and marks lag behind bodies while a Sandevistan
  runs (the optic cannot keep up with slowed time).
- Scanlines (fine / heavy) and grain drawn as an image tube's sparkle, denser the darker it is.

### Two designs, two palettes
| | Reaper design | Classic design |
|---|---|---|
| Look | System Reaper HUD's language: diamonds, hairlines, one blood accent, small captions over large values | The game's Kiroshi optics UI: square corner brackets, a ruler like the scanner's zoom readout |
| Where | Marks on bodies, a ring round the crosshair, one block bottom centre (System Reaper owns the corners) | Full-frame brackets, KIROSHI OPTICS top left, threats on the right |

Palettes: **Reaper** (bone and crimson) and **Night City** (the game HUD's own colours, read from HUD Painter when it is
installed). Each has a thermal variant where the instrument goes cold, so a UI line never reads as heat. Design and
palette can also be set to **Follow System Reaper HUD** (see [Limits](#limits-and-what-is-unproven)), and the palette
to **Custom**.

### Customisation
- Custom colours per role (main, dim, threat, heat, warning, cold) and an accent colour that overrides the current
  mode's own.
- 23 overlay elements, each with its own switch (marks, behind you, count, seen by, chrome, heat, camo, fired,
  bleeding, shots, rangefinder, mode name, gain gauge, boot sequence, switch glitch, and the modes' own pieces).
- Night colour, tint, contrast, gamma, glow, vignette, lens fringe; thermal brightness, contrast, glow, tint, outline
  colours (by heat or by stance); ranges of every mode; overlay opacity, text size, mark size.
- A lore option: the modes work only with cyber-eyes installed (off by default).

### Mockup

Both designs in both palettes, night and thermal (a drawn stand-in street; only the overlay is the design):

![Night Vision overlay mockup](images/mockup.png)

The whole mockup - boot, light guard, custom colours, the one-key switch, the charge states and modes 3-7:
[full picture](images/mockup_full.png), or the live page
[`Night Vision - design/mockup.html`](../../Night%20Vision%20-%20design/mockup.html) (download and open it in a browser;
GitHub shows HTML as source).

## Requirements

- Cyberpunk 2077 **2.5**
- [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511)
- [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380)
- [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780) - the screen effects and their retuning
- [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107) - the overlay (without it the picture works,
  but nothing is drawn over it)
- [Mod Settings](https://www.nexusmods.com/cyberpunk2077/mods/4885) - the settings and the key; without it the defaults
  hold

Optional: [HUD Painter](https://www.nexusmods.com/cyberpunk2077/mods/14935) (Night City palette follows its colours),
[NGO - System Reaper HUD](../system-reaper-hud/README.md).

## Install (Vortex)

1. Close the game.
2. Add the module's zip to Vortex. Name the mod exactly **NGO - Night Vision** (staging folder = module name).
3. **Disable [Preem Night Vision](https://www.nexusmods.com/cyberpunk2077/mods/36369)** - it uses the same F4 key.
4. Enable and deploy.

No load-order rules: it replaces no file of another mod.

## Settings

**Settings -> Mods -> NGO - Night Vision** (Mod Settings). All categories are on one page (there is no advanced switch
in this module yet):

| Category | What is there |
|---|---|
| Key and cycle | Vision key (F4) and modifier, hold for normal vision, which modes are in the cycle, switch sound, switch glitch, switch time |
| Power | Power system on / off, drain per mode, switch cost, refill and its delay, refill while on, charge needed to start (15), low warning (25) |
| General | Night Vision on, sounds, boot glitch, stop clashing screen effects, pause in menus / photo mode / scenes, log |
| Night vision: gain | Amplification ceiling and floor, adaptive gain and its speeds, gain curve, nearby lights (radius, sensitivity), indoor light, clamp on muzzle flash |
| Night vision: look | Colour (Reaper / Night City / Follow HUD / Custom), tint, colour drained, contrast, gamma, glow, scene gain, vignette, lens fringe, custom highlight and shadow colours |
| Thermal | World brightness, contrast, gamma, glow, custom tint, heat outlines and their colours, machines too, range, most outlined at once, how long a gun stays hot |
| Sensing | Night vision range, outline hostiles in night vision, shots heard within, rangefinder reach, screen projection |
| Modes | Fusion outlines; chrome scan, net view, echo and deep scan ranges and options; deep scan windows (3) |
| Overlay | Overlay on / off, design, opacity, scan lines, grain, readouts, text size, target marks, mark size |
| Overlay: elements | One switch per overlay element |
| Overlay: custom colours | Hues per role, accent, colour strength and brightness |
| Lore | Needs cyber-eyes |

## Compatibility

- **Preem Night Vision**: replaced - disable it (same key, same job). Nothing of its files is used.
- **NGO - System Reaper HUD**: works together. While a vision mode is on, the HUD's equipment panel steps aside (its
  setting *Night Vision on: hide the panel*).
- As the optics start they stop the game's sunglasses tint and fire overlays on V, which fight the picture (setting).
- The picture switches off in menus, photo mode, scenes and braindances, and comes back after.
- Other mods that change the screen's colour grade may stack with the night or thermal look - not tested.

## Limits and what is unproven

**Nothing is proven in play yet.** Open questions:
- Whether marks sit on the bodies (the projection assumes the chest; Classic boxes are sized for the game's default
  field of view, so a changed FOV or zoom makes them loose or tight).
- Whether the Reaper design's turned frames draw turned, or as squares.
- How the Night City colours sit on the night wash; the grain density; text sizes at different resolutions.
- Modes 3-7: whether Fusion's edges sit on the bodies, whether chrome rings read at range, whether the netrunner's
  trace bar is the right measure, whether Echo's compass is clear in a fight, whether deep scan's windows stay out of
  the way when many targets crowd one side.
- The charge meter in play; the glitch timings against the effect files.
- Enemies' implants show only "at rest" or "running": the game gives no readable charge for them.
- Echo's steps are worked out from how fast people move: the game does not report footsteps.
- **Follow System Reaper HUD** is not wired yet: System Reaper HUD does not answer the question, so this choice falls
  back to the Reaper design and Reaper palette (one log line).

## Logs for bug reports

- `[NGONightVision]` lines in CET's `bin\x64\plugins\cyber_engine_tweaks\gamelog.log`, or in the redscript log under
  `r6\logs\` (setting *Log*, on by default).
- The overlay's own log: `bin\x64\plugins\cyber_engine_tweaks\mods\NGO_NightVision\night_vision.log`.
- Say which mode, design and palette you were in, and your screen resolution.

## Credits

- The screen effects are written from scratch; the game's own effect files were used only as templates for the field
  layout. Nothing of Preem Night Vision or Kiroshi Optics Night Vision is read or used.
- The boot and mode sounds are the game's own Kiroshi zoom sounds (CD PROJEKT RED).
- Frameworks: redscript (jac3km4), RED4ext (WopsS), Codeware (psiberx), Cyber Engine Tweaks (yamashi and team), Mod
  Settings (jackhumbert).
- Full NGO credits: [CREDITS.md](../../NGO%20release/credits/CREDITS.md).

## Source layout

Source: [`mods/NGO - Night Vision/`](../../mods/NGO%20-%20Night%20Vision/) - exactly what Vortex installs. The two halves
talk only through strings and numbers; the agreement is in
[`Night Vision - design/CONTRACT.md`](../../Night%20Vision%20-%20design/CONTRACT.md), the design reasons in
[`DESIGN.md`](../../Night%20Vision%20-%20design/DESIGN.md).

| Path | What |
|---|---|
| `r6/scripts/NGO_NightVision/System.reds` | The engine: the mode cycle, the charge, the getters the overlay reads (`State`, `Targets`, `Events`, `Links`, `Details`, `Ui`) |
| `r6/scripts/NGO_NightVision/Modes.reds`, `Optics.reds`, `Senses.reds`, `World.reds`, `Chrome.reds`, `Deep.reds` | Modes, screen projection, what the optics see and hear, the light reading, implants, deep scan details |
| `r6/scripts/NGO_NightVision/Look.reds`, `Tuner.reds` | The screen effects and their retuning from the settings |
| `r6/scripts/NGO_NightVision/Settings.reds` | Mod Settings |
| `archive/pc/mod/NGO_NightVision.archive` | The effect files (built by `dev_tools/make_night_vision_effects.py`) |
| `bin/x64/plugins/cyber_engine_tweaks/mods/NGO_NightVision/init.lua` | The overlay's lifecycle |
| `.../nv_reaper.lua`, `nv_classic.lua` | The two designs |
| `.../nv_modes.lua`, `nv_m_*.lua` | The mode table, one file per mode |
| `.../nv_parse.lua`, `nv_common.lua`, `nv_palette.lua`, `nv_ink.lua`, `nv_shape.lua` | Parsing the engine's strings, shared logic, palettes, drawing helpers |

Offline test: `dev_tools/test_night_vision.lua` (run by `python -I dev_tools\ngo.py test`). Changes:
[CHANGELOG.md](CHANGELOG.md).
