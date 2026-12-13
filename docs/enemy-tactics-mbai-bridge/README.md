# NGO - Enemy Tactics MBAI bridge 0.9.0

![version](https://img.shields.io/badge/version-0.9.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Much Better AI, Enemies of Night City and Combat Revolution are each great at something. Installed together on game
2.5, they quietly undo each other: Enemies of Night City rewrites a list Much Better AI checks, so Much Better AI's
footwork never switches on; Combat Revolution makes almost every enemy reckless; Much Better AI's sight shapes ignore
the side vision the other mods tune; enemies rush a corner one second after you duck. The bridge is the data glue
that makes the three work as one, adds the hooks *NGO - Enemy Tactics* needs inside their data, and ships **Strafe
Tuning**, a small menu for enemy dodging. It changes no file of those mods: it adjusts the game's data at start-up,
after they have written theirs.

---

## What it does

Everything below is applied once on the first frame after every mod has loaded, and again after CET's *Reload all
mods*. Each part reports what it did in `bridge_report.txt`.

### Much Better AI next to Enemies of Night City and Combat Revolution

- **Footwork switched on.** Much Better AI turns its movement on (pursue, improve position, contact approach, cover
  choice; its fireteam flanks use the same driver) only if the game's movement list is in vanilla order. Enemies of
  Night City rewrites that list first, so Much Better AI kept the game's movement without saying so. The bridge puts
  Much Better AI's selector where it belongs in Enemies of Night City's list, behind the "busy" guards (hacking,
  charging, crippled, interrupted). Nothing is touched when Much Better AI managed on its own.
- **Chasing on knowledge, not on sight.** The "accuracy" in the game's chase rules is how well an enemy knows where V
  is, not hit rate. Combat Revolution and Enemies of Night City chased at the first drop, so a peek-and-duck got the
  corner rushed within a second. Now nobody chases V while she is in sight; while they still know where she is (about
  5 s after each peek on the game's fade) they hold their angle and Much Better AI looks for a new firing line; once
  they have lost track, up to 4 of the nearest (5 on hard) come for her spot together. Reckless enemies keep Enemies
  of Night City's instant push; netrunners stay and hack.
- **Sidesteps.** Much Better AI's threat hop (a sudden sidestep when V aims at an enemy out of cover) triggers within
  30 degrees of her aim (Much Better AI: 10), so it comes as she swings onto them. Its timing is set by *NGO - Enemy
  Tactics* (x0.3 by default).
- **Sight follows the game's side vision.** Much Better AI's tiered vision gives enemies sight shapes that ignore the
  game's side-vision records (the ones Enemy Vision and Enemies of Night City tune), so enemies saw far less to the
  sides. The bridge copies the live angle and range into Much Better AI's shapes, keeps its scaling by rank, never
  writes below Much Better AI's own shapes or under 100 degrees, and follows changes (such as Enemy Vision's day / night
  switch) every 5 s.
- **Temperaments back.** Combat Revolution points "balanced" and "defensive" enemies at the reckless package, so most
  enemies behaved recklessly. The bridge points both back at their own records.
- **Netrunners hack from cover again.** Combat Revolution puts the cover hacks into the cover behaviour list; Enemies
  of Night City rewrites that list without them. They go back in.

### Perception

- Much Better AI's sight presets are copies made at load, before Enemies of Night City raises detection speeds, so
  they kept the game's slower values. The bridge copies the live speeds in, x1.0 to x1.2 by rank.
- The sides detect at 0.6 of the forward rate (game 0.4); detection reaches at least 60 m; Much Better AI's forward
  cones reach 15 % farther and 10 degrees wider.
- The spotter pulls its squad in after 0.8 s (game 1.5 s), the second call for allies comes after 1.3 s (game 2.5 s),
  the first round of a burst after 0.1 s (game 0.35 s; snipers keep theirs), aiming arms turn 360 degrees a second
  (game 150-180).

### Entries and cover

- The squad's chase tickets: 4 at once, 5 on hard (game 2 / 3). Chase tickets no longer go only to the enemy nearest V.
- Enemies of Night City's push out of cover no longer stops in the doorway the moment the enemy sees V: it carries on
  until it sees her from close up or is next to her.
- Ordinary gunners and shotgunners of Enemies of Night City's rank 2 and 3 get flash grenades (some smoke too), so Much
  Better AI's fireteams can throw a flash ahead of a flanker and smoke for an advancing ally.
- **Cover is held, not dropped.** Leaving cover to chase needs a chase ticket again, not cautious, not wary, and V lost
  for a while - or a breacher / reckless enemy, who go at once. Enemies of Night City's push out of cover waits until V
  has been lost about 2 s; its cover cooldowns are shorter. Covers from 5 m of V, a new cover looked at every 3 s, a
  cover given up after 2 hits in it.
- **Sprint to cover** from 7 m (the game: only when V is more than 12 m away).
- **Cover spacing:** no cover closer than 1.5 m to a squadmate, a lower score inside 4.5 m.
- **Melee:** 5 melee enemies may close in at once (game 2, Combat Revolution 3).

### Hooks for NGO - Enemy Tactics

- **Breach:** a released breacher takes the instant push reckless enemies have.
- **Kill-zone memory:** enemies told to hold carry a "wary" marker that keeps them out of the cover-to-V sprints.
- **Reload discipline:** an enemy with the reload marker may reload before its magazine is under half.
- **Ordered grenades in the open:** the game only lets an enemy throw at a target it cannot walk straight at, which
  also blocked ordered throws on open ground. An ordered throw now only needs the distance, facing, a step of room and
  a gun in hand.

### V diagnostics

- `vcheck.txt`: a snapshot of V's state (health, invulnerability and which mod set it, status effects) after every
  *Reload all mods*, on demand (`GetMod("MBAIBridge").vcheck()` in CET's console), and when V has been invulnerable for
  8 s in a row. It also notes every Second Heart revive, Fenix Rebirth rebirth and real death.
- **Stuck invulnerability:** True Cyberpsychosis' rampage can leave V invulnerable after a Second Heart revive. If that
  source is still on V after 15 s, the bridge removes that source only and logs it.

### Strafe Tuning

A small menu for the game's dodge data. Defaults are a middle ground between vanilla and Combat Revolution: Combat
Revolution's 0.01 s cooldowns, no squad limit and x4 / x14 speeds let enemies dodge nearly every shot.

- Dodge cooldown 0.8 s, dash cooldown 0.6 s, 3 enemies dodging at once.
- 3 enemies strafing out of V's aim at once (vanilla 1), evade trigger angle 60 degrees.
- **Kerenzikov: move first** - an enemy with a Kerenzikov dodges a shot to the side when there is room and avoids it
  standing still only when there is not (the game tries standing still first).
- Kerenzikov dodge speed x3, Sandevistan side-step speed x10.

---

## Requirements

| Mod | Why | Link |
|---|---|---|
| NGO - Enemy Tactics | the bridge's script half (`MbaiBridge.reds`) and the breach, kill-zone and reload hooks live there | [this repo](../enemy-tactics/README.md) |
| Cyber Engine Tweaks 1.38.1 or newer | the bridge and Strafe Tuning are CET mods | [Nexus 107](https://www.nexusmods.com/cyberpunk2077/mods/107) |
| Native Settings UI | Strafe Tuning's menu | [Nexus 3518](https://www.nexusmods.com/cyberpunk2077/mods/3518) |

**Built for these three, together** (each part skips itself and says so in the report when its mod is missing):

| Mod | Link |
|---|---|
| Much Better AI 3.2 | [Nexus 31402](https://www.nexusmods.com/cyberpunk2077/mods/31402) |
| Enemies of Night City | [Nexus 8467](https://www.nexusmods.com/cyberpunk2077/mods/8467) |
| Combat Revolution (AI only) | [Nexus 20225](https://www.nexusmods.com/cyberpunk2077/mods/20225) |

Recommended with them: *NGO - fix for Enemies of Night City*, *NGO - fix for Much Better AI*.

## Install with Vortex

1. Install *NGO - Enemy Tactics* and the three AI mods.
2. With the game closed: Vortex -> Mods -> *Install From File* -> this zip (top level `bin`). Until a release exists,
   make the zip from the contents of `mods/NGO - Enemy Tactics MBAI bridge/`.
3. No file of another mod is replaced, so no load-order rule is needed. The bridge waits for every mod to load before
   it writes.
4. Start the game and read `bridge_report.txt` (see Logs).

## Settings

**The bridge has no menu.** Its parts are switches and numbers at the top of `MBAIBridge/init.lua` (for example
`FIX_FOOTWORK`, `KNOWLEDGE_CHASE`, `PERCEIVE`, `COVER_HOLD`, `MELEE_APPROACH_TICKETS`). Edit them with the game
closed. The duel / dodge timings it shares with Enemy Tactics are in Enemy Tactics' menu.

**Strafe Tuning:** *Settings -> Mods -> Strafe Tuning*, saved in `StrafeTuning/config.json`. Applied at start, again
after Enemies of Night City's loader (the NGO fix calls it), and live when a slider moves.

| Where | Settings |
|---|---|
| Main page | Dodge cooldown, dash cooldown, enemies dodging at once, **Show advanced settings** |
| Advanced - Evading your aim, Kerenzikov and Sandevistan | Evade-on-aim trigger angle, enemies evading your aim at once, Kerenzikov move first, Kerenzikov dodge speed, Sandevistan side-step speed |
| Archived | Strafe cooldown, strafe cooldown after a hit, evade-on-aim cooldown, Kerenzikov stand-still dodge rest |

The archived sliders still work, but other mods decide those things now: Much Better AI times strafes for every human
enemy fighting V (Enemy Tactics' *Much Better AI's strafes: timing x* is the lever that counts), and Enemy Tactics'
in-place avoid gate supersedes the stand-still dodge rest.

## Compatibility and known conflicts

- **Much Better AI's Marksmanship must stay off** when *NGO - fix for Much Better AI* is installed; the report warns if
  it is on.
- **Enhanced Detection Memory** holds V's position for 30 s after she is lost, so every "V lost" rule here fires later
  than its comment says. Enemy Tactics' *Fade in fights* slider sets it back for fights.
- **Combat Evolved:** incompatible with this route (it replaces the AI the bridge connects).
- Values are written once per game start. After an update of one of the three AI mods, read the report: a part whose
  records moved says `SKIPPED` or `not found`.

## Limits and what is unproven in play

- **Cover:** even with the cover rules, enemies were measured in cover for only 0-4 % of their fight time. Where they
  lose cover again is not solved.
- **Perception:** the report confirmed the fix (an ordinary enemy in combat had the game's 400, now 1800). Spotting
  times of 0.9-3.7 s were logged in play afterwards; the reaction-time values (first round, arm turn) are not measured
  on their own.
- **Sight:** enemies keep a sight shape until their state changes, so a day / night change reaches enemies already in a
  fight late (seen in play).
- Strafe Tuning's dodge half and *move first* were seen setting their values; their feel is not measured.

## Logs for bug reports

- `bin\x64\plugins\cyber_engine_tweaks\mods\MBAIBridge\bridge_report.txt` - written at each start. Lines with
  `NOT loaded`, `SKIPPED`, `FAILED`, `not wired` or `not found` are problems.
- `bin\x64\plugins\cyber_engine_tweaks\mods\MBAIBridge\vcheck.txt` - V's state after reloads and deaths.
- `bin\x64\plugins\cyber_engine_tweaks\mods\MBAIBridge\MBAIBridge.log` and `StrafeTuning\StrafeTuning.log` - CET's logs.
- `bin\x64\plugins\cyber_engine_tweaks\mods\StrafeTuning\last_apply.txt` - what Strafe Tuning wrote, and when.

## Credits and permissions

All code here is NGO's own; no file of another mod is shipped. It reads and adjusts game records that **Much Better
AI** (0nlyQ), **Enemies of Night City** (viperc48) and **Combat Revolution** (ABCdb111) set up, after they load.
Strafe Tuning's defaults name Combat Revolution's and vanilla values for comparison.

## Source layout

Everything lives in `mods/NGO - Enemy Tactics MBAI bridge/bin/x64/plugins/cyber_engine_tweaks/mods/`.

| File | What it does |
|---|---|
| `MBAIBridge/init.lua` | The bridge: footwork, chase rules, sidestep cone, sight mirror, perception, temperaments, entries, cover, hooks for Enemy Tactics, V diagnostics, `bridge_report.txt` |
| `MBAIBridge/NGO - credits.txt` | Credits shipped in the zip |
| `StrafeTuning/init.lua` | Strafe Tuning's menu and its dodge / strafe values |

The bridge's script half, `MbaiBridge.reds` (Much Better AI's hop / strafe timing) and `MbaiGate.reds`, ships in
*NGO - Enemy Tactics*. Offline test: `dev_tools/test_mbai_bridge.lua` (builds its data from Enemies of Night City's
and Combat Revolution's real files).
