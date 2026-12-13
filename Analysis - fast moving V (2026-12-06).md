# Enemies against a fast-relocating V - analysis (2026-12-06, read-only)

The player: "Mostly I move long distances between covers to hide myself, reposition ... how should enemies behave
against a rapidly moving object like myself." Goal: harder to catch, not tougher. Tune harder, never easier.
Plus the coordinator's addendum: "duel-pursue" (a Sandevistan enemy mirrors V's movement and carries the duel on,
the way Adam Smasher pursues; Smasher also jumps) - section 6.

Sources read: `tactics_log.txt` from 01:19 (two sessions, focus on the 01:56-02:01 fight), `tactics_summary.py
--since 01:56` and `--since 01:15`, `Breach.reds` (Defaults, Evaluate), `Duel.reds` (Start, Try, Fast, Dodge, Commit,
Strafe), `Blindside.reds`, `Playstyle.reds`, `Punish.reds`, `Discipline.reds`, `Strike.reds` (Blocked, Snap, GiveBack),
`SprintFx.reds` (State / Speed), Much Better AI `Footwork/NativeEngagement.reds` (UpdateContact, Select, CanPursue),
`Core/CombatContact.reds`, `Core/CombatRetention.reds`, `Capability/MeleeStyles.reds`, `Fireteam/Grenadier.reds`,
Immersive Shooting AI `accuracy.reds`, the game's `targetTrackingComponent.script`, `aiCommand.script`,
`aiForceShootCommand.script`, `aiActionHelper.script`, `adamsmasher_boss.tweak`, `off_mesh_tags.tweak`,
`meleeattackactions.tweak`, `movementactions.tweak`, `commonconditionchecks.tweak`, Combat Revolution's
`ChargeJump.yaml`, Enemies of NC `Modules/Base.lua`.

---------------------------------------------------------------------------------------------------------------------
## 1. What enemies do today while V relocates fast (evidence)

