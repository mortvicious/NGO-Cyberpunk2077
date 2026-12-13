# Stealth - research and proposals (2026-12-07)

Research only. Nothing in the package, the game folder, Vortex or any mod was changed. The game was closed while
this was read; the main profile is the one deployed. "G" = the game folder.

Short version:

- Stealth on this install is run almost entirely by **Much Better AI's stealth stage**. It owns noise, investigation,
  bodies, cameras, the search after V is lost, and detection speed out of combat. It is big (29 files, about 12,000
  lines) and everything in it is switched on.
- **StealthRunner is not an AI mod.** It is a scoring and progression layer: per-quest Ghost / Ultra Ghost /
  Pacifist / No Touch / Hero objectives, stealth perks, camo items and pickpocketing. It changes almost nothing about
  how enemies behave. Integration means *reading* its state and *feeding* its events, not handing it AI work.
- The package already reaches into stealth in four places: the bridge's sight and detection speeds, the 5 s fade,
  the "V lost" chase rules, and missing check-ins (`CheckIn.reds`, written 2026-12-01, **never seen in play**: 0
  `check-in` lines in `tactics_log.txt`).
- Two real faults were found between other mods. Both make stealth **easier** than the mods mean it to be (section 1.6).

---

## 1. How stealth works today, layer by layer

### 1.1 The game's own pipeline (native code + data)

- **States.** Relaxed → Alerted → Combat. The switch is `NPCPuppet.ChangeHighLevelState`. Each state has its own
  sight preset (`Senses.Relaxed / Alerted / Combat`).
- **Sight.** A detection meter for each enemy goes up to 100. It fills at the preset's speed, faster up close
  (detection curves), slower at the sides, and slower when V is crouched (`Stealth_DetectionCurve`).
  - V's `Visibility` stat multiplies it. Cover and workspots give -0.5; optical camo and Cool perks lower it further.
  - A time-of-day curve (`DayNight_MultCurve`) exists, but its values are not in the shipped data.
  - **There is no light or darkness measure anywhere in the game.**
- **Hearing.** Stimuli with fixed radii: footsteps 6 / 9 m (sprint), landing 6-12, silenced shot 8, gunshot 30, dead
  body 50 (seen), carrying a body 10 (seen), takedown and grapple noise 3. The enemy's `Hearing` stat scales them.
- **Reactions.** Each faction has a reaction preset that maps a stimulus to a response:
  - gunshot or seeing V carry a body → straight to combat;
  - a dead body → body investigation;
  - a distraction → device investigation;
  - a sprint footstep → investigate;
  - an ordinary footstep → turn to look.
- **Search after V is lost** (`ShouldNPCContinueInAlerted`): an enemy stays Alerted 15 s, or 60 s when a body was
  found. `Tickets.Search` lets **one** enemy search at a time (the one nearest the stimulus); `Tickets.Investigate` is
  also 1.
- **Bodies.** A found body goes on the finder's ignore list and is shared with his squad. Where a security system
  exists, the finder raises an ALARM and the whole area goes Alerted with the 60 s search. Without one, only the squad
  is involved. Reinforcement calls exist only in combat; nothing in scripts spawns anyone.
- **Threat memory** (TargetTracking presets) decides how long an enemy knows where V is. That is the "fade". Its
  exact maths is native.

### 1.2 Much Better AI's stealth stage (`r6\scripts\MuchBetterAI\Stealth\`)

Every switch is on (`settings.json`; the file before it was enabled is `settings.before-stealth.json`).

- **Detection speed** (`DetectionSignature.reds`): out of combat, V is seen x2.4 as fast. That becomes x2.4 x2.5 when
  the enemy is Alerted, or x2.4 x1.5 while it investigates. Cameras get x2.5 / x1.5.
- **Tiered vision** (`TieredVision.reds`): ordinary humans get `MBAI.Vision<Tier><State>` presets by rank (Standard
  → Highest). Bosses, companions, crowd and machines keep the game's presets. Our bridge rewrites these presets:
  mirrored side vision, Enemies of NC's speeds x rank, side rate at least 0.6, curves at least 60 m.
- **Sight response** (`VisualDetection.reds`): at a 25 % meter the enemy walks to where it glimpsed V. At 50 % it
  raises an alert. Cameras pass what they see to enemies nearby.
