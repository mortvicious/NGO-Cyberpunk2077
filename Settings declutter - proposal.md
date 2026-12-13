# Settings declutter - proposal (2026-12-13)

For approval. **Nothing has been changed.** The changes go in only after you approve this, and after the migration to `mods\NGO - <name>\` is done. Then each mod gets compiled with its checks.

**Rule kept:** no control goes away. Every module keeps its switch and its numbers. Decluttering here means a better order, clearer names, and an **Advanced** and a **Debug** part that stay hidden until you switch them on. The only settings that leave are dead or duplicated ones (RETIRE), and each of those is named below. Nothing is made easier. Saved values carry over, because settings are saved by their key, and no key is renamed.

## Biggest wins

| Mod | Settings now | Visible after | Advanced | Debug | Personal | Retire |
|---|---|---|---|---|---|---|
| NGO - Enemy Tactics | 273 + 1 button | **45** | 218 | 9 + button | 1 (+2 hidden) | 0 (jiggle: your call) |
| NGO - Sandevistan | 128 | **23** | 94 | 6 | 0 | 5 |
| NGO - System Reaper HUD | 107 + 5 hotkeys | **31** | 67 | 5 | 1 | 3 |
| NGO - Boss Fights | 11 | 5 | 4 | 1 | 0 | 1 (Health x, your call) |
| NGO - Enemy Arsenal | 10 | 3 | 6 | 1 | 0 | 0 |
| NGO - Weapon Balance | 20 | 3 (incl. 1 HARDCORE22 switch from 3) | 12 | 1 | 3 merged | 2 |
| NGO - Sprint FX | 28 | 7 (+7 burst, only with Chrome Stride / Running Man) | 13 | 1 | burst set | 0 |
| Strafe Tuning (in MBAI bridge) | 12 | 3 | 5 | 0 | 0 | 4 |
| MBAI bridge, EONC detection | 0 (constants) | 0 | - | - | 1 | - |
| Deep Night (orphan section in user.ini) | 10 | 0 | - | - | - | 10 (already retired 12-07) |
| **All live settings** | **590** (+10 orphan) | **122** (+7 burst) | | | | |
| NGO - personal (not released) | 1 (+ moved-in `muteFocus`) | 2 | - | - | - | - |

**What matters most before a public release.** These ship today with the wrong default:
1. **Sandevistan:** *Reveal all perks*, *Unlock all perks* and *Debug strip* are **on** by default ("preview build"), and so is *Show what a press would do*. A public user would get every perk free. Set all four **off** by default. Your saved `user.ini` keeps them on for you.
2. **System Reaper HUD:** the design defaults to **Off** (Preem Bodycam's own look). A fresh install shows no System Reaper. Default it to System Reaper (3). It also needs Preem Bodycam to draw anything; say so on the mod page.
3. **Enemy Tactics:** two duel numbers reach you only through the one-time "stage" upgrade of your own `config.json`: fire wait 0.6 s and stand 0.3 s. A fresh install gets the old 1.5 s and 0.8 s, which is slower. Make 0.6 and 0.3 the defaults, then drop the stage machinery (`mainStage`) and the Combat Evolved profile switching (`ceStage`) from the public build.
4. **Enemy Tactics:** the description of *Duel mode* says "main profile: off", but it is on.
5. **System Reaper HUD:** *Log calibration* is on by default. Turn it off.

**How the hiding works (no new risk to the scripts):**
- **Enemy Tactics, System Reaper HUD and the other CET menus (Native Settings).** A switch at the top, **Show advanced settings**, adds the Advanced subcategories at the bottom of the tab; switched off, they are removed (`removeSubcategory`). **Debug** (logs, test buttons) is the last subcategory, shown only with Advanced on. Only menu-building Lua changes. The values handed to the scripts stay exactly as they are: no `Configure*` call changes, so the 12-parameter limit is not touched. **Upvalue risk:** each new group gets its own builder function, as `duelMenu` and `lookMenu` already do. `buildMenu` today uses about 20 outside variables, and the HUD's 14, so neither is near 60. The new switch is one cfg key, read only by Lua.
- **Sandevistan (Mod Settings).** Mod Settings has no folding, but this install supports `ModSettings.dependency`: a row shows only while a given switch is on (Chrome Stride uses it, and our Mod Settings rebuilds the rows when the switch changes). One switch, **Show advanced settings**, in the first category, plus a dependency on each Advanced field. The Advanced categories get higher `category.order` numbers, so they come last. Only `@runtimeProperty` lines change; field names and values do not. **Not yet proven:** whether a dependency hides rows that sit in a *different category* from the switch. Check it on the first build. Fallback: put the Advanced categories last with an "Advanced -" name prefix, with no hiding.

**Verdicts:** KEEP = main page · GROUP = moved or merged into a clearer group (still visible) · ADVANCED · DEBUG · PERSONAL = your setup or taste · RETIRE = hard-code (value given). "Saved" shows your value; `=` means the same as the default, `-` means not saved yet (the setting is newer than your file, so the default applies).

---

## NGO - Enemy Tactics (Native Settings tab "Enemy Tactics")

**Now:** 273 settings and 1 button in 21 subcategories. The order follows when each module was built, not what it does. The Log subcategory sits in the middle, with Pursuit and Look after it. Log switches are spread over five sections. Three melee features sit in three different places.

**Proposed main page (45):**
1. **General:** fade in fights (`memoryFade`), share of a squad on tactics (`orderShare`), and *Show advanced settings*.
2. **Squad:** breach, leave the maimed out, breach grenade, flank breaches, punish pushes, commit, fall back, kill-zone memory, officers, faction doctrine, temperaments, playstyle, gait mix, reload discipline, missing check-ins, check-in warning.
3. **Melee enemies:** melee sprint, brawler rush.
4. **Dodging when V aims:** sidestep, standing enemies dodge too, Sandevistan users avoid bullets.
5. **Techniques:** behind V, hit and run, no open ground, dash and fire.
6. **Duel:** duel mode, commit-rush, two on one, teammates help.
7. **Pursuit:** keep the duel, fire at the mover, tail, cut-off, move up, push the landing, blink, and teleports in view (deg).
8. **Look:** vanishing effect, appearing effect, trail, body glitch, Sandevistan Addons' ghosts.
9. **Cyber Enemies' chrome:** the main switch.

**Advanced (218), one subcategory per group above.** Two new groups gather numbers that are scattered today:
- **Much Better AI timing:** `hopScale`, `strafeScale`, `duelStrafeScale`, `duelMbaiHold`. All four do nothing without Much Better AI.
- **Duel by rank:** the 20 rookie / regular / elite numbers.

**Debug:** the 9 log switches and *Test the effects*.

**Unclear names and texts to fix:**
- *Different doors* → *Flank breaches*.
- *Ring moves around V: run share*: say what a ring move is.
- *Hop speed without chrome* → *Dodge burst speed (no implant)*.
- Labels that start with "..." need a full name once they move away from their parent, e.g. *... also when they stand or strafe*.
- Some texts carry development notes. Drop: "Was 0.5 / 0.6", "80 = as before", "(default since 12-07)", "whether it shows on others is what the test tells", "Johnny's glitch is the first try".
- *Reload discipline* and *Sprint when they have no line of fire* need other NGO pieces (the MBAI bridge, Much Better AI). Say so in the text.

**Duplicates with other mods:**
- `memoryFade` overwrites Enhanced Detection Memory's fade and the game's. It also reaches bosses, on purpose.
- `hopScale`, `strafeScale` and the duel strafe timers sit on top of Much Better AI's own evasion timing. Strafe Tuning's strafe sliders reach only the enemies Much Better AI does not run.
- `avoidActiveRest` also gates the Kerenzikov in-place avoid, whose base rest sits in Strafe Tuning.
- `chrome*` add to Cyber Enemies, whose own Mod Settings still decide whether an ability works at all.
- `lookGhosts` needs Sandevistan Addons' own *Enemy Sandevistan trails* switch on.
- Three "Sandevistan speed x" sliders (behind V 4, hit and run 4, duel 3). Keep them separate, but side by side in Advanced.

**Not working, or unproven:**
- No setting is dead: every key reaches a script field that is read.
- `lookWorldFx`, and the *Oda's trail* / *afterimages* trail choices, are world effects. In the 12-06 test they showed nothing. Your saved trail is *Oda's trail*. Run the 17-step test (steps 7-10, 14-15) once. If nothing shows, retire the world picker and those trail choices.
- *Micro-strafing* (`jiggle` + 6 numbers) has been off since 12-05 because you rejected it. It is proposed for Advanced → "Experimental". Say if you would rather retire the whole module.
- `pursuitStartSpeed` sits under the log switch, but it also starts cut-offs and fire-at-mover. It moves to the Pursuit Advanced group.

**Personal:** `muteFocus` (mute V's focus whoosh) is your taste and not enemy tactics. Move it to *NGO - personal*, next to the fire-sound mute. The hidden `ceStage` and `mainStage`, together with the Combat Evolved test-profile switching, are your own setup's machinery: leave them out of the public build.


**Squad: breach and pushes**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `breach` | Breach | true | = | KEEP |  |
| `breachSquad` | Squad size needed | 2 | = | ADVANCED |  |
| `breachHold` | V holds a spot for (s) | 6.0 | = | ADVANCED |  |
| `breachUnseen` | ... unseen for (s) | 2.5 | = | ADVANCED |  |
| `breachUnseenShare` | Share of the squad that may see her | 0.5 | = | ADVANCED |  |
| `breachCooldown` | Rest between breaches (s) | 20 | = | ADVANCED |  |
| `breachers` | Enemies sent | 3 | = | ADVANCED |  |
| `breachersBig` | ... from a squad of six or more | 4 | = | ADVANCED |  |
| `wounded` | Leave the maimed and rescuers out | true | = | KEEP | made for Relentless; works without |
| `grenade` | Breach grenade | true | = | KEEP |  |
| `grenadeWait` | Wait for the throw (s) | 6.0 | = | ADVANCED |  |
| `grenadeRest` | Rest between grenade breaches (s) | 25 | = | ADVANCED |  |
| `flank` | Different doors | true | = | KEEP | rename: 'Flank breaches' ('Different doors' is unclear) |
| `flankRadius` | Distance of the side spot from V (m) | 8 | = | ADVANCED |  |
| `flankAngle` | How far round (degrees) | 100 | = | ADVANCED |  |
| `flankSeconds` | Go in at the latest after (s) | 7 | = | ADVANCED |  |
| `flankMaxPath` | Longest way round (m) | 60 | = | ADVANCED |  |
| `punish` | Punish pushes | true | = | KEEP |  |
| `punishReload` | ... when V reloads | true | = | ADVANCED | trigger switch |
| `punishHeal` | ... when V heals | true | = | ADVANCED | trigger switch |
| `punishHack` | ... when V uploads a quickhack | true | = | ADVANCED | trigger switch |
| `punishPushers` | Enemies that rush | 2 | = | ADVANCED |  |
| `punishRange` | Within (m) | 25 | 30 | ADVANCED | saved 30 (harder than default 25) |
| `punishSeconds` | They keep coming for (s) | 5.0 | = | ADVANCED |  |
| `punishCooldown` | Rest between rushes (s) | 8 | = | ADVANCED |  |
| `commit` | Commit when V is badly hurt | true | = | KEEP |  |
| `commitHealth` | V's health at or under (%) | 25 | = | ADVANCED |  |
| `commitCooldown` | Rest between commits (s) | 15 | = | ADVANCED |  |
| `fallback` | Fall back when nearly wiped | true | = | KEEP |  |
| `fallbackLeft` | Enemies left | 1 | = | ADVANCED |  |
| `fallbackFrom` | ... of a squad of at least | 4 | = | ADVANCED |  |
| `zone` | Kill-zone memory | true | = | KEEP |  |
| `zoneDeaths` | Enemies down | 2 | = | ADVANCED |  |
| `zoneRadius` | Within (m) of each other | 5.0 | = | ADVANCED |  |
| `zoneWindow` | Inside (s) | 20 | = | ADVANCED |  |
| `zoneLock` | Approach closed for (s) | 25 | = | ADVANCED |  |

**Squad: who leads, how they move**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `officers` | Officers matter | true | = | KEEP |  |
| `officerPace` | Pace with an officer | 0.7 | = | ADVANCED |  |
| `officerExtra` | Extra enemies sent with an officer | 1 | = | ADVANCED |  |
| `officerShock` | No breach after the officer falls (s) | 6 | = | ADVANCED |  |
| `officerLeaderless` | Leaderless for (s) | 30 | = | ADVANCED |  |
| `officerLeaderlessPace` | Pace while leaderless | 1.6 | = | ADVANCED |  |
| `officersBack` | Officers go in last | true | = | ADVANCED |  |
| `officerElites` | Elites count as officers | false | = | ADVANCED |  |
| `doctrine` | Faction doctrine | true | = | KEEP |  |
| `temperaments` | Temperaments by faction | true | = | KEEP |  |
| `style` | Reading V's playstyle | true | = | KEEP |  |
| `styleCloak` | Cloaked: nobody is sent | true | = | ADVANCED |  |
| `styleSlow` | Time slowed: nobody is sent | true | = | ADVANCED |  |
| `styleHacker` | Netrunner: get to the hacker | true | = | ADVANCED |  |
| `styleSniper` | Marksman: close the distance | true | = | ADVANCED |  |
| `styleClose` | Close-quarters: do not run onto it | true | = | ADVANCED |  |
| `gait` | Gait mix | true | = | KEEP |  |
| `gaitNear` | \"Near V\" reaches (m) | 8 | = | ADVANCED |  |
| `gaitWalk` | Walk share x | 1.0 | = | ADVANCED |  |
| `gaitSprint` | Sprint share x | 1.0 | = | ADVANCED |  |
| `gaitBlindSprint` | Sprint when they have no line of fire | 0.7 | = | ADVANCED | needs Much Better AI |
| `gaitRingRun` | Ring moves around V: run share | 0.9 | = | ADVANCED | label unclear: 'Ring moves around V' -> 'Moves that keep a line on V: run share' |
| `reload` | Reload discipline | true | = | KEEP | needs the MBAI bridge (say so in the label) |
| `reloadBelow` | Top up below this share of the magazine | 0.8 | = | ADVANCED |  |
| `reloadRest` | Seconds between two top-ups | 3.0 | = | ADVANCED |  |
| `checkIn` | Missing check-ins | true | = | KEEP | out of combat; the only stealth module |
| `checkWarn` | Warn on screen | true | = | KEEP |  |
| `checkSeconds` | A guard is missed after (s) | 150 | = | ADVANCED |  |
| `checkWarnAt` | Warning this many seconds before | 30 | = | ADVANCED |  |
| `checkRest` | Rest after an alarm (s) | 120 | = | ADVANCED |  |

**Melee enemies (new; gathers three sections)**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `melee` | Melee enemies sprint to close | true | = | GROUP | from Gait mix |
| `meleeFrom` | ... while farther than (m) | 6.0 | 3.5 | ADVANCED | saved 3.5 (default 6) |
| `rush` | Brawler rush | true | = | GROUP | from its own section |
| `rushFrom` | ... from at least (m) | 4.0 | = | ADVANCED |  |
| `rushReach` | ... up to (m) | 30 | = | ADVANCED |  |
| `rushRelease` | ... lets go at (m) | 2.5 | = | ADVANCED |  |
| `rushShare` | ... share of a squad's brawlers at once | 0.5 | = | ADVANCED |  |
| `rushJuice` | ... Animals' speed x | 1.25 | = | ADVANCED | speed burst |
| `rushRest` | ... same enemy again after (s) | 3.0 | = | ADVANCED |  |
| `rushZig` | ... zig-zag while aimed at | true | = | ADVANCED |  |

**Dodging when V aims**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `evadeHop` | Sidestep under the crosshair | true | = | KEEP |  |
| `evadeRest` | Rest before the same enemy sidesteps again (s) | 2.5 | = | ADVANCED |  |
| `evadeAim` | ... also when they stand or strafe | true | = | KEEP | label starts with '...': give it a full name, 'Standing enemies dodge too' |
| `evadeReact` | Reaction time (s) | 0.25 | 0.1 | ADVANCED | saved 0.10 (default 0.25) |
| `evadeGap` | Between two enemies' sidesteps (s) | 0.35 | = | ADVANCED |  |
| `evadeBend` | Curved approach | true | = | ADVANCED | self-described experimental: effect unknown |
| `avoidSandy` | Sandevistan users avoid bullets | true | = | KEEP |  |
| `avoidActiveRest` | In-place avoids: rest per enemy (s) | 1.5 | = | ADVANCED | also gates the Kerenzikov avoid of Strafe Tuning; drop 'Was 0.5 / 0.6' from the text |
| `avoidChance` | In-place avoids: chance per shot | 0.5 | = | ADVANCED |  |
| `hopScale` | Much Better AI's hops: timing x | 0.3 | = | ADVANCED | -> 'Much Better AI timing' group (with duelMbaiHold, duelStrafeScale); does nothing without MBAI |
| `strafeScale` | Much Better AI's strafes: timing x | 0.6 | = | ADVANCED | -> 'Much Better AI timing' group; overlaps Strafe Tuning's strafe sliders (they reach only non-MBAI enemies) |

**Behind V and hit-and-run**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `blind` | Behind V | true | = | KEEP |  |
| `blindRest` | Same enemy again after (s) | 14 | = | ADVANCED |  |
| `blindGap` | Between two runs of the squad (s) | 4 | = | ADVANCED |  |
| `blindMax` | Runs at once | 2 | = | ADVANCED |  |
| `blindAngle` | \"Not looking\" from (degrees off the centre of the view) | 70 | = | ADVANCED |  |
| `blindSandySpeed` | Sandevistan speed x | 4.0 | = | ADVANCED | one of 3 'Sandevistan speed x' sliders (also strikeSpeed, duelSandySpeed) |
| `blindKeren` | ... Kerenzikov users too | true | = | ADVANCED |  |
| `blindDash` | ... dash users too | true | = | ADVANCED |  |
| `strike` | Hit and run from cover | true | = | KEEP |  |
| `strikeHold` | ... out and shooting for (s) | 0.9 | = | ADVANCED |  |
| `strikeHoldOther` | ... others out for (s) | 1.8 | = | ADVANCED |  |
| `strikeSpeed` | ... Sandevistan speed x | 4.0 | = | ADVANCED | see blindSandySpeed |
| `strikeRest` | ... same enemy again after (s) | 12 | = | ADVANCED |  |
| `strikeGap` | ... between two strikes of the squad (s) | 5 | = | ADVANCED |  |
| `strikeKeren` | ... Kerenzikov users too | true | = | ADVANCED |  |
| `feint` | ... feint | true | = | ADVANCED | peek variant of hit and run |
| `feintChance` | ... feint: how often | 0.35 | = | ADVANCED |  |
| `feintShow` | ... feint: shown for (s) | 0.3 | = | ADVANCED |  |
| `cross` | ... cross to another cover | true | = | ADVANCED |  |
| `crossChance` | ... cross: how often | 0.4 | = | ADVANCED |  |
| `pair` | ... two at once | true | = | ADVANCED |  |
| `pairChance` | ... two at once: how often | 0.5 | = | ADVANCED |  |
| `pairAngle` | ... two at once: at least (degrees apart, seen from V) | 40 | = | ADVANCED |  |
| `peekFlash` | ... flash first | true | = | ADVANCED |  |
| `peekFlashChance` | ... flash first: how often | 0.5 | = | ADVANCED |  |
| `peekFlashRest` | ... flash first: at most every (s) | 20 | = | ADVANCED |  |
| `peekFlashLead` | ... flash first: they come out after it is thrown by (s) | 1.0 | = | ADVANCED |  |
| `snap` | Snappier peeks | true | = | ADVANCED | refinement of hit and run / dash and fire |
| `snapSpeed` | ... speed x | 2.0 | = | ADVANCED |  |
| `snapTime` | ... for (s) | 0.4 | = | ADVANCED |  |
| `expose` | No open ground under fire | true | = | KEEP |  |
| `exposeQuiet` | ... V counts as shooting for (s) after her last shot | 3.0 | = | ADVANCED |  |
| `exposeGrace` | ... an enemy may stand in her line for (s) | 1.0 | = | ADVANCED |  |
| `exposeRest` | ... the same enemy moved again after (s) | 4 | = | ADVANCED |  |
| `exposeMax` | ... moves at once | 3 | = | ADVANCED |  |
| `exposeAim` | ... only within (degrees of her aim) | 15 | = | ADVANCED |  |
| `weave` | Dash and fire in the open | true | = | KEEP | needs 'No open ground' on |
| `weaveChance` | ... how often (share of the cases) | 0.7 | = | ADVANCED |  |
| `weaveTime` | ... goes on for about (s) | 4.0 | = | ADVANCED |  |
| `weaveMax` | ... at once | 2 | = | ADVANCED |  |
| `weaveRest` | ... the same enemy again after (s) | 8 | = | ADVANCED |  |
| `jiggle` | Micro-strafing | false | = | ADVANCED | off since 12-05, you rejected it: Advanced 'Experimental', or RETIRE the whole module (7 settings) if you no longer want it |
| `jiggleMax` | ... enemies at once | 4 | = | ADVANCED |  |
| `jiggleIdle` | ... after standing still for (s) | 1.0 | = | ADVANCED |  |
| `jiggleMinStep` | ... step length from (m) | 0.6 | = | ADVANCED |  |
| `jiggleMaxStep` | ... to (m) | 1.6 | = | ADVANCED |  |
| `jigglePauseMin` | ... pause from (s) | 0.3 | = | ADVANCED |  |
| `jigglePauseMax` | ... to (s) | 1.0 | = | ADVANCED |  |

**Duel**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `duel` | Duel mode | true | = | KEEP | description is stale: says 'main profile: off' - it is on by default |
| `duelCommit` | Commit-rush on her busy moments | true | = | KEEP |  |
| `duelPin` | Two on one: teammates fire when her aim settles | true | = | KEEP |  |
| `duelHelp` | Teammates help | true | = | KEEP |  |
| `duelEngaged` | Enemies that fire at her duel | true | = | ADVANCED |  |
| `duelStrafe` | No idle stand: strafe legs | true | = | ADVANCED |  |
| `duelShotReact` | Snap dodges on her shot and on a hit | true | = | ADVANCED |  |
| `duelLunge` | Melee lunge | true | = | ADVANCED | melee: could sit in 'Melee enemies' |
| `duelNear` | ... starts within (m) with a clear line | 25 | = | ADVANCED |  |
| `duelAimAngle` | ... 'aimed at' within (degrees of the view's centre) | 6.0 | = | ADVANCED |  |
| `duelAimWidth` | ... and never narrower than (m either side of her aim) | 1.0 | = | ADVANCED |  |
| `duelEngagedRange` | ... within (m) | 35 | = | ADVANCED |  |
| `duelEngagedWindow` | ... its last round at her at most (s) ago | 3.0 | = | ADVANCED |  |
| `duelLostTime` | A duel ends after this long without a line on her (s) | 8.0 | = | ADVANCED |  |
| `duelFar` | ... or when it is farther than (m) | 45 | = | ADVANCED |  |
| `duelReactElite` | Reaction: elite / officer / chrome (s) | 0.15 | = | ADVANCED | rank table |
| `duelReactRegular` | Reaction: regular (s) | 0.25 | = | ADVANCED | rank table |
| `duelReactRookie` | Reaction: rookie (s) | 0.4 | = | ADVANCED | rank table |
| `duelChainElite` | Dodges in a row: elite / officer / chrome | 6 | = | ADVANCED | rank table |
| `duelChainRegular` | Dodges in a row: regular | 5 | = | ADVANCED | rank table |
| `duelChainRookie` | Dodges in a row: rookie | 4 | = | ADVANCED | rank table |
| `duelGapElite` | Gap after a run: elite / officer / chrome (s) | 3.0 | = | ADVANCED | rank table |
| `duelGapRegular` | Gap after a run: regular (s) | 3.5 | = | ADVANCED | rank table |
| `duelGapRookie` | Gap after a run: rookie (s) | 4.0 | = | ADVANCED | rank table |
| `duelBurstElite` | Hop speed without chrome: elite / officer x | 1.4 | = | ADVANCED | rank table; label 'Hop speed without chrome' unclear -> 'Dodge burst speed (no implant)' |
| `duelBurstRegular` | Hop speed without chrome: regular x | 1.3 | = | ADVANCED | rank table |
| `duelBurstRookie` | Hop speed without chrome: rookie x | 1.2 | = | ADVANCED | rank table |
| `duelSandySpeed` | Hop speed with a Sandevistan running x | 3.0 | = | ADVANCED | see blindSandySpeed |
| `duelGameShare` | Share of dodges asked of the game | 0.35 | = | ADVANCED |  |
| `duelFireWait` | Fire before the next dodge: wait at most (s) | 1.5 | 0.6 | ADVANCED | saved 0.6 = main-profile stage 2; default still 1.5 - make 0.6 the default |
| `duelStand` | Fire before the next dodge: stand at least (s) | 0.8 | 0.3 | ADVANCED | saved 0.3 = stage 2; default still 0.8 - make 0.3 the default |
| `duelIdle` | ... after standing (s) | 0.6 | = | ADVANCED |  |
| `duelShotElite` | ... on her shot: elite / officer / chrome | 1.0 | = | ADVANCED | rank table |
| `duelShotRegular` | ... on her shot: regular | 0.65 | = | ADVANCED | rank table |
| `duelShotRookie` | ... on her shot: rookie | 0.35 | = | ADVANCED | rank table |
| `duelHitElite` | ... on a hit: elite / officer / chrome | 1.0 | = | ADVANCED | rank table |
| `duelHitRegular` | ... on a hit: regular | 0.5 | = | ADVANCED | rank table |
| `duelShotAngle` | ... her shot counts within (degrees of her aim) | 8 | = | ADVANCED |  |
| `duelBehindMelee` | Melee duellists that go for her back | 0.25 | = | ADVANCED |  |
| `duelBehindOther` | Other duellists that go for her back | 0.1 | = | ADVANCED |  |
| `duelCommitChance` | ... chance for the others | 0.4 | = | ADVANCED |  |
| `duelCommitRest` | ... one try per enemy every (s) | 5.0 | = | ADVANCED |  |
| `duelPinCount` | ... teammates at once | 2 | = | ADVANCED |  |
| `duelPinSpeed` | ... their own time x | 1.5 | = | ADVANCED |  |
| `duelPinTime` | ... for (s) | 0.8 | = | ADVANCED |  |
| `duelPinRest` | ... at most once every (s), whole squad | 1.5 | = | ADVANCED |  |
| `duelMbaiHold` | Much Better AI's own hops held for duellists (s) | 6 | = | ADVANCED | -> 'Much Better AI timing' group; does nothing without MBAI |
| `duelStrafeScale` | Strafe timers for duellists x | 0.4 | = | ADVANCED | -> 'Much Better AI timing' group |

**Pursuit (V relocating)**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `pursuitKeep` | Keep the duel while she relocates | true | = | KEEP |  |
| `pursuitFire` | Fire at the mover | true | = | KEEP |  |
| `pursuitTail` | Tail her when she gets away | true | = | KEEP |  |
| `pursuitCut` | Cut her off | true | = | KEEP |  |
| `pursuitUp` | Move up while she runs | true | - | KEEP | not in your saved file yet (added after it was written): default applies |
| `pursuitArrive` | Push her landing spot sooner | true | - | KEEP | not saved yet |
| `pursuitBlink` | Blink after her when she flees | true | = | KEEP |  |
| `teleportView` | Teleports land where V can see them (deg) | 20 | = | KEEP | covers Cyber Enemies' flash step too; drop '(default since 12-07)' from the text |
| `pursuitBlinkKeren` | ... Kerenzikov owners too | true | = | ADVANCED |  |
| `pursuitKeepTime` | ... for at most (s) | 8.0 | = | ADVANCED |  |
| `pursuitKeepFar` | ... up to (m) | 70 | = | ADVANCED |  |
| `pursuitSnapChance` | ... regulars fire sooner by chance | 0.5 | = | ADVANCED |  |
| `pursuitTailMax` | ... at most at once | 2 | = | ADVANCED |  |
| `pursuitTailLead` | ... lead her by (s) | 0.5 | = | ADVANCED |  |
| `pursuitTailLeg` | ... a leg lasts (s) | 0.8 | = | ADVANCED |  |
| `pursuitTailWindow` | ... then a window to fire (s) | 0.8 | = | ADVANCED |  |
| `pursuitTailChance` | ... other elites tail by chance | 0.5 | = | ADVANCED |  |
| `pursuitCutMax` | ... runners per move of hers | 1 | = | ADVANCED |  |
| `pursuitCutLead` | ... to where she will be in (s) | 2.0 | = | ADVANCED |  |
| `pursuitCutRange` | ... from at most (m) | 30 | = | ADVANCED |  |
| `pursuitUpMax` | ... at most per move of hers | 3 | - | ADVANCED | not saved yet |
| `pursuitUpFar` | ... only enemies at least this far from her (m) | 25 | - | ADVANCED | not saved yet |
| `pursuitUpLen` | ... one bound of up to (m) | 10 | - | ADVANCED | not saved yet |
| `pursuitUpView` | ... stop when her aim comes within (deg) | 20 | - | ADVANCED | not saved yet |
| `pursuitArriveMin` | ... after a move of at least (m) | 8 | - | ADVANCED | not saved yet |
| `pursuitArriveFast` | ... wait x: drilled, loud, ex-military or bold squads | 0.4 | - | ADVANCED | not saved yet |
| `pursuitArriveStreet` | ... wait x: other squads | 0.6 | - | ADVANCED | not saved yet |
| `pursuitArriveCautious` | ... wait x: cautious squads | 1.0 | - | ADVANCED | not saved yet |
| `pursuitBlinkMax` | ... chasers at once | 3 | = | ADVANCED |  |
| `pursuitBlinkRest` | ... each rests after its chain (s) | 6.0 | = | ADVANCED |  |
| `pursuitChainLow` | ... blinks in a row: Kerenzikov regulars | 4 | = | ADVANCED |  |
| `pursuitChainMid` | ... Sandevistan regulars, Kerenzikov officers / elites | 10 | = | ADVANCED |  |
| `pursuitChainHigh` | ... Sandevistan officers / elites | 40 | = | ADVANCED |  |
| `pursuitChainGap` | ... between blinks (s) | 0.4 | = | ADVANCED |  |
| `pursuitBlinkLead` | ... land ahead of V by (s) | 0.8 | = | ADVANCED |  |
| `pursuitChainFire` | ... time to fire after a landing (s) | 1.5 | = | ADVANCED |  |
| `pursuitChainHold` | ... a chain waits while V stands and fights (s) | 30 | = | ADVANCED |  |
| `pursuitBlinkFlee` | ... she flees after running (s) | 2.5 | = | ADVANCED |  |
| `pursuitBlinkAim` | ... share to her crosshair's point | 0.5 | = | ADVANCED |  |
| `pursuitBlinkSide` | ... this far to her left / right (m) | 4.0 | = | ADVANCED |  |
| `pursuitBlinkSpread` | ... nearer / farther by up to (m) | 3.0 | = | ADVANCED |  |
| `pursuitBlinkFar` | ... only enemies this far from her (m) | 12 | = | ADVANCED |  |
| `pursuitBlinkGiveUp` | ... the squad gives up a chase after about (s) | 60 | = | ADVANCED |  |
| `pursuitStartSpeed` | ... a move starts above (m/s) | 3.0 | = | ADVANCED | sits under the log switch but also starts cut-offs and fire-at-mover: not log-only |

**How teleports and fast enemies look**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `lookVanishFx` | Vanishing effect | 4 | = | KEEP |  |
| `lookAppearFx` | Appearing effect | 2 | 4 | KEEP | saved 4 = Everything (default 2) |
| `lookTrailFx` | Trail | 5 | 2 | KEEP | saved 2 = Oda's trail (default 5); Oda's trail / afterimages are world effects - unproven that they show |
| `lookBodyFx` | Glitch on the enemy's body | 1 | = | KEEP |  |
| `lookGhosts` | Sandevistan Addons' ghost copies | true | = | KEEP | needs Sandevistan Addons + its own 'Enemy Sandevistan trails' switch |
| `lookWorldFx` | Glitch in the world | 0 | = | ADVANCED | world effects showed nothing in the 12-06 test; RETIRE if the 17-step test confirms (steps 7-10) |
| `lookVanishTime` | ... it takes to vanish (s) | 0.7 | = | ADVANCED |  |
| `lookAppearTime` | ... it takes to appear (s) | 0.5 | = | ADVANCED |  |
| `lookPath` | Draw the way it came | true | = | ADVANCED |  |
| `lookDashIn` | Come in from the side | true | = | ADVANCED |  |
| `lookDashSide` | ... from this far to the side (m) | 7.0 | = | ADVANCED |  |
| `lookDashSpeed` | ... its speed on that dash (x own time) | 2.5 | = | ADVANCED |  |
| `lookFlashStep` | Cyber Enemies' flash step looks the same | true | = | ADVANCED |  |
| `lookTrailAll` | ... on every enemy in fast time | true | = | ADVANCED |  |
| `lookTrailGap` | ... an afterimage every (s) | 0.15 | = | ADVANCED |  |
| `lookFast` | ... on every fast move of a Sandevistan owner | true | = | ADVANCED |  |
| `lookFastSpeed` | ... from this speed (m/s) | 7.0 | = | ADVANCED |  |
| `lookBodyTrail` | ... the body glitch through its trail too | true | = | ADVANCED |  |
| `lookEsde` | ESDE's dash ghost on enemies | false | = | ADVANCED | ESDE only; off (you prefer Sandevistan Addons); text 'whether it shows is what the test tells' is dev talk |

**Cyber Enemies' chrome**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `chrome` | Cyber Enemies' abilities on more enemies | true | = | KEEP | needs Cyber Enemies |
| `chromeFlash` | ... flash step for every Sandevistan owner | true | = | ADVANCED |  |
| `chromeRadar` | ... radar for netrunners and corp / police / military officers | true | = | ADVANCED |  |
| `chromeAwacs` | ... AWACS for corp / police / military officer netrunners | true | = | ADVANCED |  |
| `chromeThreat` | ... threat detector for officers and better already hostile to V | true | = | ADVANCED |  |
| `chromeMerge` | Cyber Enemies' abilities on Enemies of NC's bosses | true | = | ADVANCED | a fix for Enemies of NC + Cyber Enemies together; could be automatic when both are installed |
| `chromeReach` | Look this far round V (m) | 60 | = | ADVANCED |  |
| `chromeShare` | Share of those who qualify that get each (%) | 100 | = | ADVANCED |  |
| `chromeCamoUnseen` | Camo users count as unseen for the run behind V | true | = | ADVANCED |  |
| `chromeFlashSnap` | Fire at once after a flash step | true | = | ADVANCED |  |
| `chromeRadarChase` | Radar keeps the chase going | true | = | ADVANCED |  |

**Memory, orders, other mods**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `memoryFade` | Fade in fights: V counts as lost after (s) | 5.0 | = | KEEP | overrides Enhanced Detection Memory's / the game's fade (TweakDB); reaches bosses too |
| `orderShare` | At most this share of a squad on tactics at once | 0.4 | = | KEEP |  |
| `onlyFightingV` | Only order enemies whose fight is with V | true | = | ADVANCED |  |
| `foreignSquads` | Leave other mods' own squads alone | false | = | ADVANCED | Streets of Night City only -> 'Other mods' subgroup |
| `lookNear` | Look closely for fighters within (m) | 60 | = | ADVANCED | performance; drop '80 = as before' from the text |
| `deadeyeGuard` | Freeze guard: Deadeye loop | true | = | ADVANCED | freeze guard: 'Stability' subgroup, default on |
| `muteFocus` | Mute the focus whoosh | true | = | PERSONAL | your taste (V's focus whoosh), not enemy tactics: move to 'NGO - personal' or Sandevistan; default off if it stays public |

**Logs (debug)**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `log` | Write tactics_log.txt | true | = | DEBUG |  |
| `logStatus` | ... and a status line every 20 s in a fight | true | = | DEBUG |  |
| `duelLog` | Log every duel | true | = | DEBUG |  |
| `pursuitLog` | Log her relocations | true | = | DEBUG |  |
| `pursuitMinLog` | ... logged from (m) | 6 | = | DEBUG |  |
| `ignoredLog` | Log enemies that ignore V | true | = | DEBUG | now under 'Memory and orders' |
| `toughLog` | Log enemies that will not go down | true | = | DEBUG | now under 'Memory and orders' |
| `toughHits` | ... after this many hits | 6 | = | DEBUG |  |
| `chromeLog` | Log who got what | true | = | DEBUG |  |

**Hidden (not in the menu)**

| Setting (key) | Label | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| `ceStage` |  | 0 | = | PERSONAL | Combat Evolved test profile's policy stage - your profile machinery; drop from the public build |
| `mainStage` |  | 0 | 4 | PERSONAL | one-off migrations of YOUR config.json; public build: fold stage values into the defaults, drop this |


---

## NGO - Sandevistan (Mod Settings, "Sandevistan")

**Now:** 128 settings in 17 categories. Perks alone has 21. Screen effects are spread over four categories. Debug defaults are on. Four "Overdrive" settings do nothing at the defaults.

**Proposed main page (23), in this order:**
1. **Sandevistan:** Overdrive drives it, V's own time, Show advanced settings.
2. **Dash:** longer dash, dash push, endless dashes.
3. **Wear:** Phase builds up, the body pays, come-down health floor, stutters, control at depth, Point I.
4. **Kerenzikov:** short Sandevistan.
5. **Feel (camera and screen):** feel on, sway strength, drunk screen, short circuit, plus the effects moved in from elsewhere: stutter glitch, smear on fast turns, Point I blur.
6. **Screens and HUD:** HUD meters, tree screen opacity.
7. **Controls:** Technique key, no phone while it runs.

**Advanced (94):** one category per topic, named "Advanced - Overdrive", "Advanced - Speed", "Advanced - Perk tuning" (all 21 perk rows; the perk itself is still learned in the tree), "Advanced - Phase and Distortion", "Advanced - Insight", "Advanced - Come-down", "Advanced - Body", "Advanced - Feel", "Advanced - HUD position", "Advanced - Kerenzikov".
**Debug (6):** the three tree debug switches, *Show what a press would do*, *Log dash distances*, *Insight is earned*. That last one is a test switch: off, only the debug strip gives Insight.

**Retire (5):** *Speed is the implant's* (`spdFixed`, hard-code **on**) and the four old-curve numbers it bypasses: `worldStart`, `worldDeep`, `depthScale`, `vExtra`. You chose the implant's fixed speed on 12-10. Today these four sit under "Overdrive" and do nothing, which misleads. If you want the old curve kept as an option, they go to "Advanced - Old speed curve" instead.

**Unclear:**
- *Sway of depth* → *Camera swim inside the Sandevistan*.
- *Short circuit: sound / screen* show bare numbers 0-3: make them named lists.
- *Step aside for System Reaper* says "Combat Awareness": use the NGO name.
- *Endless dashes*: say that it lifts Gemini III's count.

**Duplicates:**
- The HUD meters duplicate System Reaper's Sandevistan meters. They already step aside.
- The Point I sprint blur stacks with Sprint FX's sprint blur.
- `user.ini` still has two stale keys from earlier builds (`trShake`, `spTechniqueKey`). Harmless.

| Now under | Label (key) | Default | Saved | Verdict | Note |
|---|---|---|---|---|---|
| Tree screen | Background opacity (`screenOpacity`) | 0.72 | 1 | GROUP | -> one 'Screens and HUD' category with the HUD bars |
| Overdrive | Overdrive drives the Sandevistan (`odOn`) | true | = | KEEP |  |
| Overdrive | Rise per second (`odRise`) | 4.0 | = | ADVANCED |  |
| Overdrive | Rise doubles at (`odRiseGrowth`) | 150.0 | = | ADVANCED |  |
| Overdrive | Fall per second (share) (`odFallShare`) | 0.08 | 0.15 | ADVANCED | saved 0.15 (default 0.08) |
| Overdrive | Fall per second (least) (`odFallMin`) | 2.0 | 3 | ADVANCED | saved 3 (default 2) |
| Speed (the implant's) | Speed is the implant's (`spdFixed`) | true | = | RETIRE | hard-code on with the four above; or move all five to Advanced 'Old speed curve' if you want to keep it |
| Speed (the implant's) | V's own time (`vBase`) | 1.2 | = | KEEP | the main feel number of the speed |
| Speed (the implant's) | Overclock: world per point (`ocWorld`) | 0.85 | = | ADVANCED |  |
| Speed (the implant's) | Overclock: V per point (`ocV`) | 1.1 | = | ADVANCED |  |
| Speed (the implant's) | Ease (seconds) (`spdEase`) | 0.4 | = | ADVANCED |  |
| Stability (stutters) | Stutters (`stOn`) | true | = | KEEP |  |
| Stability (stutters) | From Overdrive (`stAbove`) | 80.0 | = | ADVANCED |  |
| Stability (stutters) | How often (per second, 80 above the start) (`stRate`) | 0.5 | = | ADVANCED | label long: 'How often (per second, 80 above the start)' |
| Stability (stutters) | Shortest (seconds) (`stMin`) | 0.1 | = | ADVANCED |  |
| Stability (stutters) | Longest (seconds) (`stMax`) | 0.3 | = | ADVANCED |  |
| Stability (stutters) | Phase stutters (per second, per degree above I) (`stPhase`) | 0.05 | = | ADVANCED |  |
| Stability (stutters) | Glitch on a stutter (`stFx`) | true | = | GROUP | screen effect: -> 'Feel' category |
| Control (aim sway, smear) | Control at depth (`csOn`) | true | = | KEEP |  |
| Control (aim sway, smear) | From Overdrive (`csAbove`) | 60.0 | = | ADVANCED |  |
| Control (aim sway, smear) | Aim sway (extra at full depth) (`swAmp`) | 3.0 | = | ADVANCED |  |
| Control (aim sway, smear) | Sway speed-up (`swFast`) | 0.5 | = | ADVANCED |  |
| Control (aim sway, smear) | Smear on fast turns (`smOn`) | true | = | GROUP | screen effect: -> 'Feel' |
| Control (aim sway, smear) | Smear: turn speed (deg/s) (`smTurn`) | 240.0 | = | ADVANCED |  |
| Control (aim sway, smear) | Smear: hold (seconds) (`smHold`) | 0.25 | = | ADVANCED |  |
| Perks | Pre-aim (`paOn`) | true | = | ADVANCED | perk switch: the perk itself gates it; Advanced 'Perk tuning' |
| Perks | Pre-aim: start angle (deg) (`paAngle`) | 10.0 | = | ADVANCED |  |
| Perks | Pre-aim: next after a kill (deg) (`paNext`) | 30.0 | = | ADVANCED |  |
| Perks | Pre-aim: turn time (seconds) (`paSecs`) | 0.15 | = | ADVANCED |  |
| Perks | Pre-aim: reach (m) (`paRange`) | 50.0 | = | ADVANCED |  |
| Perks | Pre-aim: Overdrive a turn (`paOverdrive`) | 4.0 | = | ADVANCED |  |
| Perks | Closing Distance (`clOn`) | true | = | ADVANCED | perk switch |
| Perks | Closing Distance: reach (m) (`clRange`) | 12.0 | = | ADVANCED |  |
| Perks | Closing Distance level 2: reach (m) (`clRange2`) | 20.0 | = | ADVANCED |  |
| Perks | Closing Distance: lunge speed (m/s) (`clSpeed`) | 45.0 | = | ADVANCED |  |
| Perks | Closing Distance: Overdrive inside (`clOverdrive`) | 8.0 | = | ADVANCED |  |
| Perks | Closing Distance: Overdrive outside (`clOutside`) | 16.0 | = | ADVANCED |  |
| Perks | Slide Burst (`sbOn`) | true | = | ADVANCED | perk switch |
| Perks | Slide Burst: steady (seconds) (`sbSteady`) | 1.0 | = | ADVANCED |  |
| Perks | Slide Burst: slowing down (`sbDecel`) | 0.5 | = | ADVANCED |  |
| Perks | Slide Burst: Overdrive (`sbOverdrive`) | 6.0 | = | ADVANCED |  |
| Perks | Afterstep: farther a level (`asPush`) | 0.25 | = | ADVANCED |  |
| Perks | Afterstep level 2: held longer (`asHold2`) | 1.5 | = | ADVANCED |  |
| Perks | Slipstream: most evasion (%) (`slMax`) | 40.0 | = | ADVANCED |  |
| Perks | Slipstream: from (m/s sideways) (`slFrom`) | 3.0 | = | ADVANCED |  |
| Perks | Slipstream: full at (m/s sideways) (`slFull`) | 10.0 | = | ADVANCED |  |
| Overdrive | World speed at the start (`worldStart`) | 0.80 | = | RETIRE | only read by the old speed curve (spdFixed off); you chose the implant's fixed speed on 12-10. Sits under 'Overdrive', which misleads |
| Overdrive | World speed at the bottom (`worldDeep`) | 0.04 | = | RETIRE | old curve only |
| Overdrive | Depth scale (`depthScale`) | 60.0 | = | RETIRE | old curve only |
| Overdrive | V's extra speed (`vExtra`) | 0.50 | = | RETIRE | old curve only |
| Come-down | Come-down above (`cdAbove`) | 80.0 | = | ADVANCED |  |
| Come-down | Come-down length (`cdBase`) | 1.5 | = | ADVANCED |  |
| Come-down | Come-down per 10 above (`cdPer10`) | 0.6 | = | ADVANCED |  |
| Come-down | Come-down longest (`cdMax`) | 6.0 | = | ADVANCED |  |
| Come-down | V's speed in a come-down (`cdSpeed`) | 0.75 | = | ADVANCED |  |
| Come-down | Health per 10 above (`cdHealth`) | 4.0 | = | ADVANCED |  |
| Come-down | Health floor (`healthFloor`) | 25.0 | = | KEEP | the safety rule a player looks for |
| Base dash | Longer dash (`dashOn`) | true | = | KEEP |  |
| Base dash | Dash push (`dashPush`) | 1.35 | 1.3 | KEEP | saved 1.30 (default 1.35) |
| Base dash | Dash hold (`dashHold`) | 0.35 | = | ADVANCED |  |
| Base dash | Dash effect (`dashFx`) | true | = | ADVANCED |  |
| Base dash | Overdrive per dash (`dashOverdrive`) | 8.0 | 13 | ADVANCED | saved 13 (default 8) |
| Base dash | Dash needs room in Overdrive (`dashRoomOn`) | true | - | ADVANCED | new, not saved yet |
| Base dash | Dash with no room (`dashNoRoom`) | 0.5 | - | ADVANCED | new, not saved yet |
| Base dash | Endless dashes (`dashEndless`) | true | = | KEEP | lifts Gemini III's count: say so in the label |
| Base dash | Gap between dashes (seconds) (`dashGap`) | 0.1 | = | ADVANCED |  |
| Base dash | Log dash distances (`dashLog`) | true | = | DEBUG |  |
| Phase and Distortion | Phase builds up (`phOn`) | true | = | KEEP |  |
| Phase and Distortion | Phase per second above 80 (`phAbove`) | 0.02 | = | ADVANCED |  |
| Phase and Distortion | Phase per second past a point (`phPast`) | 0.05 | = | ADVANCED |  |
| Phase and Distortion | Phase per come-down (`phComedown`) | 0.10 | = | ADVANCED |  |
| Phase and Distortion | Healing out of combat (`phHealOut`) | 0.5 | = | ADVANCED |  |
| Phase and Distortion | Healing in combat (`phHealIn`) | 0.1 | = | ADVANCED |  |
| Phase and Distortion | Phase pulls deeper (`phFeed`) | 0.15 | = | ADVANCED |  |
| Phase and Distortion | Distortion per second past a point (`dsPast`) | 0.03 | = | ADVANCED |  |
| Phase and Distortion | Distortion slows healing (`dsSlow`) | 0.5 | = | ADVANCED |  |
| Phase and Distortion | Distortion from slowed time (`dsDilation`) | 0.005 | = | ADVANCED |  |
| Phase and Distortion | Scanner slow counts (`dsScanner`) | false | = | ADVANCED |  |
| Phase and Distortion | Days to cure Distortion (`dsCureDays`) | 10.0 | = | ADVANCED |  |
| Insight | Insight is earned (`inOn`) | true | = | DEBUG | 'Off: only the debug strip gives it' - a test switch |
| Insight | Insight for a new depth (`inDepth`) | 1 | = | ADVANCED |  |
| Insight | Insight for a new point (`inPoint`) | 3 | = | ADVANCED |  |
| Insight | Seconds past a point for 1 Insight (`inPastSecs`) | 20.0 | = | ADVANCED |  |
| Insight | Insight for a hard come-down (`inComedown`) | 1 | = | ADVANCED |  |
| Insight | Hard come-down from Phase (`inComedownDegree`) | 2 | = | ADVANCED |  |
| Point I (Let Go) | Point I opens (`p1On`) | true | = | KEEP |  |
| Point I (Let Go) | Shots that slip (`p1Evasion`) | 35.0 | = | ADVANCED |  |
| Point I (Let Go) | Fast from (`p1Speed`) | 5.0 | = | ADVANCED |  |
| Point I (Let Go) | Sprint blur speed (`p1Sprint`) | 0.25 | = | ADVANCED |  |
| Point I (Let Go) | Blur on screen (`p1Blur`) | true | = | GROUP | screen effect: -> 'Feel'; stacks with Sprint FX's sprint blur |
| The body (Phase) | The body pays (`bodyOn`) | true | = | KEEP |  |
| Feel (camera and screen) | Camera and screen feel (`feelOn`) | true | - | KEEP | not saved yet (new 12-13) |
| Feel (camera and screen) | Unwell: sway strength (`feelSway`) | 1.0 | - | KEEP |  |
| Feel (camera and screen) | Unwell: drunk screen (`feelScreen`) | true | - | KEEP |  |
| Feel (camera and screen) | Unwell: recovery per second (`feelFade`) | 0.12 | - | ADVANCED |  |
| Feel (camera and screen) | Unwell: floor per Phase degree (`feelBase`) | 0.15 | - | ADVANCED |  |
| Feel (camera and screen) | Tremor shake (`trWeight`) | 0.8 | - | ADVANCED | replaced trShake; the stale trShake line stays in user.ini |
| Feel (camera and screen) | Coughing fit sickness (`coughFeel`) | 0.6 | - | ADVANCED |  |
| Feel (camera and screen) | Come-down sickness (`cdFeel`) | 0.5 | - | ADVANCED |  |
| Feel (camera and screen) | Sway of depth (`csCam`) | 0.8 | - | ADVANCED | label 'Sway of depth' unclear -> 'Camera swim inside the Sandevistan' |
| Feel (camera and screen) | Short circuit (`scOn`) | true | - | KEEP |  |
| Feel (camera and screen) | Short circuit: sound (`scSound`) | 1 | - | ADVANCED | picker shown as a number 0-3: make it a named list |
| Feel (camera and screen) | Short circuit: screen (`scScreen`) | 1 | - | ADVANCED | same: named list |
| Feel (camera and screen) | Short circuit: length (`scSecs`) | 0.3 | - | ADVANCED |  |
| The body (Phase) | Tremor every (`trGap`) | 9.0 | = | ADVANCED |  |
| The body (Phase) | Cough every (`coughGap`) | 60.0 | = | ADVANCED |  |
| The body (Phase) | Glitch every (`glGap`) | 40.0 | = | ADVANCED |  |
| The body (Phase) | Failed starts (`glFail`) | 25.0 | = | ADVANCED |  |
| The body (Phase) | Slow pulse every (`pulseGap`) | 75.0 | = | ADVANCED |  |
| The body (Phase) | Slow pulse depth (`pulseWorld`) | 0.45 | = | ADVANCED |  |
| The body (Phase) | Slow pulse length (`pulseSecs`) | 0.4 | = | ADVANCED |  |
| HUD | Meters on the HUD (`hudOn`) | true | = | KEEP |  |
| HUD | Always shown (`hudAlways`) | false | = | ADVANCED |  |
| HUD | Step aside for System Reaper (`hudReaperHides`) | true | = | ADVANCED | compat with NGO - System Reaper HUD; label says 'Combat Awareness' - use the NGO name |
| HUD | Left (`hudX`) | 90.0 | = | ADVANCED |  |
| HUD | Top (`hudY`) | 1560.0 | = | ADVANCED |  |
| HUD | Size (`hudScale`) | 1.0 | = | ADVANCED |  |
| Controls | Technique key (`spTechKeyT`) | IK_T | = | KEEP | rebinds through Input Loader (overridableUI); stale 'spTechniqueKey' line in user.ini |
| Controls | No phone while it runs (`phoneBlock`) | true | = | KEEP |  |
| Controls | Show what a press would do (`techTest`) | true | = | DEBUG | 'test mode while the techniques are not built'; default must be OFF for the public file |
| Kerenzikov | Kerenzikov as a short Sandevistan (`krOn`) | true | = | KEEP |  |
| Kerenzikov | Lasts (seconds, real time) (`krSecs`) | 0.5 | = | ADVANCED |  |
| Kerenzikov | No cooldown (`krNoCooldown`) | true | = | ADVANCED |  |
| Kerenzikov | Overdrive per use (`krOverdrive`) | 4.0 | = | ADVANCED |  |
| Kerenzikov | Distortion per use (`krDistortion`) | 0.01 | = | ADVANCED |  |
| Debug | Reveal all perks (`debugReveal`) | true | = | DEBUG | DEFAULT IS ON ('preview build') - must be OFF before release |
| Debug | Unlock all perks (`debugUnlock`) | true | = | DEBUG | DEFAULT IS ON - unlocks every perk for free; must be OFF before release |
| Debug | Debug strip in the tree (`debugStrip`) | true | = | DEBUG | DEFAULT IS ON - must be OFF before release |

---

## NGO - System Reaper HUD (Native Settings tab "Combat Awareness")

**Now:** 107 entries (103 settings, 19 of them faction switches and 15 HUD-part selectors, plus 4 buttons) in 11 subcategories, plus 5 CET hotkeys. The main switch (*Design*) sits in the 5th subcategory. Settings that apply everywhere (text size, palette, HUD in third person) sit under the compass. The minimap sight shapes come after Diagnostics. There is no ImGui settings window.

**Proposed main page (31):**
- **General:** HUD, Design (moved to the top, default System Reaper), one *Only while Preem Bodycam is active* (merging the compass's and the panel's), HUD in third person, text size, palette, System Reaper colours, emblem, Shroud, make room for System Reaper.
- **Pieces:** attention indicator (+ alerted enemies), compass and its four lines, minimap feed, equipment and RAM panel, RAM brain, vitals, boss bar (+ hide the game's), Sandevistan meters (in its own small group, shown only when NGO - Sandevistan is installed), minimap sight shapes.
- **Marks:** mark mode, outline colour, through walls, tracking range, anyone hostile to V.

**Advanced (67):** positions, sizes, opacities, the 18 faction switches, the 15 HUD-part selectors (each other-mod selector shown only when that mod is installed), feed timings.
**Debug (5):** status report, cone calibration (3), calibration log (default **off**).
**Move out of the HUD:** *Cancel stuck combat* and *Unblock phone* (buttons and hotkeys) are tools, not HUD features. Put them in an Advanced "Tools" group, or in a small utility module.
**Personal:** *Clear police heat* (button and hotkey) works through NCPD Duty Expansion's Sticky Heat, which is your setup.
**Retire (3):**
- `reaperGen`: hard-code New (2). `reaper.lua` stays as the parts library.
- `reaperShade`: hard-code 0. Only the legacy generation reads it.
- `panelWithBodycamOnly`: merged into the General switch.

Also drop the hidden carry-over keys `corpMarkers` and `reaperSpine` with their one-time migration.

**Unclear:**
- The tab and the option *Hide Combat Awareness* use the internal name. Use "System Reaper HUD".
- *Range (m)* is shared with the compass ticks.
- *Mark tracked members*, *Outline: rare glow*, *STREAM LIVE block*, *THE MARK height*.
- *Sandevistan meters - height* is an offset.
- *Night Vision on*: say which mod.
- Four plain "Opacity" labels.
- With Loot or Stay Dead set to *Auto*, the INTAKE / WIRE lines also switch on, which the labels do not say.

**Duplicates:**
- The boss bar vs the game's own (handled by the hide switch).
- The minimap feed and the panel vs Limited HUD's modules.
- The palette vs HUD Painter.
- Clear heat vs NCPD Duty Expansion's own tools.

Your saved values differ from the defaults on 17 keys (**bold** in the table). For example: attention range 150 vs 60, alerted enemies on, sight shapes off, design 3.

| Menu path | Label | Key | Default | Saved | Used? | Verdict | Note |
|---|---|---|---|---|---|---|---|
| Whole HUD | HUD | hudMode | 1 Show | 1 | yes (init 431+, vitals 61) | KEEP | Label too terse ("HUD visibility"); option "Hide Combat Awareness" uses the internal name |
| Whole HUD | Vitals on the whole HUD | vitals | on | on | yes (vitals 60) | KEEP | |
| Whole HUD | ... hurt at or under (% health) | vitalsWarn | 50 | 50 | yes (vitals 67) | ADVANCED | Leading "..." label |
| Whole HUD | ... critical at or under (% health) | vitalsCrit | 25 | 25 | yes (vitals 68) | ADVANCED | Leading "..." label |
| Attention indicator (orange arcs...) | Show attention indicator | indicator | on | on | yes (init 490, 529) | KEEP | |
| Attention indicator | Minimum attention (%) | minAttention | 5 | 5 | yes (init 493) | ADVANCED | Also gates the compass ticks |
| Attention indicator | Range (m) | range | 60 | **150** | yes (init 493) | ADVANCED | Shared with compass "Attention ticks" (one scan), not said in the label |
| Attention indicator | Also show fully alerted enemies | showAlerted | off | **on** | yes (init 505) | KEEP | |
| Attention indicator | Ring size | radius | 0.17 | 0.17 | yes (init 538) | ADVANCED | |
| Attention indicator | Opacity | opacity | 1.0 | **0.5** | yes (init 543) | ADVANCED | One of 4 plain "Opacity" labels |
| Bodycam compass (top centre) | Show bodycam compass | compass | on | on | yes (init 490, 794) | KEEP | |
| Bodycam compass | Only while the bodycam is active | compassWithBodycamOnly | on | on | yes (init 796) | GROUP -> General | Duplicate of the panel's switch: merge into one "Only while Preem Bodycam is active" |
| Bodycam compass | HUD in third person | hudInThirdPerson | on | on | yes (init 776) | GROUP -> General | Affects every piece (design, compass, panel), not the compass |
| Bodycam compass | Palette | compassPalette | 0 Match design | 0 | yes (inkutil 27) | GROUP -> General (look) | Colours compass + feed + panel |
| Bodycam compass | Street & area line | compassStreet | on | on | yes (init 751) | KEEP | Needs Street Location System; hide/disable when absent |
| Bodycam compass | Text size (all bodycam pieces) | textScale | 0.65 | 0.65 | yes (inkutil 123) | GROUP -> General (look) | Global, sits under the compass |
| Bodycam compass | Objective text | compassObjText | on | on | yes (init 731) | KEEP | |
| Bodycam compass | Objective text length | compassObjChars | 32 | 32 | yes (init 739) | ADVANCED | |
| Bodycam compass | Vehicle marker | compassVehicle | on | on | yes (compass 245, init 820) | KEEP | |
| Bodycam compass | Attention ticks | compassThreats | on | on | yes (compass 275, init 490) | KEEP | |
| Bodycam compass | Opacity | compassOpacity | 0.85 | 0.85 | yes (compass 123) | ADVANCED | |
| Bodycam compass | Size | compassScale | 1.0 | 1 | yes (compass 112) | ADVANCED | |
| Bodycam compass | Distance from top | compassY | 170 | **150** | yes (compass 117, reaper 1105, reaper_ng 262) | ADVANCED | Also moves System Reaper's top-centre cards |
| Minimap feed (top right) | Bodycam minimap feed | feed | on | on | yes (feed 210) | KEEP | Duplicates Limited HUD's minimap module (tip says turn LHUD's off) |
| Minimap feed | Stand still to reconnect (s) | feedStillTime | 1.5 | **0.5** | yes (feed 234+) | ADVANCED | |
| Minimap feed | Link holds after V starts moving (s) | feedMoveGrace | 3.0 | 3 | yes (feed 224) | ADVANCED | |
| Minimap feed | STREAM LIVE block | streamLive | "move" | **"hide"** | yes (feed 541) | ADVANCED | Preem Bodycam jargon; default index hard-coded 1 |
| Minimap feed | STREAM LIVE move distance | streamLiveShift | 700 | 700 | yes (feed 543+) | ADVANCED | Only matters for "move" |
| Custom bodycam design | Design | corpSkin | **0 Off (Preem's own)** | **3 System Reaper** | yes (init 935) | KEEP (move to top) | **A fresh install shows no System Reaper.** Default should be 3 for this release; Arasaka / Militech designs are out of the mod's name. Default index hard-coded 1 |
| Custom bodycam design | Mark tracked members | markMode | 1 Map pin | **2 Outline** | yes (init 860) | GROUP -> Marks | "members" of what? (tracked factions) |
| Custom bodycam design | Outline colour | outlineColor | 0 White | **1 Pale gold** | yes (init 862) | GROUP -> Marks | Only for Outline mode |
| Custom bodycam design | Outline: rare glow | outlineGlow | on | **off** | yes (init 862) | ADVANCED | Unclear label ("Outline blinks instead of staying on") |
| Custom bodycam design | Marks through walls | corpThroughWalls | off | off | yes (init 861) | GROUP -> Marks | |
| Custom bodycam design | Tracking range (m) | corpRange | 120 | **150** | yes (corpcam 264, init 850+, reaper 1536) | GROUP -> Marks | |
| Custom bodycam design | Night Vision on: hide the panel | nvHidePanel | on | **off** | yes (init 1041) | ADVANCED | Reads Preem Night Vision; say so in the label |
| Custom bodycam design | System Reaper: generation | reaperGen | 2 New | 2 | yes (corpcam 486, 509) | RETIRE (hard-code 2) | Legacy kept only as a parts library for ng |
| Custom bodycam design | System Reaper: THE MARK height | reaperCardY | 0.39 | 0.39 | yes (reaper 982, reaper_ng 276) | ADVANCED | "height" = vertical position; jargon |
| Custom bodycam design | System Reaper: time-slow emblem | reaperEmblem | 3 Spinal coil | 3 | yes (reaper 141/409 via R.parts, reaper_ng 379) | KEEP | Option "Sandevistan (installed model)" unclear |
| Custom bodycam design | System Reaper: emblem place | reaperEmblemPlace | 6 Bottom line | 6 | yes (reaper parts 143, 415 - used by ng too) | ADVANCED | |
| Custom bodycam design | System Reaper: emblem size | reaperEmblemSize | 1.0 | 1 | yes (reaper parts 421) | ADVANCED | |
| Custom bodycam design | System Reaper: emblem stays at rest | reaperEmblemIdle | off | off | yes (reaper parts 444) | ADVANCED | |
| Custom bodycam design | System Reaper: minimap time and place | reaperMapText | on | on | yes (init 1032) | ADVANCED | |
| Custom bodycam design | System Reaper: optical camo (Shroud) | reaperShroud | on | on | yes (init 988, reaper parts 620) | KEEP | |
| Custom bodycam design | System Reaper: Shroud ghosts the HUD | reaperShroudGhost | 0.5 | 0.5 | yes (reaper parts 617) | ADVANCED | |
| Custom bodycam design | System Reaper: colours | reaperPalette | 1 Bone and crimson | 1 | yes (inkutil 88) | KEEP | Overlaps HUD Painter (follows it in Night City mode) |
| Custom bodycam design | System Reaper: backing shade | reaperShade | 0 | 0 | **legacy-only** (reaper.lua 861, R.build) | RETIRE (hard-code 0) | No effect in the default generation |
| Custom bodycam design | System Reaper: boss health bar | reaperBoss | on | on | yes (bossbar 80, ng only) | GROUP -> Pieces / Boss bar | Duplicates the game's boss bar; needs BossBar.reds + Bosses.reds; tip mentions Enemies of NC |
| Custom bodycam design | System Reaper: hide the game's boss bar | reaperBossHide | on | on | yes (bossbar 158) | GROUP -> Boss bar (sub-option) | |
| Custom bodycam design | System Reaper: Sandevistan meters | reaperSandy | on | on | yes (spmeters 57, ng only) | GROUP -> own subcategory "Sandevistan meters" | Reads NGO - Sandevistan (`SPSystem.Meters`); its own bars step aside. Hide the group when that mod is absent |
| Custom bodycam design | System Reaper: Sandevistan meters - place | reaperSandyPlace | 1 Left under INTAKE | 1 | yes (spmeters 67) | ADVANCED | |
| Custom bodycam design | System Reaper: Sandevistan meters - height | reaperSandyY | 0 | 0 | yes (spmeters 82) | ADVANCED | It is an offset, not a height |
| Custom bodycam design | System Reaper: Sandevistan meters at rest | reaperSandyRest | on | on | yes (spmeters 174) | ADVANCED | |
| System Reaper: factions to track | Anyone hostile to V | reaperFactions.Hostile | on | on | yes (init 837, 909) | GROUP -> Marks | |
| System Reaper: factions to track | 18 faction switches (Arasaka, Militech, Kang Tao, NCPD, Maelstrom, Tyger Claws, Valentinos, 6th Street, Mox, Animals, Voodoo Boys, Scavengers, Wraiths, Barghest, NetWatch, Biotechnica, Aldecaldos, Trauma Team) | reaperFactions.<name> | Arasaka on, rest off | Arasaka **off**; 6th St / Tyger / VDB / Scav off; rest - (off) | yes (init 837, 909) | ADVANCED (x18) | System Reaper only (Arasaka / Militech designs fix their faction). 18 switches could be one multi-pick or a preset |
| System Reaper: other HUD parts | Make room for System Reaper | fitOn | on | on | yes (hudfit 485, init 993) | KEEP | |
| System Reaper: other HUD parts | Call window size | callScale | 0.85 | 0.85 | yes (hudfit 75, 145) | ADVANCED | |
| System Reaper: other HUD parts | 10 vanilla part selectors: Call window, Incoming call popup, Songbird's relic call, Health bar and status icons, Loot/money/XP pop-ups, Quest pop-ups, Quest tracker, Hotkey hints, Weapon and ammo counter, Text message pop-up | fit.<call/ring/bird/status/loot/notes/quest/hotkeys/ammo/sms> | Auto (ammo: Leave where it is) | - (all default; `fit` saved as `[]`) | yes (hudfit 260) | ADVANCED (x10) | "Loot" Auto also switches on our INTAKE lines - not visible in the option names |
| System Reaper: other HUD parts | 5 other-mod part selectors: QuickHack console text, Stay Dead: HUD place / big cards / 'while you were out' board, Cyberbane hunt line | fit.<qhstream/ncn/ncncards/ncnboard/cyberbane> | Auto | - | yes (hudfit 260; ncncards also gates WIRE, init 993) | ADVANCED (x5) | Show only when the mod is installed; "Stay Dead: big cards" Auto also turns on WIRE lines |
| Equipment & RAM panel (bottom right) | Show equipment & RAM | panel | on | on | yes (init 1040) | KEEP | Overlaps the game's weapon counter (fit "ammo") and Limited HUD |
| Equipment & RAM panel | Only while the bodycam is active | panelWithBodycamOnly | on | on | yes (init 1042) | RETIRE (merge into the General switch) | Same label/meaning as the compass's |
| Equipment & RAM panel | RAM brain | ramBrain | on | on | yes (bodyhud 169) | KEEP | |
| Equipment & RAM panel | Opacity | panelOpacity | 0.85 | 0.85 | yes (bodyhud 107) | ADVANCED | |
| Equipment & RAM panel | Size | panelScale | 1.0 | 1 | yes (bodyhud 101, reaper parts 426/633) | ADVANCED | Also sizes emblem / Shroud |
| Equipment & RAM panel | Extra gap above the bottom line | panelLift | 20 | **70** | yes (bodyhud 113) | ADVANCED | |
| Cancel stuck combat | Cancel combat now (button) | - | - | - | action | ADVANCED | Not a HUD feature: better in a separate utility module |
| Cancel stuck combat | Clear police heat (this district) (button) | - | - | - | action | PERSONAL | NCPD Duty Expansion's Sticky Heat; not HUD |
| Diagnostics | Unblock phone (button) | - | - | - | action | ADVANCED | Not diagnostic and not HUD: move out with Cancel combat |
| Diagnostics | Write status report (button) | - | - | - | action | DEBUG | |
| Enemy sight on the minimap | Real sight shapes | coneMode | 2 As the game shows its cone | **1 Off** | yes (cones 24) | KEEP (GROUP -> Pieces) | Needs VisionCones.reds; player keeps it off, look never confirmed |
| Enemy sight on the minimap | Hide the game's own cone | coneHideGame | on | **off** | yes (cones 26) | GROUP (sub-option) | |
| Enemy sight on the minimap | Range drawn (m) | coneMaxRange | 45 | 45 | yes (cones 26) | ADVANCED | |
| Enemy sight on the minimap | Opacity | coneOpacity | 0.55 | 0.55 | yes (cones 27) | ADVANCED | |
| Enemy sight on the minimap | Colour | coneTone | 1 Bone | 1 | yes (cones 27) | ADVANCED | |
| Enemy sight on the minimap | Map scale (pixels per metre) | coneScale | 0 auto | 0 | yes (cones 26) | DEBUG | Calibration |
| Enemy sight on the minimap | Direction correction | coneTurn | 1 None | 1 | yes (cones 26) | DEBUG | Calibration; hard-code once verified |
| Enemy sight on the minimap | Mirror direction | coneFlip | off | off | yes (cones 27) | DEBUG | Calibration |
| Enemy sight on the minimap | Log calibration | coneLog | **on** | off | yes (cones 38) | DEBUG (default off) | A log switch that is on by default |
| CET overlay -> Bindings | Hide / show the whole HUD | (hotkey lf_toggle_hud) | unbound | - | action | KEEP | |
| CET overlay -> Bindings | Cancel stuck combat | (lf_cancel_combat) | unbound | - | action | ADVANCED | Move out with the button |
| CET overlay -> Bindings | Clear police heat (this district) | (lf_clear_heat) | unbound | - | action | PERSONAL | |
| CET overlay -> Bindings | Unblock phone | (lf_unblock_phone) | unbound | - | action | ADVANCED | Move out |
| CET overlay -> Bindings | Write status report | (lf_status_report) | unbound | - | action | DEBUG | |

---

## The smaller mods

**Also found:** Enemy Arsenal and Weapon Balance have no saved file. You never changed them, so they run on their defaults. `[LFDeepNightSettings]` in `user.ini` belongs to Deep Night, which was retired on 12-07. It is also copied into `NGO release\author setup\configs\...\user.ini`: remove it there so it does not ship.

## 1. NGO - Boss Fights (`BossFights\init.lua`, tab "Boss Fights")

Saved: `BossFights\config.json` (every key). Script half: `SmallBoss.reds` receives `Configure(on, health, capOff)` every 2 s into its fields `on` / `health` / `capOff`. All three are read in `Judge`/`Apply` (lines 217, 222-227). `Bosses.reds` and `BossBar.reds` take no settings from here. The boss bar's two switches live in **System Reaper HUD's** menu (`CombatAwareness\bossbar.lua`), not in Boss Fights.

| Menu path | Label | Key | Default | Saved | Used? | Verdict | Note |
|---|---|---|---|---|---|---|---|
| Sandayu Oda (Play It Safe) | Sharper Oda | oda | true | true | yes (timers + health) | KEEP | Off also resets Health x to 1. The label suggests timers only. |
| Sandayu Oda | Dodges and escapes x | odaDodge | 0.5 | 0.5 | yes (4 records) | KEEP | Could become a single "Oda's pace x" master slider. |
| Sandayu Oda | Kerenzikov bursts x | odaBurst | 0.5 | 0.5 | yes | ADVANCED | |
| Sandayu Oda | Camo vanish x | odaCamo | 0.6 | 0.6 | yes | ADVANCED | |
| Sandayu Oda | Dash, charge and leap attacks x | odaAttacks | 0.6 | 0.6 | yes (6 records) | KEEP | |
| Sandayu Oda | Health x | odaHealth | 2.0 | **1** | yes (TweakDB flat) | RETIRE candidate (hard-code 1.0) or ADVANCED - your call | **Duplicates ENC's "Oda Health Multiplier" (OdaHP)**, which writes the same flat. The player keeps x1 here and ENC OdaHP at **1.5** (ENC default 3). Sits oddly between two timer sliders. |
| Sandayu Oda | Changes of loop x | odaLoops | 0.6 | 0.6 | yes (9 records) | ADVANCED | Unclear label. Suggest "Loop switches: rest x". |
| Small bosses | Small bosses: soldiers at boss rank | small | true | true | yes (reds `on`) | KEEP | The description is built on HARDCORE22 numbers (950/120/100). Reword it generically. |
| Small bosses | Their health | smallHealth | 450 | 450 | yes (reds `health`, Multiplier) | KEEP | Range 150-950 fits HARDCORE22's scale. The text cites "SOR-22 body shot". |
| Small bosses | No cap on damage per hit | smallCapOff | true | true | yes (reds `capOff`) | ADVANCED | Could fold into the main switch. Without ENC's boss cap it does nothing. |
| Log | Write boss_log.txt | log | true | true | yes | DEBUG | |

- **Unclear:** "Sharper Oda" (it also governs health). "Changes of loop x". Descriptions carry setup-specific numbers ("this setup: 5 %", HARDCORE22 950, SOR-22).
- **Duplicates:** Health x vs ENC `OdaHP` (same flat `Character.Main_boss_oda_stats_inline0.value`, read and re-based every 2 s). The per-hit cap is already left to ENC (`BossMaxDmgPerHitStat` 5, `OdaMaxDmgPerHit` -2). Only the description points there, which is fine.
- **Dead:** none.
- **Totals:** 11 now. After the verdicts: 5 main, 4 advanced, 1 debug, 1 retired (or advanced, your call on Health x).

## 2. NGO - Enemy Arsenal (`EnemyArsenal\init.lua`, tab "Enemy Arsenal")

Saved: **no config.json** in the game or staging, so the player never changed anything and everything runs on defaults. It would save to `EnemyArsenal\config.json`. Every key is read: `settingsKey()`, `fill()` (share, perPool, maxtac, the kind switches via `SWITCH`) and `syncCopies()`.

| Menu path | Label | Key | Default | Saved | Used? | Verdict | Note |
|---|---|---|---|---|---|---|---|
| Modded weapons in enemy hands | Enemies use the weapon mods | on | true | - | yes | KEEP | |
| Modded weapons in enemy hands | Share of enemies | share | 25 | - | yes (clamped to 0-90 %) | KEEP | Misleading label: it is the share of each loadout's roll. Suggest "Modded weapon share (%)". |
| Modded weapons in enemy hands | Weapons per loadout | perPool | 2 | - | yes | ADVANCED | |
| Which weapons, which enemies | Rifles, SMGs, shotguns | guns | true | - | yes | ADVANCED | The kind switches could collapse into one "kinds" subcategory under Advanced. |
| Which weapons, which enemies | Precision and sniper rifles | snipers | true | - | yes | ADVANCED | |
| Which weapons, which enemies | Handguns and revolvers | sidearms | true | - | yes | ADVANCED | |
| Which weapons, which enemies | Blades and blunt weapons | melee | false | - | yes | ADVANCED | |
| Which weapons, which enemies | MaxTac | maxtac | false | - | yes | ADVANCED | Not a weapon kind. The subcategory title mixes the two. |
| Copied enemies | Copied enemies follow their original | copies | true | - | yes (`copies.json`, 585 records) | GROUP -> "Compatibility" subcategory, or move it to "NGO - fix for Enemies of Night City" | Has nothing to do with weapons. `copies.json` is generated from this player's enemy mods (Reinforcements, LEO, Cyber Enemies). |
| Log | Write arsenal_log.txt | log | true | - | yes | DEBUG | |

- **Unclear:** "Share of enemies". The subcategory "Which weapons, which enemies".
- **Duplicates:** none with other mods. Note that Give 'Em Guns does a similar job (Local Fixes patches it as well).
- **Dead:** none. The data lists `weapons.json` and `copies.json` are install-specific: they are built from the player's mod list.
- **Totals:** 10 now. After the verdicts: 3 main (on, share, copies), 6 advanced, 1 debug.

## 3. NGO - Weapon Balance (`WeaponBalance\init.lua`, tab "Weapon Balance")

Saved: **no config.json**, so everything runs on defaults. Every key is in `settingsKey()` and read in `plan()` / `fixOne()`. `balance.json` lists 62 guns: pistol 33, smg 8, rifle 7, shotgun 4, precision 3, sniper 3, marksman 2, revolver 2. It has **no lmg and no other**.

| Menu path | Label | Key | Default | Saved | Used? | Verdict | Note |
|---|---|---|---|---|---|---|---|
| Modded guns (load a save after a change) | Balance the modded guns | on | true | - | yes | KEEP | |
| Modded guns | Put the fire rate back | fireRate | true | - | yes | KEEP | The text is written around HARDCORE22 stacking. |
| Modded guns | Fastest time between shots (s) | minCycle | 0.05 | - | yes (only with fireRate) | ADVANCED | "Never faster than this." is unclear. Say it is the floor for the fire-rate fix. |
| Modded guns | Weakest vs its base gun | low | 0.90 | - | yes | ADVANCED | Jargon. low, high and trim form a single "band": group them together. |
| Modded guns | Strongest vs its base gun | high | 1.35 | - | yes | ADVANCED | |
| Modded guns | Trim the strongest | trim | false | - | yes | ADVANCED | |
| Damage by kind of gun | Pistols | k_pistol | 1.0 | - | yes | ADVANCED | The ten class sliders form one Advanced subcategory. |
| Damage by kind of gun | Revolvers | k_revolver | 1.0 | - | yes (2 guns) | ADVANCED | |
| Damage by kind of gun | SMGs | k_smg | 1.0 | - | yes | ADVANCED | |
| Damage by kind of gun | Assault rifles | k_rifle | 1.0 | - | yes | ADVANCED | |
| Damage by kind of gun | Shotguns | k_shotgun | 1.0 | - | yes | ADVANCED | |
| Damage by kind of gun | Machine guns | k_lmg | 1.0 | - | **dead** (no lmg in balance.json) | RETIRE (1.0), or show only when the list has one | |
| Damage by kind of gun | Marksman rifles (SR-25, SVCh) | k_marksman | 1.0 | - | yes (2) | ADVANCED | The label names this install's guns. |
| Damage by kind of gun | Precision rifles | k_precision | 1.0 | - | yes (3) | ADVANCED | |
| Damage by kind of gun | Sniper and .50 rifles | k_sniper | 1.0 | - | yes (3) | ADVANCED | |
| Damage by kind of gun | Anything else | k_other | 1.0 | - | **dead** (no "other" in balance.json) | RETIRE (1.0) | |
| HARDCORE22 fixes | Androids keep their dash | androidDash | true | - | yes (only if HC22's write is there) | PERSONAL -> merge into one "HARDCORE22 fixes" switch | No effect without HARDCORE22. |
| HARDCORE22 fixes | EMP grenade deals electric damage | empElectric | true | - | yes (same) | PERSONAL -> merge | |
| HARDCORE22 fixes | SMG gore as HARDCORE22 meant | smgGore | true | - | yes (same) | PERSONAL -> merge | "fewer limbs come off with Relentless" refers to another mod of this setup. |
| Log | Write balance_log.txt | log | true | - | yes | DEBUG | |

- **Unclear:** "Fastest time between shots", "Weakest / Strongest vs its base gun", "Anything else".
- **Duplicates:** none in code. The three HC22 fixes overlap HARDCORE22's own data by design (they swap its records).
- **Dead:** k_lmg and k_other, as long as the shipped `balance.json` has no such guns. That holds for every user of the zip, because the json is shipped unchanged.
- **Totals:** 20 now. After the verdicts: 2 main, plus 1 merged HC22 switch (shown only with HARDCORE22), 12 advanced, 1 debug, 2 retired.

## 4. NGO - Sprint FX (`SprintFX\init.lua`, tab "Sprint FX"; `SprintFx.reds` takes no settings)

Saved: `SprintFX\config.json` (every key). Every key is read in `updateLevels` / `updateHeld` / `updatePulse` / `shakeStrength` / `draw`. The "burst" means Chrome Stride's double-tap burst, detected through Running Man's `DoubleSprint` status effect. Nothing hides the burst controls when those mods are absent.

| Menu path | Label | Key | Default | Saved | Used? | Verdict | Note |
|---|---|---|---|---|---|---|---|
| Sprint FX | Sprint FX | on | true | true | yes | KEEP | The subcategory and the switch share one name. |
| Sprint FX | Write sprintfx_log.txt | log | true | true | yes | DEBUG | |
| Sprint: blur and streaks | Sprint blur | sprintBlur | true | true | yes | KEEP | |
| Sprint: blur and streaks | ... held effect | sprintHeld | falling | **dash** | yes | KEEP | The player picked "dash", the same file Chrome Stride plays on its burst. |
| Sprint: blur and streaks | ... pulsed effect | sprintPulse | dash | **None ("")** | yes | ADVANCED | |
| Sprint: blur and streaks | ... pulse every (s) | sprintPulseEvery | 1.2 | 1.2 | yes (does nothing while pulse = None) | ADVANCED | |
| Sprint: blur and streaks | Speed streaks | streaks | true | true | yes | KEEP | |
| Sprint: blur and streaks | ... sprint strength | streakSprint | 0.45 | 0.45 | yes | KEEP | |
| Sprint: blur and streaks | ... added in a burst | streakBurst | 0.9 | 0.9 | yes | PERSONAL -> GROUP into the burst section | Burst only. |
| Burst: stronger blur | Burst blur | burstBlur | true | **false** | yes | PERSONAL (Chrome Stride / Running Man) | Burst section, shown only when DoubleSprint exists. |
| Burst: stronger blur | ... held effect | burstHeld | lf_sfx_anesthesia_light | fish_eye | yes (only with burstBlur, so idle for the player) | PERSONAL | |
| Burst: stronger blur | ... pulsed effect | burstPulse | dash | dash | yes (only with burstBlur) | ADVANCED | Duplicates Chrome Stride's own "Burst sound and screen effect" (vanilla dash effect, `burstEffects=true`). |
| Burst: stronger blur | ... pulse every (s) | burstPulseEvery | 0.45 | 0.45 | yes (only with burstBlur) | ADVANCED | |
| Burst: warm colours and darkening | Warm colours | warm | true | **false** | yes | PERSONAL | This player's own request, and they have since switched it off. |
| Burst: warm colours and darkening | ... strength | warmth | 0.22 | 0.22 | yes (only with warm) | ADVANCED | |
| Burst: warm colours and darkening | ... comes in over (s) | warmIn | 0.35 | 0.35 | yes, **also times the burst's darkening and streaks** (`burstLevel`) | GROUP -> rename "Burst effects come in over (s)" and put it at the top of the burst section | **Mislabeled:** the player has warm colours off, yet this still acts. |
| Burst: warm colours and darkening | Darkening | dark | true | true | yes | PERSONAL | Burst only. |
| Burst: warm colours and darkening | ... at the start | darkStart | 0.20 | 0.2 | yes | ADVANCED | |
| Burst: warm colours and darkening | ... at the most | darkMax | 0.75 | 0.75 | yes | ADVANCED | |
| Burst: warm colours and darkening | ... grows over (s) | darkSeconds | 3.0 | 3 | yes | ADVANCED | The text says "Chrome Stride's burst lasts about 3.5 s ... on this setup". |
| Burst: warm colours and darkening | Fade out (s) | fadeOut | 0.5 | 0.5 | yes (sprint as well) | ADVANCED | Applies to the sprint too, yet sits under "Burst". |
| Camera shake | Camera shake | shake | true | true | yes | KEEP | |
| Camera shake | ... sprinting | shakeSprint | 0.06 | **0.22** | yes | KEEP | The player runs about 3.5x the default. |
| Camera shake | ... burst start | shakeBurstStart | 0.15 | **0.78** | yes | ADVANCED | |
| Camera shake | ... burst at the most | shakeBurstMax | 0.45 | **1.47** | yes | PERSONAL -> burst section | |
| Camera shake | ... grows over (s) | shakeSeconds | 3.0 | **3.5** | yes | ADVANCED | Same label as darkSeconds. |
| Camera shake | Stride, sprinting (s) | strideSprint | 0.34 | 0.34 | yes | ADVANCED | |
| Camera shake | Stride, burst (s) | strideBurst | 0.26 | 0.26 | yes | ADVANCED | |

- **Unclear:** "... comes in over (s)" (it times every burst effect, not only the colour). The same labels ("... held effect", "... pulsed effect", "... pulse every", "... grows over") appear in two subcategories each. "Fade out" sits under Burst but also applies to the sprint. The main subcategory and its switch are both called "Sprint FX".
- **Duplicates:** Chrome Stride's "Burst sound and screen effect" (`burstEffects`, on) already plays the vanilla dash screen effect when the burst fires, which overlaps `burstPulse` = dash and the player's `sprintHeld` = dash. Sandevistan Protocol's `SPFeel` also drives camera sway and shake, a possible stack on V's camera (not checked further).
- **Dead:** none in code. For this player, the burst-blur trio and the warmth slider are idle because their switches are off.
- **Totals:** 28 now. After the verdicts: 7 main, plus 7 in a burst section shown only with Running Man / Chrome Stride, 13 advanced, 1 debug.

## 5. Strafe Tuning (`StrafeTuning\init.lua`, tab "Strafe Tuning"; ships in "NGO - Enemy Tactics MBAI bridge")

Saved: `StrafeTuning\config.json` holds **only 4 keys**: an older file that was never re-saved by a slider. Every key is written as TweakDB data in `apply()`, which runs at startup and again after the ENC loader (`last_apply.txt`, 12-13 14:57: all 13/13 set). Whether a written value reaches a fighter is a separate question. **Much Better AI times strafing (`Strafing`, `StrafingHit`, `StrafingEvade`) for every human enemy fighting V** (`MbaiBridge.reds` header). The real levers are Enemy Tactics' "Much Better AI's strafes: timing x" (`strafeScale` 0.6) and the duel's `duelStrafeScale`.

| Menu path | Label | Key | Default | Saved | Used? | Verdict | Note |
|---|---|---|---|---|---|---|---|
| Enemy strafing (lower = more often) | Strafe cooldown | strafeCooldown | 3.0 | 3.0 | written, **mostly dead in fights** (MBAI replaces it; reaches only non-MBAI enemies) | RETIRE (hard-code 3.0, CR's value) | Duplicates CR's Strafe.yaml, ENC's loader restore of CR values, MBAI's timers and ET's `strafeScale`. |
| Enemy strafing | Strafe cooldown after being hit | strafeHitCooldown | 1.0 | **0.2** | same | RETIRE (hard-code 0.2) | The file default was never updated to the player's 12-02 tuning. |
| Enemy strafing | Evade-on-aim cooldown | evadeCooldown | 0.1 | 0.1 | same (MBAI times `StrafingEvade`) | RETIRE (hard-code 0.1) | |
| Enemy strafing | Evade-on-aim trigger angle (selector) | evadeAngle | 60 | 60 | yes (swaps CR's cone condition) | ADVANCED | Choices are filtered to the angles that exist (10-90). |
| Enemy dodging (...) | Dodge cooldown | dodgeCooldown | 0.8 | - | yes | KEEP | |
| Enemy dodging | Dash cooldown | dashCooldown | 0.6 | - | yes | KEEP | Could merge with dodge into one "Dodge / dash rest". |
| Enemy dodging | Enemies dodging at once | maxDodgers | 3 | - | yes (0 = -1, no limit) | KEEP | |
| Enemy dodging | Enemies evading your aim at once | maxEvaders | 3 | - | yes | ADVANCED | |
| Enemy dodging | Kerenzikov: move first, stand still only without room | moveFirst | true | - | yes (7 lists) | ADVANCED | |
| Enemy dodging | Kerenzikov stand-still dodge rest | stillDodgeRest | 0.6 | - | written to only **4 of 14** records; **superseded** by ET's "In-place avoids: rest per enemy" (`avoidActiveRest` 1.5 s, `SandyAvoid.reds` gates the Kerenzikov avoid too) | RETIRE (hard-code 0.6), or move under ET's in-place-avoid settings | Below 1.5 it changes nothing in practice. |
| Enemy dodging | Kerenzikov dodge speed | kerenzikovSpeed | 3.0 | - | yes | ADVANCED | |
| Enemy dodging | Sandevistan side-step speed | sandevistanEvadeSpeed | 10.0 | - | yes | ADVANCED | |

- **Unclear:** the file header says "Defaults = Combat Revolution's values", which is false for the dodge half. The strafe sliders do not say that MBAI overrides them in fights (ET's text does say so). "Stand-still dodge rest" does not mention ET's stronger gate.
- **Duplicates:** strafe timing (CR yaml, the ENC loader, MBAI's timers, ET `strafeScale` / `duelStrafeScale`). In-place avoid rest vs ET `avoidActiveRest` / `avoidChance`. **GROUP the surviving dodge sliders into Enemy Tactics' evasion subcategory**, which already holds hop and strafe scales, and drop the separate tab.
- **Dead:** the three strafe cooldowns (in fights) and the stand-still rest below 1.5 s.
- **Other:** `loadConfig` does not type-check saved values, unlike the other mods.
- **Totals:** 12 now. After the verdicts: 3 main, 5 advanced, 4 retired.

## 6. MBAI bridge and EONC Detection Standalone: no menu (constants)

- **MBAI bridge:** about 45 constants, all of them used. They are applied once at the first frame, and most are one-way edits of other mods' data with no undo path. A visible switch would need code to undo it, plus a restart note. **Keep them hard-coded.** Optional, later: two Enemy Tactics presets that apply after a restart. "Reaction speed" would cover squad join 0.8 s, second call 1.3 s, first round 0.1 s and arm turn 360 deg/s. "Squad aggression" would cover chasers 4 / 5, melee tickets 5 and the lost-V trigger. PERSONAL: `FIX_STUCK_INVULNERABILITY` fixes a True Cyberpsychosis bug and is harmless hard-coded. DEBUG: `WATCH_SECONDS` (vcheck.txt). Stale header comments: "hops halved", "strafes unchanged".
- **EONC Detection Standalone:** no menu, 16 constants. It stands by when Enemies of NC is loaded, so on the main route it does nothing. But it ships inside NGO - Enemy Tactics: **a user without Enemies of NC silently gets your detection values** (800 / 1300 / 1800) and the faster reactions. These are PERSONAL values. Document it on the mod page, or move the file into the Combat Evolved patch, which is where it does something. Its perception numbers are hand-copied from the bridge ("keep in step").


## 7. Mod Settings `[LFDeepNightSettings]` (user.ini, line 3058): orphaned

Owner: **Deep Night**, `LFDeepNightSettings` in `DeepNight.reds` (added 2026-12-06 17:55). It was **retired 2026-12-07 15:30 at the player's wish** (README row: they had switched it off) and now lives only in `dev_tools\retired\DeepNight.reds`. It is not in the package, not in the game's `r6\scripts` and not in Vortex staging. Mod Settings keeps sections of classes that are gone, so the section is stale. **It is also copied into `NGO release\author setup\configs\red4ext\plugins\mod_settings\user.ini`.** Remove it there so it is not shipped as a reference config. The UI was Mod Settings (Settings -> Mods -> Deep Night).

| Menu path | Label | Key | Default | Saved | Used? | Verdict | Note |
|---|---|---|---|---|---|---|---|
| Deep Night | Enabled | enabled | true | **false** | dead (script retired) | RETIRE | |
| How dark | Darkest hours | deepStops | 1.0 | 1.0 | dead | RETIRE | |
| How dark | Rain and fog | wetStops | 0.5 | 0.5 | dead | RETIRE | |
| How dark | Clouds and smog | overcastStops | 0.25 | 0.25 | dead | RETIRE | |
| How dark | Indoors | indoorShare | 0.5 | 0.5 | dead | RETIRE | |
| Hours | Begins | beginHour | 22 | 22 | dead | RETIRE | |
| Hours | Darkest from | fullHour | 0 | 0 | dead | RETIRE | |
| Hours | Lightens from | fadeHour | 4 | 4 | dead | RETIRE | |
| Hours | Ends | endHour | 6 | 6 | dead | RETIRE | |
| Hours | Change speed | speed | 0.1 | 0.1 | dead | RETIRE | |

- **Totals:** 10 in the ini, 0 live. After the verdicts: 0. Nothing to hard-code: the feature is gone. Deep Night was PERSONAL anyway (it needs Nova City).

---

## NGO - personal (not released)

| Label (key) | Default | Saved | Verdict | Note |
|---|---|---|---|---|
| Mute V's fire sound (`muteFire`, Mod Settings "Local Fixes (personal)") | on | - (not saved yet) | PERSONAL - keep | Rename the Mod Settings entry from "Local Fixes (personal)" to "NGO - personal" |
| Mute the focus whoosh (`muteFocus`, moved in from Enemy Tactics) | on | on | PERSONAL - move here | Its wrap in `Quiet.reds` moves with it, as a small self-contained script next to `FireSound.reds` |

Every other PERSONAL item above (Clear police heat, the Combat Evolved profile machinery, `mainStage`) stays where it is for you. It is only left out of the public files.

---

## How it would be applied (after your yes and the migration)

1. Change only the menu code: Enemy Tactics and the other CET menus in their `init.lua` and menu files; Sandevistan in `UI\Settings.reds` (attributes only: category, order, dependency, label, description, and the four debug defaults). Keys and `Configure*` calls stay the same, so your saved values carry over.
2. Code changes only for: retired settings (each hard-coded to the value given), the duel defaults 0.6 / 0.3, dropping `mainStage` / `ceStage` from the public build, and moving `muteFocus` to the personal mod.
3. Compile and test with the tools the migration leaves (today: `deploy_reds_checked.py --check`, `check_sandevistan_protocol.py`, the Lua tests, `run_tests.ps1`). `test_enemy_tactics.lua` checks the 12-parameter limit and the upvalue count.
4. Deploy with the game closed, then add a README row.
