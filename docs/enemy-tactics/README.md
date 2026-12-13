# NGO - Enemy Tactics 0.9.0

![version](https://img.shields.io/badge/version-0.9.0-blue) ![status](https://img.shields.io/badge/status-under%20development%20--%20not%20on%20Nexus%20yet-orange)

**Status: under development - not on Nexus yet.**

Enemies in Cyberpunk 2077 fight alone, even when there are eight of them. They wait their turn, walk into your
crosshair one by one and stand in the open while you line up a headshot. Enemy Tactics adds the layer that is
missing: squads that think together. They push your corner together when you camp it, rush you when you reload,
heal or hack, avoid the doorway where two of them just died, and lose their nerve when their officer falls. In the
open they fight like good players: hit and run from cover, feints, a flash before a peek, no standing in your line of
fire. Up close, chromed enemies duel you with Oda-style footwork. When you run, they come after you - Sandevistan
users blink after you with a visible trail. Every piece is its own module with its own switch and numbers.

> **About the defaults.** The defaults are the author's own hardcore values. They were tuned in play on Very Hard with
> a large mod list (about 290 mods, including Enemies of Night City, Combat Revolution, Much Better AI and
> HARDCORE22). On a lighter setup they can feel brutal. Every module can be switched off, and every number can be
> lowered under *Show advanced settings*.

---

## What it does

Each heading below is one section of the in-game menu. Numbers in brackets are the defaults.

### Squad - breaches, pushes, who leads

- **Breach.** When V holds one spot (within 6 m for 6 s) while no more than half the squad has seen her for 2.5 s, or
  when V is blinded (flash, optics hack), several enemies are released at the same moment: 3, or 4 from a squad of six
  or more. Sandevistan users go first, then the nearest. Netrunners, marksmen and bosses are never sent. Rest between
  breaches: 20 s. Needs a squad of at least 2.
- **Breach grenade.** A breach that is ready first orders one enemy to throw at V - a flash first, then smoke, then
  anything else it carries. The thrower must stand 11-28 m away and face V. The others go the moment the grenade is in
  the air, or after 6 s without it. At most one grenade-led breach per 25 s.
- **Flank breaches.** Every second breacher first runs to a spot off to V's side (8 m out, 100 degrees round) by a
  walkable route of at most 60 m, and goes in from there a few seconds after the first group.
- **Punish pushes.** The moment V reloads, heals (items or cyberware) or uploads a quickhack, the two nearest bold
  enemies within 25 m rush her for 5 s as soon as she is out of their sight. Rest 8 s.
- **Commit when V is badly hurt.** At 25 % health or less, a breach starts at once with one more enemy than usual.
- **Fall back when nearly wiped.** A squad of four or more that is down to its last one stops coming: no breach, no
  rush, no push out of cover. Reckless enemies carry on.
- **Kill-zone memory.** When two of them go down within 5 m of each other inside 20 s, that spot is closed for 25 s.
  Enemies whose straight way to V runs through it hold instead of pushing.
- **Officers matter.** While an officer is alive, the squad breaches sooner (x0.7 wait) and with one more enemy. When
  the officer falls, nobody calls a breach for 6 s and the squad stays slower for 30 s. Officers are the game's Officer
  rank, bosses, and Cyberbane's Rivals and apex squads. Officers go in last.
- **Faction doctrine.** Each faction breaches its own way. Maelstrom, Animals and Wraiths: sooner, more often, one
  more. Arasaka, Militech, Kang Tao, Barghest, NCPD, Trauma Team: later on their own but at once when V is blinded.
  Voodoo Boys and NetWatch: much later, longer rests. And so on for the other gangs.
- **Temperaments by faction.** An enemy the game left at the default "balanced" temperament takes its faction's:
  Maelstrom, Animals, Wraiths, Tyger Claws and MaxTac aggressive; 6th Street, Militech, Arasaka, Biotechnica, NCPD,
  Trauma Team and the Mox defensive; Voodoo Boys, NetWatch and Kang Tao cautious. Bosses and enemies the game gave a
  temperament on purpose keep theirs. It is carried by a status effect of this mod; nothing the game put on the enemy is
  removed.
- **Reading V's playstyle.** Once a second the squad takes a posture from what V does: sniper (close the distance),
  shotgun or melee (do not run onto it), netrunner (get to the hacker), cloaked or in slowed time (nobody is sent).
- **Gait mix.** Enemies moving on V pick walk, run or sprint per move by temperament, instead of the walk-only moves
  of the AI mods. Moves without a line of fire sprint (70 %); moves around V that keep a line on her run (90 %).
- **Reload discipline.** One enemy at a time that cannot see V and has the emptiest magazine (80 % or less) tops it up,
  so the squad's magazines drift apart. Needs *NGO - Enemy Tactics MBAI bridge*.
- **Missing check-ins.** A guard taken down quietly is missed. After 150 s (twice as long if the body is hidden in a
  container) the rest of his group goes on alert and searches where he was. Optional warning line on screen.
- **Leave the maimed and rescuers out.** An enemy with a limb shot off that is still alive (made for Relentless Live
  Dismemberment, works without it) is not counted or sent; a comrade dragging one away is not sent either.

### General

- **Fade in fights (5 s).** How long after V breaks their sight the enemies stop knowing where she is. Every "V is
  lost, go hunt her" rule of the AI mods waits on it. The game uses 15 s; Enhanced Detection Memory makes it 30 s plus a
  30 s hold. 0 puts back what the mods set.
- **At most 40 % of a squad on tactics at once.** Flanks, runs behind V, hit and run, grenades and the rest take at
  most this share, so the others keep shooting (at least 2 may always be out).

### Melee enemies

- **Melee enemies sprint to close** from more than 6 m, also while they wait for their turn to attack (the game walks
  them, Much Better AI jogs them).
- **Brawler rush.** An enemy with no gun in its hands (blade, bat, fists) sprints straight at V from 4-30 m,
  zig-zags while her crosshair is on it and lets go at 2.5 m so its own attack fires. At most half of a squad's
  brawlers at once. Animals get a short x1.25 speed burst. Only at a V the enemy really sees, never while she is
  cloaked.

### Dodging when V aims

- **Sidestep under the crosshair.** An enemy running at V in the open (6-45 m) dives about 2 m to the side when she
  aims at it. Same enemy again after 2.5 s.
- **Standing enemies dodge too.** An enemy standing or strafing 4-45 m away dives aside once V's crosshair has rested
  on it for 0.25 s. Never one in cover or on another order. Much Better AI's own sidesteps come x3 as often and its
  strafes 40 % sooner.
- **Sandevistan users avoid bullets.** While an enemy's Sandevistan is running, a shot can miss it without it moving.
  One gate holds back every in-place avoid, the game's Kerenzikov one too: at most once per 1.5 s per enemy, and 50 %
  per shot. Moving dodges are preferred; avoiding in place is the rare exception.
- **Curved approach** (Advanced). Runners are routed in an arc instead of a straight line. Experimental.

### Techniques - more than a random dodge

- **Behind V.** An enemy with a running Sandevistan, a Kerenzikov or a dash runs for a spot about 6 m behind V while
  her camera is not on it, and opens fire on arrival. Sandevistan users do it at x4 speed with the Sandevistan trail.
- **Hit and run from cover.** A Sandevistan or Kerenzikov user behind a wall dashes a few metres to a spot with a line
  on V, fires for about a second (fast bullets in its sped-up time) and dashes back before she can react. Variants,
  each with its own chance:
  - *feint* - out, shown for a moment without firing, back, then out at a different spot for the real shot;
  - *cross* - after the shot it goes on across her line to a new cover, so the next peek comes from a new angle;
  - *two at once* - a second squadmate peeks at the same moment from at least 40 degrees away;
  - *flash first* - a squadmate throws a flash at her first, the strikers come out right after;
  - *snappier peeks* - the striker's arm comes round faster on arrival (x2 for 0.4 s).
- **No open ground under fire.** While V is shooting, an enemy she could shoot right now, that is in the open with no
  purpose there, sprints to the nearest spot where a wall breaks her line.
- **Dash and fire in the open.** An enemy caught in V's line with no shelter near fires, dashes 1.5-3 m across her
  line, fires again, with pauses of different length, for about 4 s.
- **Micro-strafing** (Advanced - Experimental, **off by default**). Small left-right steps while an enemy holds an
  angle. Switched off because it kept enemies busy instead of ready to shoot.

### Duel - close combat footwork

- **Duel mode.** An enemy V aims at, fires at, or that is near her (25 m) with a clear line fights her one on one.
  When her aim rests on it for its reaction time (0.15-0.4 s by rank) it dodges - the game's own dive or Kerenzikov
  slide part of the time, a quick hop otherwise - fires a short burst, and dodges again while she keeps aiming, 4-6
  times in a row, then a short gap. Hops cross her aim, drift toward its weapon's range, go toward her when it is bold
  or she is busy, back when it is hurt. It must fire before it dodges again. No idle standing: short strafe legs
  facing her. Snap dodges when she fires or hits it. Melee duellists zig-zag in and lunge when she reloads, heals,
  hacks or looks away. Some go for her back; teammates come to help from another side.
- **Commit-rush on her busy moments.** When V reloads, heals, hacks or runs her Sandevistan, a duellist sprints to
  its close range (shotgun / SMG about 4.5 m, rifle / pistol about 8 m) and fires from there.
- **Two on one.** When V's aim settles on one duellist, up to two teammates off her aim fire sooner (a short x1.5
  burst of their own time). Tracking one enemy gets punished.