### 1a. The last fight, 01:56:58-02:01:17 (main profile, V died at 02:01:08)
Verified from the log (the coordinator's summary holds, with small corrections):
- One fight of 218 s (scorecard), up to 20 fighting, Tyger Claws mainly, Sixth Street and Arasaka joining (a faction
  fight around her: "near but not counted: 2-9 fighting someone else").
- Fighter-seconds counted once a second: in a duel 218 (7 %), **too far 2445 (79 %)** = beyond 25 m and no round at V
  in the last 3 s, no line 400 (13 %), cover 0. (Caveat: "too far" is decided before the orders check, so it also
  holds enemies fighting Sixth Street / Arasaka rather than V. It is still most of the squad.)
- Status lines: "2 see V" up to 01:58:55, then **"0 see V" in every line from 01:59:16 to the end** (the count is
  `SenseComponent.IsAgentVisible(player)`; Breach.reds line 1659).
- Posture: **cloaked 6 times** (01:57:05, 01:57:53, 01:58:31, 01:59:34, 02:00:40, 02:00:46), time slowed once
  (01:57:31), then **marksman from 01:59:16** - V on a sniper / precision rifle - flickering marksman <-> standard
  every 2-4 s at 02:00:22-02:00:32 (weapon swaps or the weapon lowered while she ran; the posture reads the weapon in
  hand, so it is not a stable "she is a sniper" signal while she moves).
- **14 of 31 duels ended "too far"**. Four at 01:57:37, 1.2-2.8 s after starting at 20-30 m, 6 s after "time slowed"
  (V's Sandevistan): the duel's `quit = 10` needs `d > 45 m` and 2 s without her aim; three of the four had *never*
  been aimed at (`duelAimSeen` 0), so the 2 s test was already true and the duel let go the moment the gap passed
  45 m. Three of those four had just started a **commit rush on her Sandevistan** (item 6) - a sprint to a point
  computed from where V stood at that moment (`Commit`, Duel.reds 1206-1211): they ran to where she *was*.
- Breaches: 5, four of them "V held one spot unseen: 4 of 10/17/18 released" (only 4 sent with 17-18 fighting - the
  `breachersBig` cap). Seconds without a breach: resting 76, **V keeps moving 75**, nobody to send 39, waiting for the
  grenade 31, cloaked / time slowed 26. (`V keeps moving` = V had moved > 6 m within the last 6 s, Breach.reds
  1559-1562 and 1802; it is counted only when the earlier reasons did not apply, so 75 s is a lower bound.)
- Enemy fire: rounds at V 48/min, 30 % on target, first round 3.1 s in. Earlier fights of the same evening: 98-417/min,
  44-67 % (the 01:25-01:29 fights were close-range and short). V's hits per enemy down 1.3, 19 put down - her
  relocating marksman style worked; she died to accumulated damage (863 % of her health).
- Grenades ordered 3, thrown 0 ("taken back" at 84 / 14 / 12 m). Hit and run "no spot" 27 vs 4 started; flank "no
  walkable side spot 6, no route 4"; behind V 4 started / 3 arrived.

### 1b. What each layer does with a relocating V (from the code)
- **The base game.** Each enemy keeps a `TrackedLocation` for V: `location`, `lastKnown`, `sharedLocation` (the
  squad's), `speed` (a velocity vector!), `accuracy`, `visible`. Combat AI moves to / searches the last known
  position; no combat action in vanilla reads the target's velocity except one melee condition (see 6a) - the
  velocity conditions (`AIVelocityDotCond`) are otherwise used by followers. Enhanced Detection Memory keeps V
  "known" 30 s after she is lost. **Unknown**: whether, during that hold, the tracked position follows her real
  position (a soft wallhack) or stays at the spot she vanished. This decides whether the base chase already goes to
  where she really is; it must be measured (section 5).
- **Much Better AI's footwork** (`NativeEngagement.reds`): its "contact" is V's live position while visible, else the
  squad-shared last known position (`MBAI_GetCombatContact`: `tracked.sharedLocation.position`). With no firing
  line it picks `FootworkPursue` / `FootworkContactApproach` toward that contact (`Select` 2909-2940); the contact
  is only replaced when it moves > 4 m. No lead, no heading, no landing guess - it walks to where she was last
  seen. Pursuit retries every 8 s per contact (`CanPursue`). Grenadier: one cue reads V's velocity - "retreat" (V
  moving away fast) for a grenade choice (`Grenadier.reds` 288). Marksmanship (which has a lateral-speed hit model)
  is OFF in this install.
- **Immersive Shooting AI** (main profile): hit chance x `1 - min(lateral speed, 6)/10*1.2 * (1 - tracking)`, +0.2
  more right after her dodge / dash (`accuracy.reds` 204-226). For a regular rifleman (tracking ~0.18) a V sprinting
  across its line at 6 m/s keeps ~41 % of its hit chance; an elite with Kerenzikov and an SMG ~80 %. So firing at the
  mover is already low-yield for most enemies - *where she lands* matters more than *shooting her on the way*.
- **Our duel**: a 0.1 s tick for enemies within 25 m / aimed at / firing. Everything in it is about her *aim*: dodges
  when aimed, strafe legs when idle, commit rush on her reload / heal / hack / Sandevistan. While V runs she is not
  aiming, so duellists mostly stand and fire (good) - until she is 45 m away or 8 s unseen; then the duel is dropped
  with nothing to hand over to. The commit rush uses V's position at the trigger (stale under her Sandevistan).
- **Breach**: needs V inside a 6 m circle for 6 s (`holdRadius` / `holdSeconds`) and most of the squad not seeing her.
  A V who keeps moving is never breached; she is breached the moment she settles (4 released). That is the right
  moment - but 6 s late, and the breachers run at her settled spot with a status effect, not toward her line of
  travel.
- **Behind V (Blindside)**: the spot is 6 m behind where her *camera* faces, fixed at the start. While she sprints her
  camera faces her travel, so "behind" = her wake; the run arrives where she was (3 of 4 arrived, effect unknown).
- **Flank / hit and run / out of her line**: all compute spots from her current position at the moment of decision;
  "no spot" dominates at range (27 vs 4).
- **Playstyle**: cloaked and time slowed both set `allow = false` - nobody is sent. Lore-right for the cloak (nobody
  rushes what they cannot see), but during her Sandevistan the squad freezes exactly while she relocates.
- **Our move orders** (`AIMoveToCommand`) stop an enemy's fire (seen 2026-12-05: 13 legs, 0 rounds). Any pursuit
  built from orders takes a gun off her for the leg.

### 1c. Where they go idle / lose her / give up - summary
1. Beyond 25 m and not firing: 79 % of fighter time - the squad holds position or walks to her old spot (MBAI).
2. The duel drops at 45 m within 1-3 s of her Sandevistan sprint, with no hand-over.
3. The commit rush on her Sandevistan sprints to her old spot.
4. No breach while she moves; the breach after she settles takes 6 s, 4 of 18.
5. Nobody is sent during her Sandevistan or camo; MBAI's chase is last-known-position only.
6. Nothing measures her relocations: there is **no position history of V** in the package (only `m_anchor`, reset on
   every 6 m move, and `SprintFx.Speed()` / `State()` used for screen effects). The log cannot say how far, how fast
   or how often she moved, nor how many rounds came at her on the way.

---------------------------------------------------------------------------------------------------------------------
## 2. How they SHOULD behave against a fast relocating target (tactics + lore)

Real small-unit practice against a target that bounds between covers (counter-sniper / urban drills; general
knowledge, not from a source in this project):
1. **The bound is the moment.** A target that sprints is not aiming. Enemies with a line fire while she is in the
   open (short bursts, leading her); enemies without a line *move* during her bound - she cannot shoot them then -
   and stop before she lands ("move when the sniper moves").
2. **Track and call out.** The one who sees her says where and which way ("moving left, toward the van"). Drilled
   units do this fast; street gangs slowly or not at all.
3. **Predict the landing, pre-aim the exits.** A runner heads for the next solid thing on her line. The squad
   watches that cover's sides (where she will peek) instead of the spot she left.
4. **Cut off, don't tail.** One or two fast members go for an angle on where she will be (her heading), not where she
   was. Tailing a faster target only drags the squad into her new kill zone.
5. **Hit her as she arrives.** Before she settles and re-scopes: a push or a grenade at the landing cover while she
   is still sorting herself out (our breach after a relocation, but in 2-3 s not 6).
6. **Don't over-commit.** Chasers stop at their weapon's range, never run past their band into her shotgun or blade,
   avoid where friends died, and fall back to holding if she turns and aims.
7. **Memory.** Last seen spot + heading + time: after 1-2 s of no contact the guess is "where she was going", not
   "where she was"; after ~3 s, a search of that area (base AI / MBAI take it from there).
8. **Roles.** Holders (rifles, LMGs, marksmen: keep lines on the landing), cutters (fast chrome, elites: an angle on
   her heading), chasers (melee, Sandevistan users: close in legs), movers-up (the rest: one bound while she runs).

Lore (as the faction notes in the plan's tuning section already sketch):
- **Arasaka / Militech / MaxTac / NCPD tactical**: comms implants - call-outs within ~0.3 s, holders keep lines, a
  cutter with Kerenzikov, few chasers. Disciplined: don't leave cover to tail her.
- **Tyger Claws**: Sandevistan + blades culture - more chasers, Sandevistan pursuit (section 6), committed cut-offs.
- **Maelstrom / Animals**: reckless tailing, little holding, charge jumps (Animals' strength chrome).
- **Sixth Street**: ex-military - holders + cut-offs, slower than corp comms.
- **Valentinos / Voodoo Boys / Mox**: Valentinos chase with handguns (bold); Voodoo Boys hold and hack (her position
  via the net: call-out without sight is lore-OK for netrunners only, still to be bounded).
- **Scavs / rookies / weak ganger tiers**: no call-outs, walk to her old spot (= today's base AI), lose her.
- By rank: elites and chrome near V's level (Kerenzikov / Sandevistan), regulars below, rookies well below - the
  same ladder the duel uses.

---------------------------------------------------------------------------------------------------------------------
## 3. What is buildable with our levers

### 3a. Inputs we have
- V's position every 0.1 s (`player.GetWorldPosition()` on the duel tick, `LFBreach.DuelTick`), her velocity
  (`player.GetVelocity()` - used by `SprintFx.reds`, ISAI, MBAI), sprint / double-sprint (`LFSprintFx.State()`: the
  PSM locomotion blackboard + `DoubleSprint` tag), a dash (`BaseStatusEffect.PlayerJustDashed` / `PlayerJustDodged`,
  read by ISAI), her Sandevistan (`IsTimeDilationActive(n"sandevistan")`), camo (`LFPlaystyle.Cloaked`), her camera
  (`LFDuel.Cam`), her shots (`lfVTriggerAt`, `lfVShotAt`).
- Who sees her: `IsAgentVisible` (squad check, once a second), `TargetTrackingExtension.GetTrackedLocation(npc, V)
  .visible` per enemy, `LFCe.LastShot(npc)` (fired at her = has a line).
- Raycasts (`SyncRaycastByCollisionGroup`, Static), nav (`FindPointInSphereForCharacter`,
  `CalculatePathForCharacter`), kill zones (`LFKillZone.Blocks`).
- Orders: `AIMoveToCommand` to a world point or **to an entity** (`AIPositionSpec.SetEntity`, follows her live - the
  brawler rush does this), `desiredDistanceFromTarget` (stops at a range), `facingTarget` (world point or entity).
- Knowledge: `TargetTrackingExtension.InjectThreat(npc, V)` (exact, used by the duel and Blindside), `InjectThreat(npc,
  V, accuracy, cooldown)` (partial - a lore-friendly "call-out"), `AddThreatOnPosition(pos, ttl)` (a positional
  threat; **effect in combat unknown** - it may make enemies look / shoot at a ghost, needs a test).
- Speed: one individual time-dilation slot per enemy (`LF_*` names, end with `LFStrike.GiveBack`).
- Per-enemy cooldowns: `GameObject.RemoveCooldown(npc, name)` / `AIActionHelper.StartCooldown(npc, name, s)` - can
  open or close a game action's cooldown for one enemy (used in 6a for charge jumps).

### 3b. Not possible (or not without a test)
Listing cover spots (so "the landing cover" is a raycast guess, below), climbing / vaulting on order, jumps on order
(6a), changing a dash's length per enemy, an enemy firing while on our move order, holding an enemy's fire, aiming
at a point on order (`AIAimAtTargetCommand` / `AIForceShootCommand` exist but target an `EntityReference` / `NodeRef` -
quest tools; untested from scripts; `AIRotateToCommand` takes a world point but is a move command, so it would also
stop fire - untested).

### 3c. The pieces (one new file `Pursuit.reds`, class `LFPursuit`; every `LFBreach` field declared in `Breach.reds`)

**P0 - V's track (log first, no behaviour).** On the duel tick (it already runs while `duelOn || rushOn`): push
V's position, time, flat speed, sprint state, Sandevistan, camo into a 30-slot ring (3 s). A *relocation* starts when
her flat speed > 3 m/s for 0.3 s (or a dash / Sandevistan with > 2 m in 0.3 s) and ends when < 1 m/s for 0.5 s. Per
relocation: distance, time, peak and mean speed, sprint / burst / dash / Sandevistan / camo during it, how many
fighters saw her during it (`IsAgentVisible` sampled at the end, or the duel's per-duellist line), enemy rounds and
hits at her during it (Score.reds already sees every round - add "while relocating"), and seconds until the first
enemy round after she stopped (re-acquisition). One `relocation:` event line per relocation >= 6 m, and a
`move tally` on the status line. Cost: one position read per 0.1 s, nothing per enemy. Also, for P4: every 5 s,
for up to 3 fighters that do not see her, log the gap between their `TrackedLocation` position and her real
position (does Enhanced Detection Memory track her live?).

**P1 - Pursuit hand-over instead of "too far" (no new orders).** In `LFDuel.Fast`, where `quit = 10` or `quit = 0`
would fire: if V is relocating or relocated in the last 2 s and this duellist saw / fired at her in the last 2 s,
keep it as a pursuer for up to `pursuitTime` (8 s) instead of dropping it (end reason "pursuit took it"). Also: the
duel's far limit is measured *against her predicted position*, so a 25 m Sandevistan dash does not end every duel at
once.

**P2 - Fire at the mover (no new orders, mostly removing ours).** While V relocates in the open (relocating, and the
enemy has a line - no raycast block or a round in the last 1 s):
- no duel hops / strafe legs / commit rushes for that enemy (they take its gun off her) - snap dodges on her shot stay;
- the first enemy to get a line after she breaks cover gets a short `LF_Snap` (x1.5 own time for 0.4 s) so its first
  round comes sooner - by rank: elite / chrome always, regular 50 %, rookie never; squad rest 1 s;
- counters: rounds during relocations, on target, snaps given.
Lore note: the lateral-speed penalty belongs to Immersive Shooting AI. Making elites lead better would mean editing
another author's file - not proposed; the snap above is our lever.

**P3 - Landing guess.** At each sample while relocating: from her chest height (+0.9 m, low cover) cast along her flat
velocity for `speed x 2.5 s` (cap 25 m). A Static hit = the probable landing cover; landing spot = hit point - 0.8 m
along her heading, nav-snapped (`FindPointInSphereForCharacter`, 1.5 m). No hit = landing = her position + velocity x
1.5 s, nav-snapped. Keep the last guess; when she stops, log the error (m) between the guess made 1 s before and
where she stopped - the quality figure for P4 / P5. Its two "exits": points 1.5-2.5 m to either side of the landing
spot, perpendicular to her heading, nav-snapped. Cost: one raycast + one nav query per 0.3 s while relocating.

**P4 - Call-outs (no orders).** When a fighter sees her moving (visible + relocating), its squad-mates within 40 m that
do not see her get `InjectThreat(npc, V, accuracy, cooldown)` with accuracy by faction doctrine: drilled 0.6 after
0.3 s, street 0.4 after 1.0 s, rookies-only squads none. At most once per 1.5 s per squad. This gives MBAI's footwork
and the base AI a *current* contact (MBAI follows `sharedLocation`), so their own pursue / approach goes to where she
is, not where she was. Bound: only from a real sighting this second - never while nobody sees her. Test first that a
partial-accuracy inject does not snap their aim through walls (if it does, drop to `accuracy 0.3` or skip).

**P5 - Cut-off (orders).** At most `cutOffMax` (1; drilled doctrine 2; leaderless 0) per relocation of >= 8 m:
candidates are fighters not on an order (`LFOrders.Busy`, share cap `LFOrders.Full`), not maimed, not a boss with its
own fight, gunmen (not snipers), ranked Sandevistan running > Kerenzikov > dash > elite > regular (no rookies),
within 30 m of the landing guess. Spot: 8-15 m from the landing spot (its weapon band, `LFDuel.BandLow/High`), 50-90
deg around the landing from her approach side (an angle on the cover's open side), nav-reachable, path <= 1.5x
straight and <= 20 m, not through a kill zone, and a line from the spot to an exit (raycast). Order: sprint
(`AIMoveToCommand`, `useStart/useStop = false`), burst by chrome as the duel does, time limit `route / 6 + 1 s`; at the
end (or when she stops and is aimed at it / it gets a line) it is released, `InjectThreat(npc, V)` only if it now
sees her, and it joins the duel (`LFDuel.Start` reason "pursuit"). Counters: sent / arrived / had a line on her
within 2 s of her landing / killed on the way.

**P6 - Move up while she runs (orders, short).** Enemies beyond 25 m without a line, not holders (not snipers / LMG /
marksmen), up to 3 per relocation: one bound of 6-10 m toward the landing guess, to a nav point that keeps a wall
between them and her current position if one exists within 3 m of the line (else plain); cancelled the moment she
stops (speed < 1 m/s) or her camera turns within 20 deg of it. Purpose bound: only while she is relocating AND
someone saw her in the last 1.5 s. Counter: bounds / cancelled by her stop / ended in the open under her aim.

**P7 - Arrival push (changes the breach, harder).** After a relocation of >= 8 m, the breach's hold time for that
new anchor is `holdSeconds x 0.4` (6 s -> 2.4 s) for drilled / aggressive squads, x0.6 for street, x1.0 for
cautious; and the breachers' push marker is applied as today. Breachers ignore "V keeps moving" while she is in a
relocation only for the *grenade order*: a flash / frag to the landing guess (the grenade module's order with the
landing point) - if `AIThrowGrenadeForcedCommand` accepts a position (to check; today it targets V).

**P8 - Tail (Sandevistan / Kerenzikov pursuers - the duel-pursue, section 6).**

**Roles in one place.** `LFPursuit.Try` once a second (after `LFDuel.Try`), over `sys.alive` (no new character
search): holders = everyone not picked (left to the base AI + call-outs), cutters (P5), movers-up (P6), tails (P8),
melee -> the brawler rush. Share cap: all our pursuit orders count in `LFOrders.Count` (40 %).

**Cost.** The squad check is 1.5 ms average / 3.2 ms worst with 17 fighting; nothing here goes into its loop. P0-P4
cost a few vector reads per 0.1 s and one raycast + nav query per 0.3 s while she relocates. P5-P8: at most 3 nav
point + 2 path queries per second while she relocates (paths are the expensive part; cap them and measure with
`Cost.reds`' clock - add a "pursuit" figure to the cost line).

**Switches and numbers** (Enemy Tactics -> new section "Pursuit", <= 12 values per Configure call, CET 60-upvalue
rule: own menu function): Pursuit on; fire at the mover on; call-outs on + delay by doctrine; cut-off on + count +
range band; move up on + count + bound length; arrival push multiplier; tail on (+ section 6 numbers); log on.

---------------------------------------------------------------------------------------------------------------------
## 4. Order of work and relation to the plan

Proposed (each step its own switch, played before the next):
1. **P0 now, with whatever ships next (5 + 7 or earlier)** - log only: relocations, speeds, rounds during, landing
   error, tracked-vs-real gap. Nothing else can be tuned without V's real numbers (item 10 already asks for this).
2. **10a = P1 + P2 + P4** - hand-over instead of "too far", fire at the mover, call-outs. No new move orders; cheap;
   directly attacks the 79 % "too far" and the four simultaneous drops. Also fix the commit rush on her Sandevistan:
   aim it at the landing guess (P3) or skip it when she moves away > 4 m/s.
3. **10b = P3 + P5 + P8** - landing guess, cut-off, Sandevistan tail (section 6). These are the "harder to catch"
   core for her style.
4. **10c = P6 + P7** - move up during her bound, arrival push. These change squad shape most; do them after 10b shows
   cut-offs arriving.
5. Then items 5 (break line of sight / re-enter) and 7 (heal out of sight). Item 5's spot search (a wall between,
   re-entry 60-120 deg) is the same machinery as the cut-off spot; build it once (a shared `LFSpots` helper). Item 7
   is unrelated to her mobility. **Suggestion for the player:** given how they play, 10a/10b before 5 + 7 (the plan
   has 5 + 7 first, then 10). Item 8 (melee back-off) after.
6. Item 4 (hold an angle - skipped by the player) reappears here as the *holder* role on the landing exits. Without a
   point-aim command it can only be "stand where there is a line on the exit" - ask the player before building.

What the next session's log should measure first (all P0):
- per relocation: distance, seconds, peak / mean speed (sim time), sprint / burst / dash / Sandevistan / camo share;
- relocations per minute in a fight, and % of fight time she is relocating;
- enemy rounds and hits during relocations vs while she is still; seconds to the first round after she stops;
- how many fighters saw her during each relocation;
- the landing-guess error (once P3 logs, even before it is used);
- the tracked-position vs real-position gap for fighters that do not see her (Enhanced Detection Memory);
- per duel that ends "too far": her speed at the end and whether she was in a relocation (P1's case).

Unproven / guesses: V's speeds (sprint, burst, dash, Sandevistan) are unknown here - measure; whether sim time slows
during her Sandevistan (then her speeds per sim-second look inflated - log both sim and real time if possible);
whether partial-accuracy `InjectThreat` behaves as a call-out; whether `AddThreatOnPosition` does anything useful in
combat; whether the raycast landing guess is good in the city (low cover, cars); the ISAI figures above are computed
from its code, not seen in play.

---------------------------------------------------------------------------------------------------------------------
## 5. (kept short) What "too far" really is
`lfDuelOut[0]` is counted in `LFDuel.Try` for any alive fighter > 25 m that has not fired at her in 3 s, before
the busy / foreign checks - so the 79 % includes faction-war enemies busy with Sixth Street / Arasaka. A split
("too far, fighting V" / "too far, fighting someone else") would make the number honest. Small log change.

---------------------------------------------------------------------------------------------------------------------
## 6. Duel-pursue (the player's idea: a Sandevistan enemy mirrors V and carries the duel on, like Adam Smasher)

### 6a. How Smasher pursues and jumps (game data)
File: `tools\redmod\tweaks\base\gameplay\static_data\database\ai\actions\packages\factions\boss\adamsmasher_boss.tweak`
(15,276 lines, package `AdamSmasherBoss`).
- **Pursuit = a sprint at the live target with a time-dilation sub-action, not mirroring.**
  `SprintToTargetJumpSandevistan` (line 3960): move policy `target = CombatTarget`, `movementType = Sprint`,
  `dontUseStart/Stop = true`, tolerance 0.5 m; status effect `BaseStatusEffect.Sandevistan`; loop sub-action
  `AISubActionApplyTimeDilation multiplier 2, overrideMultiplerWhenPlayerInTimeDilation 1` (x2 own time, x1 when V's
  Sandevistan is on - the game evens it). It starts when V is > 5 m away by 0.5 s prediction (`TargetAbove5mPrediction`)
  or > 1.4 m above him, and ends within 2 m, or within 10 m on a straight clear path. `SprintToTargetInLos` /
  `SprintToTargetGapCloser` are the same without the dilation. Long range: `SprintToTargetTeleportIn/Loop/Out` - a
  `DashForwardLong` animation with Sandevistan FX and slide data (a blink in, not navigation) when V is > 12 m.
- **His jumps are two different things:**
  1. Traversal: his sprint paths may use navmesh off-mesh links tagged `SmasherJump`
     (`Condition.CalculatePathToTargetSmasherJump`; tag in `ai\off_mesh_link_tags\off_mesh_tags.tweak`:
     prerequisites `HasChargeJump > 0` **and rarity Boss**, not Wounded, not in Shoot state). These links are placed in
     the level data (his arena); an ordinary enemy cannot use them (rarity Boss), and there are no such links in the
     open city as far as anything here shows (unverified).
  2. The leap attack `JumpAttack` (line 11466): `animFeature = "JumpAttack"` - **his rig's animation** - with
     `JumpAttackSlideData` (slide to the combat target up to 20 m at 10 m/s, offset 1 m), collider off, landing
     explosion `NPCAttacks.SmasherhMeleeExplosion`, 7-20 m with a straight path, cooldown 20 s (15 s at start). It is
     animation-driven and tied to his rig: putting it in an ordinary humanoid's action map would most likely fail
     silently (the same conclusion the plan reached for Oda's records).
- **The generic humanoid leap that does exist: the melee charge jump** (`meleeattackactions.tweak`
  `MeleeChargeJump01/02Definition`, animations `SingleMeleeAttackChargeJump01/02` per melee weapon wrapper).
  Vanilla condition `Condition.MeleeChargeJumpCondition`: path to V, `Ability.HasChargeJump`, **strong melee
  archetype**, V >= 7 m away (0.5 s prediction), within 45 deg of its facing, it within 90 deg of V's view, and
  **V not heading toward it** (`NotTargetHeadingToOwnerDotProduct` - velocity dot over 1 s; one of the very few
  vanilla combat conditions that read V's velocity: the leap is *meant* for a V moving away / across). Cooldown
  `ChargeAttack` 6 s. Its approach `MeleeMoveToChargeJumpAttackRange` requires **`Condition.NotAIMoveCommand`** and
  ends on `Condition.AIMoveCommand`.
  - **Combat Revolution** (main profile, `r6\tweaks\Combat\EnemyAbility\ChargeJump\ChargeJump.yaml`): drops the
    strong-melee, 45 deg and view requirements, V > 5 m (approach > 8 m) - any melee enemy with `HasChargeJump`
    leaps at a V moving away. Still `NotAIMoveCommand`.
  - **Enemies of NC** (`Modules\Base.lua` 575-677): gives `Ability.HasChargeJump` to most T2 / T3 archetypes
    (melee, ranged, snipers, techies, androids). Lines 1912-1970: a ranged "Smasher-style" charge jump for
    **HMG / LMG holders only**, 7-20 m, straight path, V not heading toward it, health > 30 %, cooldown
    `AnimalsBoss.MeleeJumpCooldown` 12.5 s, knockdown stomp on landing; its own comment says the jump animation
    must exist for the weapon - may not play for most guns (unverified).
  - **Much Better AI's charge jump capability** (`Capability\MeleeStyles.reds` `ChargeJumpOpening`): it only
    *broadens / routes* the game's melee charge jump (Scavengers within 14 m with sight; others through its melee
    style routing), and still asks the native `MeleeChargeJump01Condition`, the `ChargeAttack` cooldown and the
    squad's melee ticket. It is not a gun-holder leap.
- **Can our scripts make it fire more during a pursuit?** Not directly - there is no command that plays an action.
  Two levers exist: (1) **do not hold a move order** on a melee enemy with `HasChargeJump` when it is 7-20 m (CR:
  5-20 m) from a V who is moving away - the game's leap cannot start under our order; (2)
  `GameObject.RemoveCooldown(npc, n"ChargeAttack")` per enemy at the start of a pursuit (the name may be shared with
  other charge attacks - check). **Finding:** the brawler rush (`Rush.reds`) holds an `AIMoveToCommand` on brawlers
  from 30 m down to 2.5 m - exactly the band where CR's leap would fire - so today our rush blocks their charge
  jumps. Logging it is cheap: a leap starts the `ChargeAttack` cooldown, so `GameObject.IsCooldownActive(npc,
  n"ChargeAttack")` turning on = a leap (count it per brawler, in the rush and outside it).

### 6b. "Mirror V's movement" - buildable?
Yes, as Smasher does it - **home on her live, at x speed, with stop-and-fire windows** - rather than literally copying
her displacement (copying her path drags it through her line of fire and cover; leading her is better).
- Who: a duellist (or cutter) with **`HasSandevistan`** - Sandevistan running (`LFStrike.SandyOn`) or Combat Evolved's
  (`LFCe.Sandy`) first; owners not running it get the commit rush's precedent (x `duelSandySpeed` with the FX). Shorter
  versions: **Kerenzikov** - legs of 0.7 s at x1.6; **dash users** (`CanDash`) - plain sprint legs; melee with
  `HasChargeJump` - leave the gap open for the leap (6a). Elites / officers first; regulars with a chance; rookies
  never. Not: bosses with their own fight (`LFBossRule.OwnFight` - Smasher and Oda keep theirs), another mod's
  squads (`LFForeign`), the maimed, snipers.
- Trigger: in the duel, V relocating (P0) and moving away from it (distance growing > 2 m/s over 0.5 s), or the
  duel's "too far" / "lost" about to fire while she was seen in the last 1.5 s.
- The leg: `AIMoveToCommand` with `movementTarget` = **her lead point** = her position + her velocity x `lead`
  (0.4-0.6 s), nav-snapped; or `SetEntity(V)` (follows her live, as the rush does) while she is visible.
  `desiredDistanceFromTarget` = its weapon band's high end (SMG 7 m, rifle / pistol 12 m), `useStart / useStop =
  false`, sprint. Re-issue the target every 0.3 s while the leg runs (only if the lead point moved > 2 m - each
  `SendCommand` restarts the path request).
- Speed: `LF_Duel` slot at x3 (`duelSandySpeed`), x2 while V's own Sandevistan runs (the game's own vs-Sandevistan
  rule and the code's existing `IsTimeDilationActive ? 2.0` branch), Kerenzikov x1.6, dash x1.0-1.3 by rank.
- Fire windows (an enemy on our order does not shoot): legs of at most 0.8 s real time (x3 own time ~ 12-15 m if an
  enemy sprints ~5-6 m/s - unmeasured), then the order is dropped for 0.6-1.0 s (its own fire, `LF_Snap` for the
  first round). Leg -> window -> leg, at most 4 legs (Sandevistan) / 2 (Kerenzikov, dash) per pursuit, then the
  normal duel or the base AI.
- Stop: V cloaked (no sight) -> one last leg to her last seen spot + heading x 0.5 s, then stop; out of its sight >
  1.5 s (no call-out) -> same; > 45 m from her and not closing; path > 1.6x straight; kill zone on the way
  (`LFKillZone.Blocks`); its health < 40 % or nerve < 0.35; she turns and aims at it (the duel's dodge takes over);
  it reaches its band with a line (fire window becomes the duel again); 8 s total.
- Purpose bound ("no purposeless orders while V is unseen"): every leg needs a sighting (its own, a round at her, or
  a call-out) within the last 1.5 s; at most one leg after the last sighting, aimed at last-seen + heading x min(t, 1 s)
  x her speed. Never a leg on her real position while nobody sees her.
- Numbers to start with (tune harder later from P0's measurements): trigger at her speed > 4 m/s away; lead 0.5 s;
  leg 0.8 s; window 0.8 s (elite 0.6); max 2 pursuers per squad (1 Sandevistan + 1 Kerenzikov / dash); per-enemy
  rest 6 s; counters: pursuits started, legs, rounds in windows, hits, ended by (cloak, lost, far, kill zone, hurt,
  her aim, reached), and her distance gained vs its distance gained per pursuit.

### 6c. Risks
- **One time-dilation slot**: use `LF_Duel` (the duel's own name), skip when `LF_Rush`, `LF_Blindside`, `LF_Strike`
  hold it or Combat Evolved's Sandevistan does (`LFCe.Sandy` - it is fast already); end every leg with
  `LFStrike.GiveBack(npc)` (never a bare unset - the enemy's Sandevistan speed would stay x1).
- **Boss rule**: through `LFOrders.Busy` (duel eligibility already excludes `OwnFight`); Smasher-class bosses stay
  in Boss Fights' domain.
- **Fairness / feel**: a x3 enemy pursuing a running V is strong; with her Sandevistan the game itself evens to x2 /
  x1 - follow that. Cap at 2 pursuers so the squad does not become a swarm of tails (lore: "not everyone chases").
- **Charge jumps**: our legs block the game's / CR's leap; for melee pursuers prefer the gap (no order) at 7-20 m.
- **Cost**: per pursuer a lead point (vector math + one nav snap) per 0.3 s and one `SendCommand` per re-issue; with 2
  pursuers well under 0.1 ms per tick. Paths are computed by the move order itself, not by us.
- **Unproven**: whether re-issuing a move order every 0.3 s makes the enemy stutter (start / stop blends are off, so
  probably not, but the strafe-leg history says test it); real speeds.

### 6d. Where it fits (see also section 7 for heights)
It is the **P8 "tail" role of item 10** - build it in 10b with the cut-off (they share the landing / lead point), after
P0 has measured her speeds. The charge-jump log (6a) can go into P0 at no risk; the "leave the gap for the leap" rule
for the brawler rush is a separate small change worth testing on its own.

---------------------------------------------------------------------------------------------------------------------
## 7. Plan item 11 (research only): can enemies follow V onto roofs / other heights?

Legend: **[code]** = read in the game's scripts or data / the mods' files; **[guess]** = not proven.

### 7a. How height changes work for NPCs
- **[code]** NPC movement is navmesh-only. Height changes happen through **off-mesh links** placed in the level data,
  each with a tag; `ai\off_mesh_link_tags\off_mesh_tags.tweak` lists 21 tags and who may use them (prerequisites):
  `Jump`, `Ladder`, `ChargeJump`, `ThrusterJump` (any Human / Android, not "Massive", not Wounded),
  `InCombatAction` (humans in combat, not with LMG / HMG, and only when V is farther than 12 m or it holds a melee
  weapon), `Armed`, `SearchExloration` / `OutOfCombatAction` (not in combat), `OdaJump` / `SmasherJump` (rarity Boss +
  `HasChargeJump`), follower / child / android / LMG / crowd "not allowed" tags, drone, Cerberus. The movement
  component knows the kinds: `worldOffMeshConnectionType` Door / Ladder / Floor / Jump / Elevator and
  `moveExplorationType` Ladder / Jump / Climb / Vault / ChargedJump / ThrusterJump (`movePoliciesComponent.script`).
- **[code]** `AIMoveToCommand` has no tag field (`aiCommand.script`: target, facing, movement type,
  `ignoreNavigation`, start / stop, distance). The path query (`AINavigationSystemQuery`) has `allowedTags` /
  `blockedTags`; boss actions pass their special tags (Smasher, Oda, Ribakov in Phantom Liberty).
  **[guess]** a plain move order uses every link whose tag prerequisites the enemy meets (that is what the
  prerequisite lists are for) - so an ordinary human in combat *can* take ordinary Jump / Ladder / InCombatAction
  links on our order, if such a link connects to where we send it.
- **[guess]** Where links exist: placed by level designers in combat spaces (arena ledges, ladders, drops, vaults);
  the world sectors are packed in the archives and were not inspected here. Most of the city's roofs V reaches by
  double jump / Chrome Stride most likely have **no navmesh at all** - then no path and no point exist up there.

### 7b. Do any leaps change height?
- **[code]** Vanilla / Combat Revolution melee charge jump: needs `Condition.CalculatePathToTarget` (a navmesh path to
  V) and its slide `MeleeAttackChargeJumpSlideData` is 10 m toward the target, 1.5 m short. Enemies of NC's ranged
  (HMG / LMG) charge jump needs `CalculatePathStraightToTarget`. Smasher's `JumpAttack` needs a straight path (7-20 m)
  and slides up to 20 m. All of them require V to be on reachable navmesh first.
- **[code]** Smasher's real height change is **his pursuit sprint over `SmasherJump` links**
  (`SprintToTargetJumpSandevistan` starts when V is > 1.4 m above him *and* a path with SmasherJump links exists).
  Those links are boss-only by prerequisite and exist where his fight was designed.
- **[guess]** The slides are planar position slides; nothing in the data marks them as climbing. No leap here takes
  an enemy onto a surface that has no navmesh path.
- **[code]** Every spot search of ours refuses height changes on purpose: duel hops / commit rush / behind V / hit and
  run reject points more than 1.0-1.5 m above or below (`HopPoint`, `Commit`, `LFBlind.Spot`). Much Better AI's
  footwork does the same in its local searches (`NativeEngagement.reds` 941, 1941, 2045).

### 7c. What can be measured and built
- **Probe (log only, cheap) [buildable]:** when V stands > 2 m above the nearest fighter for 1 s: is there navmesh under
  her (`FindPointInSphereForCharacter(vPos, 1.0, npc)` OK and within 0.5 m of her Z)? Is there a path from the nearest
  2 fighters (`CalculatePathForCharacter`, length vs straight)? Log `height: V +N m, navmesh under her yes / no,
  path from nearest yes / no (L m)`. This answers "are roofs reachable here" per place, from play, at almost no cost.
- **If a path exists [buildable]:** fast ones (Sandevistan / Kerenzikov / dash, not LMG / HMG - the
  `InCombatAction` tag forbids them) take it as a pursuit leg (section 6) with a time limit of path / 5 m/s + 2 s; the
  path's extra length decides who (shortest route, at most 1-2).
- **If not - the honest fallback [buildable, no climbing]:** (1) holders: fighters with a line up to her (raycast from
  their chest to hers) keep firing; others move to a nav point 10-25 m from the building's foot where the raycast
  to her position or to the roof edge she would peek from is clear (a wider angle sees more of a roof); (2) hold the
  ways down: the nav points nearest under her (`FindPointInSphereForCharacter` around her XY at ground level), i.e.
  where she must come down - one or two enemies there at their weapon range, facing the drop, no push; (3) grenades /
  thrown items at her edge (the grenade module's order; arcs can reach roofs - whether the AI's throw check accepts a
  target above it is untested); (4) call-outs so the base AI keeps her position. No enemy is sent "up" without a path.
- **Not possible:** climbing or vaulting on order, jumping to a surface without navmesh, adding links at runtime,
  giving ordinary enemies Smasher's / Oda's boss-only links (a TweakXL edit of the tag's prerequisites could lift the
  Boss rule, but the links only exist in those boss arenas - **[guess]**, and it would also change those fights).

### 7d. Fit
The probe goes into P0 (log first). The fallback roles are the same holder / cut-off machinery as item 10; nothing
for heights should be built before the probe says how often V is up somewhere enemies cannot path to.