- **Noise**:
  - V makes noise: jumps (half when crouched), climbs and vaults (2 m crouched / 4 m otherwise), air dodges 6 m,
    reloads and weapon swaps 2.5 m, doors, broken glass and lights, dropped bodies 10 m, disposal 5 m, takedowns 8 m,
    grapples 6 m.
  - Silenced shots have a "response range" by weapon class, 10 m (handgun) to 26 m (HMG).
  - Ordinary footsteps keep the game's radii (`AcousticMovementScale` 1.0).
- **Investigation** (`NoiseInvestigation.reds`): **exactly one** enemy per noise. It is the nearest free one with a
  walkable path. It gives up after 6 s without progress and looks around 2.5 s at the spot. A dangerous noise (a shot,
  a knife, an explosion, a door forced) keeps enemies Alerted 120 s (knife 60 s) and sends hit enemies to shelter.
- **Camp search** (`CampSearch.reds`), the core of searching. A camp is the security system's whole roster (or the
  squad without one), up to 96 people.
  - It keeps up to 8 clues: sightings rank above sounds, and both fade with age.
  - It hands out **one new search point per 0.25 s** to the camp, round-robin. Points are scored by how long they have
    gone unvisited, the view they give, distance, and nearness to a clue; points within 8 m of another searcher's point
    are avoided.
  - Security areas are swept as a grid (`CompoundSearch.reds`).
  - A search lasts at least 120 s and **never ends while a known body or a destroyed camera exists**.
  - When V is out of sight, a fight can be *dropped into a sweep*: MBAI removes the threat and the enemies search
    instead.
  - Recon grenades are thrown 5-25 m ahead during searches.
- **Bodies** (`BodyObservation.reds`, `CorpseDiscoveryLOS.reds`): a body counts only when it is really visible
  (raycast). Found bodies go to the camp. Seeing V grapple, finish or carry someone means combat (`WitnessedActs.reds`).
- **Silent hits** (`StealthHitResponse.reds`): a silenced or knife hit on an unaware enemy escalates only if V is
  within the weapon's response range or the free-hit count (0) is exceeded. Otherwise the camp searches.
- **Cameras** (`CameraNetwork.reds`): a destroyed camera does not raise the game's alarm. A netrunner within 50 m on
  the same net notices that it went down.

Public entry points another mod can call:

- `MBAI_CampSearchSystem.Get(game)`, with `.ReportBody`, `.ReportSearchClue`, `.ReportDanger`, `.CampIsAlerted`,
  `.HoldsAlert`.
- `MBAI_NoiseInvestigationSystem` (`RequestSearch` / `RequestSight`).
- `StimBroadcasterComponent.MBAI_BroadcastNoise(player, kind, stimType, radius, position, ...)`: the clean way to make
  a noise MBAI understands.
- `MBAI_SearchBehavior.Protected` / `IsStage`: whether MBAI is driving this enemy's search right now.

`CheckIn.reds` already uses `ReportBody`.

### 1.3 Other mods that touch stealth

| Mod | What it does to stealth |
|---|---|
| **Enhanced Detection Memory** | Threat memory. V's threat stays 30 s, +10 s per hit, max 60 s; bosses 60 s; cyberpsychos 45 s. It also sets a 30 s fade with a 30 s hold, but **our fade slider overwrites those two values with 5 s / 0** (base accuracy only). Its *belief* accuracy hold (`DefaultPreset_inline1`, 30 s) is not touched by us. |
| **Enemy Vision** | Writes `Senses.Peripheral*` and switches day / night at 22:00 / 05:00: day 135° / 100 m mid, night 85° / 70 m. The bridge mirrors it into MBAI's shapes and never goes below MBAI's own angles or 100°. |
| **Enemies of NC** | Detection speeds 800 / 1300 / 1800, curve 50 m, door noise base 5 m. |
| **Silent Silencers and Throwing Knives** | A silenced shot or knife hit from ≥ 2 m that does not kill does not alert; V gets +0.5 Visibility for 5 s instead. Silenced shots and bullet sounds are dropped from enemy hearing. |
| **They Will Remember** | Faction memory and disguise. It replaces `SenseComponent.ReevaluateDetectionOverwrite`, and an identified V is spotted x(1.5 + random) faster. A found body alerts the faction squad, and it can call reinforcements. |
| **TakedownSystem / ZKVTakedowns2** | Their own takedown animations. TakedownSystem's noise goes through MBAI (8 m). |
| **BlackwallSuite** | Gear set: outlines through walls by awareness, a one-hit kill on unaware enemies, a HUD line. Reads states only. |
| **Cyberbane** | Only holds its own spawns while V sneaks. |
| **Cyber Enemies** (our `Chrome.reds`) | Radar, AWACS and threat detector given to netrunners and officers **in and out of fights**. Their effect on stealth has not been measured. |
| **Optical camo for enemies** | MBAI's capability doctrine (`CapabilityOpticalCamo` on), Enemies of NC / Cyber Enemies loadouts. |

