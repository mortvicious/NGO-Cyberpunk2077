# AGENTS.md - Local Fixes for Cyberpunk 2077 (game 2.5)

Handoff for whoever works on this next. State as of 2026-12-02, 22:30 (the duel work of 2026-12-05 / 06 is in
`Transition to Combat Evolved - plan.md`, Phase 4 - **the current work: item 10 pursuit (the player 12-06 02:22: before 5 + 7; pieces P0-P8 in `Analysis - fast moving V (2026-12-06).md`) - 10a (P0-P2) played 02:37, 10b (P8 tail, P5 cut-off) built 02:55 and P9 the blink (teleport with Sandevistan effects when V flees; chains of 3-4 / 5-10 / 20-40 blinks by rank and implant, paused while she fights; random give-up) 03:10-03:20, played 15:22-16:02 (works, but chasers did not fire) - fire window + review fixes 16:14, played 16:22 (guns fire; long chainers never - likely blades) - landing lead 0.8 s + blades 16:27, played 16:36 (rifles, roofs: 78 no-spot) - roof fallback to the street below + fire window 1.5 s 16:40, not played; side task 18:30 "every street enemy processed" (copies, Streets of Night City, `tough:` log, Cyberbane settings), not played; 19:20 Cyber Enemies' chrome (`Chrome.reds`, awareness on) + teleports only inside V's view, played 19:14 (in view: works; 0 of 42 blinks fired - open); 19:50 `Look.reds` - visible teleports (vanish, path drawn, dash in from the side, appear) + one trail on every fast enemy, played 19:44: ran but the player saw no difference; 20:00 world effects kept alive (instance held, `LFLookFxEnd`) + Oda's trail spawned in the world and moved + menu button *Test the effects* (8 in turn, `look test` lines), played 20:14: nothing showed (no target; world effects draw nothing); 20:40 hack glitch on the enemy's body, world picker, **Sandevistan Addons' ghost copies** on every fast enemy / blink (reflection), Oda's trail weight 1 + mesh fit, ESDE ghost option (off), 17-step test named on screen, played 21:01 (the player sees Sandevistan Addons' ghosts on enemies' own Sandevistan and V; ours: could not ask 85 of 85) - 21:20 lookup by short name + `look:` reason line, played 21:19 (refresh found, flag not - an @addField on a game class is not found by name); 21:40 flag by property list, else its `DavidEnemyGhostTrailStartSandyFX` with our record `LFLook.GhostFx` (`breach.yaml`), played 12-07 00:12 (works: 24 asked); 12-07 00:30 teleports within 20 deg (was 35; main stage 4), every move > 7 m/s of a Sandevistan owner gets the trail + ghosts (`LFLook.Fast`, `lookFast` / `lookFastSpeed`), played 00:23 (crash 00:26:45 during the reload after V's death - engine-only freed object, not attributed); 00:40 chain cut 90 -> 160 m (every chain had ended at 74-128 m), `LFPursuit.Worth` (V alive, landing 3 m+ nearer), not played; crash 20:22 = QuickHack mod (Nexus 38150), not ours; 00:50 **10c** built (P6 move up: `LFPursuit.MoveUp` / `Ups`, lists `up*`, in `LFOrders`; P7 arrival push: `LFPursuit.Arrival` x the breach hold after an 8 m+ move; `ConfigurePursuitUp` 10 values; no grenade to the landing - the command has no position), not played; the player plays the parade + Oda next (read `boss_log.txt`); next: 5 + 7, then 8; item 4 skipped by the player**). Read this first, then the last rows of
`README - how to install in Vortex.md` (the full history, one row per change, newest near the Enemy Tactics rows).

## NGO MIGRATION (2026-12-13) - READ THIS FIRST

**The sources are now one folder per Vortex mod: `mods\NGO - <module>\`** (archive\ bin\ r6\ at the top, exactly what
Vortex installs; the staging folder of each mod has the module's name). Edit there and nowhere else. The old
`Local Fixes - Game 2.5 compatibility\` and `Sandevistan Protocol\` folders are FROZEN copies (gitignored, to be moved
to `_retired\` once the switch is verified) - their paths in the notes below are history; map them to modules:
`LocalFixes_Game25\*.reds`, `EnemyTactics`, `EONC_DetectionStandalone`, `breach.yaml` -> NGO - Enemy Tactics;
`MBAIBridge`, `StrafeTuning` -> NGO - Enemy Tactics MBAI bridge; `CombatAwareness`, the icon archive -> NGO - System
Reaper HUD; `BossFights` -> NGO - Boss Fights; `EnemyArsenal` + `arsenal.yaml` -> NGO - Enemy Arsenal; `WeaponBalance` ->
NGO - Weapon Balance; `SprintFX` + `SprintFx.reds` -> NGO - Sprint FX; Sandevistan Protocol -> NGO - Sandevistan; the
loaders / MBAI file -> NGO - fix for <mod>; the HUD Painter preset -> its own module; **other authors' files we may not
release** (Preem Cyberdeck, Human Shield, Sandevistan Dodge, Limited HUD, NightCorp, Streets of Night City, Sprint Door
Hack, HARDCORE22 + Combat Revolution edits) and `LocalFixes_Personal` -> **NGO - personal (not released)**.
Internal names (`LocalFixes_Game25`, `LF*` classes, settings keys, module `SandevistanProtocol`) are unchanged on purpose
(saved settings and saves depend on them).

**One tool: `python -I dev_tools\ngo.py check [--bare] | deploy [--lua-while-running] | test | verify | zip [module]`**
(see its header). Old deploy / zip / CE tools are in `dev_tools\retired\`. Git repo at the project root (sources,
tools, notes; logs, dumps, zips and the old trees ignored) - commit after each change with a clear message.
Migration state: **switched and verified 2026-12-13** - the 15 NGO mods are installed in Vortex (staging folder = module
name), `ngo.py verify` said ALL EQUAL (133 of 133 files, same bytes), the first `ngo.py deploy` found all 150 files
linked and equal. The old trees are in `_retired\` (archived, never deleted - the player: "don't remove anything, only
archive as fallback"); their three Vortex entries are disabled, not removed. A new module's first install is its zip
(`ngo.py zip <module>` -> install in Vortex); `ngo.py deploy` refuses a module without a staging folder.
Settings declutter applied and deployed 12-13 (short main pages; *Show advanced settings* reveals Advanced / Debug /
Archived; nothing removed). **NGO - Night Vision** built 12-13, zipped (`NGO release\upload\`), **not installed / played**:
replaces Preem Night Vision. One key (F4 + modifier) cycles 8 modes (0 Normal, 1 Night, 2 Thermal, 3 Fusion, 4 Chrome
scan, 5 Net view, 6 Echo, 7 Deep scan) with a glitch; optics power 0-100 (drain per mode, regen, drained-out glitch,
locked below 15); adaptive gain from a light probe; two overlay designs (Reaper / Classic) x two palettes + custom.
Script half `r6\scripts\NGO_NightVision\` (module `NGONightVision`, `NGONVSystem`: State / Targets / Links / Details /
Ui getters, strings only), overlay `NGO_NightVision\*.lua`, effects `NGO_NightVision.archive` from
`dev_tools\make_night_vision_effects.py`. Contract, design and test list in `Night Vision - design\`. The HUD's
`nightVisionOn()` asks ours first, Preem as fallback.

**Public repo (2026-12-13): https://github.com/mortvicious/NGO-Cyberpunk2077** - a filtered MIRROR of this project, never
edited by hand. `python -I dev_tools\publish.py push "<message>"` copies the publishable part into `_public\` (its own
git repo), scans it (e-mails, keys, tokens, the words in the gitignored `.publish_block`), commits and pushes; what stays
private is decided only by `publish.py`'s EXCLUDE list and `"public": false` in `modules.json` (held: the Combat
Revolution fix - credit check, the HUD Painter preset - permission, NGO - personal). **Versions:** semver per module in
`modules.json` (0.x = in development); bump it in the change that ships, add a line to `docs\<slug>\CHANGELOG.md`, then
`publish.py push` + `publish.py release <slug>` (pre-release `<slug>-v<version>` with the zip). Module pages:
`docs\<slug>\README.md`; the repo's front page is `PUBLIC_README.md`. Licence: not chosen yet (all rights reserved).

## Sandevistan Protocol (new mod, 2026-12-09)

A second mod beside the package: V's Sandevistan reworked as deep, learnable dark craft (Overdrive / Phase /
Distortion meters, Fluctuation Points, a 20-perk tree in the game's perk screen). Source `Sandevistan Protocol\`
(archive layout only), notes and icons `Sandevistan Protocol - design\` (read its README first), progress page
`Progress - Sandevistan Protocol.html`, design doc https://claude.ai/artifact/CwV1MZtYPHu4jMi5QZoXrA. Compile both
ways with `python -I dev_tools\check_sandevistan_protocol.py`. State: core state + compatibility patches compile; nothing
in the game. Icons done 2026-12-09: 20 + 3 dark forms made with local ComfyUI (picks in `design\icons\picks.json`,
finished PNGs in `design\icons\final\`, redo steps in `design\icons\HOW TO GENERATE ICONS.md`), packed into
`Sandevistan Protocol\archive\pc\mod\SandevistanProtocol_PerkIcons.archive` (`pack_icons.py`); the outline style is
final, the stencil pass was rejected. 21:45: the tree screen (a button on the perk screen opens our Codeware window;
Mod Settings debug: reveal all / unlock all / strip, all on in the preview) and the in-game probe (`Debug\Probe.reds`,
RUN PROBE in the strip) built and compile both ways; the look in `design\tree_mockup.html`; Vortex zip by
`dev_tools\make_sp_zip.py`; player's guide https://claude.ai/artifact/6FbjXCrHfx4ne9NG23BaWT. Installed through Vortex 12-09; probe played (V faster than normal, world slow + V fast, script turn, blink + knockdown, hearing muffle all
work). 22:30 **phase 1 - played and accepted 23:10** (dash push 1.35; the log measures each dodge start to end); 23:40 **phase 2 in the game, not played** (`Core\Body.reds` Phase on the body + Point I with Let Go, `UI\Hud.reds` three meters, Phase / Distortion / Insight in `System.reds`): `Core\Overdrive.reds` (Overdrive drives the game's Sandevistan state: no charge /
cooldown, come-down, health floor, cut-off at Point I without Let Go) and `Core\Dash.reds` (the base ability: V's standard dash 2-3x
longer, the player's choice). 12-10: the three meters are also on System Reaper (`CombatAwareness\spmeters.lua`, reads `SPSystem.Meters()`; the mod's own bars step aside), on-screen name "Sandevistan" (files keep "Protocol"). Write updates in with `dev_tools\deploy_sp.py` (game closed). Logs: `[SandevistanProtocol]` lines in
CET's `gamelog.log`. Every move of V must look dressed (trail, eased camera, no bare teleport) - polish phase. A side session
(`sp-sounds`) gathers dark sound candidates: `Sandevistan Protocol - design\sounds\`.
Time Dilation Overhaul is off (only Vortex markers left in the game).
**12-13 feel rebuild (deployed 03:59, not played):** the player saw no shake / sway / screen effect at all. Old shakes were hit flinches at bullet strength and the smear a faint colour grade. `Core\Feel.reds` (`SPFeel`, owned by `SPSystem`, updated in its 10 Hz tick): live camera animations through `AnimFeature_CameraBreathing` on `CameraBreathingSick/Medium/Heavy` and `DrillingShakeNormal/Medium/Heavy` (what the game's breathing / drilling status effects apply from script), named screen effects with a timer, the hit flinch (`Kick`), and an **unwell level** (every bodily event `Bump`s it, it fades to a Phase floor) driving a slow sick sway + `status_drunk_level_1-3` - the player's ask: physical effects tied to a slow, dynamic shake / drunk feel. Settings category *Feel (camera and screen)* (`trShake` replaced by `trWeight`). Debug strip TEST FEEL plays every piece by name (`TO TEST.md` F0-F4). Also: no Sandevistan start with Overdrive at the cap (`SPSystem.RefusesOverCap`). Second build (deployed, not played): a dash with no room under the cap goes `dashNoRoom` (0.5) of the game's dodge, part of the room = part of the way (`Dash.reds`, `m_spDodgeRoom`); `SPFeel.ShortCircuit` (zap `quickhack_shortcircuit` + `status_electrocuted` spark + small jolt, pickers `scSound` / `scScreen`) on that dash, every start refusal (`SPSystem.Refused`), a failed start and the throw-out at the cap.

## What this project is

One player's personal mod package, "Local Fixes - Game 2.5 compatibility". It does three things:

1. **Makes three enemy-AI mods work together** on game 2.5 (3.0.88): Much Better AI 3.2 (MBAI), Enemies of NC
   (ENC / EONC) and Combat Revolution (CR, AI-only variant), plus Cyber Enemies on top of ENC.
2. **Adds squad-level behaviour none of them has** ("Enemy Tactics": 16 modules, each with its own switch).
3. **A HUD** ("Combat Awareness" / the "System Reaper" design) and a handful of crash and compatibility patches.

The player's goal, in their words: enemies that are "really challenging, thinking, aware" and lore-accurate - they
should not walk into headshots one by one. Compatibility and performance must be preserved.

## Standing rules from the player

- **Tune harder freely, never easier** unless that exact behaviour was reported as a problem.
- **Every module must be controllable** (a switch, and numbers where it has any) - Settings -> Mods -> Enemy Tactics.
- **Scripts are only written into the game while it is closed.** The player plays between requests and says
  "check", "check logs", "I played", "crash": that means read the logs (routine below), report, fix what is wrong.
- Research first when asked to; otherwise act. Report honestly what is unproven - most things here can only be
  proven in play, and the player is the only one who can play.
- Answers to the player: concise, plain words, no internal names unless they help.

## Where things are

| What | Path |
|---|---|
| Project root (this folder) | `C:\Users\user\Documents\CP2077_LocalFixes` |
| The package (source of truth) | `Local Fixes - Game 2.5 compatibility\` |
| Game folder ("G") | `C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077` |
| Vortex staging (hard-linked into the game) | `C:\Users\user\AppData\Roaming\Vortex\cyberpunk2077\mods` |
| Backups of other mods' files we replace | `C:\Users\user\Documents\CP2077_mod_backups` |
| Personal-only scripts (never released; 2026-12-13) | `Local Fixes - Game 2.5 compatibility\r6\scripts\LocalFixes_Personal\` (V's fire sound mute), excluded in `make_ngo_release.py` |
| NGO release (Nexus zips, one per module; 2026-12-13) | `NGO release\` - built by `python -I dev_tools\make_ngo_release.py` (copies files unchanged; a new source file stops it until placed in its `PACKAGES` list); read `NGO release\CHECKLIST.md` |
| The game's own script source (read-only reference) | `G\tools\redmod\scripts\**\*.script` |
| The game's own data source (read-only reference) | `G\tools\redmod\tweaks\**\*.tweak` |
| Other mods' scripts / data / Lua | `G\r6\scripts`, `G\r6\tweaks`, `G\bin\x64\plugins\cyber_engine_tweaks\mods` |
| Crash reports | `%LOCALAPPDATA%\REDEngine\ReportQueue` |
| Native plugin logs (incl. REDGraph crash stacks) | `G\red4ext\logs` |

Stack: CET 1.38.1 (Lua), redscript (`.reds`), TweakXL (`.yaml`), RED4ext, Native Settings UI, Mod Settings, Vortex.
Not a git repository. The package is rebuilt into `Local Fixes - Game 2.5 compatibility.zip` after every change.

## Vortex profiles (2026-12-04)

| Profile | What |
|---|---|
| **Cyberpunk 2077 - Default** (zxxEQFKl3) | **The main one.** Everything in this file. Combat Evolved and DigitalVixen Core are installed but off here. |
| **Cyberpunk 2077 - Combat Evolved test** (third) | Combat Evolved 5.3.1 + DigitalVixen Core as their author meant them, for the player to compare. Off here: Enemies of NC, Combat Revolution (3 parts), HARDCORE22 + *Local Fixes - Combat and HARDCORE22*, Immersive Shooting AI, Dodging Fix, Much Better AI, the main Local Fixes. On instead: **Local Fixes - Combat Evolved profile** (staging folder of that name) - the package without the ENC / CR loaders, MBAIBridge, StrafeTuning, our MBAI file and the CR data fix, plus `EnemyTactics\combat_evolved_profile.txt` (marker) and `dev_tools\ce_profile_extra` (`LocalFixes_CE\CeSilencers.reds`: silenced shots from V never reach Combat Evolved's shot reader, as Silent Silencers keeps them from the game). Built by `dev_tools\make_ce_profile.py`; compile it offline before switching with `check_ce_profile.py`. Enemy Tactics: all modules off, own `config_ce_profile.json`. `EONC_DetectionStandalone` carries detection + the bridge's perception there. Also `dev_tools\ce_profile_extra\r6\scripts\CombatEvolved\GBP_Scavenge.reds` (crash fix of 2026-12-04 23:54: Combat Evolved pushed dropped items into a list from job threads; made by `make_ce_scavenge_fix.py`, rerun if Combat Evolved updates; Vortex rule: the test-profile package after Combat Evolved). Combat Evolved logs through RedLogger to `r6\logs\mods\CombatEvolved__*.log`. Combat Evolved's settings: `r6\storages\RedscriptConfigFramework\CombatEvolved.json` (copy in `dev_tools\combat_evolved_settings.json`; harder than its defaults; since 2026-12-05 19:36 accuracy 150, difficulty 150, enemy gun damage 4.0, burst pauses 0.2 - `dev_tools\ce_settings_harder.py`, only while the game is closed). |
| Cyberpunk 2077 - CL1 | Old, 0 mods enabled. The player does not remember it - leave it alone. |

**Since 2026-12-05 (the player: "a standalone patch for CE") the CE profile runs two mods of ours**, both built by
`make_ce_profile.py`: the core copy *Local Fixes - Combat Evolved profile* (package minus the ENC / CR / MBAI pieces,
nothing CE-specific any more) and **Local Fixes - Combat Evolved patch** (source folder of that name in the project
root; `dev_tools\ce_profile_extra` is gone): `CeLink.reds` (module `LocalFixesCE`, answers the package's
`CeHooks.reds` - `LFCe.Busy` / `LFCe.Sandy`; without the patch they answer "no"), `CeSilencers.reds`, the
`GBP_Scavenge.reds` crash fix, Enemy Tactics' marker + switch policy (`combat_evolved_profile.json`, a stage
number applied once), `LocalFixes_CE\gunsensical_heavy_moves.yaml` (V keeps sprint / dodge with Gunsensical's heavy guns), `LocalFixes_CE\melee_close.yaml` (2026-12-05 21:11: Combat Revolution's melee edits - approach ticket from 1 m, attack-range sprints, dash, no circling - and the waiting ring a run to 6 m), `LocalFixes_CE\shoot_on_the_move.yaml` (enemies may shoot while sprinting - the game's `NotSprint` out of `Condition.ShootSelectorCondition`, as Combat Revolution does in the main profile) and
**Enemy Implants** (`mods\EnemyImplants`: Enemies of NC's hand-picked cyberware on Combat Evolved's enemies; list from
`dev_tools\make_enemy_implants.py` - rerun if Enemies of NC updates; test `test_enemy_implants.lua` (40); writes `implants_log.txt`). Rules: patch after Combat Evolved and after the core copy. After a Vortex deploy:
`verify_ce_deploy.py` must say ALL EQUAL. While the main profile is deployed, CE-profile changes go into its staging folders only (`deploy_melee_when_closed.py` shows how); `check_ce_profile.py` then takes Combat Evolved and DigitalVixen Core from staging. Combat Evolved's global functions and public state CAN be called from our
scripts (`import GangBattlePower.*`); only wrapping its classes fails. Work plan and progress: `Transition to Combat
Evolved - plan.md` and the page `Progress - Combat Evolved transition.html` (update its DATA block).
While the marker is in the game the deploy tools refuse to write (`--check` compiles what is installed). To update the test profile: change the package, run `make_ce_profile.py`, copy the changed files into its staging folder (or reinstall the zip with Replace), redeploy in Vortex. Switching profiles: Vortex -> Profiles -> Enable, game closed. Vortex restores files it found before it managed a path when a mod leaves - check for un-hard-linked leftovers after a switch (a stale `StrafeTuning\init.lua` of 2026-11-28 came back once).

## The package, by part

**Scripts - `r6\scripts\LocalFixes_Game25\`**

| File | Role |
|---|---|
| `Breach.reds` | The core: `LFBreach` ScriptableSystem, all settings fields, the once-a-second look at the squad (`Evaluate`), the breach decision, counters, the log text (`Event`, `EventText`, `Status`, `GaitLine`). Every other tactics file hangs off it. |
| `Officers.reds`, `Doctrine.reds`, `Punish.reds`, `KillZone.reds`, `Resolve.reds`, `Playstyle.reds` | Officers matter; per-faction breach doctrine; rush when V reloads / heals / hacks; avoid a doorway where two died; commit when V is badly hurt and fall back when nearly wiped; read how V fights. |
| `Grenade.reds`, `Flank.reds`, `Reload.reds`, `CheckIn.reds` | Breach led by an ordered grenade; every second breacher sent to V's side; top-up reloads out of sight; a guard taken down quietly is missed. |
| `GaitMix.reds`, `Melee.reds`, `Evade.reds` | One wrap of `AIActionMovePolicy.Add`: walk / run / sprint mix, melee enemies sprint from > 6 m, curved approach. `Evade.reds` also has the 0.3 s tick that makes the enemy under V's crosshair sidestep. |
| `Temperament.reds`, `Wounded.reds` | Faction temperaments via three status effects; maimed enemies and rescuers (Relentless Live Dismemberment) left out of pushes. |
| `VisionCones.reds`, `CombatAwareness.reds`, `CorpIntel.reds` | Script halves of the HUD (minimap sight shapes, scans, last-mark panel). `CombatAwareness.reds` also has `EffectTimes` / `EffectLines` (see rules). |
| `MbaiBridge.reds`, `MbaiGate.reds`, `SmartEvade.reds`, `EoncPhoenixBridge.reds` | MBAI hop timing scale and gate; V's dodge shakes smart rounds; ENC's kill hacks respect Fenix Rebirth. |
| `Cost.reds` | Times the squad check and the sidestep look with RedFunctions' clock (guarded; "not measured" without it); the figures end the status line. |
| `Squad.reds` | Who is around V for the squad check: the character search (people only, within `lookNear` = 60 m) + the hostile search to the full reach + V's threat list + last second's fighters kept by id. Since 2026-12-03 23:15 one pass of the look is marked on each puppet (`m_lfLookStamp`, declared in `CombatAwareness.reds`) instead of comparing up to 128 ids - that was most of the 1.0-3.1 ms on crowded streets. |
| `SandyAvoid.reds` | Wraps `TryBulletDodgeOpportunity`: a Sandevistan owner with it running makes a shot miss in place. Since 2026-12-04 one gate in front of every in-place avoid, the game's Kerenzikov one too: `avoidActiveRest` 1.5 s per enemy and `avoidChance` 0.5 per shot (the player: too much in-place avoiding). |
| `Blindside.reds` | Item A: an enemy V's camera is not on runs to ~6 m behind V (Sandevistan running: own time x4 + trail; Kerenzikov: x1.6 burst, one at a time; dash: sprint from <= 12 m). Its lists live in `Breach.reds`. |
| `Sight.reds` | Log only: conditions, sight sample (live shapes vs records), "spotted after N s" events. |
| `Discipline.reds`, `Weave.reds`, `Jiggle.reds` | Techniques #2 no open ground under fire (sprint out of V's line while she shoots), #3 dash and fire (no shelter near), #4 micro-strafing (**off by default since 2026-12-05**, both profiles - the player: no purposeless orders while V is unseen; it kept enemies from opening fire); `Jiggle.reds` also holds the cover diagnostic. All lists in `Breach.reds`; #3 and #4 share the 0.1 s tick. |
| `Strike.reds` | Techniques, #1 hit and run from cover: an implant user behind a wall dashes 2.5-4 m to a spot with a line on V, stays 0.9 s (sped up, fires on its own), dashes back. Own 0.1 s tick (`LFBreach.ScheduleStrike`). Lists in `Breach.reds`. Phases: 0 wait for flash, 1 out, 2 shoot, 3 back, 4-6 feint. |
| `Peek.reds` | Four peek variants decided as a strike starts (flag bits): feint, cross to another cover, two at once, flash first. Also the shot check (`ShootEvents.OnEnter` wrap). |
| `CeHooks.reds` | (2026-12-05) `LFCe.On / Busy / Sandy`: the two questions the package asks Combat Evolved through the CE patch (Combat Evolved has the enemy on its own order; its enemy Sandevistan - reason `ceSandevistan` on the one time-dilation slot, no `SandevistanBuff` - is running). "No" without the patch. |
| `Orders.reds` | `LFOrders.Busy`: the one "already on one of our orders" check; `Count` / `Full`: the squad share on our orders (setting, 40 %) (flank, behind V, hit and run, open ground, dash and fire, throwers). Every new order-giving module must ask it at its entry point; micro-strafing is not in it (it gives way itself). Since 2026-12-03 a **boss with its own fight is always "busy"** (`LFBossRule.OwnFight`: rank Boss AND a non-"humanoid" archetype - Enemies of NC promotes many ordinary enemies to rank Boss, those stay in every module); also kept out of the open-ground rule and the move-policy wrap - such bosses belong to Boss Fights. Test a boss with ChromePit's quick start (CET overlay, round 30 = Oda). Since 2026-12-03 23:30 `LFForeign` sits beside the boss rule: an enemy tagged `SONC_NPC` (Streets of Night City moves the squads it spawns with its own engine; **since 2026-12-06 18:30 the switch is off by default** - main stage 3 - and they take our orders: its 3 s combat loop cannot be wrapped, this compiler resolves another mod's class but not its methods, so it may cut ours short) and an enemy whose fight is with someone else (V not in its own threat list - faction fights leave enemies in combat and hostile to V while they shoot at each other) get none of our orders. Two switches in *Memory and orders*; counters at the end of the gait line. |
| `BossBar.reds` | System Reaper's boss bar, script half (2026-12-03 01:30): `LFBossBar` ScriptableSystem, `Bar()` = one string (health, tier, flags, Oda's loop, range, thresholds, name - name last) for the boss on the game's own bar, else the nearest boss / MaxTac from V's threats; wraps `BossHealthBarGameController` (RegisterToNewBoss / ShowBossHealthBar / UpdateHealthValue) to learn the shown name and hide the game's bar while `HideGameBar(true)` was said within 2 s. Drawn by `CombatAwareness\bossbar.lua` (reaper_ng only; its menu entries live in bossbar.lua too). |
| `SmallBoss.reds`, `SmallBossList.reds` | Boss Fights' **small bosses** (2026-12-04): `LFSmallBoss` ScriptableSystem, own 1 s tick over the squad look's `alive` list. An enemy at rank Boss that is a person, not in `SmallBossList` (the game's 83 boss records + mods' boss / cyberpsycho records - GENERATED by `dev_tools\make_small_boss_list.py`, run again after a game update or a mod that adds bosses) and a generic faction soldier by its record name (`Generic`, the same rule as the script's `GENERIC`) gets one Health Multiplier to the setting (450) and an Additive of minus its `MaxPercentDamageTakenPerHit` (the game caps only above 0). Settings from `BossFights\init.lua` (`Configure`), log lines back (`Take`, strings) into `boss_log.txt`. Which mod raises Arasaka's mantis elites to Boss is unknown - this works on the live rank. |
| `SprintFx.reds` | Sprint FX's script half (2026-12-04): `LFSprintFx` ScriptableSystem. `State()` -1 / 0 / 1 sprint / 2 burst (Locomotion = Sprint; burst = Running Man's `DoubleSprint` status-effect tag, which Chrome Stride's double-tap burst rides on - neither mod is edited), `Shake(s)` (the game's `gameCameraShakeEvent`), `Start` / `Release` / `Stop` of V's screen effects by name (start only if not started), `Register()` adds five vanilla full-screen `.effect` files to V's `fx_status_effects` as `lf_sfx_*` (Codeware), `EffectNames()` for the log. Numbers and strings only. |
| `Rush.reds` | (2026-12-05 21:11) **Brawler rush**, both profiles: an enemy with no gun in its hands (blade, bat, fists; an Animal with nothing drawn) sprints at V on our order from 4-30 m (`AIPositionSpec.SetEntity` - the order follows V), zig-zag legs while aimed at, lets go at 2.5 m (its own attack fires); half the squad's brawlers at once; Animals x1.25 own time (`LF_Rush`, only on a free slot, ended with `LFStrike.GiveBack`). Runs on the duel's 0.1 s tick (`DuelTick` serves both). In `LFOrders.Busy`; takes brawlers out of a duel (`LFOrders.BusyOutsideDuel`, `LFDuel.Release`). Lists and settings in `Breach.reds`. |
| `Duel.reds` | (2026-12-05) **Duel mode** - Combat Evolved transition phases 2 + 3: Oda's footwork for every enemy in close combat (crosshair dodges by rank and chrome, runs and gaps, weapon range, melee lunge, some go behind V, helpers). Own 0.1 s tick (`LFBreach.ScheduleDuel` / `DuelTick`); lists and settings in `Breach.reds`; duellists and helpers are in `LFOrders.Busy`, helpers in `LFOrders.Count`. Combat Evolved's nerve via `LFCe.Nerve` / `Bold` (CE patch `CeLinkNerve` / `CeLinkBold`); since 19:10 a duellist fires at V before its next dodge (`LFCe.LastShot` = CE's `GBP_lastShotAt`, or `duelFireWait` 1.5 s). On in both profiles since 2026-12-05 22:00 (CE: policy stage 3; main: `mainStage` 1 in EnemyTactics, applied once; stage 2 at 22:40: fire wait 0.6 s / stand 0.3 s in the main profile only). Without Combat Evolved nerve / boldness come from `LFNerve` (temperament + health, `CeHooks.reds`), and Much Better AI's hop / strafe timers start at least `duelMbaiHold` (6 s) for a duellist (`MbaiBridge.reds` `Duration`). Design: plan, "Phase 2 + 3 together". Second build 2026-12-05 23:00 (plan, "Phase 4"): a `duel:` log line per duel (`tactics_summary.py` 3c), strafe legs facing V instead of an idle stand (step 4), the game's / MBAI's strafe timers x0.4 for duellists (only MBAI's hop held), snap dodges on V's shot / a hit by rank (`ConfigureDuelMove`, 11 values). 2026-12-06: item 6 commit-rush (step 5: a gunman sprints to its close range on V's reload / heal / hack / Sandevistan, then fires) and item 9 two-on-one (`LFDuel.Pin`: teammates off her aim get x1.5 own time when her aim settles on a duellist) - `ConfigureDuelCommit` (8 values). 2026-12-06 01:10 the duel's reach (`ConfigureDuelReach`): start also when it fired at V (3 s, 35 m), near 25 m, aim 6 deg / >= 1 m, ends after 8 s without a line or past 45 m (end 10). |
| `Pursuit.reds` | (2026-12-06) **Item 10 Pursuit** - V relocating fast. P0 log (her track every 0.1 s, `relocation:` lines, charge leaps, tracked-vs-real gap, `height:` probe for roofs), P1 a duel kept through her move (8 s / 70 m), P2 fire at the mover (no commit / behind / strafe while she runs with a line; first-line snap). 10b (02:55): P8 **tail** - Sandevistan / Kerenzikov duellists (elites by chance) run legs at her lead point (position + velocity x 0.5 s) with a burst, then windows to fire (duel step 6; `tail:` lines); P5 **cut-off** - one unseeing enemy per move runs into her path 2 s ahead, duels on a line (lists `cut*`, in `LFOrders.Busy` / `Count`; `cut-off:` lines). P9 (03:10) **blink** - when she flees, Sandevistan / Kerenzikov owners left behind are teleported (`TeleportationFacility`) beside her or her crosshair's point, effect + dash at take-off and landing (`LFBlinkStep`, duel step 7, `LFPursuit.Blinking` in `LFOrders`); each chaser runs a chain (`LFBlinkStep` phase 3 = `Chain`, `m_lfChain*`), paused while she stands (`pursuitChainHold`); the squad gives up after its drawn fleeing seconds (`pvGaveUp` stops blinks, tails, cut-offs). Settings `ConfigurePursuit` (8) + `ConfigurePursuitMove` (10) + `ConfigurePursuitBlink` (10) + `ConfigurePursuitChain` (7; 16:27 `pursuitBlinkLead` - a landing is measured from her position + velocity x lead; 16:14 `pursuitChainFire` - after a landing it fires before re-blinking, re-blink only out of its reach `Reach`; landings on her level with a line, nearer); `LFPursuit.Forget` clears her track and the chase at a fight's end; tails / cut-offs need the duel's tick. Call-outs dropped: `InjectThreat` is a no-op for enemies already tracking V. |
| `Score.reds` | (2026-12-05 22:00) **Fight scorecard**, both profiles, log only: one `scorecard:` event per fight (rounds at V and on target from `TargetShootComponent.HandleBeingShot`, hits / damage on V and V's hits / enemies put down from `ScriptedPuppet.OnDamageReceived`; ends 3 s out of combat or at V's death). Also stamps `NPCPuppet.m_lfShotAt` = the shot record `LFCe.LastShot` falls back to without Combat Evolved. `tactics_summary.py` section 3b compares the profiles. Fields `sc*` in `Breach.reds`. |
| `DeadeyeLoop.reds` | (2026-12-06) Freeze guard for the 12-05 23:24 freeze: the game's status-effect tick re-applied the vanilla Deadeye pair (DeadeyeSE / DeadeyeJustEndedSE) on V without end in one frame. Wraps `ApplyStatusEffectEffector` ActionOn / RepeatedAction / ActionOff / Uninitialize: at most 8 Deadeye calls on V per frame (counters on `PlayerPuppet` - the tick is a job thread; the switch reaches it as `m_lfDeadeyeFree` from `ConfigureQuiet`). Logs to `status_flood.log`. Since 2026-12-07 17:30 also `LFFxLoop`: at most 200 such calls per frame on ANY character (the Oda-fight freezes; the line names the character and record). |
| `Tough.reds` | (2026-12-06 18:30) Log only: the `tough:` line - an enemy that took `toughHits` (6) of V's hits or 2 headshots and still stands: record, rank, % of its health per hit (a cap shows as equal hits), max health, armour, evasion, god mode, Cyberbane tags (`CB_Rival` / `CB_Apex` / ... via Codeware's `DynamicEntitySystem.IsTagged`), Streets of Night City, Reinforcements copy. Called from `Score.reds`' damage hook; switch + number in *V's side* (`ConfigureQuiet`, 5 values). |
| `Chrome.reds` | (2026-12-06 19:20) **Cyber Enemies' chrome.** Cyber Enemies fires its abilities from a 1 s loop reading one stat each (`CE_HasFlashStep` - needs `HasSandevistan` too, `CE_HasRadar`, `CE_HasAWACS`, `CE_HasThreatDetector`); `LFChrome.Pass` (every 2 s from `Evaluate`, in and out of fights, 60 m) gives them by rank and role as per-enemy stat modifiers (`m_lfChrome*` on NPCPuppet; a settings change bumps `m_chromeGen` and takes ours off first): flash step every Sandevistan owner, radar netrunners + corp / police / military officers, AWACS such officer netrunners, threat detector officers+ hostile to V. `Merge`: Cyber Enemies' ability groups onto Enemies of NC's archetypes of 9 characters (Brigitte, elders, 3 security) + Brigitte's HighHealth (TweakDBManager, idempotent; the 44 group names are listed - re-read if Cyber Enemies updates). Teaches: `Cloaked` (Blindside), `Tracked` (Pursuit give-up), `Landed` (snap; `NPCPuppet.OnStatusEffectApplied` wrap on `CE_FlashStepCD`). **`LFSeen`**: every teleport inside V's view - `InView` (yaw <= `teleportView` 35, pitch +-30, line), `Spot`; `LFFlashFix` moves an out-of-view flash step into view or back. `ConfigureChrome` (12 values); `teleportView` (20 since 12-07) rides in `ConfigurePursuitChain` (8); `InViewBy` takes its own limit. Variant records share their base's archetype (no own inline record in `tweakdb.bin`), so they already have Cyber Enemies' abilities. |
| `Look.reds` | (2026-12-06 19:50) **How teleports and fast enemies look.** A blink (Pursuit `Step` phases 1 path -> 6 teleport -> 4 dash ticks -> 5 appear -> 2): `Vanish` (glitch = Johnny's `johnny_teleport_start.effect` spawned in the world via `FxSystem.SpawnEffect` + Codeware's `ResourceAsyncRef.SetPath`; `LF_BlinkShimmer` = `breach.yaml`, the camo shader + sound effectors only; `fx_sandevistan_center`), `Path` (afterimages up a wall / down / from the side, raycast for the drop beside the entry), `Entry` (nav point `lookDashSide` m across her view, in view, clear line), `Emerge`, `Appear`. **Keep every `FxInstance` `SpawnEffect` returns** (20:00: dropped ones most likely never showed; `World` / `EndLater` / `LFLookFxEnd`); `Test` = the menu's 8-step check. `Trails` on the duel tick: any fighter with `HasIndividualTimeDilation()` gets `TrailOn` (Sandevistan events, **Oda's trail** = `ch_oda_sandevistan_loop.effect` added to the enemy's `fx_status_effects` with Cyber Ghost's compiled placement / event mapping - `OdaFit`, and world afterimages every `lookTrailGap`). `ConfigureLook` (12). Flash step: `LFFlashFix.Shown`. (20:40) World effects spawned with nothing to draw on show NOTHING although `SpawnEffect` returns an instance (Johnny's / Oda's effects need their bodies); what shows on any enemy: the game's hack visuals by event name (`Body`, `BodyName`), and **Sandevistan Addons' ghost copies** (`Ghosts`: its public `NPCPuppet.m_davidEnemyAbilityBuffActive` + `PlayerPuppet.DavidEnemyGhostTrailRefresh`, called through Codeware reflection - its scripts are compiled from `red4ext\plugins\DavidProof\scripts\<game version>`, no module); `MeshFit` = ESDE's way of fitting an effect to named mesh components (`randomWeight` must be 1). `ConfigureLookBody` (7; 12-07 `lookFast` / `lookFastSpeed`: `Fast` puts the trail on any Sandevistan owner moving > 7 m/s). |
| `Quiet.reds` | (2026-12-05 23:50) V's focus whoosh muted (`GameObject.PlaySoundEvent` wrap: `time_dilation_focused_enter` / `_exit` on V; switch *V's side*), and the `ignored:` log line for a character V hit or aims at that does not fight her (`LFIgnored`, from `Score.reds` and the duel's crosshair look). `ConfigureQuiet` rides in the duel's hand-over call. |
| `StatusFlood.reds` | (2026-12-05) Freeze guard: hotkey widgets re-read their state at most 8 times per frame from status-effect changes (the 12-04 / 12-05 freezes); a listener on V writes `r6\storages\LocalFixes\status_flood.log` when one record changes 50+ times in one frame (RedFileSystem). Read the log after any freeze. |
| `Storage.reds` | (2026-12-07) `LFStorage`: the ONE RedFileSystem storage of the package (a Codeware ScriptableService asks once per game run). RedFileSystem revokes a storage on its second `GetStorage` call - every log of ours must write through `LFStorage.Open(name)`, never call `GetStorage` itself. |
| `Bosses.reds` | Boss Fights' script half (2026-12-03): `LFBossWatch` ScriptableSystem, `Look()` returns log lines (strings only) for the boss fighting V: camo, Sandevistan, bursts, heals, Oda's loop changes, mask broken, health. Read only. |

**Other mods' files this package replaces (need a Vortex "Local Fixes loads after ..." rule each)**

| File | Why |
|---|---|
| `r6\scripts\MuchBetterAI\Core\Compatibility.reds` | `MBAI_ISAIInstalled()` returns false, so MBAI's flanks and roles are not switched off by Immersive Shooting AI. Keep MBAI's Marksmanship OFF. |
| `r6\scripts\NightCorp\EyeOfRaScanner.reds` | Crash fix: NightCorp's scanner called a native on a component whose enemy was gone. Remake with `dev_tools\make_nightcorp_fix.py` if NightCorp updates. |
| `...\mods\Enemies of NC\init.lua`, `...\mods\Combat\init.lua`, `...\mods\Effect\init.lua` | Loaders rewritten for game 2.5 / CET 1.38.1 (the originals crashed or lost their TweakDB writes). |
| `...\mods\GiveEmGuns\init.lua` | Its `Pools.initialize()` called outside `cal()` (a pcall), so its TweakDB writes are not dropped - without it the mod cloned no weapon and gave enemies nothing. Remake with `dev_tools\make_giveemguns_fix.py` if Give 'Em Guns updates. |
| `...\mods\Sandevistan Dodge\init.lua` | An OS item counts as a Sandevistan by the game's `SandevistanCharge` check as well as by the `Sandevistan` tag (every modded Sandevistan installed here has both, but a later one may not), and it writes `sandevistan_report.txt` (OS slots, which item the hold uses, why a hold did not start one). Remake with `dev_tools\make_sandevistan_dodge_fix.py` if Sandevistan Dodge updates; test `dev_tools\test_sandevistan_dodge.lua` (45). Since 2026-12-05 V's OS slots, HasSandevistan and the item use go through the game-side helper `LocalFixes_Game25\SandyDodge.reds` (`LFSandyDodge`): from CET's Lua `EquipmentSystem.GetData(player)` / `GetPlayerData(player)` came back nil and the stat read 0 on this install. The mod's hold key on keyboard is its own setting (Settings -> Mods -> Sandevistan Dodge -> Controls), not V's dodge key. **2026-12-06: the real reason it never worked was a missing Input Loader** (its key file is in `r6\input`; installed by the player, 0.2.6) - the "HasSandevistan 0 / entry not found" report lines were most likely taken during the loading screen; the report now waits for V's equipment and writes what it sees at the first hold-key press. Any mod with an `r6\input` file needs Input Loader: check `red4ext\logs\mod_settings-*.log` for "no Input Loader mapping uses it". **Since 2026-12-07 16:40 the hold starts the Sandevistan through `LFSandyDodge.UseAnyCharge`** (the full-charge rule read as "any charge" in script); the mod's per-press TweakDB rewrite of that rule (a freeze suspect) runs only when the helper cannot.
| `r6\scripts\STREETS OF NIGHT CITY\SONC_CitizenReactions.reds` | Crash fix (2026-12-04): Streets of Night City's citizen reactions crashed the game ~2 min after loading (dump: `SONC_CitizenReactionSystem.OnCitReactTick` -> `Process`). Our copy keeps the names and does nothing; self-contained, compiles with or without the mod. Original in `CP2077_mod_backups`. Re-check if Streets of Night City updates. |
| `r6\scripts\SprintDoorHack\SprintDoorHack.reds` | Crash fix (2026-12-05 21:53, after a load): Sprint Door Hack's `Door.OnGameAttached` wrap pushed doors into one list from job threads. Our copy hands Register / Unregister to the main thread (DelayCallback). Remake with `dev_tools\make_sprintdoorhack_fix.py` if the mod updates. Original in `CP2077_mod_backups`. |
| `...\mods\PreemCyberdeck\init.lua` | (2026-12-06, not played) Cyber Ghost's quickhacks from Preem Cyberdeck's console (`QH.cg*`: own names, Cyber Ghost's public checks, deck closed before Neural Hijack / Phantom Protocol, Phantom Protocol's start effect + a 0.3 s `focusMode` flick; Temporal Twin cannot be offered) and the console's **System Reaper style** (`HX.RS`, overrides of the author's `AS.*` drawing helpers; switch in the CET overlay window, `console_style.json`). Every change marked `(Local Fixes)`. The file sits at 199 of LuaJIT's 200 top-level locals: add none. Since 2026-12-06 16:18 also: on every load with the deck closed, its endless deck-up restriction (NoSlide etc.) and stealth mask are taken off V - a save made with the deck up kept them (V could not slide). Remake with `dev_tools\make_preem_cyberdeck_fix.py` (reads Preem's file from Vortex staging) if Preem updates; test `test_preem_cyberdeck.lua` (41). Vortex rule: Local Fixes after PreemCyberdeck. |
| `...\mods\HumanShield\init.lua` | Stutter fix (2026-12-05): Shoot with Human Shields' `ShouldEnterSafe` override had the pre-2.5 parameter list, failed every frame and logged ~40 stack traces a second. Our copy takes the parameters as they come. Remake with `dev_tools\make_humanshield_fix.py` if the mod updates. Original in `CP2077_mod_backups`. |
| `r6\scripts\LHUD\core\animators.reds` | Freeze fix (2026-12-04): Limited HUD's fade helper started a new fade on every call, and its hotkey-bar slots and weapon roster call it on every refresh (every status effect change on V, every pause-menu close); a burst piled 150,000 fades onto one widget and the frame never ended. Our copy starts one fade per widget per controller. Remake with `dev_tools\make_lhud_fix.py` if Limited HUD updates. Original in `CP2077_mod_backups`. |

**CET Lua - `bin\x64\plugins\cyber_engine_tweaks\mods\`**

| Mod | Role |
|---|---|
| `MBAIBridge\init.lua` | All data glue, done at load: chase rules, temperament restore, sight mirror, entries, breach / wary / reload conditions, cover spacing, melee tickets, ordered-throw condition, V diagnostics. Switches are constants at the top. Writes `bridge_report.txt` and `vcheck.txt`. |
| `EnemyTactics\init.lua` | Settings menu for the 16 modules, hands them to `LFBreach` every 2 s, writes `tactics_log.txt`. Also the *Fade in fights* slider (`applyFade`, outside pcall; the mods' own values in `fade_original.json`). |
| `CombatAwareness\*.lua` | The HUD. Writes `combat_awareness.log`. `feed.lua`: minimap link - one thing at a time (map OR readout, player 2026-12-02). `vitals.lua`: the whole HUD layer flicks amber when hurt (<= 50 %) and glitches red / drops out when critical (<= 25 %). System Reaper has two generations (`cfg.reaperGen`, chosen in corpcam.lua): `reaper.lua` = legacy, `reaper_ng.lua` = new generation (default since 2026-12-02 20:50) - it reuses legacy's emblem / spine / shroud / dock through `R.parts` and must set the same `U.bay` fields for hudfit.lua. A new CET file goes into `deploy_ca.py`'s list. |
| `StrafeTuning\init.lua` | In-game sliders for enemy strafing and dodging (see the next-round plan: this is the lever for "snappier dodges"). |
| `EONC_DetectionStandalone\init.lua` | ENC's detection speeds (800 / 1300 / 1800, curve 60 m), applied on its own; stands by when Enemies of NC is loaded (the main profile). Without ENC (the Combat Evolved test profile) it also applies the bridge's perception - side rate 0.6, squad join 0.8 s, second call 1.3 s, first round 0.1 s, arms 360 deg/s, side vision >= 100 deg every 5 s; keep in step with the bridge's constants. Test: `dev_tools\test_detection_standalone.lua` (9). On `deploy_ca.py`'s list since 2026-12-04. |
| `BossFights\init.lua` | Boss Fights (2026-12-03), its own settings tab. Oda: switch + five multipliers on his `OdaBoss.*Cooldown.duration` records (21, Oda-only) from the values the mods left (ENC slows several); originals in `timers_original.json` (float compare with tolerance). Writes `boss_log.txt` (settings + fight lines from `Bosses.reds`). Test: `dev_tools\test_boss_fights.lua` (33). Since 01:30 also Oda's **Health x** (default 2) on `Character.Main_boss_oda_stats_inline0.value` (ENC's OdaHP lands there; re-read every 2 s, ENC's new value = new base; `health_original.json`). The per-hit cap is ENC's slider (*Boss Max Damage Cap*: 5 % of max health per hit in this install, Oda 3 %) - not duplicated. |
| `EnemyArsenal\init.lua` | **Enemy Arsenal** (2026-12-03): the weapons the weapon mods add, in the hands of the enemies **Enemies of NC** builds. 3 s after the first frame (every other mod has written by then) it walks the character records, takes each one's loadout **as it stands**, and appends entries of its own to every pool whose weapons are of the same kind: a plain, de-iconified copy of the modded weapon (`LFArsenal.W_*`), the pool's own slot and draw conditions, `minLevel` 0, and a weight that gives the modded guns the share set in the menu. Left alone: anything not `humanoid` (bosses with their own fight, drones, mechs - the `LFBossRule` rule), MaxTac (own switch), dual-wield pools, loadouts holding one fixed weapon. Switching off takes the entries back out. The weapon list is `weapons.json`, made by `dev_tools\scan_modded_weapons.py` over the installed TweakXL files - **run it again after installing or removing a weapon mod**, then deploy. `exclude.txt` keeps a weapon out. Writes `arsenal_log.txt`. Test: `dev_tools\test_enemy_arsenal.lua` (51). **Since 2026-12-06 18:30 also *copied enemies follow their original*** (`copies` switch, own subcategory): 585 enemies that Reinforcements (both parts), Law Enforcement Overhaul and Cyber Enemies add as TweakXL `$base` copies (made before Enemies of NC writes, so they kept the game's tier, brain, abilities, loadouts) take archetypeData, rarity, abilities, primary / secondary equipment, equipmentItems, statModifiers / Groups from their original, except fields the copying mod sets itself; tags merged; off puts the values back. List `copies.json` from `dev_tools\make_enemy_copies.py` (enemy mods only, `ENEMY_MODS` - vendors / companions / quest people of other mods excluded) - **run it again after a mod that adds enemies changes**, then deploy. Item types come back as `ItemType.Wea_*` (before 2026-12-04 05:10 it judged every weapon "not a weapon"). |
| `SprintFX\init.lua` | **Sprint FX** (2026-12-04), own tab: screen effects for V's sprint and Chrome Stride's burst - a held + a pulsed game effect (pickers), speed streaks, warm cast, vignette that grows through the burst, camera shake by stride growing through the burst. Overlay drawn with ImGui (cannot blur; the game effects do the blur). `GameUI.lua` is the same copy CombatAwareness has. Writes `sprintfx_log.txt`. Test: `dev_tools\test_sprint_fx.lua` (55). Player-side only. |
| `WeaponBalance\init.lua` | **Weapon Balance** (2026-12-04), own tab. Modded guns' damage per bullet and fire rate against the vanilla gun they are built on (HARDCORE22 + weapon mods stacked the time between shots to the game's 0.01 s floor, so modded pistols hit for 45-85 % of their base). At 1 s (before Enemy Arsenal's 3 s) it measures each gun and its base live, and puts two modifiers of its own on it (`LFBalance.D_<gun>` DPS multiplier, `LFBalance.C_<gun>` cycle addition; also on `LFArsenal.W_<gun>`); settings change only their values. Rule: rhythm back to the faster of author / base (floor 0.05 s); per bullet = base x the author's ratio held to 0.90-1.35 (raise only unless *Trim*); marksman / precision / sniper keep theirs; class sliders. Also three HARDCORE22 fixes (android dash, EMP electric, SMG gore spelling), each swapped in place only where HARDCORE22's write is there. List: `balance.json` from `dev_tools\make_weapon_balance.py` (offline model `tweak_model.py`) - **run it after `scan_modded_weapons.py` whenever a weapon mod changes**, then deploy. Writes `balance_log.txt`. Test: `dev_tools\test_weapon_balance.lua` (52). HARDCORE22 v2 is installed (enemy health 100 / 120 / 950 flat, armor only on Rare+). |

**Data** - `r6\tweaks\LocalFixes\breach.yaml` (status effects `LF_BreachPush`, `LF_Wary`, `LF_ReloadNow`,
`LF_TemperAggressive/Defensive/Cautious`), one CR yaml fix, `arsenal.yaml` (Enemy Arsenal's four equipment bases and its pool-entry base), the HUD's icon archive and HUD Painter preset.

## How to work here

(2026-12-13: steps 1-5 below are now `ngo.py`: edit in `mods\NGO - <module>\`; `ngo.py test` runs every test below
from a merged copy of the modules; `ngo.py check` compiles; `ngo.py deploy` writes (game closed; the background
wait-then-deploy pattern still applies); `ngo.py zip` makes the zips; then README row + git commit.)

1. Edit files **in the package**, never in the game folder.
2. Run the offline tests from an empty temp folder with the 32-bit PowerShell
   (`C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -File dev_tools\luarun32.ps1 <test>`):
   `test_enemy_tactics.lua` (123 checks), `test_detection_standalone.lua` (9), `test_mbai_bridge.lua` (165), `test_enc_loader.lua` (10), `test_boss_fights.lua` (33), `test_enemy_arsenal.lua` (42), `test_weapon_balance.lua` (52), `test_sprint_fx.lua` (55), `test_preem_cyberdeck.lua` (41), CE patch: `test_enemy_implants.lua` (40); HUD:
   `powershell -File dev_tools\run_tests.ps1` (must end `ALL PASSED`).
3. While the CE profile is deployed: `python -I dev_tools\check_main_profile.py` compiles the package against the main profile offline (its mods from staging), `check_ce_profile.py` the CE set. `python -I dev_tools\deploy_reds_checked.py --check` - compiles the package's scripts together with everything
   installed (about a minute; allowed while the game runs; writes nothing). A pass is remembered with a
   fingerprint, so the later deploy is instant.
4. Deploy with `python -I dev_tools\deploy_all.py` - **refuses while the game runs**. The player restarts the game
   within seconds of closing it, so start a background command that waits for `Cyberpunk2077` to exit (poll every
   2 s), sleeps 3 s, then runs `deploy_all.py`; you are notified when it finishes. Read its output and check the
   lines say `package / staging / game all equal`.
5. Add a row to the README table (what was seen, what changed, what is not proven) and rebuild the zip:
   `python -I dev_tools\make_zip.py`.
6. Update the two Claude Docs when the picture changes (links at the bottom).

Patching tip: bash heredocs break on Python with quotes. Write a patch script with the file tool and run it with
`python -I`. Patch scripts assert each anchor is found exactly once. Copy the target to the scratchpad first: an
`open(p, "w", ...)` that fails on a bad argument has already emptied the file (happened 2026-12-01).

## Hard rules learned the expensive way

- **No TweakDB writes inside `pcall`** in CET 1.38.1 (they silently fail).
- **At most 12 parameters per call from CET's Lua into a redscript method** (2026-12-05): a `ConfigureDuel` with 21 killed the game at the main menu with no crash report (the settings push). Split such calls; `test_enemy_tactics.lua` checks it.
- **CET's Lua allows 60 outside variables per function.** `buildMenu`, `updateHudPieces` and the bridge's big
  functions are near it: put new menu parts and helpers in their own functions.
- **Lua must never be handed short-lived game objects** (status effects above all). Lua keeps them until its
  memory sweep; one that ends meanwhile is destroyed by the sweep and crashes the game (crash of 18:55 on
  2026-12-01). Read them in a redscript helper and return numbers or strings. The tests error if Lua asks for
  effect objects.
- **Do not attribute a crash from log timing.** Name the function first: `dev_tools\name_native.py <rva>`, then
  `name_native2.py`; `peek_crash_site.py` dumps the bytes; `dump_stack_modules.py` reads a dump. When the stack runs through the script VM, `stacknames.py <dmp> <rsp> <script folders>` names the script function that was running from the name hashes the dump keeps (found the Streets of Night City crash, 2026-12-04). `unwind_dump.py <dmp> [thread ids]` gives real call stacks (x64 unwind data from the files on disk); a plain stack scan shows stale frames (it wrongly put VENOM X-1 on the main thread in the 2026-12-04 freeze). A freeze: while the game still hangs, write a dump of it (MiniDumpWriteDump, flags 0x1065, ~190 MB, into `freeze_dumps\`) before the game's own 120 s watchdog closes it. Better: keep `python -I dev_tools\freeze_watch.py` running in the background while the player plays (2026-12-07) - it spots the hang itself (main thread quiet 12 s, game still busy) and writes a small dump, a heap dump (effect records) and a second small dump; log `freeze_dumps\watch_log.txt`. Four freezes on 12-07 (01:20, 02:09, 15:08, 16:45), all at the Oda fight in Play It Safe (q112), named as the engine's `[U]/EffectorSystem/Tick` (16:45: that thread pushing into a queue under a lock); not attributed. The watcher missed 16:45 (main thread not fully quiet); since 17:30 it also fires on Windows' "not responding" mark held 15 s. A
  `cyber_engine_tweaks.asi` frame at the bottom of a stack means nothing by itself (CET hooks every script call);
  many CET frames above a free means Lua's sweep. Ask whether the player closed the game before analysing a crash
  they did not report (closing from the tray leaves a crash report). Details in the auto-memory
  `cp2077-crash-triage`.
- **Never remove or replace what the game put on an enemy** (packages from its ability list). Carry changes on a
  status effect of our own.
- **Who is a fighter:** hostile to V and in combat - nothing else. The game's "crowd" and "civilian" marks are
  wrong for Crowd Gangers' street gang members.
- **A straight navigation route is ONE point** (the far end). Accept `ArraySize(path.path) >= 1` and add the
  distance from the start to the first point.
- **Scripts of other mods:** only public things; guard with `@if(ModuleExists("..."))` and give the "not
  installed" twin. Wraps chain; MBAI swaps move-policy records before our wrap sees them, so recognise a move by
  what it is, not by a record name.
- **Search for characters with the game's NPC filter** (`TSF_NPC()`), never `TSF_Not(Obj_Player)`: the broad search
  returns cars and devices too and drops people on a crowded street (squads of 7 counted as 0, 2026-12-01).
- **Much Better AI owns strafe and hop timing** for every human enemy fighting V (`Evasion.reds`, by rank). Data
  values for `StrafeCooldown*` (Combat Revolution, Strafe Tuning) only reach the others. Our lever is the cooldown wrap
  in `MbaiBridge.reds` (names `OutOfLineOfSightDodge`, `Strafing`, `StrafingHit`, `StrafingEvade`,
  `MBAICombatStrafeCadence`).
- **TweakXL `$base` copies are made at load**, before CET mods write: a CET change to a base record never reaches
  records cloned from it (MBAI's `MBAI.Vision*` presets from `Senses.*`). Write the copies too.
- **Compiler "constant pool error: definition not found"** (2026-12-02): came from `@addField(LFBreach)` lists and
  counters in a new file - declare new `LFBreach` fields in `Breach.reds` itself. Also: `AIShootCommand` has no caller
  anywhere (game or mods) - do not rely on it. Bisect such errors by stubbing function bodies (`--check` is ~30 s).
- **`dev_tools\deploy_ca.py` deploys only the files on its list** - a new CET file must be added there (Strafe
  Tuning was missing until 2026-12-01). After a deploy, check every changed file says `all equal`.
- **Check an entity is attached** before asking it anything; use the player's game instance where possible.
- **Orders to enemies** (`AIThrowGrenadeForcedCommand`, `AIMoveToCommand`) work in fights on this mod list, MBAI
  steps aside while one is active. Always have a time limit and a fallback to the old behaviour, keep every order
  on a list until it ends (an untracked order has no limit and other modules give the same enemy a second one), and
  check `LFOrders.Busy` before giving one (2026-12-02 cross-check).
- **An enemy has ONE time-dilation slot.** The game sets an enemy's Sandevistan speed once per action and never again:
  clearing our burst with a bare `UnsetIndividualTimeDilation` left it at x1. End ours with `LFStrike.GiveBack(npc)`.
- **Enhanced Detection Memory** (installed) makes V's position stay "known" for 30 s after she is lost (game 15 s fade,
  no hold): every "lost track of V" rule (`NotMinAccuracyValue0dot*`: the bridge, CR, ENC) fires much later than its
  comment says. Combat Revolution's loader rewrites `Condition.CatchUpAccuracyCondition.OR` (the bridge adds the
  instant-push clause back).

## Checking a play session ("check logs")

Start with `python -I dev_tools\tactics_summary.py` (reads everything below since the last deploy - `deploy_all.py`
stamps `dev_tools\last_deploy.txt`; `--since "YYYY-MM-DD HH:MM"`, `--hours N`, `--all`). Open the raw logs for
whatever it flags. Read, in this order (PowerShell; filter by time since the last deploy):

1. Is the game running; newest folder in the crash-report queue; `[crash]` lines in the newest
   `G\red4ext\logs\redgraph-*.log`.
2. `G\...\mods\MBAIBridge\bridge_report.txt` - written at each start. Lines with `NOT loaded`, `SKIPPED`,
   `FAILED`, `not wired`, `not found` are problems.
3. `G\...\mods\EnemyTactics\tactics_log.txt` - one line per event; `status` lines every 20 s in a fight (squad
   size, faction, temperament tally, maimed / rescuing, "near but not counted", and the seconds without a breach
   by reason); the gait line at the end of each event line carries all counters (orders vs results for reloads,
   grenades, flanks; melee sprints; sidesteps; curved approaches; why nobody was sent around).
4. `G\...\mods\CombatAwareness\combat_awareness.log` - HUD state, `lua sweep`, `whole HUD`, `cones:`.
5. `G\...\mods\MBAIBridge\vcheck.txt` - V's state after loads and deaths.
6. `G\bin\x64\plugins\cyber_engine_tweaks\gamelog.log` - other mods' lines (Crosstalk names the squads around V).
7. `G\...\mods\Sandevistan Dodge\sandevistan_report.txt` - only when V's own dodge Sandevistan is in question: V's OS slots after each load and the reason a hold did not start a Sandevistan.

Counters reset when a save loads. A zero means "did not fire", not "broken": say which.

## State of the modules (2026-12-01, 20:15)

| Module | In play |
|---|---|
| Breach, officers, doctrine, punish pushes, kill zone, commit / fall back, playstyle postures, gait mix | Working, seen many times |
| Faction temperaments (status-effect version) | Working: squads show as defensive / aggressive and stay so |
| Relentless awareness (maimed, rescuing) | Working |
| Breach grenade | 6 of 6 thrown among buildings, 1 of 4 on an open street. Fix deployed 20:13, **not played**: ordered throws no longer need V to be behind something |
| Different doors (flank) | Working since the route fix; 4 of 6 ran out of time on a street. Time now scales with the route, **not played** |
| Reload discipline | Working (20 told / 7 started) |
| Sidestep under the crosshair, curved approach | Fire (5 and 71 in one fight). Whether they look right is the player's call - not yet said |
| Melee sprint | Never counted: the melee enemies met so far already sprint. Their approach now gets the curve, **not played** |
| Missing check-ins | **Never tested** |
| Street gangers counted as fighters | Cause found 21:10: the character search, not the rule (cars and devices crowded people out). Fixed in `Squad.reds` / `CombatAwareness.reds`, **not played** |
| Dodge when aimed at (item B) | Standing enemies dive too, MBAI hops x0.3 and strafes x0.6, more at once, in-place Kerenzikov dodge rarer. Deployed 21:12, **not played** |
| Whole HUD setting | Toggled by the player; no feedback yet |
| Cover spacing | In; nothing in the log can show it |
| Minimap sight shapes | Scale measures correctly; look not confirmed by the player |

Crashes: NightCorp scanner (fixed by our copy of its file), our own status-effect objects in Lua (fixed), the
19:18 report was the game being closed from the tray. The freeze of 01:42 on 2026-12-01 is unexplained; if it
freezes again ask for a memory dump from Task Manager before closing. Extended Character Creation is switched off
at the player's wish (`enabled=0` in its ini).

Open decisions with the player: switch Cyberbane's morale back on (nobody flees today); how to publish (their
leaning: patches and Enemy Tactics as mods with the other mods as requirements, plus a Vortex Collection for the
exact setup - three files that are edited copies of other authors' files need permission or a rewrite first).

## The other mods, in one line each

- **Combat Revolution (AI-only):** data only. Eager chasing, melee commits, very frequent dodges and strafes.
- **Enemies of NC:** Lua writing data at load. Loadouts by tier (officers: Sandevistan, Kerenzikov), pushes out
  of cover, melee chains, grenade tuning.
- **Cyber Enemies:** more cyberware abilities on ENC's loadouts.
- **Much Better AI 3.2:** scripts + native plugin. Each enemy's next move near V (footwork, sidesteps while
  strafing, "make room"), squad roles (flank, suppress, protect, grenadier), cover choice, the whole stealth stage.
  Settings in its `settings.json`: capability doctrine is on with optical camo, tech charge, and (since 2026-12-05 21:11) charge jump and berserk enabled.
  Since 2026-12-05 21:11 also Charge Jump and Berserk on (`dev_tools\mbai_melee_caps.py`, only while the game is closed). Stealth: `StealthDetectionStrength` 2.4 (its default 3.0), `StealthAlertedMult` set back to 2.5 on 2026-12-02 (was
  1.15; the player: "they should spot me faster"). Backups in `Documents\CP2077_mod_backups`.
- **Night City Living Streets (37465, installed 2026-12-03 23:15):** crowd reactions, bump and stare fights, police walk-ups, hurried traffic. Chained wraps only; its `Compat.reds` knows Immersive NPCs, Cyberbane and Street Sense by reflection, but not Street Life or Streets of Night City - Street Life's recommended settings are **set** (2026-12-03 23:26): gang tempers, stalkers, hangout bumps, unstick, sidewalk dodge, stares and brisk walking off; `bumpFightChance` 10, `bumpTalkChance` 30. Mod Settings keeps them in `red4ext\plugins\mod_settings\user.ini`, section `[NightCityLivingStreets.NCLS_Settings]` (Vortex does not own that file; the file as it was is in `Documents\CP2077_mod_backups`). Change them in game under Settings -> Mods -> Living Streets.
- **Shoot with Human Shields (40094) / Body Shield (10533):** V holds a living enemy or a body in front of her. A held enemy gets no order from us (`ScriptedPuppet.IsBeingGrappled` in `LFForeign`). How fast a hostage struggles free is Enemies of NC's `GrappleStandDecisions` replacement unless Human Shields' *no time limit* is on.
- **Player-side only (no effect on the enemy work): Immersive Stances (35696), Auto Lower and Pistol Stances (37703), Sandevistan Dodge (37696), Chrome Stride (40023), Gameplay Restrictions Unlocked (10946).** The first two both pose V's weapon and do not know each other; the last rewrites the game's `GameplayRestriction.*` flats.
- **Street Life (40195, installed 2026-12-03 23:07, `r6\scripts\FinalCut_StreetLife_GeminiClaude`):** crowd groups, jaywalking, NCPD beats, gang patrols and district scenes. Three wraps, no data, no `@replaceMethod`. It cancels its own orders and hands its people to the game before any fight (`ReleasePartyToEngine`), so they are ordinary fighters for us from that moment. Paces its walkers with individual time dilation (`SLGC_Pace`) - the slot our bursts use.
- **Streets of Night City (16.4.1, installed 2026-12-03):** scripts only, no data. Spawns neutral and armed faction squads, vehicle patrols, mechs, drones, outposts and turf wars, and runs its own squad tactics on them (`LFForeign` keeps our orders off them). Its *Max Active Groups* (default 4) is the cost lever. Its street Smasher is invulnerable below 25 % while Arasaka and Trauma Team are called.
- **Crowd mods (all gate on `IsCrowd()`, none reaches a fighter):** Crowd Variety Restored, Crowd Voice Unlocked, Crowd Props Restored, Crowd Walks Restored (the only one with data: `Crowds.*`), Crowd Umbrellas Restored, Crowd Seat Overlap Fix, Immersive Audio Distance, Crowd E3 2018 Restored, Crowd Gangers (its gangers do fight), LifeNPC, Spawned NPC Post Combat Fix, StreetLocationSystem.
- **Sandevistan Addons (36216) / ESDE (33925), installed 2026-12-06:** Sandevistan ghost trails. Sandevistan Addons also draws ghost copies on enemies (its *Enemy Sandevistan trails* switch) and plays its own activate / deactivate audio (ENABLED buttons on its AUDIO tab - the player keeps their own Sandevistan sound mods); ESDE ghosts V and Oda only and plays Smasher's dash sound in third person. The player prefers Sandevistan Addons' look. Sandevistan Addons ships scripts for 2.31 and 2.5 under its plugin folder; the offline checkers take only `2.5`.
- **Immersive Shooting AI:** enemy accuracy. **Enemy Vision:** sight numbers (mirrored into MBAI by the bridge).
- **Cyberbane:** rivals / apex squads. **Relentless Live Dismemberment:** limb survivors. **Crowd Gangers:**
  street gang members that fight. **NightCorp BlackOps Cyberware:** player cyberware.

## Next round - the plan

Order agreed in the doc "Enemy tactics: next round": things that cannot break a fight first.

**Order agreed with the player on 2026-12-01 20:30:** 1, 2, then B, D, A, then 4 + 5 + C, then presets (3, moved
last so they cover the new numbers), then 6. Check the logs against the unplayed items after every session.
**Done:** 1 and 2 (20:45; cost seen in play: 0.2 ms per squad check, clock step 0.003 ms). **B deployed 21:12,
not played** - see the README rows of 21:12; read *standing: N moved / N did not* and *looked at N: search / threat
list / kept* in the next session. **B seen working 22:36** (standing dives move, Sandevistan avoids fire, street
gangers counted). **D written 22:55** (bridge `perceive`: MBAI presets get the live detection speeds - they most
likely held the game's 400; mirror floors; side rate 0.6; forward cones; 60 m curves; squad join 0.8 s; first round
0.2 s; arm turn 260) - confirmed 23:29 ("an ordinary enemy in combat had 400", now 1800). Fixes 23:55: grenade wait
6 s (config migration for old defaults in EnemyTactics), hostile-only search beside the general one (the general stops
at 128). **S deployed 2026-12-02 00:10, not played:** sprint to cover from 7 m (bridge swaps SprintToCover's
conditions), MBAI's pursue / contact approach 70 % sprint, ring moves 50 % run, ENC pushes 8 s / Sandevistan 5 s.
Read the gait line's *sprints without a line of fire* / *ring moves run* and the bridge's *sprint to cover* line.
**K deployed 00:30, not played:** bridge `coverHold` - leave cover to chase needs the chase ticket, not cautious,
not wary, V lost ~5 s (breachers / reckless at once); ENC's push out of cover V lost ~2 s; covers from 5 m; reselect
3 s; give up a cover after 1 hit. Status line now counts *in cover now / fighter-seconds* (no baseline before K).
**Not changeable from scripts:** listing covers, sending an enemy into a cover. **Next: W (sight by daylight,
weather, light)** - nothing played since S. Then two items added at 22:05 (player: "dodge, dash, sprint, strafe,
covers more and a lot") - **S: sprint more** (gait mix, the bridge's "sprint: never while V is in sight" chase rule,
EONC's sprint out of cover, CanSprintHarass) and **K: use cover more** (MBAI cover choice, the game's cover tickets
and cooldowns, EONC's pushes out of cover work against it) - then **W: sight by daylight, weather and light** (the
player, 2026-12-01 23:05, placed after S and K) - then A. Table in the next-round doc, "Next steps".

**W, as agreed in outline:** one module owns enemy sight - it reads the base values Enemies of NC, Combat Revolution,
Much Better AI and the bridge set, and writes the final ones for the conditions (Enemy Vision, which only switches
day / night at 22:00 / 05:00 on 4 values, would be switched off so the two do not overwrite each other). Inputs:
time of day as a smooth curve (dusk and dawn), weather (rain, fog most - by range more than angle, sandstorm,
toxic fallout), indoors (no weather, no darkness), and "no real lights near V" if a script can measure it at all
(research first; say plainly if not). Outputs: side angle (floor 100 deg - the player: "80 too low"), range,
detection speed. Officers, corpo security and MaxTac lose less (better optics), like the bridge's rank factors.
Rough targets (ordinary enemy's side vision): clear day 135 deg / 100 % range / 100 % speed; dusk or clear night
~115 / 80 / 85; night + rain ~105 / 65 / 75; night + fog 100 / 50 / 70. Its own switch and numbers in a menu.
Risk to check first: enemies already spawned may take new sight values only when their state changes.
**Researched 2026-12-02 00:50 - design in the next-round doc, section "W: sight by daylight, weather and light":**
inputs `GameTime.Hours/Minutes`, `GetRainIntensity()`, `GetWeatherState().name` (Codeware in redscript), and
`IsEntityInInteriorArea(entity)`; light near V cannot be measured (only a heavy Codeware lamp index - not
planned). Enemies copy a preset's shapes when it is applied: change the flats, then re-apply the current preset
on nearby fighters (`UsePreset` via `@addMethod(SenseComponent)`, never while a secondary preset such as Blind is on;
it resets other mods' per-enemy overrides). Detection speed goes through one modifier on V's `Visibility` stat -
per-enemy detection multipliers are overwritten by the game, MBAI, They Will Remember and Crowd Gangers. Two
in-game checks before building (a shape change reaching an enemy that keeps its state; whether the game's
`DayNight_MultCurve` already lowers detection at night), and the player decides: Enemy Vision off, the hours.
**Logging for both checks deployed 2026-12-02 15:15 (`Sight.reds`):** status lines end with *conditions* and a
*sight sample* (live shapes vs records, STALE when they differ); *sight: spotted after N s from first notice* events
carry time, weather, rain, indoors, V's visibility. The summary tool averages spotted times by day / night.

1. **Session summary tool** (`dev_tools\tactics_summary.py`): done.
2. **Cost measurement:** done (`Cost.reds`).
3. **Presets** (Lore / Hard = today / Brutal) in the Enemy Tactics menu; numbers proposed in the doc, untested.
4. **Officers and factions decide the tools:** grenade / flank / reload discipline per doctrine; none while
   leaderless.
5. **A grenade instead of nothing** when V is cloaked or in slowed time.
6. **HUD lines for tactics** (grenade ordered, breach incoming, check-in countdown).

**Added by the player on 2026-12-01 (their words condensed) - do these in this round too:**

A. **Get behind V, fast, when V is not looking.** Some enemies - Sandevistan, Kerenzikov and dash users - should
   try to reach V's back while V does not see them.
   - Start from `Flank.reds`: `Spot` builds a side spot from the first breacher's line; add a spot from V's own
     facing (150-180 degrees), 5-7 m out, same route and kill-zone checks, same `AIMoveToCommand`.
   - "V does not see them": the camera, not V's body - e.g. `GameInstance.GetCameraSystem(game)
     .IsInCameraFrustum(npc, ...)` (NightCorp's file uses it) or the angle to the camera's forward.
   - Pick by stat: `HasSandevistan` (already read in `Breach.reds`), Kerenzikov and dash abilities
     (`Ability.HasKerenzikov`, `Ability.CanDash` - look up the stat names). Research how an enemy's Sandevistan
     is switched on, so the run can use it (CR relaxed `SprintHarassCondition`; ENC gives `CanSprintHarass` to
     fast tiers).
   - Not tied to a breach: its own trigger, rest time and count, its own switch.

B. **Snappier dodge and strafe when V aims.** They hold still too long. Dodges, dashes and strafes should come
   sooner and more often - and move the enemy for real, so V misses because the target moved.
   - The player separates this from **"avoiding"**: the enemy stays where it is and the bullet misses although
     the crosshair is on its head. That should stay, a bit less than now, and should keep working for
     Sandevistan and Kerenzikov users. **Decided by the player (2026-12-01, 21:45-21:55):** movement first -
     "dodge, dash, sprint, strafe, cover, a lot, instead of just avoiding". Avoiding stays for Kerenzikov owners and
     for Sandevistan owners **only while their Sandevistan is switched on**, less often than before. Keep Combat
     Revolution's Kerenzikov on ordinary enemies (the player likes their fast flanks). Done 22:00: moving Kerenzikov
     dodges tried first (Strafe Tuning), `SandyAvoid.reds`. The Kerenzikov in-place rest is a copy of the shared
     dodge cooldown: raising it delays the moving dodges too - use the order, not the rest.
   - Levers that exist: `StrafeTuning\init.lua` (strafe 3.0 s, after a hit 1.0 s, evade-on-aim 0.1 s and
     60 degrees, dodge 1.5 s, dash 1.0 s, 2 dodgers at once, Kerenzikov and Sandevistan dodge speeds - these
     were deliberately softened from CR's 0.01 s; the player now wants them livelier), `MbaiBridge.reds`
     `HopScale()` 0.5 (MBAI's hop timing by rank: trash 14 s ... MaxTac 2 s), `Evade.reds` (4 s per enemy, one per
     0.6 s, look every 0.3 s).
   - First find out which actions displace and which do not: the game's strafe-evade is a 2 s WALK circle (slow),
     dashes move 3-4 m, the Kerenzikov "bullet dodge" is in place, the car-dodge dive (our sidestep) moves.
     Then shorten the cooldowns of the ones that move, raise the number allowed at once, and lengthen the
     in-place one a little.

C. **More variety when they approach V's cover; more grenades and abilities.**
   - Movement: today it is walk / run / sprint, a curve, a sidestep, a flank. Ideas within reach: approach in
     two legs with a halt at a side spot (the flank machinery), smoke thrown before a push (a smoke-capable
     thrower exists in the grenade code), different patterns per temperament.
   - Grenades: breach grenade rests 25 s; MBAI's grenadier has its own gap (`FireteamGrenadeGlobalGap` 3.0);
     the bridge gave flash and smoke to nine ENC ability groups. Shorter rest, a grenade outside breaches
     (item 5 above), and item 4 (who throws) all raise the count.
   - Abilities: MBAI's capability doctrine has more than the two that are on; ENC and Cyber Enemies give
     Sandevistan, Kerenzikov, camo and charge jumps. Find which exist on this install and what gates them
     before turning anything on.

D. **Enemies perceive more.** Wider horizontal view, faster reaction, attention that starts growing from farther
   away.
   - Three layers set sight today, and they must stay in step: the game's own sense shapes (`Senses.*`, tuned by
     the Enemy Vision mod), `EONC_DetectionStandalone\init.lua` (detection speeds: relaxed 800, alerted 1200,
     combat 1600; curve to 50 m; medium peripheral range 30 m), and Much Better AI's stealth stage with its own
     shapes (`MBAI.VisionClosePeripheral`, `MBAI.Vision<Tier>MediumPeripheral`) and settings
     (`StealthDetectionStrength`, `StealthInvestigatingMult`, `StealthAlertedMult` in its `settings.json`).
   - The bridge's `mirrorVision` already copies the game's side-vision angle and range into MBAI's shapes, by
     tier (range x1.0 to x1.29, +0 to +16 degrees) and re-checks every 5 s. Widen at the source and the mirror
     follows; or raise the tier factors in the bridge.
   - "Reaction time" is more than detection speed: find what delays the first shot and the first move after V is
     seen (MBAI's sight response, ENC's detection curve, the game's reaction delays) before changing numbers.
   - The minimap sight shapes (`VisionCones.reds`) draw the live shapes, so a change can be checked on the map.
   - The player reported once before (2026-11-30) that enemies saw badly to the sides after MBAI's stealth stage
     came in; the mirror was the answer then. This asks for more than that fix gave.

**Seen 2026-12-02 15:30-15:52 (first session with D, S, K, the fixes and the sight log; the player: "attention
seems better"):** spotted 2.1 s from first notice at 37 m; sprints without a line of fire 34 / 48; ring moves run
80; standing dives 3 / 4 moved; grenades 1 in time / 1 not; Sandevistan avoids 15 in one fight (15 Arasaka); cost
< 1 ms with 16 fighting. **Cover: 0-4 % of fighter-seconds in cover** (13 of 15 fighting, 0 see V, 0 in cover) - the
K changes all loaded; no baseline before K; the count only knows regular cover. Sight check 1 still open (no record
changed during the session: sunny, clock never crossed 22:00).
**Future (the player: "write it for future"): cover diagnostic** - split the status line's cover count into in
cover / at a shooting spot (`AICoverHelper.IsCurrentlyInShootingSpot`) / heading to a cover (the AI context's
`DesiredCoverID` differs from the current cover) / in the open, to tell "never look for cover" from "pulled out of
it" (MBAI's footwork `LeaveCoverImmediately`, ENC's pushes, our breaches and rushes). Logging only.
**A deployed 2026-12-02 16:25, not played** (`Blindside.reds`). Read the gait line's *behind V* counters.
**Techniques (the player, 16:27: "start building techniques to avoid my bullets, more complex than random dash"):**
#1 hit and run from cover deployed 16:30, not played (`Strike.reds`); read *hit and run: started / out / back / cut
short / no spot*. #2 no open ground under fire deployed 16:45, not played (`Discipline.reds`); read *out of her line:
ordered / reached / no cover near; exposed under fire N enemy-seconds*. #3 dash and fire in the open deployed 17:50,
not played (`Weave.reds`, started by the open-ground rule when no shelter is near). Hit and run's search widened to
6 m the same time (34 "no spot" vs 2 strikes in the 17:00 session). **Seen 17:00-17:32 ("tough", the player liked
it):** behind V 18 / 8 arrived; open-ground 8 moved; spotted in 1.0 s. **Sight check 1 answered: STALE** - enemies keep
their preset's shapes until their state changes; W must re-apply. **18:05 deployed, not played:** #4 micro-strafing
(`Jiggle.reds`), snappier peeks (x2 for 0.4 s on arrival, `LFStrike.Snap`), and the cover diagnostic (status line:
shooting spot / heading to a cover / in the open; `LFCoverLog` in `Jiggle.reds`).
**Seen 18:15-18:24 (short):** micro-strafing fires (10 bouts); cover diagnostic: in cover 0, shooting spot 0, heading 27,
open 321 fighter-seconds - enemies really never settle in cover (research why: MBAI footwork, ENC pushes, our orders);
open-ground rule never triggered (exposed 0). **20:23 deployed, not played (`Peek.reds`):** the four peek variants on
hit and run - feint, cross to another hidden spot after the shot, two at once (an ordinary partner allowed), flash
first (own ordered throw, own fields `peekFlash*`, the thrower held via `LFPeek.Holds`) - and **the shot check**: a
`ShootEvents.OnEnter` wrap sets `lfVShotAt` beside the magazine count; the status line says *V's shots: ... by the
trigger N, by the magazine N, counted as shooting N s*. The player: "we'll check every point after next iteration". **Seen 20:51-20:54, the player: "a bit slower, should shoot as fast as they see me".** 21:05 deployed, not played: micro-strafing only with a wall between the enemy and V (ends when the line opens), grenade and peek-flash orders taken back at their wait (a thrower stood 6+ s in an order), ring moves run 90 %, bridge first round 0.1 s and arm 360 deg/s.
**The player's direction (2026-12-02 16:40):** vanilla came one by one, CR aggressively, ENC effectively, MBAI with
"bronze" game sense; our mods make them aware; the tree to lean on now is "shoot V without being shot" - the end goal
is enemies that at least try to decide like "radiant" players: everything with a purpose, fast position changes,
good footwork. **Planned (the player's words): micro-strafing** - on top of today's movement, almost constant small
left-right strafes of random length while an enemy holds or waits for V (Valorant jiggle); standing still only on
purpose (holding an angle). Not started; lever ideas: our own short `AIMoveToCommand` hops of 0.5-1.5 m left / right
on a 0.3-0.8 s rhythm for enemies not in cover, not shooting, not on an order, or MBAI's strafe timing (already
x0.6). Next: W
(needs the player's three decisions and sight check 1), then 4 + 5 + C, presets, HUD lines.

**Seen 21:04-21:10 (the player: "it seems better now"): the 21:05 fixes show in the log. Held (doc only, the player: "hold it"): the squad check costs 1.0-1.4 ms (up to 3.1) on crowded streets (100-128 characters looked at; 0.3-0.8 ms at 17:00) - fix by looking closely only at characters within ~60 m of V or already hostile. Ideas for the next techniques, situations and agreement with the other mods: next-round doc, section "Status, 2 Dec 21:15".**
**Cross-check 2026-12-02 21:55 (deployed, not played):** four read-only passes (orders, wraps, data, logs); 12 real bugs fixed
(README row 21:55). Open for the player: Enhanced Detection Memory's 30 s hold (keep, or let the bridge restore the game's fade
for combat), Strafe Tuning's saved sliders (3.5 / 0.2 / 0.8 s vs defaults 3.0 / 1.0 / 0.1), ENC's consumable cooldown slider
(120 s vs CR's 30), cover given up after 1 hit (try 2). Design points to reconsider (next-round doc, "Cross-check"): the
open-ground rule pulls enemies off shots they have; behind-V runs take enemies with a clear shot at V's back; fall back after
2 of 4; hit and run's 0.9 s out may be too short to fire for non-Sandevistan users; no cap on how much of a squad is under
our orders (suggest ~40 %).

**22:30 deployed, not played:** the fade slider (default 5 s; the player wants to test whether it feels more human), the cross-check's
open points tuned harder (Strafe Tuning 3.0 / 0.2 / 0.1 s, ENC consumables 20 s, fall back at 1 of 4, cover given up after 2 hits) and
its design points fixed (open ground only while V aims within 15 deg; behind V and micro-strafing only behind a wall; hit and run out
1.8 s without a running Sandevistan; 40 % squad share on orders; CR's cover hacks back). An adversarial review found 7 more - fixed
(README row 22:30). Read in the next session: *setting memory* line, *orders* share, micro-strafing *ended as V came into view*, how
fast enemies leave cover / chase after V ducks. **For W:** the night sight floors (MBAI's 136-152 / 224 deg) sit above W's night
targets - W must decide them. The fade also reaches bosses / cyberpsychos / MaxTac (shared record).

**Bosses (2026-12-03, the player chose a separate mod, "Boss Fights", over a section of Enemy Tactics):** a boss has its own
fight (its own action map - Oda: `OdaBoss.Map`, `oda_boss.tweak`), so the lever is its own data and boss-only moves of ours, not
squad logic. Research summary in the README row of 2026-12-03 (what ENC / CR / Cyber Enemies / ISAI / EDM give Oda). Step 1
deployed with the game closed, **not played**: Oda's timers (defaults x0.5-0.6) + the fight log. Read `BossFights\boss_log.txt`
after an Oda fight. Next steps proposed to the player: smoke on purpose (he sees through it with ENC), Oda-only techniques of ours
(vanish and reappear behind V, punish V's reload / heal with a Sandevistan dash, SMG hit and run) - only outside heals, loop
switches and stealth; then Smasher, Royce, Sasquatch, Kurt. Not more health: the stack already adds plenty (Pain Editor, heals,
mask HP, +18 % from CR).

**Held back until the current modules each have a clean session:** spacing for enemies in the open, squadmates
covering a mover with fire, reinforcements on a missed check-in.

**Not possible from scripts:** cover-to-cover movement (the game has no call that lists cover spots near a
point), rooftops and climbing (re-check requested 2026-12-06: plan item 11), vehicle chases.

## Documents

- History of every change: `README - how to install in Vortex.md`.
- Progress and reasoning for the first ten additions: https://claude.ai/artifact/QXhB5AN4qYDCTfTe2e4Cgu
- The next-round proposal (presets table, doctrine table): https://claude.ai/artifact/3MbRdpXWVHVEsbzsmyFier
