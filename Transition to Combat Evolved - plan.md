# Transition to Combat Evolved as the base - progress plan

Started 2026-12-05. Owner of the decisions: the player. Read `AGENTS.md` first (standing rules, paths, routines, hard
rules), then this file. Tick items here as they are done (date + one line), and add a README row per change as usual.

## Decisions the player made (2026-12-05, 00:30)

1. The work moves to the Vortex profile **Cyberpunk 2077 - Combat Evolved test** (CE profile). The main profile
   (*Default*: Enemies of NC + Combat Revolution + Much Better AI + HARDCORE22 + our 16 modules) stays as it is,
   untouched, as the reference.
2. **A contact phase for ALL enemies** (not only chrome users): when an enemy is close to V or in danger of becoming
   V's target, it leaves Combat Evolved's squad tactics and fights V one on one with our techniques; afterwards it
   goes back to Combat Evolved.
3. **How many at once: dynamic.** As many as Combat Evolved naturally throws at V (see "Facts" - its rings and
   tickets). When one enemy is in contact, nearby teammates should come and help it.
4. **Switch on our existing one-enemy techniques in the CE profile first** (after the two clash fixes below), to see
   how they mix with Combat Evolved before building the contact phase.
5. **Oda: copy his movement, tactics and approaches, not his phases or items** (what Oda was in the main profile
   with Enemies of NC; how Oda is in the CE profile is not the point).
6. **Gunsensical (16841, v2.1) is installed** in the CE profile on Combat Evolved's author's advice: guns should be as
   deadly as with HARDCORE22, and the modded weapons must be rebalanced on top of it.

Earlier the same evening (2026-12-04): Combat Evolved's damage was raised for enemies (README row "Combat Evolved test
profile: enemies made as deadly as in the main profile") and a Combat Evolved crash was fixed (README row "Crash
2026-12-04 23:54:30").

## Facts (checked 2026-12-05)

### Combat Evolved 5.3.1 (`G\r6\scripts\CombatEvolved\`, module `GangBattlePower`, ~70 files)
- Docs: `G\r6\storages\RedscriptConfigFramework\CombatEvolved.docs.txt` (83 KB, the feature list is at lines 100-160,
  the yaml files at ~600-640). Settings: `CombatEvolved.json` beside it (copy in `dev_tools\combat_evolved_settings.json`),
  defaults in `CombatEvolved.defaults.json`. In game: Settings -> Mods -> Combat Evolved (RCF).
- It already does the squad layer: roles (flanker / anchor / hang-back), temperament, fireteam moves with covering
  fire, suppression and pinning, punish windows (reload, heal, three dodges, dry gun), morale ladder and squad
  leader, grenade pressure on a camping V, surprise smoke / flash, cover ejection, footwork spacing, enemy
  Sandevistan windows (x1.5 / x2 / x2.5 by tier), ranged evasion control, finite ammo + scavenging, combat healing,
  hit zones, NPC armor, marksmanship, escapes, hearing, chrome distribution per spawn. It credits Much Better AI and
  Enemies of NC as sources.
- **How many enemies engage V at once** (decision 3): its footwork yaml (`CE_Footwork.yaml`, docs ~line 603) sets
  melee ring 5, close ring 7, strafes every 1.5 s; "Unlimited Melee Tickets" lets up to five melee enemies swing at
  once and lets trained fast melee fighters dash and leap (`CE_...yaml`, docs ~line 633); `GBP_Pressure.reds` pulls
  in nearby gang members (join range 25 / 50 m). Read these before deciding the contact phase's count.
- **Its order layer steps aside for other mods' orders** - the hook the contact phase needs:
  `GBP_AuthoredControl.reds` `GBPAuthoredHold` / `GBPRunsForeignCommand`: an enemy running an `AIMoveToCommand` (or
  spline move, workspot, any other active command) that is not one of Combat Evolved's own is left alone
  (`GBPHoldMovement`). A status effect with the tag `LoreAnim` also holds it (`GBPHoldStatus`). Its own orders:
  `GBP_Maneuver.reds` (`Claim`, `Reposition`, `IssueTimed`; owner tag + urgency in `GBPNpcState.GBP_orderOwner`).
- **Its enemy Sandevistan uses the enemy's single time-dilation slot** (`GBP_Sandevistan.reds` ~line 240:
  `SetIndividualTimeDilation(GBPSandy.Reason(), ...)`, ease names `SandevistanEaseIn` / `SandevistanEaseOut`). Ours
  (hit and run, behind V) use the same slot (AGENTS.md: "An enemy has ONE time-dilation slot").
- Its classes cannot be wrapped from our scripts (`@wrapMethod(GBPSuppression)` failed: unresolved, also inside
  `module GangBattlePower`). Wrap game classes instead (CeSilencers.reds does), or replace one of its files with a
  patched copy made by a script (`dev_tools\make_ce_scavenge_fix.py` is the pattern; Vortex rule: *Local Fixes -
  Combat Evolved profile* loads after *Combat Evolved*; remake on each Combat Evolved update).
- It logs through RedLogger (installed 2026-12-04 20:42) into `G\r6\logs\mods\CombatEvolved__<date_time>.log`; its
  debug lines are off (Main -> Debug in RCF) so only start-up lines appear today.
- DigitalVixen Core (DVCore) decides where an enemy aims; Combat Evolved whether the shot lands (`GBP_Aim.reds`).

### Damage in the CE profile
- Combat Evolved multiplies the damage the game computed (`GBP_DamageScale.reds`, `CalculateSourceModifiers`): enemy
  guns x7, melee x4, grenades x2 (x0.5 base), launchers x4 since 2026-12-04; V's own x3 / x2 / x1 / x2 (its
  defaults: x3 / x2 / x1 / x2 for both sides, separate off). Accuracy 115 %, V's armor 25 %.
- **Gunsensical** (`...\mods\Gunsensical-16841-2-1-1740169546`, made for an older game version, compiles here): one
  DPS per gun **for both V and enemies** (`npc_damage\*` = `Items.Base_<gun>_NPC_Damage_Stats_inline0`, `weapon_stats\*`
  = V's side, plus cycle times, magazines, shotgun spread, recoil, weight penalties, prices, two quest encounters,
  perks). Measured against vanilla (`scratchpad` script, numbers below): enemy guns **x2.1 median** (0.5 Ashura ...
  7.8 Defender, Kyubi 7.2, MA70 7.4, Osprey 6.4, Sor-22 4.5); V's guns **x1.5 median** (0.6 Palica ... 7.7 HMG).
  HARDCORE22 (main profile) was ~x2.7 median on V's side.