### 1.4 StealthRunner (what it is; details in section 2)

- Scores each quest or gig: **Ghost**, **Ultra Ghost**, **Pacifist**, **No Touch** and **Hero**.
  - Ghost fails when an enemy's meter passes 50 % or it fights V.
  - Ultra Ghost also fails when a body is found.
- Pays rewards that buy 12 stealth perks: silent melee damage, double takedown, combat shield, camera control,
  reveal-position time, silent step, land-mine time, pickpocket and others.
- Adds items: Lurker camo, stamina camo, a smart-gun jammer, a grenade spotter.

### 1.5 The package's own pieces

| Piece | What it does |
|---|---|
| Bridge `perceive` | Detection speeds into MBAI's presets, side rate 0.6, curves 60 m, squad join 0.8 s, allies call 1.3 s. |
| *Fade in fights* (`applyFade`) | 5 s for everyone, Oda included. It writes `TargetTracking.DefaultPreset_inline0` and `PreventionUnitPreset_inline0`. `BossPreset` is based on `DefaultPreset`, so Oda gets it too. |
| Bridge `knowledgeChase` | Chasing starts at knowledge below 66 %, about 1.7 s after V is lost with a 5 s fade. Up to 4 / 5 chasers at once. |
| `CheckIn.reds` | A guard taken down quietly is missed after 150 s (300 s if hidden in a container). His group is then handed to MBAI's camp search, alerted, and given a threat at his last spot. On-screen warning beforehand. **Never played.** |
| `Sight.reds` | Log only: conditions, sight sample, "spotted after N s". |

### 1.6 Where the layers overlap or fight

1. **Silenced hits from range never escalate (a bug; stealth too easy).**
   - MBAI escalates a silent hit outside the weapon's response range by calling `TargetTrackingExtension.OnHit`.
   - Silent Silencers wraps that same call and swallows it for silenced or knife hits from ≥ 2 m.
   - So with MBAI's free hits at 0, a silenced shot that wounds an enemy from 10-26 m+ away still does not alert it.
   - Close hits still start combat through MBAI's own path.
2. **MBAI may not hear suppressed shots at all (a probable bug).**
   - MBAI makes its suppressed-shot noise as a `SilencedGunshot` stimulus from V.
   - Silent Silencers drops exactly those stimuli in `ShouldStimBeProcessed`.
   - If Silent Silencers' wrap runs first, MBAI's suppressed-miss and shelter rules never fire. The wrap order cannot be
     read from files; a log can tell.
3. **Three mods write one detection multiplier.** MBAI, StealthRunner (x1.0 now, harmless) and They Will Remember all
   write `SetDetectionMultiplier` for V. MBAI caches what it wrote, so the three can overwrite each other. Nothing is
   broken today, but anything of ours **must not** use that lever. The planned W module already chose the `Visibility`
   stat instead (right).
4. **Fade vs threat memory vs camp sweep.**
   - After 5 s an enemy no longer knows where V is.
   - It keeps her as a threat for 30-60 s (Enhanced Detection Memory).
   - Meanwhile MBAI's camp may drop the fight into a sweep.
   - Our chase rules fire at about 1.7 s, *before* the sweep.

   The order "chase → lose → sweep" is what the player wants, but no log shows it happening today.
5. **Night vision is decided in three places.** Enemy Vision (22:00 / 05:00 switch), the bridge's floors (100° and
   MBAI's 136-152°), and the planned W. Until W exists, night barely matters: the floors sit above Enemy Vision's 85°.
6. **StealthRunner's vision options.** Its `enable_vision_options` would write `Senses.Peripheral*` with weaker values
   (136° / 20 m) and fight Enemy Vision and the bridge. It is **off**; it must stay off.