- **Teammates help.** A teammate near a duellist runs to a spot with a crossfire line on V.
- With Much Better AI, its own hops are held for duellists (6 s), so they do not cut into the duel's timing.

### Pursuit - when V relocates

- **Keep the duel while she relocates** (8 s, 70 m), instead of one Sandevistan dash ending every duel at once.
- **Fire at the mover.** While V runs between covers, a duellist with a line keeps firing instead of moving; the first
  one with a line fires sooner.
- **Tail her when she gets away.** Sandevistan and Kerenzikov duellists run short legs at where she will be a moment
  later, then stop for a window to fire.
- **Cut her off.** One enemy that does not see her sprints into her path, 2 s ahead of her, so she runs into its line.
- **Move up while she runs.** Enemies far behind (25 m+) with no line make one 6-10 m bound toward where she will land.
- **Push her landing spot sooner.** After a long move, the squad's breach on her new spot waits only a share of its
  usual hold (0.4-1.0 by faction and temperament).
- **Blink after her when she flees.** When V keeps running (2.5 s+), changes level or pulls away, a Sandevistan or
  Kerenzikov owner left behind vanishes and appears beside her or beside where her crosshair points, facing her, and
  fights. Each chaser runs a chain of blinks: 3-4 for Kerenzikov regulars, up to 10 for Sandevistan regulars, up to 40
  for Sandevistan officers and elites. Chains pause while she stands and fights. The squad gives up after a drawn time
  (about 60 s). Only where enemies can stand (most roofs have no walkable surface).