- **Stacked today: enemy guns ~x15 vanilla (2.1 x 7)** - about twice what the x7 was set for (x7 was meant to stand
  in for HARDCORE22 without Gunsensical). With the game's per-hit cap on V (75 % of max health on Very Hard), most
  enemy hits would reach the cap: every gun would kill in two hits, a pistol like a shotgun. **Open decision (ask the
  player): keep x7, or x3.5 (keeps the planned level; Gunsensical then makes big guns hit harder and small ones less).**
- Combat Evolved: Gunsensical sets every headshot bonus to x2.5; CE's *AR headshot like revolver* skips itself when
  Gunsensical is installed. Nexus 29203 "Gunsensical plus Sabbath equals love" rebalances Sabbath7991's guns for
  Gunsensical (Sabbath7991 Virtual Atelier is installed here) - check it against Weapon Balance before installing.

### Weapon Balance and Enemy Arsenal (ours, in the CE profile package)
- `WeaponBalance\balance.json` (62 modded guns, made 2026-12-04 04:56 by `dev_tools\make_weapon_balance.py` +
  `tweak_model.py`): per gun the author's *character* = author's damage per bullet / vanilla base gun's, measured
  offline **with HARDCORE22 left out**. In game `WeaponBalance\init.lua` measures the base gun and the modded gun
  LIVE (whatever is installed) and sets damage = live base x character (held to 0.90-1.35), rhythm = faster of
  author / base (floor 0.05 s). So in the CE profile the modded guns follow Gunsensical's base guns by themselves -
  **provided** the offline *character* leaves Gunsensical out the same way it leaves HARDCORE22 out (today the
  offline model reads every installed yaml - Gunsensical's would enter the vanilla base). One balance.json serves
  both profiles.
- Not known yet: whether Weapon Balance's modifiers reach the enemy side of a modded gun (enemy damage comes from
  the `*_NPC_Damage_Stats` records). Check in `WeaponBalance\balance_log.txt` after a load, and with Enemy Arsenal's
  copies (`LFArsenal.W_*`).

### Our modules in the CE profile
- Enemy Tactics runs in its test-profile mode there (marker `EnemyTactics\combat_evolved_profile.txt`, settings
  `EnemyTactics\config_ce_profile.json`, every module off; status lines still written to `tactics_log.txt`).
- Keep OFF (Combat Evolved does them): breach, officers, doctrine, punish, flank (different doors), breach grenade,
  commit / fall back, temperaments, playstyle postures (overlap with its punish windows - decide when seen).
- To switch ON (decision 4) after the clash fixes: hit and run (`strike`) + peeks (`feint`, `cross`, `pair`,
  `peekFlash`, `snap`), dash and fire (`weave`), micro-strafing (`jiggle`), behind V (`blind`, `blindKeren`,
  `blindDash`), out of her line (`expose`), sidestep under the crosshair (`evadeAim`, `evadeHop`, `evadeBend`), in-place
  avoid for Sandevistan / Kerenzikov (`avoidSandy`), reload discipline (`reload`), kill zone (`zone`), missed
  check-ins (`checkIn`), gait mix (`gait`), melee sprint (`melee`), maimed / rescuers left out (`wounded`).
  Strafe Tuning and the MBAI bridge are not in the CE profile (Combat Evolved owns evasion and strafing there).
- Sight: `EONC_DetectionStandalone` carries detection speeds and the bridge's perception in the CE profile.

## Phases

### Phase 0 - damage with Gunsensical (small, first)
- [x] (2026-12-05: **x3.5**, set with the game closed, both files) Ask the player: enemy guns x7 or x3.5 with Gunsensical (numbers above). Change `CombatEvolved.json` only with
      the game closed (RCF rewrites it), keep `dev_tools\combat_evolved_settings.json` in step.
