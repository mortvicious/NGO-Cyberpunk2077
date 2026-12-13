# NGO - Sandevistan 0.3.0

**Status: under development - not on Nexus yet.** Part of the NGO series for Cyberpunk 2077 2.5.

*The implant sets the speed. You decide how deep you go, and you pay for it.*

In the base game the Sandevistan is a button with a timer. NGO - Sandevistan turns it into a craft you learn. There is
no charge and no cooldown any more. Every second inside, every dash and every flick of Kerenzikov raises **Overdrive**.
Stay shallow and you are fast and clean. Push deeper and the implant starts to fight back: it stutters, your aim
drifts, your body wears down. Past each **Fluctuation Point** it overclocks beyond its rating, if you have learned to
let go. A 20-perk tree with its own points is earned only by going deeper. It stays close to the lore: every
Sandevistan keeps its own fixed speed. Depth never makes the implant faster; it changes how well you use the time it
gives you, and what that costs.

![The Sandevistan perk tree (mockup of the in-game window)](../../Sandevistan%20Protocol%20-%20design/tree_mockup.png)

*The tree window, as a browser mockup with the same layout as the game screen.*

## Features

### Overdrive instead of charge
- No charge, no cooldown. Overdrive starts where you left it, rises while the Sandevistan runs and falls when you rest.
- Above 80 you are past safe. Let go there and you take a **come-down** (blur, slowness, a little health). The higher
  you were, the longer it lasts. A health floor (25 % by default) means the Sandevistan never kills V by itself.
- At the cap the Sandevistan refuses to start ("at the limit, let it fall first"), with a short electrical zap.
- The world's slow is your implant's own value, from the first second to the last.

### Fluctuation Points and overclock
- Points at Overdrive 100, 140 and 200, then farther apart each time (gaps x1.5). There is no last one.
- Without the perk *Let Go* the implant throws you out at the first point.
- Past each point the implant **overclocks**: the world slows a step more and V moves a step faster. This is the only
  way to go beyond your implant's speed.

### Depth costs control
- **Stutters**: above 80 the slow drops out for 0.1-0.3 s, then catches again. More often the deeper you are.
- **Aim sway**: above 60 your sight drifts wider and faster while aiming down sights.
- **Smear**: fast camera turns blur the screen at depth.
- Input is never delayed. The cost is in the implant and your hands, not in your controls.

### Phase and Distortion - the long game
- **Phase** is your body's wear: tremor, coughing fits, glitches, failed starts, stray slow pulses. It heals with time,
  faster out of combat (sleeping and waiting count).