7. **Body handling is in three mods, chained, no clash.** MBAI (camp), They Will Remember (faction squad), StealthRunner
   (score only).
8. **StealthRunner's Silent Melee perk.** It also wraps `TargetTrackingExtension.OnHit` and skips it for every melee
   or monowire hit once V owns the perk, in or out of combat. A blade hit then never adds V as a threat by itself.
   - Our scorecard reads hits through another hook, so it is unaffected.
   - In stealth it means a wounded enemy does not learn where V is from the hit alone.
   - Worth knowing if V buys it. It is not active unless the perk is bought.

---

## 2. StealthRunner: what it offers and where we can connect

**Files:**

- `r6\scripts\StealthRunner\` (module `StealthRunner`, about 22,000 lines, mostly quest data and UI).
- CET `mods\StealthRunner\` (settings and the `Override`s of `StealthRunnerConfig`).
- `r6\tweaks\StealthRunner`, `archive\pc\mod\StealthRunner.archive`.
- `r6\input\StealthRunner.xml` (Input Loader, already installed).
- Settings: `mods\StealthRunner\settings.json` (v1.8.1).

**What it wraps (behaviour, not UI):**

| Wrap | Effect |
|---|---|
| `SenseComponent.RefreshCombatDetectionMultiplier` | x `detection_mult`, now 1.0, so no effect. |
| `DisposalDevice.OnDisposeBody` / `TakedownAndDispose`, `ScriptedPuppet.OnInteractionActivated` | A body-dump and a grapple noise. Ranges are 0, so off; MBAI owns these noises (it checks StealthRunner's ranges for exactly this). |
| `NPCPuppet.OnPlayerDetectionChangedEvent` | Ghost fails at meter ≥ 50. |
| `ReactionManagerComponent` body found | Fails Ultra Ghost. |
| `TargetShootComponent.ShouldBeHit` | Smart-gun jammer: enemy smart rounds miss V by chance. |
| `TargetTrackingExtension.OnHit` | Silent Melee perk (above). |
| `DamageSystem.ConvertDPSToHitDamage` | Silent melee damage, combat shield. |
| `LocomotionTakedownEvents` | Double takedown. |
| Replaces `ExplosiveTriggerDevice.ReactOnSurroundingArea` (mines) and `DisposalDevice.OnWorkspotFinished` | |
| `ReactionManagerComponent.ShouldStimBeProcessed` (silenced shots) | Compiled out because Silent Silencers is installed. |

How Much Better AI reacts to it: only two things. It leaves body-dump and grapple noise to StealthRunner when
StealthRunner's ranges are above 0 (they are 0, so MBAI makes them). It also leaves silenced shots to StealthRunner's
filter when Silent Silencers is absent (it is present, so this does not apply).

**Public and safe to call** (guard each with `@if(ModuleExists("StealthRunner"))` and a "not installed" twin returning
false / 0, the same as MBAI does; `import StealthRunner.*`). Calling another mod's public functions works on this
compiler; only wrapping its classes fails (AGENTS rules).

| Call | Gives |
|---|---|
| `npc.GetStealthRunnerStatus()` → `NPCPuppetStealthRunnerStatus` | Per enemy: `quest`, `touchedByPlayer`, `isVictim`, `bodyDisposed`, `bodyDropped`, `markedAsIncapacitated`, `markedAsDead`, `doubleTakedownKilled`, `spawnPosition`. |
| `status.quest` (`StealthRunnerQuest`) | The current job's record: `ghost`, `ultraGhost`, `pacifist`, `noTouch` (still intact?), `active`, `completed`, `failed`, `enemyCount`, `noGhost` (job has no ghost objective). |
| `player.GetPerkLevel(StealthRunnerPerk.X)` | Which stealth perks V bought (Pickpocket, SilentMelee, DoubleTakedown, Shield, CameraControl, SilentStep, ...). |
| `player.m_stealthRunnerPlayerStorage` | Whether StealthRunner is set up for this save (nil = not yet). |
| `StealthRunnerQuestEvent.RegisterPlayerNoticedEvent(quest, player)` | Fails Ghost for that job. Only for an enemy of ours that *really* noticed V by a route StealthRunner does not see. |
| `StealthRunnerConfig.*` | Its settings (Lua-overridden statics). |

**Integration points worth building** (all small, read-mostly):

- **S-R1 "Did they notice?" feed.**
  - StealthRunner counts "noticed" only from the detection meter, the trace upload, cameras and a found body.
  - It does **not** see our missing check-ins: a group alerted because a guard went silent is "noticed" in lore.
  - When `CheckIn.Raise` fires, call `RegisterPlayerNoticedEvent` for the downed guard's job. Its own comment already
    says this is what should happen.
  - Also when MBAI's camp turns a silent hit into a search (optional, see questions).
- **S-R2 Stealth score in our log and HUD.** One `stealth:` line per job (ghost / ultra ghost / no touch intact, why it
  broke). A small System Reaper readout ("GHOST ✓ / BODY FOUND") is possible; Limited HUD already listens to
  StealthRunner's objective event.
- **S-R3 Respect its job targets.** `status.isVictim` and targets flagged `targetIgnoreNoTouch` should not get our
  orders. Victims are hostages or civilians held by enemies; an order could walk them into V's line or out of a scripted
  scene. This is a one-line guard in `LFForeign`.
- **S-R4 Tuning hand-off.**
  - StealthRunner's `npc_yellow_detection_threshold` (50) decides when Ghost fails.
  - MBAI's sight response walks to V at 25 % and alerts at 50 %. These line up today; if the player raises
    StealthRunner's threshold, Ghost would survive an MBAI alert.
  - We should only *report* a mismatch in `bridge_report.txt`, not change StealthRunner's file.

Not worth doing: re-implementing its perks, wrapping its classes (fails on this compiler), turning on its
detection multiplier or vision options (they collide with MBAI, the bridge and Enemy Vision).

---

## 3. Proposals: new stealth capabilities

Every proposal follows the standing rules: its own switch and numbers under Settings → Mods → Enemy Tactics, in a new
subcategory **Stealth**. Orders go through `LFOrders.Busy`, have a time limit and a fallback, and are kept on a list.
No TweakDB writes inside `pcall`. Lua is handed no short-lived game objects. At most 12 parameters per call from Lua.
A boss with its own fight belongs to Boss Fights.

General rule for all enemy-side proposals: **MBAI owns searching.** We add squad behaviour *around* its single
investigator and its camp. We never send an enemy MBAI is driving (`MBAI_SearchBehavior.Protected` /
`MBAI_InvestigationBehavior.Valid`). When MBAI is absent, the same features fall back to the game's stimuli.

### Step 0 (do first) - stealth log (`StealthLog.reds`, log only)

- **Why:** nobody has seen any stealth module of ours work; check-ins have 0 lines. The project's habit (sight log
  before W) applies.
- **What the player would see:** nothing in game. The log gets:
  - `stealth:` lines: state changes Relaxed → Alerted → Combat for enemies within 60 m (who, why, distance, meter);
  - "found body by", "investigating noise kind N", "camp search started / points handed out / ended after N s";
  - "V lost → chase → sweep → relaxed" with timings;
  - StealthRunner's ghost state.

  Each fight's scorecard gets "how the fight started" (spotted / heard / body / check-in / hit).
- **How:**
  - Wraps that only observe: `NPCStatesComponent.ChangeHighLevelState` (or `OnHighLevelChanged`) and
    `ReactionManagerComponent.OnBodyInvestigated`.
  - Read MBAI's public state: `CampIsAlerted`, `HoldsAlert`.
  - A 1 s look out of combat (the check-in tick already runs).
  - `tactics_summary.py` gets a stealth section.
- **Risks:** only cost. Out of combat it reuses the check-in look (45 m); keep it under 0.3 ms.
- **Answers it gives:**
  - whether the two Silent Silencers faults are real;
  - how long V stays "lost";
  - whether Oda ever enters a search;
  - whether check-ins fire.
- **Switch:** *Stealth log* (on).

### Enemy side

**E1. Search parties - the squad searches together, not one at a time.**

- **What the player would see:** after V breaks contact (or a body / missing guard / loud noise), the group does not
  send one man while the rest idle:
  - one or two go to the last-known spot;
  - one **covers** them from 6-12 m back with a gun raised (overwatch);
  - the officer stays central;
  - corp / military / MaxTac squads move in pairs (two-man teams);
  - gangs stay looser.
- **How:**
  - MBAI's camp already hands out search points, one per 0.25 s.
  - We add the **cover man**: when MBAI sends an investigator or searcher, pick the nearest free squadmate and order an
    `AIMoveToCommand` to a point 6-12 m behind the searcher with a line to the search point, facing it.
  - Repeat while the searcher moves; let go when it arrives or after 20 s.
  - Faction rules come from `Doctrine.reds`: pairs for corp / military / police; for gangs, only when an officer lives.
- **Risks:**
  - Two systems moving one squad. Our order must not take MBAI's searchers, and MBAI may pick our cover man for the
    next point (MBAI's "busy" check should see our order; to be checked in the log).
  - Out-of-combat `AIMoveToCommand` has not been tested on this mod list.
  - The move-policy wrap already shapes gait; searchers should walk or jog, not sprint.
- **Menu:** *Search parties* on/off; cover distance 6-12 m; share of squad 50 %; pairs for (corp / military / police /
  gangs with officer).

**E2. Cut the exits.**

- **What the player would see:** when V is lost after being seen moving, one or two enemies do not search the spot.
  They run ahead to where she was heading (an exit, a corridor end, a stairwell) and **hold** it, crouched in cover if
  the game gives one, for 20-40 s.
- **How:**
  - Reuse Pursuit's cut-off machinery (`LFPursuit` lead point: V's last velocity x seconds, nearest nav point, clear
    path).
  - The order is "move there, then stay" (`AIMoveToCommand` + a short hold).
  - Give the threat at the exit spot (`TargetTrackingExtension.InjectThreat(pos, ttl)`) so the enemy looks out the way
    V would come.
  - Only for squads that saw V within the last 10 s; one exit per 4 searchers.
- **Risks:**
  - Covers cannot be listed from scripts (AGENTS: no cover-to-cover). The holder stands where the nav point is, maybe in
    the open; the cut-off log shows the same limit.
  - Doors cannot be locked from here (see section 4).
- **Menu:** *Cut the exits* on/off; lead 2-6 s; hold 30 s; max holders 2.

**E3. Missing check-ins v2.**

- **What the player would see:**
  - Unchanged first: a guard taken down quietly is missed after the time.
  - New: **who calls** matters. Only a living officer (or the squad's radio man) runs check-ins; kill the officer
    first and nobody notices the missing guards (lore: leaderless).
  - When the officer finds a guard missing he **radios** the group: it goes to the guard's post as a search party (E1).
    If a security system exists, the alarm goes up.
  - The on-screen warning becomes optional. Hardest setting: no warning; a "comms chatter" sound or subtitle instead.
- **How:**
  - `CheckIn.reds` already holds the group and the timer. The officer check comes from `Officers.reds`.
  - The alarm uses `ScriptedPuppet.TriggerSecuritySystemNotification(pos, V, ALARM, DeadBody)`; it gives the 60 s body
    search and the whole area.
  - Ghost fails through StealthRunner (S-R1).
  - Timer per faction: corp / military 90 s, gangs 180 s.
- **Risks:** a security ALARM can wake quest scripts, so it is limited to areas without a quest scene (StealthRunner's
  `IsSpecialCaseNPCTarget` / quest data is not needed for that; checking the NPC is not in a scene is). It needs play
  first: version 1 has never fired.
- **Menu:** existing *Missing check-ins* + officer-only, alarm on/off, timer per faction, warning (screen / sound / none).

**E4. Buddy investigation.**

- **What the player would see:** a noise near a squad gets one investigator (MBAI) **plus a second man** who follows
  at 5 m. If V takes the first, the second sees it and fights (WitnessedActs already makes that combat).
- **How:** same as E1's cover man, but for MBAI's noise investigator (`MBAI_InvestigationActor`). Only for kinds MBAI
  marks as dangerous (shots, knives, explosions, doors forced) and for footsteps of a running V; corp / military only.
- **Risks:** the same as E1; MBAI's investigator is chosen "nearest with a free slot", and our buddy must not steal
  that slot.
- **Menu:** *Buddy investigation* on/off; follow distance 5 m; kinds (danger only / all).

**E5. Hunters in camo (an ambush, not a walk).**

- **What the player would see:** during a search, an enemy with optical camo (MBAI capability, Enemies of NC
  loadouts) does not walk the search points. It goes invisible, moves to a spot near V's last position and **waits
  still**. V walking past it is ambushed. This is what Oda does, now for ordinary elites.
- **How:**
  - Pick the camo owners in the camp (`Ability.CanUseOpticalCamo` / the camo status effect).
  - `AIMoveToCommand` to a point 4-8 m off the last-known spot, out of V's line, then hold up to 30 s or until V comes
    within 6 m. Then release it (it fights by itself).
  - Camo is switched on by the game's own ticket (`Tickets.OpticalCamo_*`, max 1). We do not force it; we only choose
    *where* the owner stands.
- **Risks:** "stand still" can look like a bug. Camo tickets are 1 per squad. Needs the stealth log to show camo use
  out of combat at all.
- **Menu:** *Camo ambush* on/off; hold 30 s; trigger distance 6 m.

**E6. A recon sweep after contact.**

- **What the player would see:** when a camp is searching and has a netrunner, it **pings** the area every 20-30 s
  (Cyber Enemies' radar / AWACS are already on those people). A pinged V is spotted at once if within 20 m.
- **How:**
  - First find out from the log whether Cyber Enemies' radar does anything out of combat (Chrome.reds gives it; its
    effect is unmeasured).
  - If it does nothing, make our own ping: a short `RequestThreatBeliefAccuracyMinValue` on the searchers for V when
    she is within range of the netrunner and not cloaked. That gives "they know roughly where she is" for 2 s.
  - Lore: the netrunner's ping.
- **Risks:** too strong if not limited; V's own quickhack counters (V's cyberdeck, Preem Cyberdeck) should break it.
  Unknown whether a belief-accuracy floor out of combat starts combat.
- **Menu:** *Netrunner ping* on/off; interval 25 s; range 20 m; strength 0.5.

**E7. Sight by daylight, weather and light (W, already designed).**

W *is* the stealth module for sight. It is in the next-round plan with a design in the next-round doc. It replaces
Enemy Vision's 22:00 / 05:00 switch, uses the `Visibility` stat for speed (not the shared multiplier), and re-applies
presets on nearby enemies. Its three decisions are still open with the player (Enemy Vision off? the hours? the
night floors), and sight check 1 is answered (STALE: W must re-apply).

### V's side

**V1. Re-hiding works the way the 5 s fade promises.**

- **What the player would see:** break line of sight, move away, stay out of sight, and the squad loses her and
  drops into a search instead of chasing her to the end.
- **How:**
  - Check with the stealth log first. The parts are there: 5 s fade, chase at 66 %, MBAI's sweep.
  - If the chase never ends, the lever is the bridge's chase rules (chasers give up when they reach the last spot and
    see nothing) and MBAI's combat drop.
  - Nothing is made easier: enemies still chase hard; they just *stop knowing*.
- **Menu:** nothing new until the log speaks.

**V2. A thrown lure (sound bait).**

- **What the player would see:** V throws a pebble or casing (a key, or the existing throw with nothing in hand) to a
  point she aims at. The nearest enemy that can hear it walks over (MBAI's investigator); with E4 a buddy comes too.
- **How:**
  - `StimBroadcasterComponent.MBAI_BroadcastNoise` at the crosshair point (raycast), kind 12 (destruction), anonymous,
    radius 8 m.
  - Without MBAI: the game's `Distract` stimulus with `investigateData.investigationSpots = [point]`.
  - Key through Input Loader (already installed); cooldown 10 s.
- **Risks:** a new player action, which is not this project's usual work. It must cost something: a cooldown, and
  enemies get suspicious after two lures, so the camp searches *V's* side.
- **Menu:** *Lure* on/off; radius 8 m; cooldown 10 s.

**V3. Hiding in the dark - not possible as asked.** The game measures no light level (section 4). The closest real
lever is W: night, rain and fog lower sight for everyone.

**V4. Against Oda (Boss Fights tab, not Enemy Tactics).**

What the research shows about Oda and stealth:

- **Camo.** Oda has his own camo (`CloakedOda`). It breaks only on a mask explosion (`Oda.Revealed`, 5 s), weak-spot
  damage, or a hit while he heals. Candles light up when a cloaked Oda walks into their area: that is the game's own
  counter.
- **When he loses V.** His map turns investigations into `BossInvestigateCustomComposite`: he fires twice at the spot,
  waits 1 s, draws his SMG, looks around 2 s, then vanishes again. He switches to his "loop 0" when V is not visible and
  close.
- **What the 5 s fade does to him.** Many of his sprint, dash and leap attacks need **shared knowledge ≥ 50 %**
  (`MinAccuracySharedValue0dot5`). With a 5 s fade that is gone **about 2.5 s after V breaks line of sight**, and he
  falls back to roaming and patrolling his jump spots. That is exactly the re-hide window the player wanted.
  - His **threat** stays 60 s (Enhanced Detection Memory's boss value), so he does not give up the fight.
  - Squadmates who still see V can feed his knowledge back (shared accuracy).

Proposals (each a Boss Fights switch):

- **Oda listens.** MBAI's noises reach Oda's investigate (his map turns them into his custom search). The log shows
  whether MBAI's single-investigator rule picks a boss at all. If not, a direct `SendStimDirectly(V, SoundDistraction,
  oda, investigateData)` for V's loud acts (sprint, landing, reload) within 15 m.
- **Oda hunts, not roams.** While V is lost, he does not roam random jump spots. He goes to a jump spot near V's
  last-known spot and waits in camo (the same as E5, Oda's own records: `FindShootPosition` already wants 7.5-20 m from
  V with a line).
- **V's counter-play stays.** Breaking line of sight, candles, the mask, and a silenced or thrown hit while he is
  stunned all remain. Nothing makes Oda see V through walls.

---

## 4. What cannot be done from scripts

- **Light and darkness around V.** The game has no light-level measure; only a heavy Codeware lamp search, judged not
  worth it.
- **The search movement itself.** How an Alerted enemy walks, looks and turns lives in compiled behaviour trees. We can
  only choose *where* it goes (move orders, threats at a position, stimuli) and *how long* it stays Alerted.
- **The decay maths of knowledge.** Native. We can only set the preset numbers (the fade slider) and floors
  (`RequestThreatBeliefAccuracyMinValue`).
- **Listing covers or sending an enemy into a cover.** Same as in combat. A holder of an exit stands at a nav point.
- **Spawning reinforcements on an alarm.** The game's call only sets a flag; spawns are quest or native. Mods that spawn
  (Streets of Night City, Night City Nemesis) are not ours to drive.
- **Locking doors or switching off lights on alarm.** Not researched far enough to promise. Devices have actions, but
  driving a security system's doors from outside is untested.
- **Wrapping StealthRunner's or MBAI's own classes.** Calling their public functions works; wrapping fails on this
  compiler.
- **Enemies reading V's footprints or blood.** Nothing like that exists.

---

## 5. Questions for the player (decide before any building)

1. **Step 0 first?** May the stealth log go in on its own and be played a few times (sneaking, a takedown, a body
   left, a missed check-in, breaking contact, an Oda fight) before anything changes behaviour?
2. **The two Silent Silencers faults** (silenced hits from range never alert; MBAI may not hear suppressed shots). Fix
   them toward *harder* (MBAI's rules decide, Silent Silencers' 2 m rule gives way), or keep Silent Silencers' behaviour
   because you like it?
3. **StealthRunner scoring.** Should our check-ins (and E1-E6 alerts) fail StealthRunner's Ghost objective? It is
   honest; it will also fail more Ghost runs.
4. **Check-in warning.** Keep the on-screen "has not checked in" warning, make it a sound or subtitle only, or no
   warning at all?
5. **Check-ins by officers only?** Kill the officer first and nobody is missed: right for this world?
6. **Which enemy proposals, in what order?** E1 search parties, E2 cut the exits, E3 check-ins v2, E4 buddy
   investigation, E5 camo ambush, E6 netrunner ping, and E7 = W (needs your three earlier W answers: Enemy Vision off,
   the hours, the night floors).
7. **V's side:** do you want new tools for V (a thrown lure, V2), or should this round only make enemies smarter?
8. **Oda:** both proposals (he listens; he hunts near V's last spot in camo instead of roaming)? Then the other bosses
   (Smasher, Royce: Royce's senses never let detection drop)?
9. **Alarms:** may a missed check-in or found body raise the security system's ALARM (the whole area alerted, 60 s
   searches)? It is the game's own route, but it can touch quest areas; we would skip enemies in scenes.
10. **StealthRunner's vision options** stay off (they would weaken sight and fight Enemy Vision and the bridge).
    Agreed?