- [x] (2026-12-05: done; no character moved; tests 52 + 42 pass) Make `tweak_model.py` / `make_weapon_balance.py` leave Gunsensical out of the vanilla base exactly as they leave
      HARDCORE22 out (find how HARDCORE22 is excluded; add Gunsensical's staging folder / `r6\tweaks\Gunsensical`).
      Rerun `scan_modded_weapons.py` (Gunsensical adds no weapons, but check) and `make_weapon_balance.py`; diff
      balance.json (characters should not move). Tests: `test_weapon_balance.lua` (52), `test_enemy_arsenal.lua` (42).
- [x] (01:20: 62 guns set on the live base; Sabbath patch looks unnecessary) After a load in the CE profile: read `WeaponBalance\balance_log.txt` - each modded gun against its
      Gunsensical base, V's side and enemy side. Decide the Sabbath patch (29203) from that.

### Phase 1 - clash fixes, then switch on the one-enemy techniques
- [x] (2026-12-05: done - it CAN read `gbpState` / `GBPCommandLive` by calling, only wrapping its classes fails; `LFForeign.OwnFight` -> `LFCe.Busy`) `Orders.reds` `LFOrders.Busy`: count Combat Evolved's live orders as busy. It cannot read `GBPNpcState`; use
      what the game shows: an `AIMoveToCommand` (or `AIMoveOnSplineCommand`) executing or waiting that is not one of
      ours (we keep every order of ours on a list), the `LoreAnim` tag. Combat Evolved already steps aside for ours.
- [x] (2026-12-05: done; its Sandevistan also counts as "running" for our techniques) Time-dilation slot: before a burst (hit and run, behind V, dash and fire) skip an enemy whose time dilation is
      already active and not ours (Combat Evolved's Sandevistan); `LFStrike.GiveBack` must never clear theirs.
- [x] (2026-12-05: all chain, compatible; reload discipline needs the bridge - off; README row) Check the remaining wraps for overlap with Combat Evolved's: the move-policy wrap (`GaitMix.reds`, CE's footwork
      also changes move policies?), `Evade.reds` sidestep vs CE's evasion control, `SandyAvoid.reds`
      (`TryBulletDodgeOpportunity`) vs CE's evasion (`GBP_Evasion.reds`), the shot check (`ShootEvents.OnEnter`) vs
      `GBP_Shooting.reds`. List each pair, read both, decide.
- [x] (2026-12-05: as the patch's `combat_evolved_profile.json` stage 1 - reload stays off, see above) Set the switches on in `config_ce_profile.json` defaults (EnemyTactics `init.lua`, test-profile defaults) - the
      player can still turn each off in the menu.
- [x] (2026-12-05 00:53: deployed in Vortex - patch installed and set after Combat Evolved, core copy replaced; `verify_ce_deploy.py` ALL EQUAL; installed scripts compile) Build: `make_ce_profile.py`, `check_ce_profile.py` (or `deploy_reds_checked.py --check`, which compiles what
      is installed while the CE marker is in the game), copy changed files into the staging folder
      `...\Vortex\cyberpunk2077\mods\Local Fixes - Combat Evolved profile\` (or reinstall the zip with Replace),
      Vortex -> Mods -> ... -> Manual apply (Deploy), game closed. `deploy_all.py` refuses while the marker is in the
      game - that is intended.
- [ ] After the player plays: `compare_windows.py` (CE windows vs main-profile windows), the gait-line counters,
      Combat Evolved's log (turn its debug on if needed).

### Phase 2 - the contact phase ("duel")
Design to settle with the player before building (draft):
- Trigger, held ~0.5 s so it does not flicker: V's camera within ~15 deg of the enemy with a line of sight
  (`IsInCameraFrustum` / angle to the camera's forward, as Blindside does); or V shot at / hit it in the last 2 s
  (the shot check in `Peek.reds`, hit events); or within ~10 m seeing V.
- While in contact: the enemy is on our order (Combat Evolved steps aside, see Facts); a duel brain picks the next
  move every ~0.3 s from a menu, each move with its own rest so it never repeats back to back, chosen by what the
  enemy has (gun class or blade; Sandevistan / Kerenzikov / dash / camo from its abilities) and what V does
  (aiming at it, reloading, healing, own Sandevistan, behind cover, sprinting).
- Count: dynamic (decision 3) - every enemy that meets the trigger, bounded only by Combat Evolved's own rings and
  tickets. Teammates within ~25 m of an enemy in contact get a "help" order (converge to a side spot with a line on
  V; the flank spot builder in `Flank.reds` and the kill-zone check already exist).
- Exit: V lost it ~3 s, or the line broken and no attention -> release the order, Combat Evolved takes it back.
- Logs: per enemy "contact started / move chosen / ended why", counters on the gait line.
- New file(s) in `r6\scripts\LocalFixes_Game25\`; new `LFBreach` fields declared in `Breach.reds` itself (AGENTS.md:
  constant pool error); a menu switch and numbers in Enemy Tactics; tests in `test_enemy_tactics.lua`.

#### Phase 2 + 3 together - AGREED with the player 2026-12-05 18:15 ("duel mode", replaces the draft above)
The player: "close combat and profile-1-Oda rapid movement, crosshair avoidance as a basic enemy footwork when in duel
mode". Answers, in order:
- **Who duels:** gunmen AND melee enemies. Not bosses with their own fight, drones, mechs, the maimed, another mod's squads.
- **Trigger:** V's crosshair on it (look-at target, or within a few degrees with nothing between), V firing while aimed at
  it, or within 15 m with a clear line to V. No cap on how many duel at once (decision 3).
- **Speed - chrome decides, everyone is fast:** Sandevistan running = Oda speed (x3 own time per dodge; Combat Evolved's
  own Sandevistan is left running as it is); Kerenzikov = x1.6 burst + the Kerenzikov slide; everyone else a short burst
  by rank - rookie x1.2, regular x1.3, elite / officer x1.4 - and hops with no start / stop animation (Oda's dash trick).
  "The brutal enemy AI should always be at max": the baseline is the challenge, chrome is above it.
- **Move type - mix:** the game's own dodge (dive; the Kerenzikov slide for Kerenzikov owners) part of the time (35 %),
  our 1.5-4 m quick hops otherwise; a game dodge that did not move the enemy is followed at once by our hop.
- **Reaction by rank:** elite / officer / chrome 0.15 s, regular 0.25 s, rookie 0.4 s from the crosshair landing (x0.85-1.3
  random each time).
- **Rhythm - Oda's, longer runs, shorter gaps:** dodge, short burst of fire (0.25-0.7 s, now and then ~1 s), dodge again
  while she keeps aiming - up to 4 / 5 / 6 dodges in a row (rookie / regular / elite; Oda 3), then a gap of 4 / 3.5 /
  3 s (Oda 5 s; x0.85-1.15 random). A run starts afresh after 2 s without her aim.
- **Combat Evolved overlap - combine:** our reaction speed and run lengths always; Combat Evolved's per-enemy nerve
  (composure, morale wound, suppression share, boldness - read through the CE patch) only varies the CHOICES: bold ->
  more dodges toward V, shaken -> more back toward cover. Its own sidestep keeps working for enemies not in a duel
  (an enemy on our order is left alone by it). Without Combat Evolved: nerve 0.7, boldness 0.5.
- **Direction - thinking mix:** mostly across V's aim (zig-zag, now and then the same side twice), the other side when
  one side has no room; toward V when bold, melee, out of its weapon's range, or V is busy (reload / heal / hack in the
  last 2 s); back when hurt (< 40 % health), shaken, or too close for its weapon. Never into a kill zone.
- **Range by weapon:** shotgun / SMG 4-8 m, rifles / pistols / LMG 8-18 m, sniper / precision 15-40 m (dodge only, back
  when close); dodges drift them toward that band.
- **Melee:** the same dodges, always with a forward part (zig-zag in), plus a committed lunge (a sprint at V with a
  burst) when she is busy or looking away: Sandevistan owners from 15 m, others from 8 m, rest 4 s.
- **Old moves:** the duel absorbs "out of her line" (#2) and "dash and fire" (#3) for its enemies (and the crosshair
  sidestep of Evade.reds); hit and run and behind V stay for enemies not in a duel. The duel itself sends some enemies
  behind V when she looks away - 25 % of melee duellists, 10 % of the others (decided per duel) - "a good motivator to
  check sight for the player", implants or not.
- **Helpers:** a teammate within 25 m of a duellist, not fighting V itself yet, runs to a spot with a line on V 50-100 deg
  around her from the duellist (crossfire), at its weapon's range. Helpers stay inside the 40 % "squad on our orders"
  cap; the duellists do not count toward it.
- **Exit:** V out of its sight 3 s, or in regular cover 1.5 s (Combat Evolved / hit and run take it), or another of
  our moves takes it (behind V).
- **Profiles:** Combat Evolved profile only (patch policy stage 3); off by default in the main profile, switch in the menu.
- Not possible / not done: dodging toward "the side with cover" (scripts cannot list covers - only the side with room);
  V's own Sandevistan ending as a lunge moment (no clean signal).

### Phase 3 - Oda's movement for everyone (inside the contact phase's menu)
Oda's fight (`G\tools\redmod\tweaks\base\gameplay\static_data\database\ai\actions\packages\factions\boss\oda_boss.tweak`,
8561 lines; his character record `bosses.tweak` line 230 `actionMap = "OdaBoss.Map"`) reduced to movement and tactics:
1. Never still in V's sights: dashes left / right / back when aimed at (`DashLeft/Right/BackSelector`,
   `DodgeBulletSelectorCondition`) -> our sidestep + dash and fire, short and sharp.
2. Short bursts from a spot with a line, then move (`AimAttackSMGOnPlace` + `AimAttackSMGLOSMonitorAction`,
   `FindShootPosition`) -> hit and run / peeks.
3. Break line of sight and come back from another angle (`Vanish`, `SwitchToLoop0*`, roam) -> NEW: a route out of
   V's view and a re-entry spot at a different angle (camo for enemies that have it: test applying it on an ordinary
   enemy).
4. Committed straight dash / leap to close in while V is busy (`SprintToTargetDash*`, `LeapAttack*`,
   `ChargeToTargetMeleeSandevistan*`) -> NEW: commit dash on V's reload / heal / own Sandevistan (Sandevistan burst
   where the enemy has one; Combat Evolved's generic dash / leap for melee).
5. Pull back to heal out of sight, then return (`FindHealPosition`, `HealSequence`) -> NEW (Combat Evolved heals in
   place; ours moves first).
6. Variety by per-move cooldowns (`*Cooldown`, `*InitCooldown`) -> the duel brain's rests.
Not by copying his action records onto ordinary enemies: they are tied to his animations, slide data, phases and
gear and would most likely fail silently. No new animations are possible; only moves the game already has.

### Phase 4 - the duel as a system (the player, 2026-12-05 22:50)
The player's words: "make duels a thing, a challenging thing, but not by buffing health and damage as many other mods
do ... almost a boss-like experience in every encounter with regular enemies; harder to kill is not more bullets, but
harder to catch ... 0 pointless / defenceless positions, all enemies from regular up fast and smart, fine tuned for
tier / character / faction."
Rule for everything below: no health, armour or damage. Only time to react, where they stand, when they move, when
they fire.

**Built 2026-12-05 23:00 (both profiles, deployed, not played):**
1. Per-duel log - one `duel:` line per duel (who, start, length, end reason split into ten, her aim on it, idle time,
   each move kind, its rounds / hits on V, V's hits on it); the gait line's "other" split; `tactics_summary.py` 3c
   (by rank, weapon, faction).
2. Shoot while moving - Much Better AI's hop still held for duellists, but the game's and its strafes (they fire on
   the move) come x0.4 as often; our strafe legs facing V when it stood 0.6 s without a move or a round (1.5 s in one
   spot while firing). Open question the log answers: does an enemy fire while on our move order ("fired in" legs).
3. Snap dodges on V's shot (her aim on it or within 8 deg; rookie 35 %, regular 65 %, elite 100 %) and on a hit
   (elite 100 %, regular 50 %, rookies flinch); 0.8 s apart; no reaction time, no wait for its own shot.

**Played 2026-12-05 23:15-00:39 (main profile; the player: "it felt actually harder, snappier enemies"):** duels 2.5 s on
average vs gunmen (half end with the enemy dead), 11 s vs melee brawlers; idle 9-19 % (goal < 10 %); the game's strafe
timers do reach the shortened wait ("strafe timers shortened 10-12"); snap dodges fire on her shot; Much Better AI's hop
was never seen held (0). **Found and fixed 23:50:** our strafe legs stopped the enemy firing (13 legs, 0 rounds during
them - an `AIMoveToCommand` holds the gun): with a line on V a leg now waits 4x the idle time without a round, behind a
wall as before, and 2 s after each leg to fire (next session: 2 legs, still 0 rounds - too few). Rule for items 5-9:
**an enemy on our move order does not shoot** - keep orders short, give a fire window after each, prefer the game's /
Much Better AI's own strafes (they fire) over our legs where the goal is only "not standing".
Also this round (not duel work): V's focus whoosh muted (`Quiet.reds`), an `ignored:` log for characters that do not
fight V (`LFIgnored`), the Deadeye-loop freeze guard (`DeadeyeLoop.reds`, freeze of 23:24 named from dumps).

**Next, in this order (each its own switch and numbers in the Duel menu; read the 3c section before each).
The player, 2026-12-06: skip item 4 - go on with 5-9, then the tuning:**
4. (SKIPPED by the player 2026-12-06) Hold an angle when V breaks line of sight - a duellist that lost her stops on a spot with a line on where she
   went out of view (the corner / door she used), gun up, instead of walking in; one teammate may cover the second
   exit. Ends when she reappears (it fires first: hold = aim settled) or after 6-8 s, then a check from another
   angle (item 5). Tools: her last seen spot (the duel's `duelSeenAt` + V's position then), the kill-zone check,
   `AIMoveToCommand` to the holding spot, nav point search; no new animations.
5. Break line of sight and re-enter from another angle - after a run of dodges (the chain's gap) or when hurt, a
   duellist leaves her view (a spot with a wall between, 4-10 m) and comes back at 60-120 deg from where it left;
   camo users switch camo on for the move (test on an ordinary enemy first; Much Better AI's capability doctrine
   already has optical camo on). The Oda `Vanish` idea without his records.
6. Commit-rush for gunmen on V's reload / heal / Sandevistan - like the melee lunge: a short sprint to its weapon's
   best range, firing from the end of it; Sandevistan owners with their burst. Uses `lfVBusyAt` (Punish.reds) and
   V's time dilation. Only the bold (nerve) and elites at once; others with a chance.
7. Pull back to heal out of sight, then return - a hurt duellist with a heal (the game's / Combat Evolved's heal
   ability) moves out of line first, heals, comes back from another angle (item 5's spot search). Combat Evolved
   heals in place: in the CE profile only when its own heal is not running (`LFCe.Busy`).
8. Melee - back off from her swing and re-enter (a short hop back when V's melee attack starts within 3 m), stop
   short of her and sidestep before the strike, fake lunge (a lunge that stops at 4 m and sidesteps, then the real
   one). Needs V's melee-attack state (the player state machine's melee events, as the shot check does for guns).
9. Two-on-one timing - a helper that has a line holds fire until V commits her aim on the duellist (her aim on it
   for its reaction time), then fires (Combat Evolved: its shot order; main: a short `LF_Snap` of its time) - so she
   is punished for tracking one enemy.

10. (the player, 2026-12-06 01:45: after 5 + 7, before 8) **Pursuit** - when V runs from a duel (distance growing ~1 s,
   or V sprinting / dashing away, or out of sight moving away), the squad does not just wait out the 8 s: gunmen fire
   while she is still in the open; the fast ones (Sandevistan, Kerenzikov, dash) chase in short sprints with bursts of
   their own time to their weapon's range, a fire window after each leg; one or two cut her off at where she is heading
   (her velocity); the rest move up; melee hands over to the brawler rush. Not everyone chases (lore). Its own switch
   and numbers; log counters (pursuits, legs, cut-offs, rounds during). Before building: measure V's own kit (sprint
   speed, dash distance, Sandevistan slowdown) from a short log, so the bursts can be set from her real ratios by rank
   (elites / chrome near V's level, regulars below, rookies well below). Not possible: an enemy's dash LENGTH (fixed
   animation slide - only chaining our hops; whether dash records carry a distance is unresearched), jumps / wall-runs.
   (02:15, the player) **Duel-pursue, Smasher style:** when V flees a duel, a Sandevistan enemy mirrors her movement
   (her position and heading each 0.1 s tick -> short move legs ahead along her path at its Sandevistan speed, a fire
   window after each leg) and carries the duel on; Kerenzikov / dash users in shorter bursts. Research running: how
   Smasher's pursuit and leap work, and whether Much Better AI's / Enemies of NC's charge jump can carry a chase.

11. (the player, 2026-12-06 02:20) **RESEARCH ONLY: enemies jumping and changing surfaces to follow V onto roofs.**
   AGENTS.md says rooftops and climbing are not possible from scripts - check that again before ruling it out:
   - the navmesh's traversal links (jump down, vault, climb-up smart objects): does an `AIMoveToCommand` to a point on
     a roof find a route through them, and where do such links exist in Night City (stairs and ladders only?);
   - the leaps enemies already have: Much Better AI's charge jump (on), Enemies of NC / Cyber Enemies' charge jumps,
     Smasher's and other bosses' jump actions - can any land on a different height, what sets its target;
   - a fallback that is honest about limits: enemies that cannot follow hold the roof's exits (stairs, ladders,
     drop points) and fire up at her, the fast ones take the nearest route up; a test spot with a reachable roof.
   Output: what works, what does not, a design if something does. Not built until the research says it can be.
   (02:20) First answer in `Analysis - fast moving V (2026-12-06).md`, section 7: enemies change height only over level-built
   nav links (jump, ladder, charge jump; Smasher's / Oda's are boss-only), every leap needs a nav path to V, most roofs
   likely have no navmesh (guess). Next: log navmesh under V + a path from the nearest enemies (P0). Pursuit pieces P0-P8
   in the same file, sections 3 and 6.

**Tuning by tier / character / faction / temperament (after 4-9 have a session each):** the 3c table gives per rank,
weapon and faction how long they are under V's aim, idle, how often they hit V and are hit. Then: reaction and chain by
faction doctrine (Arasaka / Militech / MaxTac sharp and disciplined; Maelstrom / Animals reckless, more toward V;
Tyger Claws melee lunges; Voodoo Boys / netrunners keep range and break line of sight more; Scavs / gangers rookie
timing), temperament (aggressive = more toward V and commit-rushes, cautious = more line-of-sight breaks and holds),
and named characters (a record list like the small bosses') a step above their rank. All as multipliers on the rank
numbers, one table in the menu, so a single slider still makes everyone harder.

**"No pointless positions" check:** the per-duel idle share (3c) is the number - goal under 10 % of duel time for
regulars and elites. Every new item must not raise it.

### Later
W (sight by daylight, weather, light - designed in the next-round doc), presets, HUD lines for tactics.

**New animations for enemies (the player, 2026-12-06: "for future" - e.g. a blade through V seen in first person, an
enemy takedown on V).** Researched only, nothing built. How modders do it:
- **Make:** Blender + the Cyberpunk Blender add-on (import the game's rig and clips as glTF, animate or retarget mocap,
  export back through WolvenKit to `.anims`). Mocap from a licensed library or video-to-mocap; check each source's licence.
- **Add to a character:** ArchiveXL `animations:` entries append an animset to an entity's rig (installed examples:
  `AutoLowerStances_OneHand.archive.xl`, `SmasherArm.archive.xl` - both on V's FPP rig `player_ma_fpp.ent`). The same
  works for NPC rigs. New clips alone play nowhere: the anim graph only picks clips by known names.
- **Play it:** (1) override a clip the graph already uses, by its name (changes it for everyone with that rig);
  (2) a **workspot** - a `.workspot` file naming clips for each actor, started on a spawned workspot entity, the actors
  put in it (AI paused while it plays). Installed Takedown System 0.25.1 does exactly this: 30 synced V + victim moves,
  FPP and TPP files per move (`xn\takedowns\...\player_xn_td_*_fpp_pma.workspot`), `WorkspotGameSystem`,
  `SendJumpToAnimEnt`, a `TeleportationFacility` line-up first. Its licence forbids reusing its assets - ours must be our
  own or the game's. (3) V's **ad-hoc FPP animation** slot: `AdHocAnimationEvent` (index, duration, both hands) queued on V
  - the game uses index 5 (2.33 s, both hands) when Kurt's thrown knife hits V, 2 for C4, 3 for lifts. Free to call from
  our scripts today; index 5 is the nearest thing to "a blade in V" the game already has.
- **An enemy takedown on V** = the reverse of Takedown System: an enemy-attacker TPP clip + V's FPP victim clip in one
  workspot, both lined up, V's input locked, damage at the right frame, a way out (break free with a key, Kerenzikov /
  Sandevistan counter) or a kill cam only when the hit would kill her. The game has no enemy-on-V sync moves in normal
  fights (Kurt's knife is a projectile + the ad-hoc clip), so both clips must be made. Risks: V in a workspot during a
  fight with Combat Evolved / our orders running, line-up through walls and on slopes, a save or death mid-move.
- **Cheap first step:** a "stagger" on V from a brawler's lunge using ad-hoc index 5 + a camera shake + bleeding, no new
  clips. Then, if wanted, one made pair (enemy knife into V from the front, FPP) as a kill cam on lethal melee hits.

## Paths
| What | Where |
|---|---|
| Project | `C:\Users\user\Documents\CP2077_LocalFixes` (package `Local Fixes - Game 2.5 compatibility\`) |
| CE-profile package (built) | `Local Fixes - Combat Evolved profile\` + `.zip` (by `dev_tools\make_ce_profile.py`) |
| Files only the CE profile has | `dev_tools\ce_profile_extra\` (`CeSilencers.reds`, `CombatEvolved\GBP_Scavenge.reds`) |
| Vortex staging | `C:\Users\user\AppData\Roaming\Vortex\cyberpunk2077\mods` (CE-profile mod folder: `Local Fixes - Combat Evolved profile`) |
| Game (G) | `C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077` |
| Combat Evolved | `G\r6\scripts\CombatEvolved\`, staging `Combat Evolved 29125 5.3.1 2026-12-04T01-40Z UQrhQSocU` |
| Gunsensical | staging `Gunsensical-16841-2-1-1740169546`, game `G\r6\tweaks\Gunsensical`, `G\r6\scripts\Gunsensical` |
| Enemy Tactics settings (CE) | `G\bin\x64\plugins\cyber_engine_tweaks\mods\EnemyTactics\config_ce_profile.json` |
| Logs | `tactics_log.txt`, `G\r6\logs\mods\CombatEvolved__*.log`, `WeaponBalance\balance_log.txt`, `arsenal_log.txt`, crash reports `%LOCALAPPDATA%\REDEngine\ReportQueue`, `G\red4ext\logs\redgraph-*.log` |
| Backups of other mods' originals | `C:\Users\user\Documents\CP2077_mod_backups` |
| Tools | `dev_tools\compare_windows.py`, `check_ce_profile.py`, `make_ce_profile.py`, `make_ce_scavenge_fix.py`, `stacknames.py` |

## Structure since 2026-12-05 (the player: "a standalone patch for CE instead of one zip")
Two mods in the CE profile, both built by `dev_tools\make_ce_profile.py`:
- **Local Fixes - Combat Evolved profile** (core copy): the package minus the Enemies of NC / Combat Revolution /
  Much Better AI pieces. Nothing CE-specific.
- **Local Fixes - Combat Evolved patch** (source folder of that name in the project root): everything about Combat
  Evolved - `CeLink.reds` (module `LocalFixesCE`: what the package's `CeHooks.reds` asks), `CeSilencers.reds`, the
  `GBP_Scavenge.reds` crash fix, Enemy Tactics' marker + switch policy (`combat_evolved_profile.txt` / `.json`, a stage
  number: a newer stage is applied once to `config_ce_profile.json`). Phase 2 / 3 code that needs Combat Evolved goes
  here too. Vortex rules: after Combat Evolved and after the core copy.
- Progress page: `Progress - Combat Evolved transition.html` (project root; edit its DATA block after each step / log check).

## Progress log
- 2026-12-05 00:40 - plan written; Gunsensical checked (numbers above); nothing changed for it yet.
- 2026-12-05 - Phase 0 done (x3.5; Gunsensical out of the balance base). Phase 1 code done: two clash fixes, wrap
  review, standalone CE patch, switch policy stage 1, compiled with both mods (real CE branches proven compiled).
  Waiting: the player's Vortex step (install the patch, reinstall the core zip with Replace, rules, Deploy), play.
- 2026-12-05 00:53 - Phase 0 + 1 deployed in the CE profile (ALL EQUAL, compiles). Next: the player plays; check logs.
- 2026-12-05 01:20 - S1 read (01:05-01:10, 2 loads, one 4-min fight up to 10 enemies). No crash. Patch stage 1 applied.
  Combat Evolved's order held ours back 245 times (the link works). Micro-strafing 15 bouts; behind V tried 25x, no
  spot (indoors); hit and run / peeks / dash and fire / out of her line: 0 - they need an enemy with a running
  Sandevistan or a Kerenzikov, 8-25 m away behind a wall; almost none qualified. Cost 1.0 ms avg, 2.4 max (65 looked
  at). balance_log: 62 guns set on the live base; the Sabbath patch looks unnecessary. Player: "felt good, misses our
  close-combat inventions, fights too short". Logging gaps: the status line has no squad size with breach off (the
  summary says "up to 0 fighting"); CE's own log carries no order / Sandevistan lines with its debug off.
  Next: Phase 2 design OK from the player, then build.
- 2026-12-05 01:40 - Crash 01:17 named (engine animation job, freed object, no mod frame). Heavy guns: Gunsensical's
  no-sprint / no-dodge removed (CE patch `gunsensical_heavy_moves.yaml`).
- 2026-12-05 02:30 - **Enemy Implants** (the player: "mimic ENC's cyberware for CE's enemies") in the CE patch: ENC's
  hand-picked implants read from its own Base.lua (449 archetypes, 101 characters), appended at load, 11 kind switches.
  Test 40/40. Deployed (ALL EQUAL), not played. Next: play; then Phase 2 design OK.
- 2026-12-05 01:55 - S2 read (01:40-01:52, 4 fights up to 7): no crash. Enemy Implants applied 1900 implants on 507 records.
  Behind V 3 sent (all Sandevistan) / 2 arrived (S1: 0); hit and run 2 started (S1: 0) but 0 got out (1 cut short, 1 waited on a
  flash that was never thrown); Combat Evolved's order held ours 73x. Next: log why the dash out ends; Phase 2 design OK.
- 2026-12-05 02:20 - Freeze ~01:55 (watchdog 01:57) read from two dumps: the status-effect flood on V again (hotkey widgets,
  Restricted Hardware's check), not Combat Evolved / Enemy Implants. `StatusFlood.reds` deployed (guard + flood log), not played.
- 2026-12-05 18:00 - "Enemies slow to start shooting": without Combat Revolution the game's "no shot while sprinting"
  rule was back. `shoot_on_the_move.yaml` in the CE patch removes it (as CR did). Deployed, not played.
- 2026-12-05 18:07 - The player meant the slow shooters that stood or scouted around: micro-strafing off by default in both
  profiles (patch policy stage 2; 249 move orders in one fight, 3 ended as V came into view). Deployed, not played.
- 2026-12-05 18:31 - Phases 2 + 3: duel mode designed with the player (four rounds of questions, section "Phase 2 + 3
  together") and built (`Duel.reds` + hooks, menu section Duel, CE patch policy stage 3). Tests 95/95, CE profile compiles.
  Deployed when the game closed, not played.
- 2026-12-05 18:42 - First start with duel mode: the game closed at the main menu (no report). The settings push called
  `ConfigureDuel` with 21 parameters from Lua - split into four calls (<= 7 each). Deployed, ALL EQUAL. Start again.
- 2026-12-05 19:10 - First duel session: enemies dodged on V's steady aim every 0.4-1.1 s and rarely fired. Now a
  duellist must fire at V (Combat Evolved's shot stamp) before its next dodge, or wait at most 1.5 s (slider). A game dive that
  did not move goes back to firing. Deployed when the game closed, not played.
- 2026-12-05 19:12 - Crash 19:09:27 (before the fire-window fix): engine traffic job (TrafficSystem_SpawnQueryCache) locked a freed object - no script frame, not ours; same family as the earlier heap crashes.
- 2026-12-05 19:36 - Harder baseline in Combat Evolved's own sliders (accuracy 150, difficulty 150, enemy gun damage 4.0,
  burst pauses 0.2; tool `dev_tools\ce_settings_harder.py`); duellists stand 0.8 s after a move before the next dodge.
  Written when the game closed, not played.
- 2026-12-05 21:11 - Melee rework (the player: brawlers are slow and easy): brawler rush (`Rush.reds`, both profiles),
  duel melee fixes (no dodge within 4 m, forward hops, lunge while aimed), Combat Revolution's melee data in the CE patch
  (`melee_close.yaml`), main: Much Better AI Charge Jump + Berserk on, melee breachers get their swing. Deployed, not played.
- 2026-12-05 22:00 - Comparing the profiles (the player: "differences I can't name"): fight scorecard in both (`Score.reds`,
  `tactics_summary.py` section 3b); duel mode brought to the main profile (own shot record, nerve from temperament + health,
  Much Better AI's hops held 6 s for duellists). Deployed to the CE profile, main staging refreshed. Not played.
- 2026-12-05 23:00 - Duel as a system, first three pieces (the player: "harder to kill is not more bullets, but
  harder to catch ... 0 pointless positions"): per-duel log + `tactics_summary.py` 3c; shoot while moving
  (strafe timers x0.4 for duellists, only Much Better AI's hop held; strafe legs facing V after 0.6 s idle); snap
  dodges on V's shot / a hit by rank. Items 4-9 and the tier / faction tuning written above (Phase 4). Both
  profiles compiled; deployed with the game closed. Not played.
- 2026-12-05 23:20 - First play of the duel's second build: three log gaps fixed (duels on at V's death, why her crosshair
  started no duel). Deployed.
- 2026-12-05 23:50 - Freeze 23:24 dumped live; strafe legs fixed (they stopped enemies firing); V's focus whoosh muted;
  `ignored:` log for characters that do not fight V. Both profiles compiled, deployed.
- 2026-12-06 00:10 - Freeze named from three dumps: the game's status-effect tick re-applied the Deadeye pair on V without end
  in one frame (vanilla data can feed itself; trigger unproven; the player has no Poseur chip - the perk). Guard
  `DeadeyeLoop.reds` (8 per frame). Played 23:48-00:39 after it: no freeze, guard never acted.
- 2026-12-06 00:55 - `ignored:` lines named the gonks: Scavengers near a Scavenger fight set *neutral* to V, relaxed, no
  threats (Streets of Night City makes its ambient spawns neutral / unarmed / relaxed on purpose; its archetypes drop V past
  a leash; They Will Remember / Cyberbane by reputation). Log now adds the group's stance to V and gun in hand; civilians
  under the crosshair left out. Waits for the game to close. The player: skip item 4, continue 5-9 in a new session.
- 2026-12-06 01:00 - New session. The old session's deploy (the sharper `ignored:` line) went in at 00:54. Build order for
  the rest of Phase 4: 6 + 9 (reuse V's busy stamp, the lunge and the time burst), then 5 + 7 (7 reuses 5's spot
  search), then 8 (needs V's melee state researched). **Items 6 + 9 built** (`Duel.reds`, `ConfigureDuelCommit`, 8
  values; two Duel-menu switches + 6 numbers): 6 commit-rush - on V's reload / heal / hack (2 s) or her Sandevistan, a
  shotgun / SMG duellist sprints to ~4.5 m, rifle / pistol to ~8 m (at most 10 m, a little across her line, step 5),
  with its burst (Sandevistan owners at Sandevistan speed), then fires: no aim dodge 1 s, first round sooner; bold and
  elites always, others 40 %, rest 5 s per enemy; already close = stays and fires. 9 two-on-one - her aim settles on a
  duellist (its reaction time): up to 2 teammates with a line on her, >= 20 deg off her aim, not on our orders, not
  mid-move, get x1.5 own time for 0.8 s and V as target; squad rest 1.5 s. Honest limit: no script can make an enemy
  hold its fire, so "helpers hold fire until" became "fire sooner at that moment". Log: gait line *commit rushes* /
  *two-on-one*, `duel:` line *commit rushes N, teammates sped on her aim N*, summary 3c. Tests 108/108, both profiles
  compile, deployed (main profile live, CE staging ALL EQUAL). Not played.
- 2026-12-06 01:10 - The player: widen who is in a duel. Log since 23:08: 8-20 % of fight time in a duel, non-fatal
  duels ~5 s, mostly ended by 3 s without a line. Now: enemies that fired at V (3 s, 35 m, clear line) start one; near 25 m;
  aimed 6 deg / at least 1 m; a duel lasts 8 s without a line, ends past 45 m (`ConfigureDuelReach`). Deployed, not played.
- 2026-12-06 01:40 - Played 01:19-01:30 (Tyger Claws, 13-17; V died 4 of 5; the player: "difficult, exactly the road"). Duels
  5.8 s (was 2.5), idle 16 %, commit rushes 0.4 per duel, two-on-one fired once fully. *Its fire* started 0: low cover blocks
  the chest-to-chest raycast while they hit her. Now a round at V is a line (start, stay, pin). New tally: fighter-seconds in a
  duel and why not. Waits for the game to close.
- 2026-12-06 01:45 - The player asked what enemies do when V flees a duel: no real chase (the duel holds 8 s / 45 m,
  then the base AI's pursuit; melee rush and behind-V runs are the only movers). Decided: item 10 *Pursuit*, after
  5 + 7, before 8. Order now: 5 + 7, 10, 8, tuning.
- 2026-12-06 02:22 - The player: **pursuit before 5 + 7.** Order now: 10 (P0 log + 10a, then 10b, then 10c - pieces in
  `Analysis - fast moving V (2026-12-06).md`), 5 + 7, 8, tuning.
- 2026-12-06 02:30 - Item 10 first part built (`Pursuit.reds`): P0 log (relocations, charge leaps, tracked-vs-real gap,
  height probe), P1 duel kept through her move (8 s / 70 m), P2 fire at the mover. Call-outs (P4) dropped: InjectThreat
  is a no-op for enemies already tracking V. Deployed, not played. Next: 10b.
- 2026-12-07 00:50 - 10c built while the player plays: P6 move up (far enemies with no line bound 6-10 m toward
  her landing, behind a wall if one is near; stop when she stops or aims at them) and P7 arrival push (breach hold x0.4 / x0.6 /
  x1.0 by squad after an 8 m+ move). P7's grenade to the landing spot is not possible (the command has no position). Not played.
  Next: 5 + 7, then 8.
- 2026-12-07 00:40 - Played 00:23-00:26 (crash 00:26:45 during the reload after V's death: engine only, freed object). Chains
  all ended at 74-128 m (the 90 m cut): now 160 m. No blink while V is dead; a blink must bring the chaser 3 m+ nearer. Not played.
- 2026-12-07 00:30 - Played 00:12-00:17: ghosts reached (24 / 0). The player saw no landing and an uneven Sandevistan look.
  Teleports now land within 20 deg of her view (was 35); every fast move (> 7 m/s) of a Sandevistan owner gets the trail and
  ghosts. Not played.
- 2026-12-06 21:40 - Played 21:19-21:31: the refresh was found, Sandevistan Addons' flag was not. Now also its own Sandevistan
  entry with our record `LFLook.GhostFx` (route named in the `look:` line). Not played.
- 2026-12-06 21:20 - Played 21:01-21:14: the player sees Sandevistan Addons' ghosts on enemies' own Sandevistan and on V; our
  call to it failed 85 of 85 (lookup by short name now, reason logged). Blinks fired (12). Not played.
- 2026-12-06 20:40 - Played 20:11-20:22 (crash at 20:22: the QuickHack mod, not ours). The effects test found nobody under the
  crosshair, and its world effects drew nothing. Now: the game's hack visuals on the enemy's body, other world effects,
  Sandevistan Addons' ghost copies on every fast enemy and every blink (reflection), Oda's trail fitted to meshes, ESDE's ghost
  as an option (off). The test has 17 steps named on screen. Not played.
- 2026-12-06 20:00 - Played 19:44-19:51, the player saw no difference although the log shows the looks ran. Likely: world
  effects were dropped at once (instance not kept). Fixed as the seen mods do it; Oda's trail also spawned in the world and
  moved with the enemy; a menu button plays the eight effects on the person under the crosshair. Not played.
- 2026-12-06 19:50 - Played 19:14-19:21: teleports land in view (blinks 3-31 deg off her view; 6 flash steps behind her moved into
  view). Open: 0 of 42 blinks followed by a round, V 7-12 m above them. Built `Look.reds` (the player: teleports looked like
  spawning): vanish 0.7 s (glitch, cloak shimmer, flash), the way it came drawn as afterimages (up the wall to a roof / down / from
  the side), a dash in from 7 m aside with a trail, appear 0.5 s; one trail (Oda's Sandevistan trail + afterimages) on every enemy
  in fast time; flash step the same. Pickers and times in the menu. Deployed with the game closed, not played.
- 2026-12-06 19:20 - Cyber Enemies: radar / threat detector / AWACS on; `Chrome.reds` gives flash step, radar, AWACS, threat
  detector by rank and role (stat bonuses per enemy), Cyber Enemies' abilities onto Enemies of NC's boss brains; camo = unseen
  for behind-V runs, flash-step landings snap, radar keeps the chase going. Teleports (blinks, flash steps) land only inside V's
  view (35 deg; the player: no teleport behind V). Deployed with the game closed, not played.
- 2026-12-06 18:30 - Side task (the player: "all enemies on the streets processed"): 585 enemies other mods add as copies now take
  Enemies of NC's tier / brain / loadouts from their original; Streets of Night City's squads take our orders; a `tough:` log line
  for an enemy that will not go down; Cyberbane's fair volley off, turf patrols on. Deployed with the game closed.
- 2026-12-06 16:40 - Third play (16:36, over roofs): the long chainers carry rifles; 78 failed spots - roofs have no navmesh.
  Now they blink to the street below her with a line up and shoot from there; being below her no longer forces a new blink;
  1.5 s to fire after each landing. Deploy at the game's close.
- 2026-12-06 16:27 - Second play (16:22-16:24): gun chasers fired (3 of 5), the long-chain Sandevistan elites never did (most
  likely blades); she ran 15-17 m/s and they landed beside where she had been. Now: land 0.8 s ahead of her velocity, blades
  land closer and keep their chase through a rush, weapons in the lines. Slide fix confirmed. Deploy at the game's close.
- 2026-12-06 16:14 - First play of the blink (15:22-16:02): works, nobody froze, but chasers almost never fired (they
  re-blinked 0.4 s after each landing). Fixed: 1.2 s to fire after a landing, re-blink only out of its weapon's reach;
  landings on her level, with a line, nearer; review bugs (stale track between fights, chain re-check, vehicle). Deployed,
  not played.
- 2026-12-06 03:20 - Blink chains: each chaser blinks back to back whenever she gets away (0.4 s gap) - 3-4 / 5-10 / 20-40 by
  rank and implant; paused (blinks kept, up to 30 s) while she stands and fights; the squad's give-up counts only her
  fleeing seconds (~60 s). Deployed, not played.
- 2026-12-06 03:10 - P9 the blink (the player's idea, partly answers item 11): when she flees (runs 2.5 s+ and changes level /
  pulls away / will not stop), Sandevistan and Kerenzikov owners left behind are teleported beside her or her crosshair's
  point, with the Sandevistan effect and a dash on take-off and landing; 3 within 4 s, 6 s rest; each chase gives up after
  ~9-27 s or 3-6 blinks. Roofs without navmesh still get nobody. Deployed, not played.
- 2026-12-06 02:55 - 10b built (P8 tail + P5 cut-off), led by her velocity: Sandevistan / Kerenzikov duellists (elites 50 %)
  run 0.8 s legs at her position + 0.5 s of her speed, then 0.8 s windows to fire (4 / 2 legs per move, 2 at once); one
  unseeing enemy per move runs into her path 2 s ahead (weapon range, its side) and duels on a line. Deployed, not played.
  Next: play; then 10c (P6 move-up, P7 arrival push) or 5 + 7.
- 2026-12-06 02:45 - Played 02:37-02:39 (crash 02:39:44: the native heap pattern, not ours). V moves ~10 m/s, peaks
  11-37 m/s, nearly never stops (8 of 9 moves ran on). Landing guess off 8.4 m: 10b should lead her by velocity (Smasher
  homing), not guess a cover. Unseen enemies know her position within 1.9 m (EDM) - no call-outs needed. Roofs: 9 probes,
  navmesh under her 3, a path 2 (76-109 m) - item 11 = mostly the fallback (hold the ways down, fire up). Height gate fixed.
- 2026-12-06 02:10 - Played 01:56-02:01 (20 at once, V died). *Its fire* starts 10 of 31; duels 5.3 s; 14 ended too far (V
  relocating, four at once after her Sandevistan); 79 % of fighter-seconds beyond 25 m and not firing. Commit rushes: 0 fired
  within 1.5 s, 'no spot' 7 - the raycast again; now a round at her is the line there too, stand 1.5 s. Two-on-one logs why
  nobody. The player moves long distances between covers: analysis of a fast-relocating V started (feeds item 10).