- **Distortion** is what the speed does to your mind. It grows with any slowed time on V (Sandevistan, Kerenzikov,
  Deadeye, other mods' slow motion) and with time past the points. It opens the deeper points and the darker forms of
  some perks. It goes away only after in-game days without a Sandevistan installed.

### How it feels (camera and screen)
- An **unwell level**: every tremor, coughing fit, glitch, stutter and come-down makes V more unwell. That drives a slow,
  sick camera sway and the game's drunk screen in three steps, easing back by itself. Phase keeps a floor under it.
- The camera swims more the deeper V runs inside the Sandevistan.
- A short circuit (zap, spark, small jolt) whenever the implant refuses, fails to start or lets go of V by itself.
- Every effect has its own switch under *Feel*.

### One craft: dashes and Kerenzikov
- With a Sandevistan installed, V's dodges and dashes go farther (push x1.35 by default) and carry the Sandevistan
  trail. No dash limit on the ground or in the air, no stamina cost, only a short gap (0.1 s) and the Overdrive cost.
- A dash costs Overdrive (8 by default, also outside the Sandevistan). With no room left under the cap it comes out
  short and the implant sparks.
- Kerenzikov becomes a 0.5 s burst with no cooldown. Each one adds Overdrive and Distortion.

### A 20-perk tree with its own points
- Its own window, opened from a **Sandevistan** button on the game's perk screen. Three branches: **Flicker**
  (movement), **Descent** (depth and the body), **Dead Angle** (guns), plus links between them.
- Its own currency, **Insight**, earned by going deeper: first touches of Overdrive 40 / 60 / 80, new Fluctuation
  Points, time past a point, hard come-downs. Your normal perk points are never touched.
- Tiers open by Reflexes and by the deepest point you have reached. The edge techniques stay hidden until you have been
  that deep.
- Learn with a click, forget with a right click.

### Technique key
- **T** by default (rebindable). It works only inside the Sandevistan and follows the weapon in your hand.
- While the Sandevistan runs, T does not open the phone. Outside it, T is the phone as always.

### HUD
- Three meters on the game's HUD: Overdrive (with the next point and the safe line), Phase, Distortion. Shown only
  while one of them is above zero, unless you set "always shown".
- With [NGO - System Reaper HUD](../system-reaper-hud/README.md) the meters are drawn in its style instead, and the
  mod's own bars step aside.

## What works now (0.3.0)

| Part | State |
|---|---|
| Overdrive drives the game's Sandevistan, come-downs, the longer dash | Played and accepted (2026-12-09) |
| Fluctuation Points and overclock, stutters, aim sway, smear, endless dashes, Kerenzikov 0.5 s | Built; not yet proven in play |
| Phase, Distortion, Insight, Point I, the body's effects, HUD meters | Built; the first body effects did not show in play and were rebuilt on 2026-12-13 - not yet proven in play |
| Camera and screen feel (unwell level, sway, drunk screen, short circuit), no start at the cap, dash needs room | Built 2026-12-13; not yet proven in play |
| The tree window, Technique key, phone kept shut while it runs | Built; not yet proven in play |
| **Perks that do something (9 of 20):** Afterstep, Slipstream, Closing Distance, Slide Burst, Breath Control, Steady Hands, Let Go, Grit, Pre-aim | Built; Afterstep, Slipstream, Closing Distance, Slide Burst and Pre-aim not yet proven in play |
| **Perks still being built (11 of 20):** Shadow Step, Hundred Steps, Flow State, Second Breath, Zero, Angle Lock, Danger Sense, Crossfire Step, Thousand Angles, Momentum Tap, Killing Rhythm, and the dark forms | Visible in the tree; learning them does nothing yet |

## Images

Perk icons, in the style of the game's own Reflexes icons (AI-generated, see [AI disclosure](#ai-disclosure)):

| | | | |
|---|---|---|---|
| ![Afterstep](../../Sandevistan%20Protocol%20-%20design/icons/final/Afterstep.png) | ![Let Go](../../Sandevistan%20Protocol%20-%20design/icons/final/Let_Go.png) | ![Pre-aim](../../Sandevistan%20Protocol%20-%20design/icons/final/Pre-aim.png) | ![Flow State, dark form](../../Sandevistan%20Protocol%20-%20design/icons/final/Flow_State_dark.png) |
| Afterstep | Let Go | Pre-aim | Flow State (dark form) |

Screenshots from the game are still to come.

## Requirements

- Cyberpunk 2077 **2.5**. Phantom Liberty is not needed.
- [redscript](https://www.nexusmods.com/cyberpunk2077/mods/1511) - the scripts
- [RED4ext](https://www.nexusmods.com/cyberpunk2077/mods/2380) - needed by Codeware, TweakXL, Input Loader and Mod Settings
- [Codeware](https://www.nexusmods.com/cyberpunk2077/mods/7780) - the tree window and mod detection
- [TweakXL](https://www.nexusmods.com/cyberpunk2077/mods/4197) - the perk icons
- [Input Loader](https://www.nexusmods.com/cyberpunk2077/mods/4575) - the Technique key
- [Mod Settings](https://www.nexusmods.com/cyberpunk2077/mods/4885) - all options; without it the defaults hold and
  nothing can be changed

Not needed: Cyber Engine Tweaks, ArchiveXL, the rest of NGO. You need a Sandevistan installed in-game for most of it
to do anything.

## Install (Vortex)

1. Close the game.
2. Add the module's zip to Vortex. Name the mod exactly **NGO - Sandevistan** (staging folder = module name).
3. Enable it and deploy.

No load-order rules: it replaces no file of another mod.

Manual install: extract into the game folder (the one with `bin`, `archive` and `r6`). You should end up with:

```
archive\pc\mod\SandevistanProtocol_PerkIcons.archive
r6\input\SandevistanProtocol.xml
r6\scripts\SandevistanProtocol\...
r6\tweaks\SandevistanProtocol\perk_icons.yaml
```

Safe to add to an existing save.

**Conflicts:**
- Other Sandevistan reworks that change its duration, charge or cooldown (for example Time Dilation Overhaul). Pick one.
- Mods that use **T** for something else: rebind the Technique key under *Controls*.
- The NGO-wide list of incompatible mods: [INCOMPATIBLE.md](../../NGO%20release/INCOMPATIBLE.md).

## How to use

1. Install a Sandevistan and start it as usual. Watch the Overdrive meter.
2. Let go before 80 to avoid a come-down, or learn to ride past it.
3. Open the tree: Character -> Perks -> the **Sandevistan** button. Spend Insight there.
4. Inside the Sandevistan, press **T** for the technique of the weapon in hand.

## Settings

Everything is under **Settings -> Mods -> Sandevistan** (Mod Settings). The main page is short. Every number is behind
**Show advanced settings** (in the first category).

**Main page**

| Category | What is there |
|---|---|
| Sandevistan | Overdrive drives the Sandevistan (off = the game's own Sandevistan), V's own time (1.2), Show advanced settings |
| Dash | Longer dash, dash push (1.35), endless dashes |
| Wear | Phase builds up, the body pays, health floor (25 %), stutters, control at depth, Point I opens |
| Kerenzikov | Kerenzikov as a short Sandevistan |
| Feel (camera and screen) | Camera and screen feel, sway strength, drunk screen, short circuit, glitch on a stutter, smear on fast turns, blur past Point I |
| Screens and HUD | Meters on the HUD, tree background opacity |
| Controls | Technique key (T), no phone while it runs |

**Behind "Show advanced settings"**

- *Advanced* categories: Overdrive (rise and fall), Speed (overclock per point, ease), Dash (hold, effect, Overdrive per
  dash, room under the cap, gap), Stutters and control, Perk tuning (Pre-aim, Closing Distance, Slide Burst, Afterstep,
  Slipstream), Phase and Distortion, Insight, Come-down, Point I, The body, Feel, HUD (always shown, step aside for
  System Reaper, place and size), Kerenzikov.
- *Debug*: reveal all perks, unlock all perks, debug strip in the tree, technique test mode (all off by default), log
  dash distances (on), Insight is earned (on).
- *Archived - old speed curve*: the earlier curve where the slow deepened with Overdrive. Kept as a fallback.

## Compatibility

The core rule: NGO - Sandevistan **rides the game's own Sandevistan** - the same state, the same time-slow reason, the
same buff on V - and only sets its numbers. So mods that react to "the Sandevistan is running" keep working without
patches. It never replaces game functions (no `@replaceMethod`). Everything is wrapped, so other mods' changes to the
same functions still run.

**Handled on purpose (detected automatically, nothing to install):**
- **CyberwareEx** - its cyberware button and scan mode; Overdrive sits on top of it.
- **ChipwareExpansion** - its Flash Step's charge cost becomes Overdrive; its neural capacity can still refuse a start;
  its perk screen is left alone.
- **Gemini III** (Shrike, Nightjar) and **RM Gemini II** - their slows step aside while the Sandevistan runs; Gemini
  III's air-dash count is reset for endless dashes.
- **Merc Protocol** - Evasion Streak's slow is cleared when the Sandevistan starts; Emergency Override refills Overdrive.
- **DeadShot** - White Feather's slow is cleared when the Sandevistan starts.
- **Restricted Hardware**, **CyberGhost**, **kinetic** - when they overwrite V's speed during the Sandevistan, it is
  put back on the next tick.
- **Running Man**, **Auto Lower Stances**, **Takedown System**, **Expanded Dual Wielding** - their quick-melee changes
  and refusals stand; Closing Distance only lunges when quick melee was allowed to start.
- **Perk Addition Framework** / **Custom Perk Framework** - detected; the tree uses its own window and its own points.

**Works alongside (reads the same Sandevistan state):** Sandevistan Addons (ghost trails - recommended for the look),
Chrome Stride, Much Better AI, Cyber Enemies, Cyberbane, TF Yggdrasil, Blackwall Suite, Fenix Mantis Blade, the Gemini
HUD, OmniSlide, [NGO - Sprint FX](../sprint-fx/README.md), [NGO - System Reaper HUD](../system-reaper-hud/README.md).

**Modded Sandevistans** (Gemini III, Peregrine, TF Yggdrasil, Blackwall Wraith, RaitoLabs Chronos / Sougenmu, ...) work
as Sandevistans; each keeps its own speed. A separate behaviour per model is planned.

## Limits and what is unproven

- Most of the module is built and compiles, but much of it is **not yet proven in play** - see
  [What works now](#what-works-now-030).
- Eleven perks and the dark forms are visible in the tree but do nothing yet.
- Air dashes still need the game's own air-dash perk.
- Slipstream's evasion is the same against every enemy.
- Phone calls that come in while the Sandevistan runs can be answered once you are out of it.
- The debug strip in the tree (off by default) still holds test buttons, including a probe that does a bare teleport.
  They will be removed before a Nexus release.
- Log dash distances is on by default: one log line per dash.

## Uninstall

1. Leave the Sandevistan (not mid-run) and save.
2. Uninstall in Vortex, or delete the four paths listed under Install.

Your Insight and perk choices stay in the save as unused data and come back if you reinstall.

## Logs for bug reports

- The `[SandevistanProtocol]` lines in CET's `bin\x64\plugins\cyber_engine_tweaks\gamelog.log` (with Cyber Engine
  Tweaks installed), or in the redscript log under `r6\logs\`.
- Your mod list, and what you did just before the problem.
- For a crash: the newest folder in `%LOCALAPPDATA%\REDEngine\ReportQueue`.

## AI disclosure

The 20 perk icons and the 3 dark forms were generated with an AI image model (FLUX.2 klein 9B by Black Forest Labs,
run locally in ComfyUI), using the game's own Reflexes icons as a style reference, then picked, cleaned up and packed
by hand.

**Icon licence note:** the FLUX.2 klein 9B model is under a **Non-Commercial** licence. The icons are therefore not
used for anything commercial: Donation Points stay off for this module unless the icons are regenerated with a model
that allows it (klein 4B, Apache 2.0). Model page: https://huggingface.co/black-forest-labs/FLUX.2-klein-9B

## Credits

- **psiberx** - Codeware, TweakXL
- **jac3km4** - redscript
- **WopsS** - RED4ext
- **jackhumbert** - Mod Settings, Input Loader
- The authors of the compatible mods above, whose public code made the compatibility possible.
- Full NGO credits: [CREDITS.md](../../NGO%20release/credits/CREDITS.md).

## Source layout

Source: [`mods/NGO - Sandevistan/`](../../mods/NGO%20-%20Sandevistan/) - exactly what Vortex installs.

| Path | What |
|---|---|
| `r6/scripts/SandevistanProtocol/Core/System.reds` | The core: Overdrive, Phase, Distortion, Fluctuation Points, Insight, the 0.1 s tick, the log |
| `Core/Overdrive.reds` | Drives the game's Sandevistan state: no charge or cooldown, the speeds, come-down, health floor, the cap |
| `Core/Dash.reds`, `Core/Kerenzikov.reds` | The longer, endless dash; Kerenzikov as a short Sandevistan |
| `Core/Body.reds`, `Core/Feel.reds` | Phase on the body, Point I; camera and screen feel, the unwell level |
| `Core/Perks.reds`, `Core/Moves.reds`, `Core/Technique.reds`, `Core/Control.reds` | The working perks, the Technique key, control at depth |
| `Core/PhoneBlock.reds`, `Core/Compat.reds`, `Compat/*.reds` | Phone kept shut; one compatibility class per mod (both halves: installed / not installed) |
| `UI/TreeData.reds`, `UI/TreeScreen.reds`, `UI/TreeButton.reds` | The 20 perks (list order = save format), the tree window, the button on the perk screen |
| `UI/Hud.reds`, `UI/Settings.reds` | The three meters; Mod Settings |
| `Debug/Probe.reds` | Test probe (to be removed before release) |
| `r6/input/SandevistanProtocol.xml` | The Technique key (Input Loader) |
| `r6/tweaks/SandevistanProtocol/perk_icons.yaml`, `archive/pc/mod/SandevistanProtocol_PerkIcons.archive` | Perk icons |

Design notes: [`Sandevistan Protocol - design/`](../../Sandevistan%20Protocol%20-%20design/README.md) (the internal
names keep "Sandevistan Protocol"; saves depend on them). Changes: [CHANGELOG.md](CHANGELOG.md).