- **Teleports land where V can see them** (20 degrees). Every teleport - blinks and Cyber Enemies' flash step - lands
  inside V's view with a line from her eyes, never behind her. A flash step that lands out of view is moved into it.

### How teleports and fast enemies look

No bare teleports. A blink plays a vanishing effect, draws the way it came (glitch afterimages), dashes in from the
side with a trail and plays an appearing effect. Pickers for each part: Sandevistan flash, glitch, cloak shimmer
(the game's camo shader), Oda's Sandevistan trail fitted to the enemy, afterimages, a glitch on the enemy's own body
(the game's hack visuals). Every enemy in fast time, and every Sandevistan owner moving faster than 7 m/s, gets the
trail. With **Sandevistan Addons** installed, its ghost copies are drawn behind those enemies too.

### Cyber Enemies' chrome

Cyber Enemies gives its abilities per enemy type (about 260 types and 40 named enemies). With this on, enemies
within 60 m get the ones that fit their rank and role, as a bonus of their own (no record is changed):

- flash step for every Sandevistan owner;
- radar for netrunners and corp / police / military officers;
- AWACS for officer netrunners of those factions;
- threat detector for officers and better that are already hostile to V.

Also: Cyber Enemies' abilities restored on nine Enemies of Night City bosses (Brigitte, the five Voodoo elders, three
security guards), whose abilities Enemies of Night City's own brains had replaced. The other modules know about
them: camo users may run behind V, a flash step lands with a quick first shot, radar keeps a chase going.

### Rules that keep it sane

- **One order at a time.** An enemy already on one of these orders gets no second one, and every order has a time
  limit and a fallback to the enemy's own AI.
- **Bosses with their own fight are left alone** (Oda, Smasher and the like): no duel, rush, blink or order. Boss
  decoys such as Cyber Enemies' Oda holograms count as part of the boss's fight.
- **Only enemies whose fight is with V** take orders: gangs in a turf war across the street are not pulled in.
- **An enemy V holds as a human shield** gets no orders.
- **Who is a fighter:** hostile to V and in combat. Street gang members of crowd mods count.

### V's side and stability guards

- **Smart rounds can be dodged.** While V dodges, air-dashes or slides, arriving enemy smart rounds lose her (85 %
  chance for 1 s). Without it, Immersive Shooting AI made smart guns always hit a visible V.
- **Freeze guards.** At most 8 Deadeye applies / removes on V per frame (a real freeze seen on 2026-12-05), at most
  200 status-effect applies on any character per frame, and hotkey widgets re-read at most 8 times per frame. A
  stopped loop is written to a log.
- **Enemies of Night City's reflected death hacks** (System Reset / Suicide bounced back at V) go through Fenix
  Rebirth when it is installed and can catch them; otherwise the original kill applies. This works together with
  *NGO - fix for Enemies of Night City*.
- **Enemies of Night City's detection speeds without it.** `EONC_DetectionStandalone` applies its detection speeds
  (800 / 1300 / 1800, curve to 60 m) when Enemies of Night City is not loaded. With it loaded it stands by.

### Script halves for other NGO modules

The script set compiles only as one, so it also carries the game-side parts of **NGO - System Reaper HUD** (live sight
shapes on the minimap, the enemy scan, faction intel, the boss bar) and **NGO - Boss Fights** (the boss fight log and
small bosses). They do nothing visible without those modules, except small bosses (see Limits).

### Logs only

Status lines every 20 s in a fight (squad size, who sees V, why no breach started), one line per duel and per
relocation of V, a fight scorecard, enemies that will not go down (`tough:`), characters that ignore V (`ignored:`),
spotting times by daylight and weather, and the cost of each squad check in milliseconds.

---

## Requirements

| Mod | Needed for | Link |
|---|---|---|
| Cyberpunk 2077 2.5 | - | - |
| Cyber Engine Tweaks 1.38.1 or newer | the settings menu, the fade slider, the logs | [Nexus 107](https://www.nexusmods.com/cyberpunk2077/mods/107) |
| redscript | the scripts | [Nexus 1511](https://www.nexusmods.com/cyberpunk2077/mods/1511) |
| RED4ext | TweakXL, Codeware | [Nexus 2380](https://www.nexusmods.com/cyberpunk2077/mods/2380) |
| TweakXL | the status effects in `breach.yaml` | [Nexus 4197](https://www.nexusmods.com/cyberpunk2077/mods/4197) |
| Codeware | chrome, look effects, faction tags | [Nexus 7780](https://www.nexusmods.com/cyberpunk2077/mods/7780) |
| Native Settings UI | the menu (without it, edit `config.json`) | [Nexus 3518](https://www.nexusmods.com/cyberpunk2077/mods/3518) |

**Optional, used when present:**

| Mod | What it adds | Link |
|---|---|---|
| RedFileSystem | the freeze-guard log `status_flood.log` | [Nexus 13378](https://www.nexusmods.com/cyberpunk2077/mods/13378) |
| RedFunctions | the cost measurement (otherwise "not measured") | [Nexus 32312](https://www.nexusmods.com/cyberpunk2077/mods/32312) |
| NGO - Enemy Tactics MBAI bridge | reload discipline, breach and kill-zone rules inside the AI mods' data | [this repo](../enemy-tactics-mbai-bridge/README.md) |
| Much Better AI 3.2 | footwork and timing the duel and gait mix work with | [Nexus 31402](https://www.nexusmods.com/cyberpunk2077/mods/31402) |
| Enemies of Night City | loadouts and tiers (officers with Sandevistans, and so on) | [Nexus 8467](https://www.nexusmods.com/cyberpunk2077/mods/8467) |
| Combat Revolution (AI only) | aggressive base AI, Kerenzikovs on ordinary enemies | [Nexus 20225](https://www.nexusmods.com/cyberpunk2077/mods/20225) |
| Immersive Shooting AI | enemy accuracy | [Nexus 22782](https://www.nexusmods.com/cyberpunk2077/mods/22782) |
| Cyber Enemies | the abilities the chrome section hands out | [Nexus 30585](https://www.nexusmods.com/cyberpunk2077/mods/30585) |
| Sandevistan Addons | ghost copies on fast enemies | [Nexus 36216](https://www.nexusmods.com/cyberpunk2077/mods/36216) |
| Relentless Live Dismemberment | maimed enemies the squad leaves out | [Nexus 35703](https://www.nexusmods.com/cyberpunk2077/mods/35703) |
| Fenix Rebirth | catches Enemies of Night City's reflected death hacks | TODO: link |
| ESDE | an optional dash ghost on enemies (off by default) | [Nexus 33925](https://www.nexusmods.com/cyberpunk2077/mods/33925) |

Enemy Tactics runs without the three big AI mods, but it was built and tuned on top of them: Enemies of Night City +
Combat Revolution + Much Better AI is the intended route.

## Install with Vortex

1. Install the requirements above (and the AI mods you want under it).
2. With the game closed, install the zip: Vortex -> Mods -> *Install From File*. The zip's top level holds `bin` and
   `r6`. Until a release exists, make the zip yourself from the contents of `mods/NGO - Enemy Tactics/`.
3. Enable and deploy. Enemy Tactics replaces no file of another mod, so it needs no load-order rule of its own.
4. Recommended: also install **NGO - Enemy Tactics MBAI bridge** (it needs this module).
5. Start the game. *Settings -> Mods -> Enemy Tactics* should be there. CET's log line
   `[EnemyTactics] 18/18 modules took their settings` means the scripts are loaded.

Uninstall: remove it in Vortex with the game closed. Its status effects are not saved with the game.

## Settings

*Settings -> Mods -> Enemy Tactics* (Native Settings UI). A change applies at once, no restart: the menu hands the
settings to the scripts every 2 s. They are saved in `bin\x64\plugins\cyber_engine_tweaks\mods\EnemyTactics\config.json`.
Without the menu (no CET or Native Settings UI) the scripts run on the same built-in defaults.

**Main page** - each module's switch and the few numbers people reach for:

| Section | What is on it |
|---|---|
| General | Fade in fights (s), share of a squad on tactics, **Show advanced settings** |
| Squad - breaches, pushes, who leads | Breach, leave the maimed out, breach grenade, flank breaches, punish pushes, commit, fall back, kill-zone memory, officers, faction doctrine, temperaments, playstyle, gait mix, reload discipline, missing check-ins, check-in warning |
| Melee enemies | Melee sprint, brawler rush |
| Dodging when V aims | Sidestep, standing enemies dodge too, Sandevistan users avoid bullets |
| Techniques | Behind V, hit and run, no open ground under fire, dash and fire |
| Duel - close combat footwork | Duel mode, commit-rush, two on one, teammates help |
| Pursuit - when V relocates | Keep the duel, fire at the mover, tail, cut-off, move up, push the landing, blink, teleport view angle |
| How teleports and fast enemies look | Vanishing effect, appearing effect, trail, body glitch, Sandevistan Addons' ghosts |
| Cyber Enemies' chrome | Abilities on more enemies |

**Show advanced settings** adds one *Advanced* section per module at the bottom of the tab, with every number:
breach, breach grenade, flank breaches, punish pushes, commit or fall back, kill-zone memory, officers, playstyle,
gait mix, reload discipline, missing check-ins, melee enemies, dodging when V aims (incl. the curved approach and the
in-place avoid gate), Much Better AI timing, behind V, hit and run (incl. the four peek variants and snappier peeks),
no open ground, dash and fire, duel, duel by rank, pursuit, blink, look, Cyber Enemies' chrome, orders / other mods /
stability (only enemies fighting V, Streets of Night City's squads, search radius, Deadeye freeze guard) and
*Experimental* (micro-strafing). Last comes **Debug - logs and tests**: the log switches and the *Test the effects*
button (plays 17 effects on the person nearest your crosshair, each named on screen). Turning the switch off hides
them again; values stay as they are.

## Compatibility and known conflicts

- **Enemies of Night City, Combat Revolution, Much Better AI, Immersive Shooting AI, Cyber Enemies:** built on top of
  them; none of their files is replaced. Much Better AI's hop and strafe timing is changed through one wrap of the
  game's cooldown call.
- **Combat Evolved:** incompatible. It replaces the enemy AI this module is built on. Use one or the other. A few
  leftovers of an abandoned Combat Evolved branch are still in the code (`CeHooks.reds`, a profile check in the menu);
  without Combat Evolved's patch they answer "no" and do nothing.
- **Streets of Night City:** it moves its own squads with an engine of its own. By default its people take this
  module's orders too, and its engine may still send one of them a move over ours now and then. *Leave other mods'
  own squads alone* (Advanced) keeps our orders off them.
- **Street Life:** it paces its walkers with the same per-enemy time slot our speed bursts use, but hands its people to
  the game before any fight, so they are ordinary fighters by then.
- **Enhanced Detection Memory:** the fade slider overrides its 30 s hold in fights. The fade record is shared with
  bosses, so the slider reaches Oda too (kept on purpose).
- **Strafe Tuning** (in the MBAI bridge): Much Better AI times strafes for every human enemy fighting V, so the
  lever that counts is *Much Better AI's strafes: timing x* here.
- **Limited HUD:** can freeze the game when many status effects change on V at once. The hotkey freeze guard here
  lowers the risk; a full fix is the author's.
- **Shoot with Human Shields / Body Shield:** a held enemy gets no orders.
- **Sandevistan Addons:** for the ghost copies its own *Enemy Sandevistan trails* switch must be on.
- **Cost:** the squad check measured 0.2-1.7 ms on most streets, up to about 4 ms with 13 fighting on a crowded street.
  *Look closely for fighters within (m)* (Advanced) is the lever.
- Other mods with known problems on game 2.5: [INCOMPATIBLE.md](../../NGO%20release/INCOMPATIBLE.md).

## Limits and what is unproven in play

**Not possible from scripts:** moving an enemy from cover to cover (the game has no call that lists cover spots near
a point), rooftops and climbing, vehicle chases. Blinks only land where enemies can walk.

**Seen working in play** (by the logs of many sessions): breaches, officers, doctrine, punish pushes, kill zones,
commit and fall back, playstyle, gait mix, temperaments, the maimed left out, breach grenades (fixed several times),
flank breaches, reload discipline, sidesteps and standing dives, Sandevistan avoids, behind V, hit and run with
feints / crosses / two at once, no open ground, duels, brawler rushes, tails, blinks landing in V's view, Cyber
Enemies' flash step and threat detector, Sandevistan Addons' ghosts.

**Not yet proven in play:**

- *Move up* and *push her landing spot sooner* (built 2026-12-07).
- Boss decoys (Oda's holograms) left out (built 2026-12-13, compiled only).
- *Missing check-ins* has never been tested in play.
- *Curved approach* is experimental: how strongly the game follows its route-cost circle is not known.
- Blink chasers that land often do not fire before V moves again; several fixes since, not confirmed.
- Some look effects: effects spawned in the world with no body to draw on show nothing; Johnny's glitch most likely
  only draws on Johnny.

**Known weak spots:**

- Enemies rarely settle in cover (0-4 % of fighter-seconds measured). The cause is spread over several mods; not
  solved.
- Small bosses: the script half buffs soldiers at boss rank (450 health, no per-hit cap) by its defaults even without
  *NGO - Boss Fights*' menu. To be changed before release.
- Logs are on by default, and *Test the effects* is a developer tool. Both will change before release.
- Freezes were seen in the Play It Safe mission (the Oda fight and after it). They were traced to the engine's
  status-effect tick; nothing ties them to this module, and they are not explained.

## Logs for bug reports

Send these, with the time it happened:

- `bin\x64\plugins\cyber_engine_tweaks\mods\EnemyTactics\tactics_log.txt` - one line per event, a status line every
  20 s in a fight (switches under *Debug*).
- `bin\x64\plugins\cyber_engine_tweaks\mods\EnemyTactics\EnemyTactics.log` - CET's log for this mod.
- `r6\storages\LocalFixes\status_flood.log` - only after a freeze (needs RedFileSystem).
- `r6\logs\redscript_rCURRENT.log` - if the game shows a script error at start.
- `bin\x64\plugins\cyber_engine_tweaks\mods\EnemyTactics\config.json` - your settings.

For a crash, also the newest folder in `%LOCALAPPDATA%\REDEngine\ReportQueue`.

## Credits and permissions

All code in this module is NGO's own. It ships no file of another mod.

- Built to work with **Much Better AI** (0nlyQ), **Enemies of Night City** (viperc48), **Combat Revolution**
  (ABCdb111), **Immersive Shooting AI** and **Cyber Enemies**. It reads their public data and calls only their public
  functions.
- **Sandevistan Addons:** its ghost copies are started through its public members (Codeware reflection); nothing of it
  is copied.
- **ESDE:** the way of fitting an effect to an enemy's named mesh parts follows ESDE's approach. **Cyber Ghost:** the
  placement of Oda's trail on an enemy follows Cyber Ghost's mapping. The effects themselves are the game's.
- `SmallBossList.reds` is generated from the game's boss records and the boss / cyberpsycho records of installed mods
  (record names only).
- Frameworks: redscript (jac3km4), RED4ext (WopsS), Cyber Engine Tweaks (yamashi and team), Codeware and TweakXL
  (psiberx), Native Settings UI, RedFileSystem, RedFunctions.

## Source layout

Everything lives in `mods/NGO - Enemy Tactics/`, laid out exactly as Vortex installs it.

**`bin/x64/plugins/cyber_engine_tweaks/mods/`**

| File | What it does |
|---|---|
| `EnemyTactics/init.lua` | The menu, `config.json`, the fade slider (writes the game's target-tracking fade), hands settings to the scripts every 2 s, writes `tactics_log.txt` |
| `EnemyTactics/NGO - credits.txt` | Credits shipped in the zip |
| `EONC_DetectionStandalone/init.lua` | Enemies of Night City's detection speeds when Enemies of Night City is not loaded |

**`r6/scripts/LocalFixes_Game25/`** (the internal name stays for saved settings)

| File | What it does |
|---|---|
| `Breach.reds` | The core: the `LFBreach` system, every setting field, the once-a-second squad look, the breach decision, counters and log text |
| `Squad.reds` | Who is around V: people within 60 m, hostiles to the full reach, V's threat list |
| `Orders.reds` | One order per enemy, the 40 % share, bosses with their own fight, decoys, other mods' squads, enemies not fighting V |
| `Officers.reds`, `Doctrine.reds`, `Punish.reds`, `KillZone.reds`, `Resolve.reds`, `Playstyle.reds` | Officers, faction doctrine, punish pushes, kill-zone memory, commit / fall back, playstyle |
| `Grenade.reds`, `Flank.reds`, `Reload.reds`, `CheckIn.reds` | Breach grenade, flank breaches, reload discipline, missing check-ins |
| `Temperament.reds`, `Wounded.reds` | Faction temperaments; the maimed and rescuers |
| `GaitMix.reds`, `Melee.reds`, `Evade.reds`, `Rush.reds` | Walk / run / sprint mix, melee sprint, curved approach and sidesteps, brawler rush |
| `SandyAvoid.reds`, `MbaiBridge.reds`, `MbaiGate.reds` | The in-place avoid gate; Much Better AI's hop / strafe timing; whether Much Better AI still steps aside for Immersive Shooting AI |
| `Blindside.reds`, `Strike.reds`, `Peek.reds`, `Discipline.reds`, `Weave.reds`, `Jiggle.reds` | Behind V, hit and run, peek variants (and the shot check), no open ground, dash and fire, micro-strafing (and the cover diagnostic) |
| `Duel.reds` | Duel mode, its own 0.1 s tick |
| `Pursuit.reds` | Keep the duel, fire at the mover, tail, cut-off, move up, landing push, blink chains |
| `Look.reds` | How teleports and fast enemies look |
| `Chrome.reds` | Cyber Enemies' abilities on more enemies; teleports kept in V's view; landed enemies turned to face her |
| `SmartEvade.reds` | V's dodge shakes off smart rounds |
| `DeadeyeLoop.reds`, `StatusFlood.reds`, `Storage.reds` | Freeze guards; the one log storage of the package |
| `EoncPhoenixBridge.reds` | Enemies of Night City's reflected death hacks into Fenix Rebirth |
| `Score.reds`, `Tough.reds`, `Quiet.reds`, `Sight.reds`, `Cost.reds` | Logs only: scorecard, enemies that will not go down, characters that ignore V, spotting times, squad-check cost |
| `VisionCones.reds`, `CombatAwareness.reds`, `CorpIntel.reds`, `BossBar.reds` | Game side of NGO - System Reaper HUD |
| `Bosses.reds`, `SmallBoss.reds`, `SmallBossList.reds` | Game side of NGO - Boss Fights (fight log, small bosses, generated boss list) |
| `CeHooks.reds` | Leftover of the dropped Combat Evolved branch; answers "no" |
| `SandyDodge.reds` | Leftover helper for a Sandevistan Dodge fix NGO no longer ships; harmless |

**`r6/tweaks/LocalFixes/breach.yaml`** - the status effects the modules put on enemies (breach push, wary, reload now,
three temperaments), the blink's cloak shimmer and the ghost effect record.

Offline tests: `dev_tools/test_enemy_tactics.lua` and `dev_tools/test_detection_standalone.lua`; `dev_tools/ngo.py`
compiles and tests every module.
