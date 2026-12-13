# NGO - Sprint FX 0.5.0

**Status: under development - not on Nexus yet.** Part of the NGO series for Cyberpunk 2077 2.5.

Feel V's speed on screen. While she sprints, a blur holds at the edges, speed streaks rush outward and the camera kicks
in the rhythm of her stride. With Chrome Stride's burst (double-tap sprint) it all gets stronger: a second blur, the
view turns warm, a vignette closes in from the first moment and the shake grows the longer the burst runs. The blurs
are the game's own screen effects, so it looks native; you pick which ones by eye in the menu. Every piece has its own
switch.

## Features

### Sprint
- **Sprint blur**: one of the game's own screen effects held while V sprints (default: the game's falling rush), and
  a second one pulsed in a rhythm (default: the game's air-dash effect, every 1.2 s).
- **Speed streaks**: short light streaks at the edges of the screen, moving outward. The middle stays clear for aiming.
- **Camera shake**: the game's own camera kick, in the rhythm of V's stride. Light while sprinting.

### Burst (with Chrome Stride or Running Man)
- **Burst blur**: one more screen effect held on top of the sprint's, and the pulse comes faster.
- **Warm colours**: the whole view takes a warm orange cast.
- **Darkening**: a light vignette from the first moment of the burst, closing in and deepening as it runs.
- **Stronger shake**: grows through the burst to its most.
- The burst page appears in the menu only when Running Man's double sprint is installed.

### Effects you can pick
None, fall rush, dash, charged jump, anesthesia (light / medium), drugged (low / medium), drunk, Berserk distortion,
overclock screen, time bank screen, fish eye, stagger. How each looks is decided by the game's file, not by a number
here.

Hidden in menus, scenes, photo mode, braindances and while loading.

## Images

Screenshots and a short clip are still to come.

## Requirements

- Cyberpunk 2077 **2.5**
- [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107) - the overlay and the timing
- [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511) - the script half (reads the sprint, plays the effects)
- [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380) - needed by Codeware
- [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780) - adds the extra game effects to V's effect list
- [Native Settings UI](https://www.nexusmods.com/cyberpunk2077/mods/3518) - the menu (without it, edit `config.json` in
  the mod folder)

Optional: [Chrome Stride](https://www.nexusmods.com/cyberpunk2077/mods/40023) and
[Running Man](https://www.nexusmods.com/cyberpunk2077/mods/26611) for the burst. With Chrome Stride's "burst on double
tap" off, Running Man's plain double sprint counts as the burst.

## Install (Vortex)

1. Close the game.
2. Add the module's zip to Vortex. Name the mod exactly **NGO - Sprint FX** (staging folder = module name).
3. Enable and deploy.

No load-order rules: Chrome Stride and Running Man are read, not edited, and no file of another mod is replaced.

## Settings

**Settings -> Mods -> Sprint FX** (Native Settings UI). Saved to `config.json` in the mod folder.

**Main page**

| Subcategory | What is there |
|---|---|
| Sprint: blur, streaks and shake | Sprint FX on / off, sprint blur and its held effect, speed streaks and their strength, camera shake and its strength while sprinting, **Show advanced settings** |
| Burst (Chrome Stride / Running Man) - only with Running Man | How fast the burst's effects come in, burst blur and its held effect, extra streaks, warm colours, darkening, camera shake at the most |

**Behind "Show advanced settings"**

- *Advanced - Sprint*: pulsed effect and its rhythm, stride timing, fade out.
- *Advanced - Burst* (only with Running Man): pulsed effect and its rhythm, warm strength, darkening at the start / at
  the most / grows over, shake at the burst's start and how long it grows, stride timing.
- *Debug*: write `sprintfx_log.txt` (on by default).

## Compatibility

- Chrome Stride and Running Man: read from outside (Running Man's double-sprint status effect), never edited.
- Chrome Stride's own "burst sound and screen effect" also plays the game's dash effect when the burst fires. If that
  is too much with Sprint FX's pulse, set one of them to None / off.
- [NGO - Sandevistan](../sandevistan/README.md) has its own camera and screen feel; the two can stack.
- Uses the game's own effect files; it ships none.

## Limits and what is unproven

- In use by the author since 2026-12-04 and tuned in play. The menu layout of 2026-12-13 (burst page, advanced
  switch) is not yet confirmed in play.
- The warm colour, vignette and streaks are drawn over the picture: they cannot blur what is under them. Only the game
  effects blur.
- The darkening's default length (3 s) suits a burst of about that length; set *grows over* to your burst.
- The log is on by default (one line per burst and per sprint of 3 s or more).

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\SprintFX\sprintfx_log.txt` - the settings, V's effect list once per
  session, one line per burst.
- `[SprintFX]` lines in CET's console and `bin\x64\plugins\cyber_engine_tweaks\scripting.log`.
- Say whether Chrome Stride and Running Man are installed.

## Credits

- **psiberx** - `GameUI.lua` from cp2077-cet-kit (MIT, licence file shipped next to it); Codeware.
- **CD PROJEKT RED** - the screen effects are the game's own (not shipped).
- Chrome Stride and Running Man's authors - the burst this reads.
- Frameworks: Cyber Engine Tweaks (yamashi and team), redscript (jac3km4), RED4ext (WopsS), Native Settings UI.
- Full NGO credits: [CREDITS.md](../../NGO%20release/credits/CREDITS.md).

## Source layout

Source: [`mods/NGO - Sprint FX/`](../../mods/NGO%20-%20Sprint%20FX/) - exactly what Vortex installs.

| Path | What |
|---|---|
| `bin/x64/plugins/cyber_engine_tweaks/mods/SprintFX/init.lua` | Settings, menu, the overlay (streaks, warm cast, vignette), the timing of effects and shakes |
| `bin/x64/plugins/cyber_engine_tweaks/mods/SprintFX/GameUI.lua` | Game UI state (psiberx, MIT) |
| `r6/scripts/LocalFixes_Game25/SprintFx.reds` | The script half: sprint / burst state, the camera shake, starting and stopping V's screen effects, registering the extra effects (numbers and strings only to Lua) |

Offline test: `dev_tools/test_sprint_fx.lua` (run by `python -I dev_tools\ngo.py test`). Changes:
[CHANGELOG.md](CHANGELOG.md).
