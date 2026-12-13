// Enemy tactics, core: the breach (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: enemies came for V's cover one after another through the same gap. Nothing in the installed mods makes
// several enemies go in at the same moment.
// What: once a second while V is in a fight this looks at the enemies fighting her. A breach starts when
//   - V has stayed on one spot (holdRadius) for holdSeconds and most of them have not seen her for
//     unseenSeconds - she is holding a corner - or
//   - V has just been blinded (a flash grenade, an optics hack): the moment to come in.
// It then marks a few of them at once (Sandevistan users first, then the nearest; no netrunners, marksmen,
// bosses or anyone running away; officers last) with BaseStatusEffect.LF_BreachPush
// (r6\tweaks\LocalFixes\breach.yaml) for a few seconds. While marked they can sprint and count as reckless: Much
// Better AI stops sending them to cover, and they take the instant push Enemies of NC gives reckless enemies as
// soon as V is out of their sight - together, each from where it stands. Then the breach rests for a cooldown.
// This does not make anyone throw a grenade: Much Better AI's Fireteam throws flashes and smoke on its own
// cues, and a flash that blinds V starts a breach here.
//
// Modules that sit on this (one file each, each with its own switch):
//   Officers.reds   an officer alive makes the squad breach sooner and with one more; an officer down stalls it
//   Doctrine.reds   each faction breaches its own way
//   Punish.reds     V reloads, heals or uploads a quickhack: the nearest bold enemies rush
//   KillZone.reds   where two of them just died the squad stops pushing through
//   Resolve.reds    V badly hurt: everyone commits; squad nearly wiped: the last ones hold
//   Playstyle.reds  the squad reads how V fights (marksman, close-quarters, netrunner, cloaked, time slowed)
//   GaitMix.reds    walk / run / sprint;  Temperament.reds  faction temperaments
// Settings: the CET mod EnemyTactics (Settings -> Mods -> NGO - Enemy Tactics) calls the Configure... methods below
// every couple of seconds; without it the values of Defaults() apply. Everything that happens is counted in
// Events() / LastEvent(), which EnemyTactics writes to EnemyTactics\tactics_log.txt.

public abstract class LFBreachRules {
    // true = this file is compiled and loaded (read by MBAIBridge\init.lua for its report)
    public static func Hooked() -> Bool {
        return true;
    }
}

public class LFBreachTick extends DelayCallback {
    public let sys: wref<LFBreach>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.Tick(this.gen);
        }
    }
}

public class LFBreach extends ScriptableSystem {
    // ------------------------------------------------------------------ settings (see Defaults)
    private let m_ready: Bool;
    public let breachOn: Bool;
    public let minFighters: Int32;      // no breach by a squad smaller than this
    public let holdRadius: Float;       // V counts as holding a spot while she stays within this many metres of it ...
    public let holdSeconds: Float;      // ... for this long ...
    public let unseenSeconds: Float;    // ... and at most unseenShare of the squad has seen her for this long
    public let unseenShare: Float;      // 0.5 = half the squad may have her in sight
    public let cooldown: Float;         // seconds between two breaches
    public let breachers: Int32;        // how many go in together
    public let breachersBig: Int32;     // ... from a squad of six or more
    public let minPush: Float;          // who can be sent: not the ones already on top of V ...
    public let maxPush: Float;          // ... nor the ones too far to arrive
    public let gaitOn: Bool;
    public let gaitNear: Float;
    public let gaitWalk: Float;         // x the share that walks
    public let gaitSprint: Float;       // x the share that sprints
    public let gaitBlindSprint: Float;  // share of MBAI's moves without a line of fire that sprint (GaitMix.reds)
    public let gaitRingRun: Float;      // share of the squad's ring moves around V that run instead of walk
    public let factionOn: Bool;         // faction temperaments (Temperament.reds)
    public let officersOn: Bool;
    public let officerCooldown: Float;  // x cooldown and hold time while an officer is alive
    public let officerExtra: Int32;     // + breachers while an officer is alive
    public let officerShock: Float;     // seconds without any breach after the officer goes down
    public let leaderless: Float;       // seconds the squad stays slower after that
    public let leaderlessCooldown: Float; // x cooldown during those
    public let officersBack: Bool;      // officers are the last to be sent in
    public let elitesLead: Bool;        // elites count as officers too
    public let doctrineOn: Bool;
    public let punishOn: Bool;
    public let punishReload: Bool;
    public let punishHeal: Bool;
    public let punishHack: Bool;
    public let punishPushers: Int32;
    public let punishRange: Float;
    public let punishSeconds: Float;
    public let punishCooldown: Float;
    public let zoneOn: Bool;
    public let zoneDeaths: Int32;       // this many go down ...
    public let zoneRadius: Float;       // ... within this many metres of each other ...
    public let zoneWindow: Float;       // ... in this many seconds: the approach is closed ...
    public let zoneLock: Float;         // ... for this long
    public let commitOn: Bool;
    public let commitHealth: Float;     // V's health (%) at or under which everyone commits
    public let commitCooldown: Float;
    public let fallbackOn: Bool;
    public let fallbackLeft: Int32;     // this many left ...
    public let fallbackFrom: Int32;     // ... of a squad that was at least this big: they hold
    public let styleOn: Bool;
    public let styleSniper: Bool;
    public let styleClose: Bool;
    public let styleHacker: Bool;
    public let styleCloak: Bool;
    public let styleSlow: Bool;
    public let woundedOn: Bool;         // the maimed and their rescuers are left out (Wounded.reds)
    public let scanRadius: Float;       // how far the last look reached (m)
    public let reloadOn: Bool;          // reload discipline (Reload.reds)
    public let reloadBelow: Float;      // a magazine this full or emptier may be topped up out of V's sight (0..1)
    public let reloadRest: Float;       // seconds between two top-ups in one squad
    public let grenadeOn: Bool;         // a breach is led by a grenade (Grenade.reds)
    public let grenadeWait: Float;      // seconds the breach waits for the throw
    public let grenadeRest: Float;      // seconds before another breach may be led by one
    public let checkOn: Bool;           // missing check-ins (CheckIn.reds)
    public let checkSeconds: Float;     // a guard down this long is missed
    public let checkWarn: Bool;         // V is told on screen
    public let checkWarnAt: Float;      // ... this many seconds before
    public let checkRest: Float;        // seconds before another missed check-in can raise the alarm
    public let flankOn: Bool;           // different doors (Flank.reds)
    public let flankRadius: Float;      // how far from V the spot to come in from lies (m)
    public let flankAngle: Float;       // how far round from the first breacher's line (degrees)
    public let flankSeconds: Float;     // at the latest after this long they go in from wherever they are
    public let flankMaxPath: Float;     // no way round longer than this (m)
    public let meleeOn: Bool;           // melee enemies sprint to close (Melee.reds)
    public let meleeFrom: Float;        // ... while farther from V than this (m)
    public let evadeHop: Bool;          // the enemy under V's crosshair sidesteps (Evade.reds)
    public let evadeRest: Float;        // seconds before the same enemy sidesteps again
    public let evadeBend: Bool;         // approaches from a distance curve instead of running the straight line
    public let evadeAim: Bool;          // ... also enemies standing or strafing under the crosshair (not only runners)
    public let evadeGap: Float;         // seconds between two enemies' sidesteps
    public let evadeReact: Float;       // the crosshair must rest on a standing enemy this long before it moves
    public let hopScale: Float;         // x Much Better AI's hop timing (MbaiBridge.reds); 1 = its own
    public let strafeScale: Float;      // x Much Better AI's strafe timing
    public let avoidSandy: Bool;        // Sandevistan users avoid bullets in place too (SandyAvoid.reds)
    public let blindOn: Bool;           // behind V while she is not looking (Blindside.reds)
    public let blindRest: Float;        // seconds before the same enemy tries again
    public let blindGap: Float;         // seconds between two runs of the squad
    public let blindMax: Int32;         // runs at once
    public let blindAngle: Float;       // degrees off the centre of V's view that count as "not looking"
    public let blindSandySpeed: Float;  // how much faster a Sandevistan user's own time runs on the way
    public let blindKeren: Bool;        // Kerenzikov users too (one at a time)
    public let blindDash: Bool;         // dash users too (from 12 m or closer)
    public let strikeOn: Bool;          // hit and run from cover (Strike.reds)
    public let strikeRest: Float;       // seconds before the same enemy strikes again
    public let strikeGap: Float;        // seconds between two strikes of the squad
    public let strikeHold: Float;       // seconds it stays out and shoots
    public let strikeHoldOther: Float;  // ... for Kerenzikov users and ordinary partners (no Sandevistan: slower to aim)
    public let orderShare: Float;       // at most this share of the fighters on our orders at once (Orders.reds)
    public let lookNear: Float;         // the general character search of the squad look reaches this far (m);
                                        // hostiles are searched to the full reach (Squad.reds)
    public let m_lookPass: Int32;       // counts the passes of the squad look: the stamp of one pass (never reset)
    public let foreignOn: Bool;         // another mod's own squad is left to it (Orders.reds, LFForeign)
    public let fightsVOn: Bool;         // only enemies whose fight is with V are given our orders
    public let lfOtherMod: Int32;       // times an order was held back: the enemy is another mod's
    public let lfOtherFight: Int32;     // times an order was held back: its fight is with someone else
    public let lfOtherHeld: Int32;      // times an order was held back: V is holding it (a human shield)
    public let lfCeHeld: Int32;         // (2026-12-05) times an order was held back: Combat Evolved has it on its own order (CeHooks.reds)
    public let strikeSpeed: Float;      // how much faster a Sandevistan user's own time runs during a strike
    public let strikeKeren: Bool;       // Kerenzikov users too
    public let exposeOn: Bool;          // no open ground under fire (Discipline.reds)
    public let exposeQuiet: Float;      // V counts as shooting for this long after her magazine went down
    public let exposeGrace: Float;      // seconds an enemy may stand in her line before it moves out
    public let exposeRest: Float;       // seconds before the same enemy is moved again
    public let exposeMax: Int32;        // moves at once
    public let exposeAim: Float;        // only an enemy within this many degrees of V's aim
    public let weaveOn: Bool;           // dash and fire in the open (Weave.reds)
    public let weaveChance: Float;      // share of the cases with no shelter near that do it
    public let weaveTime: Float;        // seconds it goes on (a little random)
    public let weaveMax: Int32;         // at once
    public let weaveRest: Float;        // seconds before the same enemy does it again
    public let jiggleOn: Bool;          // micro-strafing (Jiggle.reds)
    public let jiggleMax: Int32;        // enemies at once
    public let jiggleIdle: Float;       // seconds standing still in the open before it starts
    public let jiggleMinStep: Float;    // metres per step, from ...
    public let jiggleMaxStep: Float;    // ... to
    public let jigglePauseMin: Float;   // seconds between steps, from ...
    public let jigglePauseMax: Float;   // ... to
    public let snapOn: Bool;            // snappier peeks: a technique enemy's own time sped up as it arrives to fire
    public let snapSpeed: Float;        // ... this much
    public let snapTime: Float;         // ... for this long (V's time)
    // (Peek.reds) four ways to peek, decided as a hit and run starts
    public let feintOn: Bool;           // a feint: shown, back, out elsewhere
    public let feintChance: Float;
    public let feintShow: Float;        // seconds it is shown without firing
    public let crossOn: Bool;           // after the shot, on across her line to another hidden spot
    public let crossChance: Float;
    public let pairOn: Bool;            // a second squadmate peeks at the same moment from another side
    public let pairChance: Float;
    public let pairAngle: Float;        // degrees apart, seen from V
    public let peekFlashOn: Bool;       // a flash (or grenade) thrown at V first
    public let peekFlashChance: Float;
    public let peekFlashRest: Float;    // seconds between two
    public let peekFlashLead: Float;    // the strikers go this long after it is in the air
    public let avoidActiveRest: Float;  // every in-place avoid (Kerenzikov and Sandevistan): at most once per this many seconds per enemy
    public let avoidChance: Float;      // (2026-12-04) ... and each shot that could be avoided is, with this chance
    public let lfKerenAvoids: Int32;    // Kerenzikov users' in-place avoids that went through (SandyAvoid.reds)
    public let lfAvoidHeld: Int32;      // avoids held back by the rest or the chance

    // ------------------------------------------------------------------ state
    private let m_gen: Int32;
    private let m_anchor: Vector4;
    private let m_anchorSince: Float;
    private let m_unseenSince: Float;
    private let m_nextAllowed: Float;
    private let m_wasBlind: Bool;
    private let m_events: Int32;
    private let m_last: String;
    private let m_breaches: Int32;
    private let m_walk: Int32;
    private let m_run: Int32;
    private let m_sprint: Int32;
    private let m_settled: Int32;
    private let m_gaitFar: Int32;        // gait picks by enemies farther from V than the look reaches
    private let lfBlindMoves: Int32;     // (GaitMix.reds) MBAI's moves without a line of fire ... and how many sprinted
    private let lfBlindFast: Int32;
    private let lfRingMoves: Int32;      // ring moves around V ... and how many ran
    private let lfRingFast: Int32;
    private let lfCoverNow: Int32;       // fighters in cover at the last look
    private let lfCoverSeconds: Int32;   // fighters in cover, summed over every look (one a second) since the load
    private let lfFighterSeconds: Int32; // fighters, summed the same way
    public let inCombat: Bool;
    private let m_why: array<Int32>;     // seconds a breach was held back, by reason (see Why)
    private let m_status: String;
    private let m_squadLine: String;     // the squad's main faction and its temperaments, for the status line
    // resolve
    public let peak: Int32;              // the most fighters this fight has had
    public let fellBack: Bool;
    public let commitNext: Float;
    // playstyle
    public let hacksAt: array<Float>;    // when V started her recent quickhack uploads
    public let postureName: String;
    public let postureWalk: Float;
    public let postureSprint: Float;
    // officers
    public let leaderAlive: Bool;
    public let leaderId: EntityID;
    public let leaderKnown: Bool;
    public let leaderLostAt: Float;
    // punish: who could be sent right now (from the last look), and who is marked for how long
    public let nearNpc: array<wref<NPCPuppet>>;
    public let nearDist: array<Float>;
    public let marked: array<wref<NPCPuppet>>;
    public let markedUntil: array<Float>;
    public let punishNext: Float;
    // kill zone
    public let alive: array<EntityID>;
    public let deathPos: array<Vector4>;
    public let deathAt: array<Float>;
    public let zoneCenter: Vector4;
    public let zoneUntil: Float;
    // reload discipline
    public let reloadNext: Float;
    private let m_topups: Int32;
    // breach grenade: the order that is out, if any
    public let grenadeCmd: ref<AIThrowGrenadeForcedCommand>;
    public let grenadeThrower: wref<NPCPuppet>;
    public let grenadeSince: Float;
    public let grenadeThrownAt: Float;
    public let grenadeKind: Int32;
    public let grenadeNext: Float;
    private let m_grenades: Int32;
    private let m_grenadesLate: Int32;
    public let grenadeLate: wref<NPCPuppet>;   // the thrower of an order the breach stopped waiting for
    public let grenadeLateSince: Float;
    private let m_topupsDone: Int32;
    private let m_flankArrived: Int32;
    private let m_flankLate: Int32;
    private let m_meleeRush: Int32;
    private let m_hops: Int32;
    private let m_bends: Int32;
    public let evadeNext: Float;               // no sidestep by anyone before this
    private let m_evadeTicking: Bool;          // the three-times-a-second look is running
    private let m_flankWhy: array<Int32>;      // why a breacher was not sent around, by reason (Flank.reds: Spot)
    private let m_eventLog: array<String>;     // the last events, so the log misses none of two in one moment
    // missing check-ins
    public let checkWatch: array<EntityID>;        // the guards that were up at the last look out of combat
    public let checkDown: array<ref<LFDownGuard>>; // the ones that went down since, and when
    public let checkBeat: Int32;
    public let checkRestUntil: Float;
    // different doors: who is on the way round, with which order, until when
    public let flankNpc: array<wref<NPCPuppet>>;
    public let flankCmd: array<ref<AIMoveToCommand>>;
    public let flankUntil: array<Float>;
    // (Blindside.reds) the runs to V's back: who, which order, which implant, until when. Declared here: the same lists
    // added from outside the class broke the compiler ("constant pool error: definition not found", 2026-12-02).
    public let blindNpc: array<wref<NPCPuppet>>;
    public let blindCmd: array<ref<AIMoveToCommand>>;
    public let blindKind: array<Int32>;
    public let blindUntil: array<Float>;
    public let lfBlindNextAny: Float;          // no new run before this
    public let lfBlindStarted: array<Int32>;   // runs started by implant (Sandevistan, Kerenzikov, dash)
    public let lfBlindArrived: Int32;
    public let lfBlindShort: Int32;
    public let lfBlindWhy: array<Int32>;       // why no run: no spot behind V, kill zone, no route
    // (Strike.reds) hit and run: who, which order, which step (1 out, 2 shoot, 3 back), until when, from where, implant
    public let strikeNpc: array<wref<NPCPuppet>>;
    public let strikeCmd: array<ref<AIMoveToCommand>>;
    public let strikePhase: array<Int32>;
    public let strikeUntil: array<Float>;
    public let strikeHome: array<Vector4>;
    public let strikeKind: array<Int32>;
    public let lfStrikeNextAny: Float;
    public let lfStrikeTicking: Bool;
    public let lfStrikeStarted: array<Int32>;
    public let lfStrikeOut: Int32;
    public let lfStrikeBack: Int32;
    public let lfStrikeShort: Int32;
    public let lfStrikeNoSpot: Int32;
    // (Peek.reds) where each strike peeks, its flag bits; the flash order; counters
    public let strikeSpot: array<Vector4>;
    public let strikeFlags: array<Int32>;
    public let peekFlashCmd: ref<AIThrowGrenadeForcedCommand>;
    public let peekFlashThrower: wref<NPCPuppet>;
    public let peekFlashSince: Float;
    public let peekFlashAt: Float;
    public let peekFlashDone: Bool;
    public let lfPeekFlashNext: Float;
    public let lfPeekFeints: Int32;
    public let lfPeekFeintNew: Int32;
    public let lfPeekCrossed: Int32;
    public let lfPeekCrossNone: Int32;
    public let lfPeekPairs: Int32;
    public let lfPeekFlashOrdered: Int32;
    public let lfPeekFlashThrown: Int32;
    public let lfPeekFlashLate: Int32;
    public let lfPeekFlashMissed: Int32;
    // (the shot check, 2026-12-02) V's shots seen by the trigger (Peek.reds) and by the magazine (Discipline.reds)
    public let lfVTriggerShots: Int32;
    public let lfVTriggerAt: Float;
    public let lfVMagShots: Int32;
    public let lfVHotSeconds: Int32;
    // (Discipline.reds) out of V's line: who, which order, until when; V's last shot (magazine count); counters
    public let exposeNpc: array<wref<NPCPuppet>>;
    public let exposeCmd: array<ref<AIMoveToCommand>>;
    public let exposeUntil: array<Float>;
    public let lfVShotAt: Float;
    public let lfVAmmo: Int32;
    public let lfVWeapon: EntityID;
    public let lfExposeOrdered: Int32;
    public let lfExposeReached: Int32;
    public let lfExposeNone: Int32;
    public let lfExposedSeconds: Int32;
    // (Weave.reds) dash and fire: who, the current dash order, step (1 fire, 2 dash), until when, end, shelter, side
    public let weaveNpc: array<wref<NPCPuppet>>;
    public let weaveCmd: array<ref<AIMoveToCommand>>;
    public let weaveStep: array<Int32>;
    public let weaveStepUntil: array<Float>;
    public let weaveEnd: array<Float>;
    public let weaveTarget: array<Vector4>;
    public let weaveHasTarget: array<Bool>;
    public let weaveSide: array<Int32>;
    public let weaveDouble: array<Int32>;
    public let lfWeaveStarted: Int32;
    public let lfWeaveDashes: Int32;
    public let lfWeaveCover: Int32;
    public let lfWeaveOpen: Int32;
    // (Jiggle.reds) micro-strafing: who, the current step, next step at, until when, side
    public let jigNpc: array<wref<NPCPuppet>>;
    public let jigCmd: array<ref<AIMoveToCommand>>;
    public let jigNextHop: array<Float>;
    public let jigEnd: array<Float>;
    public let jigSide: array<Int32>;
    public let jigSent: array<Float>;
    public let lfJigStarted: Int32;
    public let lfJigHops: Int32;
    public let lfJigSeen: Int32;
    // duel mode (Duel.reds, 2026-12-05): settings
    public let duelOn: Bool;
    public let duelNear: Float;          // metres: near enough with a clear line starts a duel
    public let duelAimAngle: Float;      // degrees off the view's centre that count as "aimed at"
    public let duelReact0: Float;        // reaction time by rank: rookie / regular / elite (and chrome)
    public let duelReact1: Float;
    public let duelReact2: Float;
    public let duelChain0: Int32;        // dodges in a row by rank
    public let duelChain1: Int32;
    public let duelChain2: Int32;
    public let duelGap0: Float;          // gap after a full run by rank
    public let duelGap1: Float;
    public let duelGap2: Float;
    public let duelBurst0: Float;        // own-time burst on a hop for enemies without chrome, by rank
    public let duelBurst1: Float;
    public let duelBurst2: Float;
    public let duelSandySpeed: Float;    // Sandevistan running: own time on a hop
    public let duelGameShare: Float;     // share of dodges asked of the game (dive / Kerenzikov slide)
    public let duelBehindMelee: Float;   // share of melee duellists that go for V's back when she looks away
    public let duelBehindOther: Float;   // ... of the others
    public let duelHelp: Bool;           // teammates come to help a duellist
    public let duelLunge: Bool;          // melee lunge on V's busy moments
    public let duelMbaiHold: Float;      // (2026-12-05 22:00) Much Better AI's hop / strafe timers for a duellist: at least this long (0 = its own)
    public let lfDuelMbaiHeld: Int32;
    public let duelStand: Float;         // (2026-12-05 19:36) and it stands at least this long after a move (its aim settles)
    public let duelFireWait: Float;      // (2026-12-05 19:10) after a move: no next dodge until it fired at V, or this long
    // (2026-12-05 23:00) duel, second build: no idle stand, snap dodges on her shot / a hit, the per-duel log
    public let duelStrafe: Bool;         // a duellist standing without firing takes a short strafe leg across her line, facing her
    public let duelIdle: Float;          // ... after this long without a move or a round at V (standing while firing: x2.5)
    public let duelStrafeScale: Float;   // the game's / Much Better AI's strafe timers for a duellist x this (they strafe with the gun up)
    public let duelShotReact: Bool;      // her shot near it, a hit on it: a dodge at once (no reaction time, no wait for its shot)
    public let duelShotChance0: Float;   // ... her shot: chance by rank (rookie / regular / elite)
    public let duelShotChance1: Float;
    public let duelShotChance2: Float;
    public let duelHitDodge1: Float;     // ... a hit taken: regular / elite dodge instead of flinching (chance; rookies flinch)
    public let duelHitDodge2: Float;
    public let duelShotAngle: Float;     // degrees off her aim that count as "near" for her shot
    public let duelLog: Bool;            // one line per duel in tactics_log.txt
    // (2026-12-06) Phase 4 items 6 and 9 (Duel.reds)
    public let duelCommit: Bool;         // 6: a gunman duellist sprints to its weapon's close range while V reloads / heals / hacks / runs her Sandevistan
    public let duelCommitChance: Float;  // ... chance for the others (bold ones and elites always)
    public let duelCommitRest: Float;    // ... seconds per enemy between two tries
    public let duelPin: Bool;            // 9: when her aim settles on a duellist, teammates with a line on her get a burst to fire
    public let duelPinCount: Int32;      // ... at most this many at once
    public let duelPinSpeed: Float;      // ... their own time x this
    public let duelPinTime: Float;       // ... for this long (s)
    public let duelPinRest: Float;       // ... squad-wide rest between two (s)
    public let duelPinAngle: Float;      // ... only those at least this far off her aim (deg)
    // (2026-12-06, the player: "widen who is in a duel") the duel's reach
    public let duelEngaged: Bool;        // an enemy that fired at V lately, with a clear line, starts a duel
    public let duelEngagedRange: Float;  // ... within this many metres
    public let duelEngagedWindow: Float; // ... its last round at V at most this long ago (s)
    public let duelAimWidth: Float;      // 'aimed at' is never narrower than this many metres either side of her line
    public let duelLostTime: Float;      // a duel ends after this long without a line on V (was 3 s)
    public let duelFar: Float;           // ... or when it is farther than this from V and her aim has left it
    // (2026-12-06 02:22) item 10 Pursuit, first part (Pursuit.reds; the player: 'I move long distances between covers')
    public let pursuitLog: Bool;         // P0: V's track, one 'relocation:' line per move, height probe, charge leaps
    public let pursuitKeep: Bool;        // P1: a duellist that saw her in the last 2 s keeps its duel while she relocates
    public let pursuitKeepTime: Float;   // ... at most this long past the duel's far limit (s)
    public let pursuitKeepFar: Float;    // ... and not farther than this (m)
    public let pursuitFire: Bool;        // P2: while she relocates a duellist with a line fires (no commit rush / run behind / strafe leg)
    public let pursuitSnapChance: Float; // ... the first with a line gets a snap: elites always, regulars this chance, rookies never
    public let pursuitStartSpeed: Float; // a relocation starts above this speed held 0.3 s (m/s)
    public let pursuitMinLog: Float;     // ... and is logged from this distance (m)
    public let pvPos: array<Vector4>;    // V's track: 30 samples of 0.1 s
    public let pvT: array<Float>;
    public let pvHead: Int32;
    public let pvMoving: Bool;           // a relocation is under way
    public let pvFastSince: Float;
    public let pvSlowSince: Float;
    public let pvStart: Vector4;
    public let pvStartT: Float;
    public let pvLast: Vector4;
    public let pvPath: Float;
    public let pvPeak: Float;
    public let pvFlags: Int32;           // 1 sprint, 2 burst, 4 her Sandevistan, 8 cloaked
    public let pvRounds: Int32;
    public let pvOnTarget: Int32;
    public let pvHits: Int32;
    public let pvSeenMax: Int32;
    public let pvFighters: Int32;
    public let pvEndAt: Float;           // when the last relocation ended
    public let pvGuess: array<Vector4>;  // landing guesses of the current relocation
    public let pvGuessT: array<Float>;
    public let pvGuessNext: Float;
    public let pvPend: Bool;             // a relocation line waits for the first round after she stopped
    public let pvPendText: String;
    public let pvPendAt: Float;
    public let pvSnapNext: Float;
    public let pvHighSince: Float;
    public let pvHighNext: Float;
    public let pvGapNext: Float;
    public let lfPvCount: Int32;         // counters (gait line): relocations logged
    public let lfPvDist: Float;
    public let lfPvSecs: Float;
    public let lfPvRounds: Int32;
    public let lfPvOnTarget: Int32;
    public let lfPvHits: Int32;
    public let lfPvReacq: Int32;
    public let lfPvReacqSum: Float;
    public let lfPvLost: Int32;
    public let lfPvGuessN: Int32;
    public let lfPvGuessSum: Float;
    public let lfPvKept: Int32;
    public let lfPvHeld: Int32;
    public let lfPvSnaps: Int32;
    public let lfPvCharge: Int32;
    public let lfPvChargeRush: Int32;
    public let lfPvHigh: Int32;
    public let lfPvHighMesh: Int32;
    public let lfPvHighPath: Int32;
    public let lfPvGapN: Int32;
    public let lfPvGapSum: Float;
    // (12-06 02:55) 10b: the tail (P8) and the cut-off (P5) - Pursuit.reds
    public let pursuitTail: Bool;        // P8: Sandevistan / Kerenzikov owners (elites by chance) tail her when she gets away
    public let pursuitTailMax: Int32;    // ... at most this many at once
    public let pursuitTailLead: Float;   // ... a leg runs at where she will be in this many seconds
    public let pursuitTailLeg: Float;    // ... a leg lasts (s)
    public let pursuitTailWindow: Float; // ... then a window to fire (s; elites x0.75)
    public let pursuitTailChance: Float; // ... elites without those implants, per relocation
    public let pursuitCut: Bool;         // P5: one that does not see her runs into her path
    public let pursuitCutMax: Int32;     // ... runners per relocation of hers
    public let pursuitCutLead: Float;    // ... to where she will be in this many seconds
    public let pursuitCutRange: Float;   // ... from at most this far from that point (m)
    public let pvVel: Vector4;           // her velocity on the ground (m/s) over the last 0.3 s
    public let pvSpeed: Float;
    public let pvCutRel: Float;          // the relocation the cut-off count belongs to
    public let pvCutN: Int32;
    public let pvCutNoted: Bool;
    public let cutNpc: array<wref<NPCPuppet>>;   // cut-off runners
    public let cutCmd: array<ref<AIMoveToCommand>>;
    public let cutUntil: array<Float>;
    public let cutStart: array<Float>;
    public let cutSpot: array<Vector4>;
    public let cutFrom: array<Vector4>;
    // (12-07, 10c) P6 move up while she runs, P7 the arrival push - Pursuit.reds
    public let pursuitUp: Bool;          // P6: enemies far behind without a line bound toward where she lands
    public let pursuitUpMax: Int32;      // ... at most this many per relocation of hers
    public let pursuitUpFar: Float;      // ... only those at least this far from her (m)
    public let pursuitUpLen: Float;      // ... one bound of up to this many metres (at least 6)
    public let pursuitUpView: Float;     // ... it stops when her camera comes within this many degrees of it with a line
    public let pursuitArrive: Bool;      // P7: after a long relocation the breach waits less at her new spot
    public let pursuitArriveMin: Float;  // ... a relocation of at least this many metres
    public let pursuitArriveFast: Float; // ... x the hold: drilled / loud / ex-military or bold squads
    public let pursuitArriveStreet: Float; // ... x the hold: the rest
    public let pursuitArriveCautious: Float; // ... x the hold: squads mostly defensive / cautious, netrunner crews
    public let pvUpRel: Float;
    public let pvUpN: Int32;
    public let pvUpNoted: Bool;
    public let upNpc: array<wref<NPCPuppet>>;   // movers-up
    public let upCmd: array<ref<AIMoveToCommand>>;
    public let upUntil: array<Float>;
    public let upStart: array<Float>;
    public let upSpot: array<Vector4>;
    public let upFrom: array<Vector4>;
    public let upCover: array<Bool>;
    public let lfPvUpSent: Int32;
    public let lfPvUpCover: Int32;
    public let lfPvUpEnd: array<Int32>;   // arrived, time up, she stopped, under her aim, down
    public let lfPvUpLine: Int32;
    public let lfPvUpNone: Int32;
    public let lfPvUpNoSpot: Int32;
    public let pvArriveAt: Float;        // the last long relocation: when it ended, where, when it started
    public let pvArrivePos: Vector4;
    public let pvArriveFrom: Float;
    public let lfPvArrivals: Int32;
    public let lfPvArrivePush: Int32;
    public let lfPvArriveSecs: Float;
    public let lfPvTails: Int32;         // counters (gait line)
    public let lfPvTailLegs: Int32;
    public let lfPvTailRetarget: Int32;
    public let lfPvTailLine: Int32;
    public let lfPvTailRounds: Int32;
    public let lfPvTailOn: Int32;
    public let lfPvTailHits: Int32;
    public let lfPvTailGain: Float;
    public let lfPvTailGainN: Int32;
    public let lfPvTailNoSpot: Int32;
    public let lfPvTailCap: Int32;
    public let lfPvTailEnd: array<Int32>;   // she stopped, legs used, cloaked, lost sight, duel ended
    public let lfPvCutSent: Int32;
    public let lfPvCutArrived: Int32;
    public let lfPvCutTime: Int32;
    public let lfPvCutWay: Int32;
    public let lfPvCutDown: Int32;
    public let lfPvCutCloak: Int32;
    public let lfPvCutLine: Int32;
    public let lfPvCutDuel: Int32;
    public let lfPvCutFired: Int32;
    public let lfPvCutNone: Int32;
    public let lfPvCutNoSpot: Int32;
    // (12-06 03:10) P9 the blink and the chase's random give-up - Pursuit.reds
    public let pursuitBlink: Bool;        // a Sandevistan owner left behind is teleported beside her / her aim point when she flees
    public let pursuitBlinkKeren: Bool;   // ... Kerenzikov owners too
    public let pursuitBlinkMax: Int32;    // ... at most this many within 4 s
    public let pursuitBlinkRest: Float;   // ... each rests (s)
    public let pursuitBlinkFlee: Float;   // ... she flees after running this long (s) - and changing level / pulling away / tails on her
    public let pursuitBlinkSide: Float;   // ... this far left / right of the point (m; around her own position x1.75)
    public let pursuitBlinkSpread: Float; // ... +- this much nearer / farther (m)
    public let pursuitBlinkFar: Float;    // ... only enemies at least this far from her (or 3 m+ below her)
    public let pursuitBlinkAim: Float;    // ... share of blinks to her crosshair's point (the rest around her own position)
    public let pursuitBlinkGiveUp: Float; // ... a chase gives up after this x 0.5-1.5 seconds
    public let pursuitChainLow: Int32;    // (03:20) blinks back to back: a Kerenzikov regular 1 less to this (3-4)
    public let pursuitChainMid: Int32;    // ... a Sandevistan regular or a Kerenzikov officer / elite: half to all of this
    public let pursuitChainHigh: Int32;   // ... a Sandevistan officer / elite / boss / MaxTac: half to all of this
    public let pursuitChainGap: Float;    // ... the gap between them (s; the long chains x0.75)
    public let pursuitChainHold: Float;   // (03:20) a chain pauses while she stands and fights, its blinks kept, up to this (s)
    public let pursuitBlinkLead: Float;   // (16:30) a blink lands where she will be in this many seconds (her velocity)
    public let pursuitChainFire: Float;   // (16:15) after a landing it may fire this long before it looks again (s; long chains x0.75)
    public let pvChaseRunT: Float;        // seconds she fled in this chase (the give-up counts these)
    public let lfPvChainPaused: Int32;
    public let lfPvChainResumed: Int32;
    public let pvSeenAt: Float;
    public let pvNear0: Float;
    public let pvNear0Rel: Float;
    public let pvBlinkNext: Float;
    public let pvBlinkNoted: Float;
    public let pvBlinkRecent: Int32;
    public let pvChaseAt: Float;
    public let pvChaseLast: Float;
    public let pvChaseLimit: Float;
    public let pvChaseBlinks: Int32;
    public let lfPvChains: Int32;
    public let lfPvChainBlinks: Int32;
    public let lfPvChainEnd: array<Int32>;   // blinks used, its time, cloaked, down, squad gave up, she stayed to fight, hurt, unseen
    public let pvGaveUp: Bool;
    public let lfPvBlinks: Int32;
    public let lfPvBlinkFired: Int32;
    public let lfPvBlinkFiredSum: Float;
    public let lfPvBlinkHits: Int32;
    public let lfPvBlinkMoved: Int32;
    public let lfPvBlinkFrozen: Int32;
    public let lfPvBlinkNone: Int32;
    public let lfPvBlinkNoSpot: Int32;
    public let lfPvBlinkBelow: Int32;    // (16:40) blinks to the ground below her roof, with a line up at her
    public let lfPvBlinkView: Int32;     // (19:20) blinks placed straight from her view (the side spots were off her screen)
    public let lfPvBlinkTurned: Int32;   // ... re-aimed at landing because she had turned
    public let lfPvBlinkDropped: Int32;  // ... not made: nowhere in her view
    public let lfPvChases: Int32;
    public let lfPvGaveUp: Int32;
    public let lfPvFleeWhy: array<Int32>;   // pulling away, changed level, above them, ran on with tails, kept running (index 1-5)
    // brawler rush (Rush.reds, 2026-12-05 21:30): settings
    public let rushOn: Bool;
    public let rushFrom: Float;          // metres: starts from this far
    public let rushReach: Float;         // ... up to this far
    public let rushRelease: Float;       // lets go this close (its own attack takes over)
    public let rushShare: Float;         // share of the squad's brawlers rushing at once (at least one)
    public let rushJuice: Float;         // Animals' own time during a rush
    public let rushRest: Float;          // same enemy again after
    public let rushZig: Bool;            // zig-zag while aimed at
    // brawler rush: who, the order, until when, leg (0 straight, 1 zig-zag), leg until, next side, retries
    public let rushNpc: array<wref<NPCPuppet>>;
    public let rushCmd: array<ref<AIMoveToCommand>>;
    public let rushUntil: array<Float>;
    public let rushLeg: array<Int32>;
    public let rushLegUntil: array<Float>;
    public let rushSide: array<Int32>;
    public let rushTries: array<Int32>;
    public let rushSeenAt: array<Float>;   // (21:45) when it last had V in its own sight
    public let lfRushStarted: Int32;
    public let lfRushFromDuel: Int32;
    public let lfRushEnded: array<Int32>;   // reached V, out of time, no way, lost sight of V, down, drew a gun, other, weapon put away / changed
    public let lfRushZigs: Int32;
    public let lfRushJuiced: Int32;
    public let lfRushCapped: Int32;
    // (Score.reds, 2026-12-05 22:00) the fight scorecard: one line per fight, both profiles - a fight on, its start, out of
    // combat since, most fighting at once, fighting in the last second, enemy rounds at V / on target, first round, hits
    // on V, damage % of her health, lowest health %, V's hits, enemies V put down, main faction, orders at the start, fights
    public let scOn: Bool;
    public let scStart: Float;
    public let scOffSince: Float;
    public let scPeak: Int32;
    public let scLast: Int32;
    public let scRounds: Int32;
    public let scOnTarget: Int32;
    public let scFirstShot: Float;
    public let scHitsOnV: Int32;
    public let scDmgPct: Float;
    public let scLowPct: Float;
    public let scVHits: Int32;
    public let scDowned: Int32;
    public let scFaction: String;
    public let scOrders: Int32;
    public let scFights: Int32;
    public let scZeroAt: Float;     // (22:20) V's health reached 0 at (a revive may follow: decided a second later)
    public let scRevives: Int32;
    public let lfDuelMeleeClose: Int32;   // (Duel.reds) a melee duellist at contact range aimed at: no dodge, its attack goes
    // duel mode: who, the current move, step (0 fire, 1 our hop, 2 the game's dodge, 3 lunge), until when, run count,
    // rest, side, aim seen since / last, reaction needed, V seen last, cover since, rank, weapon style, where a game
    // dodge started, goes behind V
    public let duelNpc: array<wref<NPCPuppet>>;
    public let duelCmd: array<ref<AIMoveToCommand>>;
    public let duelStep: array<Int32>;
    public let duelStepUntil: array<Float>;
    public let duelChain: array<Int32>;
    public let duelRestUntil: array<Float>;
    public let duelSide: array<Int32>;
    public let duelAimSince: array<Float>;
    public let duelAimSeen: array<Float>;
    public let duelNeed: array<Float>;
    public let duelSeenAt: array<Float>;
    public let duelCoverSince: array<Float>;
    public let duelTier: array<Int32>;
    public let duelStyle: array<Int32>;
    public let duelFrom: array<Vector4>;
    public let duelFireFrom: array<Float>;   // when its firing window began (duel start, end of a move)
    public let duelBehind: array<Bool>;
    // (23:00) per duel, for its log line and the new moves
    public let duelStart: array<Float>;
    public let duelWhy: array<Int32>;
    public let duelDist0: array<Float>;
    public let duelHopN: array<Int32>;
    public let duelGameN: array<Int32>;
    public let duelLungeN: array<Int32>;
    public let duelStrafeN: array<Int32>;
    public let duelSnapN: array<Int32>;
    public let duelRounds: array<Int32>;     // its rounds at V during the duel
    public let duelOnTarget: array<Int32>;
    public let duelHitV: array<Int32>;       // its hits on V
    public let duelHitBy: array<Int32>;      // V's hits on it
    public let duelAimed: array<Float>;      // seconds her aim was on it
    public let duelIdleT: array<Float>;      // seconds it stood without a move or a round at V (0.5 s+)
    public let duelLastPos: array<Vector4>;
    public let duelStillSince: array<Float>;
    public let duelLegAt: array<Float>;      // when the current strafe leg began (0 none)
    public let duelHitSeen: array<Float>;
    public let duelCommitN: array<Int32>;    // (12-06) its commit rushes
    public let duelPinN: array<Int32>;       // (12-06) times her aim settled on it and teammates were sped to fire
    public let helpNpc: array<wref<NPCPuppet>>;
    public let helpCmd: array<ref<AIMoveToCommand>>;
    public let helpSpot: array<Vector4>;
    public let helpUntil: array<Float>;
    public let lfDuelTicking: Bool;
    public let lfDuelHelpNext: Float;
    public let lfVBusyAt: Float;         // V reloaded / healed / started a hack (Punish.reds)
    public let lfDuelStarted: array<Int32>;   // aimed at, shot at, near, (12-06) it fired at her
    public let lfDuelEnded: array<Int32>;     // lost V, cover, gone, behind V, dead, defeated, maimed, own fight, rush, fight over, (12-06) too far
    public let lfDuelHops: Int32;
    public let lfDuelToward: Int32;
    public let lfDuelBack: Int32;
    public let lfDuelGame: Int32;
    public let lfDuelGameStill: Int32;
    public let lfDuelNoRoom: Int32;
    public let lfDuelRuns: Int32;
    public let lfDuelLunges: Int32;
    public let lfDuelHelpSent: Int32;
    public let lfDuelHelpArrived: Int32;
    public let lfDuelHeld: Int32;
    public let lfDuelShotFirst: Int32;   // dodged after it had fired at V
    public let lfDuelWindowOut: Int32;   // dodged when the wait ran out without a shot
    public let lfDuelFireHeld: Int32;    // a dodge it would have made, held for its shot
    public let lfDuelStrafes: Int32;     // (23:00) strafe legs started
    public let lfDuelStrafeFired: Int32; // ... legs during which it fired at V (does an enemy fire on our move order?)
    public let lfDuelStrafeShots: Int32; // ... its rounds at V during legs
    public let lfDuelHopShots: Int32;    // ... its rounds at V during our hops / the game's dodges
    public let lfDuelStrafeNoRoom: Int32;
    public let lfDuelShotDodge: Int32;   // snap dodges on her shot
    public let lfDuelShotIgnored: Int32; // ... her shot near it, the rank's chance said no
    public let lfDuelHitDodge: Int32;    // snap dodges on a hit
    public let lfDuelHitFlinch: Int32;   // ... hits it only flinched from (rookies; the chance said no)
    public let lfDuelStrafeSped: Int32;  // strafe timers shortened for duellists
    public let lfDuelSecs: Float;        // enemy-seconds in a duel
    public let lfDuelIdleT: Float;       // ... of them standing without a move or a round at V
    public let lfDuelShotSeen: Float;
    public let lfDuelTickAt: Float;
    public let lfDuelCommits: Int32;     // (12-06) commit rushes started
    public let lfDuelCommitBusy: Int32;  // ... on her reload / heal / hack
    public let lfDuelCommitSandy: Int32; // ... on her Sandevistan
    public let lfDuelCommitNo: Int32;    // ... the chance said no (not bold, not elite)
    public let lfDuelCommitNoSpot: Int32;
    public let lfDuelCommitClose: Int32; // ... already at its close range: it stays and fires
    public let lfDuelCommitFired: Int32; // ... rushes followed by a round at V within 3 s (1.5 s before 12-06 02:10)
    public let lfDuelCommitBlind: Int32; // ... (02:10) rushes that ended with no line on her and no round in the last second
    public let lfDuelCommitShots: Int32; // ... its rounds at V during the rush
    public let lfDuelPins: Int32;        // (12-06) her aim settled on a duellist and teammates were sped
    public let lfDuelPinned: Int32;      // ... teammates sped
    public let lfDuelPinFired: Int32;    // ... of them that fired at V within their window
    public let lfDuelPinShots: Int32;    // ... their rounds at V in the window
    public let lfDuelPinNone: Int32;     // ... moments with no teammate with a line on her
    public let lfDuelPinWhy: array<Int32>; // ... (02:10) and why, per teammate: 0 on an order / moving, 1 past 40 m, 2 melee, 3 in her aim, 4 no line, 5 own time running
    public let lfDuelPinNext: Float;
    public let lfDuelOut: array<Int32>;  // (12-06 01:35) fighter-seconds not in a duel: too far, cover, another order, breach push, maimed, mech, other, no line
    public let lfDuelIn: Int32;          // ... fighter-seconds in one (same once-a-second count)
    public let ignoredLog: Bool;         // (23:50) log an enemy V hit or aims at that does not fight her - Quiet.reds
    public let deadeyeGuard: Bool;       // (12-06 00:10) at most 8 Deadeye applies / removes on V per frame - DeadeyeLoop.reds
    public let lfIgnoredLines: Int32;    // ignored-enemy lines written since the load (at most 40)
    public let toughLog: Bool;           // (12-06 18:40) log an enemy that will not go down - Tough.reds
    public let toughHits: Int32;         // ... after this many of V's hits (or 2 headshots)
    public let lfToughLines: Int32;      // tough-enemy lines written since the load (at most 30)
    // (12-06 19:00) Cyber Enemies' chrome on more enemies, and our modules aware of it - Chrome.reds
    public let chromeOn: Bool;
    public let chromeFlash: Bool;        // flash step to every Sandevistan owner
    public let chromeRadar: Bool;        // radar to netrunners and corp / police / military officers
    public let chromeAwacs: Bool;        // AWACS to corp / police / military officer netrunners
    public let chromeThreat: Bool;       // threat detector to officers and better hostile to V
    public let chromeMerge: Bool;        // CE's ability groups onto Enemies of NC's boss brains (9 characters)
    public let chromeReach: Float;       // look this far round V (m)
    public let chromeShare: Float;       // % of those who qualify that get each ability
    public let chromeCamoUnseen: Bool;   // an enemy under optical camo counts as unseen for the run behind V
    public let chromeFlashSnap: Bool;    // a flash step's landing gets the snap
    public let chromeRadarChase: Bool;   // no give-up in the pursuit while a radar owner fights near V
    public let chromeLog: Bool;
    public let chromeRadarNear: Int32;   // radar / AWACS owners in a fight within 60 m (last look)
    public let lfChromeFlash: Int32;
    public let lfChromeRadar: Int32;
    public let lfChromeAwacs: Int32;
    public let lfChromeThreat: Int32;
    public let lfChromeSteps: Int32;     // flash steps seen (CE's rest effect applied)
    public let lfChromeLines: Int32;
    public let lfChromeMerged: Int32;    // ability groups added to Enemies of NC's boss brains
    public let m_chromeNext: Float;
    public let m_chromeGen: Int32;
    public let m_chromeMerged: Bool;
    public let lfChromeStepSeen: Int32;  // (19:20) flash steps that landed in her view / moved into it / sent back
    public let lfChromeStepMoved: Int32;
    public let lfChromeStepBack: Int32;
    public let lfFaceTurned: Int32;      // (2026-12-07) landed enemies turned to face her (Chrome.reds LFFace): flash steps / our blinks
    public let lfFaceTurnedBlink: Int32;
    public let teleportView: Float;      // (19:20) every teleport lands within this many deg of her view (0 = anywhere) - Chrome.reds LFSeen
    // (2026-12-06 19:50) Look.reds - how a teleport and a sped-up enemy look (the player: "need some really visible effect ... some sort of
    // trail ... coming from some side"; "trail effect to all sandy / kerenzikov enemy effects"; "path trails ... from the bottom, up, to the roof")
    public let lookVanishFx: Int32;      // 0 Sandevistan flash, 1 glitch, 2 glitch + flash, 3 cloak shimmer, 4 everything
    public let lookAppearFx: Int32;      // the same list for the appearing
    public let lookTrailFx: Int32;       // 0 off, 1 Sandevistan, 2 Oda's trail, 3 glitch afterimages, 4 Oda's trail + afterimages, 5 everything
    public let lookVanishTime: Float;    // s it takes to vanish before it moves
    public let lookAppearTime: Float;    // s it takes to appear before it fights
    public let lookDashIn: Bool;         // it comes in from the side of her view at a sprint
    public let lookDashSide: Float;      // m to the side it comes in from
    public let lookDashSpeed: Float;     // its own time x on that dash
    public let lookPath: Bool;           // the way it came is drawn: up the wall to a roof, down from above, in from the side
    public let lookFlashStep: Bool;      // Cyber Enemies' flash step looks the same
    public let lookTrailAll: Bool;       // a trail on every enemy whose own time runs fast (the game's, the mods', ours)
    public let lookTrailGap: Float;      // s between afterimages
    public let lfLookBlinks: Int32;      // teleports shown: dashed in / straight / climbed / dropped / paths drawn / trails
    public let lfLookDashed: Int32;
    public let lfLookStraight: Int32;
    public let lfLookClimb: Int32;
    public let lfLookDrop: Int32;
    public let lfLookPaths: Int32;
    public let lfLookTrails: Int32;
    public let lfLookGhosts: Int32;
    public let lfLookOda: Int32;         // Oda's trail fitted to an enemy (0 = never: the effect could not be added)
    public let lfLookOdaFail: Int32;
    public let lookTrailing: array<wref<NPCPuppet>>;   // enemies with a trail now
    public let lfLookFxMade: Int32;      // (20:00) world effects the game made / did not make
    // (2026-12-13) the ONE place a world effect we spawned is held. Timers hold only weak handles; the list is killed
    // and emptied when the session ends (OnPlayerDetach), before the world that owns the effects is torn down - three
    // crashes / freezes came while a save loaded after V died in a fight full of these (12-07 00:26, 12-13 03:33, 15:03)
    public let lookFxHeld: array<ref<FxInstance>>;
    public let lfLookFxNone: Int32;
    public let lfLookShimmerOn: Int32;   // ... the shimmer took / did not take
    public let lfLookShimmerNone: Int32;
    public let lookTestNpc: wref<NPCPuppet>;   // ... the menu's test target
    // (2026-12-06 20:40) the player: "effects not working, I don't see them" - the test showed nothing in the world; now the game's hack
    // visuals on the enemy's own body, other world effects, Sandevistan Addons' ghost copies and ESDE's dash ghost (Look.reds)
    public let lookBodyFx: Int32;        // the glitch on its body: 0 off, 1 Blackwall, 2 cyberware malfunction, 3 electric arcs, 4 optics, 5 overheat, 6 EMP
    public let lookWorldFx: Int32;       // the glitch in the world: 0 Blackwall impact, 1 Blackwall zap, 2 electric sparks, 3 Johnny's glitch
    public let lookGhosts: Bool;         // Sandevistan Addons' ghost copies of the enemy while it is fast (if that mod is in)
    public let lookEsde: Bool;           // ESDE's dash ghost fitted to the enemy's meshes (if that mod is in)
    public let lookBodyTrail: Bool;      // the body glitch also all through a trail
    public let lookFast: Bool;           // (12-07 00:30) the trail on every fast move of a Sandevistan owner, sped up or not
    public let lookFastSpeed: Float;     // ... from this speed (m/s; a sprint is about 6)
    public let lfLookFast: Int32;        // ... trails started that way
    public let lfLookDavid: Int32;       // ghost copies asked of Sandevistan Addons / could not ask
    public let lfLookDavidNone: Int32;
    public let lookDavidWhy: String;     // (21:20) the last answer when asking it (logged once per change)
    public let lfLookEsde: Int32;        // ESDE's ghost fitted / could not
    public let lfLookEsdeNone: Int32;
    public let lfLookBody: Int32;        // body glitches played
    public let lfDuelRefused: array<Int32>;   // (23:20) her crosshair on an enemy, no duel: not counted, cover, another order, push, maimed, mech, other
    // the cover diagnostic: fighters at a shooting spot / heading to a cover / in the open, now and summed per second
    public let lfSpotNow: Int32;
    public let lfHeadNow: Int32;
    public let lfOpenNow: Int32;
    public let lfSpotSeconds: Int32;
    public let lfHeadSeconds: Int32;
    public let lfOpenSeconds: Int32;
    // what the checks cost (Cost.reds)
    public let cost: ref<LFCost>;
    public let looked: Int32;                  // characters the last squad check went through

    public static func Get(game: GameInstance) -> ref<LFBreach> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"LFBreach") as LFBreach;
    }

    // What applies when the EnemyTactics menu has not said otherwise.
    public func Defaults() -> Void {
        if this.m_ready {
            return;
        }
        this.m_ready = true;
        this.breachOn = true;
        this.minFighters = 2;
        this.holdRadius = 6.0;
        this.holdSeconds = 6.0;
        this.unseenSeconds = 2.5;
        this.unseenShare = 0.5;
        this.cooldown = 20.0;
        this.breachers = 3;
        this.breachersBig = 4;
        this.minPush = 6.0;
        this.maxPush = 40.0;
        this.gaitOn = true;
        this.gaitNear = 8.0;
        this.gaitWalk = 1.0;
        this.gaitSprint = 1.0;
        this.factionOn = true;      // (Temperament.reds: back on 2026-12-01, on status effects)
        this.officersOn = true;
        this.officerCooldown = 0.7;
        this.officerExtra = 1;
        this.officerShock = 6.0;
        this.leaderless = 30.0;
        this.leaderlessCooldown = 1.6;
        this.officersBack = true;
        this.elitesLead = false;
        this.doctrineOn = true;
        this.punishOn = true;
        this.punishReload = true;
        this.punishHeal = true;
        this.punishHack = true;
        this.punishPushers = 2;
        this.punishRange = 25.0;
        this.punishSeconds = 5.0;
        this.punishCooldown = 8.0;
        this.zoneOn = true;
        this.zoneDeaths = 2;
        this.zoneRadius = 5.0;
        this.zoneWindow = 20.0;
        this.zoneLock = 25.0;
        this.commitOn = true;
        this.commitHealth = 25.0;
        this.commitCooldown = 15.0;
        this.fallbackOn = true;
        this.fallbackLeft = 1;
        this.fallbackFrom = 4;
        this.styleOn = true;
        this.styleSniper = true;
        this.styleClose = true;
        this.styleHacker = true;
        this.styleCloak = true;
        this.styleSlow = true;
        this.woundedOn = true;
        this.scanRadius = 80.0;
        this.reloadOn = true;
        this.reloadBelow = 0.8;
        this.reloadRest = 3.0;
        this.grenadeOn = true;
        this.grenadeWait = 6.0;   // 4 until 2026-12-01 23:55: on the street 0 of 3 throws came in 4 s, one at 7 s
        this.grenadeRest = 25.0;
        this.checkOn = true;
        this.checkSeconds = 150.0;
        this.checkWarn = true;
        this.checkWarnAt = 30.0;
        this.checkRest = 120.0;
        this.meleeOn = true;
        this.meleeFrom = 6.0;
        this.evadeHop = true;
        this.evadeRest = 2.5;
        this.evadeBend = true;
        this.evadeAim = true;
        this.gaitBlindSprint = 0.7;
        this.gaitRingRun = 0.9;
        this.evadeGap = 0.35;
        this.evadeReact = 0.25;
        this.hopScale = 0.3;
        this.strafeScale = 0.6;
        this.avoidSandy = true;
        this.blindOn = true;
        this.blindRest = 14.0;
        this.blindGap = 4.0;
        this.blindMax = 2;
        this.blindAngle = 70.0;
        this.blindSandySpeed = 4.0;
        this.blindKeren = true;
        this.blindDash = true;
        this.strikeOn = true;
        this.strikeRest = 12.0;
        this.strikeGap = 5.0;
        this.strikeHold = 0.9;
        this.strikeHoldOther = 1.8;
        this.orderShare = 0.4;
        this.lookNear = 60.0;
        this.foreignOn = false;   // (12-06 18:40) Streets of Night City's squads take our orders (Orders.reds, LFForeign)
        this.fightsVOn = true;
        this.strikeSpeed = 4.0;
        this.strikeKeren = true;
        this.exposeOn = true;
        this.exposeQuiet = 3.0;
        this.exposeGrace = 1.0;
        this.exposeRest = 4.0;
        this.exposeMax = 3;
        this.exposeAim = 15.0;
        this.weaveOn = true;
        this.weaveChance = 0.7;
        this.weaveTime = 4.0;
        this.weaveMax = 2;
        this.weaveRest = 8.0;
        this.jiggleOn = false;   // (2026-12-05) off by default: the player - orders with no purpose while V is unseen
        this.jiggleMax = 4;
        this.jiggleIdle = 1.0;
        this.jiggleMinStep = 0.6;
        this.jiggleMaxStep = 1.6;
        this.jigglePauseMin = 0.3;
        this.jigglePauseMax = 1.0;
        this.duelOn = false;   // (2026-12-05) on in the Combat Evolved profile only (the patch's policy)
        this.duelNear = 25.0;       // (12-06: was 15)
        this.duelAimAngle = 6.0;    // (12-06: was 4)
        this.duelEngaged = true;
        this.duelEngagedRange = 35.0;
        this.duelEngagedWindow = 3.0;
        this.duelAimWidth = 1.0;
        this.duelLostTime = 8.0;
        this.duelFar = 45.0;
        this.duelReact0 = 0.4;
        this.duelReact1 = 0.25;
        this.duelReact2 = 0.15;
        this.duelChain0 = 4;
        this.duelChain1 = 5;
        this.duelChain2 = 6;
        this.duelGap0 = 4.0;
        this.duelGap1 = 3.5;
        this.duelGap2 = 3.0;
        this.duelBurst0 = 1.2;
        this.duelBurst1 = 1.3;
        this.duelBurst2 = 1.4;
        this.duelSandySpeed = 3.0;
        this.duelGameShare = 0.35;
        this.duelBehindMelee = 0.25;
        this.duelBehindOther = 0.1;
        this.duelFireWait = 0.6;   // (2026-12-13) the main profile's stage 2 values are the defaults now
        this.duelStand = 0.3;
        this.duelMbaiHold = 6.0;
        this.duelHelp = true;
        this.duelLunge = true;
        this.duelStrafe = true;
        this.duelIdle = 0.6;
        this.duelStrafeScale = 0.4;
        this.duelShotReact = true;
        this.duelShotChance0 = 0.35;
        this.duelShotChance1 = 0.65;
        this.duelShotChance2 = 1.0;
        this.duelHitDodge1 = 0.5;
        this.duelHitDodge2 = 1.0;
        this.duelShotAngle = 8.0;
        this.duelLog = true;
        this.duelCommit = true;
        this.duelCommitChance = 0.4;
        this.duelCommitRest = 5.0;
        this.duelPin = true;
        this.duelPinCount = 2;
        this.duelPinSpeed = 1.5;
        this.duelPinTime = 0.8;
        this.duelPinRest = 1.5;
        this.duelPinAngle = 20.0;
        this.pursuitLog = true;
        this.pursuitKeep = true;
        this.pursuitKeepTime = 8.0;
        this.pursuitKeepFar = 70.0;
        this.pursuitFire = true;
        this.pursuitSnapChance = 0.5;
        this.pursuitStartSpeed = 3.0;
        this.pursuitMinLog = 6.0;
        this.pursuitTail = true;
        this.pursuitTailMax = 2;
        this.pursuitTailLead = 0.5;
        this.pursuitTailLeg = 0.8;
        this.pursuitTailWindow = 0.8;
        this.pursuitTailChance = 0.5;
        this.pursuitCut = true;
        this.pursuitCutMax = 1;
        this.pursuitCutLead = 2.0;
        this.pursuitCutRange = 30.0;
        this.pursuitUp = true;
        this.pursuitUpMax = 3;
        this.pursuitUpFar = 25.0;
        this.pursuitUpLen = 10.0;
        this.pursuitUpView = 20.0;
        this.pursuitArrive = true;
        this.pursuitArriveMin = 8.0;
        this.pursuitArriveFast = 0.4;
        this.pursuitArriveStreet = 0.6;
        this.pursuitArriveCautious = 1.0;
        this.pursuitBlink = true;
        this.pursuitBlinkKeren = true;
        this.pursuitBlinkMax = 3;
        this.pursuitBlinkRest = 6.0;
        this.pursuitBlinkFlee = 2.5;
        this.pursuitBlinkSide = 4.0;
        this.pursuitBlinkSpread = 3.0;
        this.pursuitBlinkFar = 12.0;
        this.pursuitBlinkAim = 0.5;
        this.pursuitBlinkGiveUp = 60.0;
        this.pursuitChainLow = 4;
        this.pursuitChainMid = 10;
        this.pursuitChainHigh = 40;
        this.pursuitChainGap = 0.4;
        this.pursuitChainHold = 30.0;
        this.pursuitChainFire = 1.5;
        this.pursuitBlinkLead = 0.8;
        this.teleportView = 20.0;   // (12-07 00:30) 35 was the screen's edge while she ran: the player saw no teleport land
        this.lookVanishFx = 4;
        this.lookAppearFx = 2;
        this.lookTrailFx = 5;
        this.lookVanishTime = 0.7;
        this.lookAppearTime = 0.5;
        this.lookDashIn = true;
        this.lookDashSide = 7.0;
        this.lookDashSpeed = 2.5;
        this.lookPath = true;
        this.lookFlashStep = true;
        this.lookTrailAll = true;
        this.lookTrailGap = 0.15;
        this.lookBodyFx = 1;
        this.lookWorldFx = 0;
        this.lookGhosts = true;
        this.lookEsde = false;   // (20:50) the player prefers Sandevistan Addons' look
        this.lookBodyTrail = true;
        this.lookFast = true;
        this.lookFastSpeed = 7.0;
        this.ignoredLog = true;
        this.deadeyeGuard = true;
        this.toughLog = true;
        this.toughHits = 6;
        this.chromeOn = true;
        this.chromeFlash = true;
        this.chromeRadar = true;
        this.chromeAwacs = true;
        this.chromeThreat = true;
        this.chromeMerge = true;
        this.chromeReach = 60.0;
        this.chromeShare = 100.0;
        this.chromeCamoUnseen = true;
        this.chromeFlashSnap = true;
        this.chromeRadarChase = true;
        this.chromeLog = true;
        this.rushOn = true;
        this.rushFrom = 4.0;
        this.rushReach = 30.0;
        this.rushRelease = 2.5;
        this.rushShare = 0.5;
        this.rushJuice = 1.25;
        this.rushRest = 3.0;
        this.rushZig = true;
        this.snapOn = true;
        this.snapSpeed = 2.0;
        this.snapTime = 0.4;
        this.feintOn = true;
        this.feintChance = 0.35;
        this.feintShow = 0.3;
        this.crossOn = true;
        this.crossChance = 0.4;
        this.pairOn = true;
        this.pairChance = 0.5;
        this.pairAngle = 40.0;
        this.peekFlashOn = true;
        this.peekFlashChance = 0.5;
        this.peekFlashRest = 20.0;
        this.peekFlashLead = 1.0;
        this.avoidActiveRest = 1.5;   // 0.5 until 2026-12-04 (the player: "too much in-place avoiding")
        this.avoidChance = 0.5;
        this.flankOn = true;
        this.flankRadius = 8.0;
        this.flankAngle = 100.0;
        this.flankSeconds = 7.0;
        this.flankMaxPath = 60.0;
        this.postureName = "standard";
        this.postureWalk = 1.0;
        this.postureSprint = 1.0;
    }

    // ------------------------------------------------------------------ settings from the EnemyTactics menu
    public func ConfigureBreach(on: Bool, minFighters: Int32, holdSeconds: Float, unseenSeconds: Float, cooldown: Float, breachers: Int32, breachersBig: Int32, unseenShare: Float) -> Void {
        this.Defaults();
        this.breachOn = on;
        this.minFighters = minFighters;
        this.holdSeconds = holdSeconds;
        this.unseenSeconds = unseenSeconds;
        this.cooldown = cooldown;
        this.breachers = breachers;
        this.breachersBig = breachersBig;
        this.unseenShare = unseenShare;
    }

    public func ConfigureGait(on: Bool, near: Float, walk: Float, sprint: Float) -> Void {
        this.Defaults();
        this.gaitOn = on;
        this.gaitNear = near;
        this.gaitWalk = walk;
        this.gaitSprint = sprint;
    }

    public func ConfigureTemperaments(on: Bool) -> Void {
        this.Defaults();
        this.factionOn = on;
    }

    public func ConfigureOfficers(on: Bool, cooldownMult: Float, extra: Int32, shock: Float, leaderless: Float, leaderlessMult: Float, stayBack: Bool, elites: Bool) -> Void {
        this.Defaults();
        this.officersOn = on;
        this.officerCooldown = cooldownMult;
        this.officerExtra = extra;
        this.officerShock = shock;
        this.leaderless = leaderless;
        this.leaderlessCooldown = leaderlessMult;
        this.officersBack = stayBack;
        this.elitesLead = elites;
    }

    public func ConfigureDoctrine(on: Bool) -> Void {
        this.Defaults();
        this.doctrineOn = on;
    }

    public func ConfigurePunish(on: Bool, reload: Bool, heal: Bool, hack: Bool, pushers: Int32, range: Float, seconds: Float, cooldown: Float) -> Void {
        this.Defaults();
        this.punishOn = on;
        this.punishReload = reload;
        this.punishHeal = heal;
        this.punishHack = hack;
        this.punishPushers = pushers;
        this.punishRange = range;
        this.punishSeconds = seconds;
        this.punishCooldown = cooldown;
    }

    public func ConfigureKillZone(on: Bool, deaths: Int32, radius: Float, window: Float, lock: Float) -> Void {
        this.Defaults();
        this.zoneOn = on;
        this.zoneDeaths = deaths;
        this.zoneRadius = radius;
        this.zoneWindow = window;
        this.zoneLock = lock;
    }

    public func ConfigureResolve(commit: Bool, health: Float, cooldown: Float, fallback: Bool, left: Int32, from: Int32) -> Void {
        this.Defaults();
        this.commitOn = commit;
        this.commitHealth = health;
        this.commitCooldown = cooldown;
        this.fallbackOn = fallback;
        this.fallbackLeft = left;
        this.fallbackFrom = from;
    }

    public func ConfigurePlaystyle(on: Bool, sniper: Bool, close: Bool, hacker: Bool, cloak: Bool, slow: Bool) -> Void {
        this.Defaults();
        this.styleOn = on;
        this.styleSniper = sniper;
        this.styleClose = close;
        this.styleHacker = hacker;
        this.styleCloak = cloak;
        this.styleSlow = slow;
    }

    public func ConfigureWounded(on: Bool) -> Void {
        this.Defaults();
        this.woundedOn = on;
    }

    public func ConfigureReload(on: Bool, below: Float, rest: Float) -> Void {
        this.Defaults();
        this.reloadOn = on;
        this.reloadBelow = below;
        this.reloadRest = rest;
    }

    public func ConfigureGrenade(on: Bool, wait: Float, rest: Float) -> Void {
        this.Defaults();
        this.grenadeOn = on;
        this.grenadeWait = wait;
        this.grenadeRest = rest;
    }

    public func ConfigureCheckIn(on: Bool, seconds: Float, warn: Bool, warnAt: Float, rest: Float) -> Void {
        this.Defaults();
        this.checkOn = on;
        this.checkSeconds = seconds;
        this.checkWarn = warn;
        this.checkWarnAt = warnAt;
        this.checkRest = rest;
    }

    public func ConfigureEvade(hop: Bool, rest: Float, bend: Bool) -> Void {
        this.Defaults();
        this.evadeHop = hop;
        this.evadeRest = rest;
        this.evadeBend = bend;
    }

    // (2026-12-01 21:30) the dodge when V aims: Evade.reds for the sidestep, MbaiBridge.reds for MBAI's hops and strafes
    public func ConfigureDodge(aim: Bool, gap: Float, react: Float, hopScale: Float, strafeScale: Float) -> Void {
        this.Defaults();
        this.evadeAim = aim;
        this.evadeGap = gap;
        this.evadeReact = react;
        this.hopScale = hopScale;
        this.strafeScale = strafeScale;
    }

    // (2026-12-02 00:10, "sprint more") GaitMix.reds: the moves without a line of fire, and the rings
    public func ConfigureMoves(blindSprint: Float, ringRun: Float) -> Void {
        this.Defaults();
        this.gaitBlindSprint = blindSprint;
        this.gaitRingRun = ringRun;
    }

    public func CountMove(kind: Int32, fast: Bool) -> Void {
        if kind == 1 {
            this.lfBlindMoves += 1;
            if fast {
                this.lfBlindFast += 1;
            }
        } else {
            this.lfRingMoves += 1;
            if fast {
                this.lfRingFast += 1;
            }
        }
    }

    // (2026-12-02, next round item A) Blindside.reds
    public func ConfigureBlind(on: Bool, rest: Float, gap: Float, most: Int32, angle: Float, sandySpeed: Float, keren: Bool, dash: Bool) -> Void {
        this.Defaults();
        this.blindOn = on;
        this.blindRest = rest;
        this.blindGap = gap;
        this.blindMax = most;
        this.blindAngle = angle;
        this.blindSandySpeed = sandySpeed;
        this.blindKeren = keren;
        this.blindDash = dash;
    }

    public func ConfigureJiggle(on: Bool, most: Int32, idle: Float, minStep: Float, maxStep: Float, pauseMin: Float, pauseMax: Float) -> Void {
        this.Defaults();
        this.jiggleOn = on;
        this.jiggleMax = most;
        this.jiggleIdle = idle;
        this.jiggleMinStep = minStep;
        this.jiggleMaxStep = MaxF(minStep, maxStep);
        this.jigglePauseMin = pauseMin;
        this.jigglePauseMax = MaxF(pauseMin, pauseMax);
    }

    // (2026-12-05 18:45) four calls, at most 7 parameters each: one call of 21 from CET's Lua killed the game at the main
    // menu without a crash report (the settings push, right after the fade line). The calls that always worked have 12 at most.
    public func ConfigureDuel(on: Bool, near: Float, aimAngle: Float, gameShare: Float, sandySpeed: Float, help: Bool, lunge: Bool) -> Void {
        this.Defaults();
        this.duelOn = on;
        this.duelNear = near;
        this.duelAimAngle = aimAngle;
        this.duelGameShare = gameShare;
        this.duelSandySpeed = sandySpeed;
        this.duelHelp = help;
        this.duelLunge = lunge;
    }

    public func ConfigureDuelRank(react0: Float, react1: Float, react2: Float, chain0: Int32, chain1: Int32, chain2: Int32) -> Void {
        this.Defaults();
        this.duelReact0 = react0;
        this.duelReact1 = react1;
        this.duelReact2 = react2;
        this.duelChain0 = Max(1, chain0);
        this.duelChain1 = Max(1, chain1);
        this.duelChain2 = Max(1, chain2);
    }

    public func ConfigureDuelPace(gap0: Float, gap1: Float, gap2: Float, burst0: Float, burst1: Float, burst2: Float) -> Void {
        this.Defaults();
        this.duelGap0 = gap0;
        this.duelGap1 = gap1;
        this.duelGap2 = gap2;
        this.duelBurst0 = burst0;
        this.duelBurst1 = burst1;
        this.duelBurst2 = burst2;
    }

    public func ConfigureDuelBehind(melee: Float, other: Float, fireWait: Float, stand: Float, mbaiHold: Float) -> Void {
        this.Defaults();
        this.duelBehindMelee = melee;
        this.duelBehindOther = other;
        this.duelFireWait = fireWait;
        this.duelStand = stand;
        this.duelMbaiHold = mbaiHold;
    }

    // (2026-12-05 23:00) 11 values (at most 12 per call from Lua)
    // (2026-12-13) the focus-whoosh mute moved to NGO - personal (LocalFixes_Personal\FireSound.reds)
    public func ConfigureQuiet(ignoredLog: Bool, deadeyeGuard: Bool, toughLog: Bool, toughHits: Int32) -> Void {
        this.ignoredLog = ignoredLog;
        this.deadeyeGuard = deadeyeGuard;
        this.toughLog = toughLog;
        this.toughHits = Max(2, toughHits);
        // (the guard runs on the status-effect job thread: it reads its switch from V, not from this system)
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance()) as PlayerPuppet;
        if IsDefined(player) {
            player.m_lfDeadeyeFree = !deadeyeGuard;
        }
    }

    // (12-06 19:00) Chrome.reds: 12 values (the most one call from Lua may carry)
    public func ConfigureChrome(on: Bool, flash: Bool, radar: Bool, awacs: Bool, threat: Bool, merge: Bool, reach: Float, share: Float, camoUnseen: Bool, flashSnap: Bool, radarChase: Bool, log: Bool) -> Void {
        this.Defaults();
        let share2: Float = ClampF(share, 0.0, 100.0);
        if NotEquals(on, this.chromeOn) || NotEquals(flash, this.chromeFlash) || NotEquals(radar, this.chromeRadar) || NotEquals(awacs, this.chromeAwacs)
            || NotEquals(threat, this.chromeThreat) || AbsF(share2 - this.chromeShare) > 0.01 {
            this.m_chromeGen += 1;   // every enemy is decided again (ours taken off first)
        }
        this.chromeOn = on;
        this.chromeFlash = flash;
        this.chromeRadar = radar;
        this.chromeAwacs = awacs;
        this.chromeThreat = threat;
        this.chromeMerge = merge;
        this.chromeReach = ClampF(reach, 20.0, 120.0);
        this.chromeShare = share2;
        this.chromeCamoUnseen = camoUnseen;
        this.chromeFlashSnap = flashSnap;
        this.chromeRadarChase = radarChase;
        this.chromeLog = log;
    }

    public func ConfigureDuelMove(strafe: Bool, idle: Float, strafeScale: Float, shotReact: Bool, shot0: Float, shot1: Float, shot2: Float, hit1: Float, hit2: Float, shotAngle: Float, log: Bool) -> Void {
        this.Defaults();
        this.duelStrafe = strafe;
        this.duelIdle = MaxF(0.2, idle);
        this.duelStrafeScale = ClampF(strafeScale, 0.05, 1.0);
        this.duelShotReact = shotReact;
        this.duelShotChance0 = shot0;
        this.duelShotChance1 = shot1;
        this.duelShotChance2 = shot2;
        this.duelHitDodge1 = hit1;
        this.duelHitDodge2 = hit2;
        this.duelShotAngle = shotAngle;
        this.duelLog = log;
    }

    // (2026-12-06) the duel's reach (6 values)
    public func ConfigureDuelReach(engaged: Bool, engagedRange: Float, engagedWindow: Float, aimWidth: Float, lostTime: Float, far: Float) -> Void {
        this.Defaults();
        this.duelEngaged = engaged;
        this.duelEngagedRange = MaxF(5.0, engagedRange);
        this.duelEngagedWindow = ClampF(engagedWindow, 0.5, 10.0);
        this.duelAimWidth = ClampF(aimWidth, 0.0, 3.0);
        this.duelLostTime = ClampF(lostTime, 1.0, 20.0);
        this.duelFar = MaxF(15.0, far);
    }

    // (2026-12-06) Phase 4 items 6 + 9: commit-rush and the two-on-one pin (8 values)
    public func ConfigureDuelCommit(commit: Bool, chance: Float, rest: Float, pin: Bool, pinCount: Int32, pinSpeed: Float, pinTime: Float, pinRest: Float) -> Void {
        this.Defaults();
        this.duelCommit = commit;
        this.duelCommitChance = ClampF(chance, 0.0, 1.0);
        this.duelCommitRest = MaxF(1.0, rest);
        this.duelPin = pin;
        this.duelPinCount = Max(1, pinCount);
        this.duelPinSpeed = ClampF(pinSpeed, 1.0, 3.0);
        this.duelPinTime = ClampF(pinTime, 0.2, 3.0);
        this.duelPinRest = MaxF(0.3, pinRest);
    }

    // (12-06 02:22) item 10, first part (Pursuit.reds)
    public func ConfigurePursuit(log: Bool, keep: Bool, keepTime: Float, keepFar: Float, fire: Bool, snapChance: Float, startSpeed: Float, minLog: Float) -> Void {
        this.Defaults();
        this.pursuitLog = log;
        this.pursuitKeep = keep;
        this.pursuitKeepTime = ClampF(keepTime, 1.0, 30.0);
        this.pursuitKeepFar = ClampF(keepFar, 30.0, 150.0);
        this.pursuitFire = fire;
        this.pursuitSnapChance = ClampF(snapChance, 0.0, 1.0);
        this.pursuitStartSpeed = ClampF(startSpeed, 1.5, 8.0);
        this.pursuitMinLog = ClampF(minLog, 2.0, 30.0);
    }

    // (12-06 02:55) 10b: the tail and the cut-off (Pursuit.reds)
    public func ConfigurePursuitMove(tail: Bool, tailMax: Int32, tailLead: Float, tailLeg: Float, tailWindow: Float, tailChance: Float, cut: Bool, cutMax: Int32, cutLead: Float, cutRange: Float) -> Void {
        this.Defaults();
        this.pursuitTail = tail;
        this.pursuitTailMax = Max(1, Min(6, tailMax));
        this.pursuitTailLead = ClampF(tailLead, 0.0, 1.5);
        this.pursuitTailLeg = ClampF(tailLeg, 0.3, 2.0);
        this.pursuitTailWindow = ClampF(tailWindow, 0.3, 3.0);
        this.pursuitTailChance = ClampF(tailChance, 0.0, 1.0);
        this.pursuitCut = cut;
        this.pursuitCutMax = Max(1, Min(4, cutMax));
        this.pursuitCutLead = ClampF(cutLead, 0.5, 4.0);
        this.pursuitCutRange = ClampF(cutRange, 10.0, 60.0);
    }

    // (12-07, 10c) P6 move up, P7 the arrival push (Pursuit.reds): 10 values
    public func ConfigurePursuitUp(up: Bool, upMax: Int32, upFar: Float, upLen: Float, upView: Float, arrive: Bool, arriveMin: Float, fast: Float, street: Float, cautious: Float) -> Void {
        this.Defaults();
        this.pursuitUp = up;
        this.pursuitUpMax = Max(1, Min(6, upMax));
        this.pursuitUpFar = ClampF(upFar, 10.0, 60.0);
        this.pursuitUpLen = ClampF(upLen, 6.0, 20.0);
        this.pursuitUpView = ClampF(upView, 5.0, 45.0);
        this.pursuitArrive = arrive;
        this.pursuitArriveMin = ClampF(arriveMin, 4.0, 30.0);
        this.pursuitArriveFast = ClampF(fast, 0.1, 1.0);
        this.pursuitArriveStreet = ClampF(street, 0.1, 1.0);
        this.pursuitArriveCautious = ClampF(cautious, 0.1, 1.0);
    }

    // (12-06 03:10) P9 the blink (Pursuit.reds)
    public func ConfigurePursuitBlink(on: Bool, keren: Bool, most: Int32, rest: Float, flee: Float, side: Float, spread: Float, far: Float, aim: Float, giveUp: Float) -> Void {
        this.Defaults();
        this.pursuitBlink = on;
        this.pursuitBlinkKeren = keren;
        this.pursuitBlinkMax = Max(1, Min(6, most));
        this.pursuitBlinkRest = ClampF(rest, 1.0, 60.0);
        this.pursuitBlinkFlee = ClampF(flee, 0.5, 10.0);
        this.pursuitBlinkSide = ClampF(side, 1.5, 10.0);
        this.pursuitBlinkSpread = ClampF(spread, 0.0, 8.0);
        this.pursuitBlinkFar = ClampF(far, 6.0, 60.0);
        this.pursuitBlinkAim = ClampF(aim, 0.0, 1.0);
        this.pursuitBlinkGiveUp = ClampF(giveUp, 4.0, 300.0);
    }

    // (12-06 03:20) the blink chains (Pursuit.reds)
    public func ConfigurePursuitChain(low: Int32, mid: Int32, high: Int32, gap: Float, hold: Float, fire: Float, lead: Float, view: Float) -> Void {
        this.Defaults();
        this.teleportView = view <= 0.0 ? 0.0 : ClampF(view, 15.0, 60.0);   // (19:20) teleports land in her view
        this.pursuitChainFire = ClampF(fire, 0.0, 5.0);
        this.pursuitBlinkLead = ClampF(lead, 0.0, 2.0);
        this.pursuitChainLow = Max(1, Min(20, low));
        this.pursuitChainMid = Max(1, Min(50, mid));
        this.pursuitChainHigh = Max(1, Min(100, high));
        this.pursuitChainGap = ClampF(gap, 0.0, 3.0);
        this.pursuitChainHold = ClampF(hold, 0.0, 180.0);
    }

    // (2026-12-06 20:00) the menu's test of every look (Look.reds)
    public func LookTest() -> Void {
        LFLook.Test(this);
    }

    // (2026-12-06 19:50) Look.reds: 12 values
    public func ConfigureLook(vanishFx: Int32, appearFx: Int32, trailFx: Int32, vanishTime: Float, appearTime: Float, dashIn: Bool, dashSide: Float,
        dashSpeed: Float, path: Bool, flashStep: Bool, trailAll: Bool, trailGap: Float) -> Void {
        this.Defaults();
        this.lookVanishFx = Max(0, Min(4, vanishFx));
        this.lookAppearFx = Max(0, Min(4, appearFx));
        this.lookTrailFx = Max(0, Min(5, trailFx));
        this.lookVanishTime = ClampF(vanishTime, 0.1, 2.0);
        this.lookAppearTime = ClampF(appearTime, 0.1, 2.0);
        this.lookDashIn = dashIn;
        this.lookDashSide = ClampF(dashSide, 3.0, 15.0);
        this.lookDashSpeed = ClampF(dashSpeed, 1.0, 5.0);
        this.lookPath = path;
        this.lookFlashStep = flashStep;
        this.lookTrailAll = trailAll;
        this.lookTrailGap = ClampF(trailGap, 0.05, 1.0);
    }

    // (2026-12-06 20:40) Look.reds, second call: 5 values
    public func ConfigureLookBody(body: Int32, world: Int32, ghosts: Bool, esde: Bool, bodyTrail: Bool, fast: Bool, fastSpeed: Float) -> Void {
        this.Defaults();
        this.lookBodyFx = Max(0, Min(6, body));
        this.lookWorldFx = Max(0, Min(3, world));
        this.lookGhosts = ghosts;
        this.lookEsde = esde;
        this.lookBodyTrail = bodyTrail;
        this.lookFast = fast;
        this.lookFastSpeed = ClampF(fastSpeed, 4.0, 20.0);
    }

    public func ConfigureRush(on: Bool, from: Float, reach: Float, release: Float, share: Float, juice: Float, rest: Float, zig: Bool) -> Void {
        this.Defaults();
        this.rushOn = on;
        this.rushFrom = from;
        this.rushReach = reach;
        this.rushRelease = release;
        this.rushShare = share;
        this.rushJuice = juice;
        this.rushRest = rest;
        this.rushZig = zig;
    }

    public func ConfigurePeeks(feint: Bool, feintChance: Float, feintShow: Float, cross: Bool, crossChance: Float, pair: Bool, pairChance: Float,
        pairAngle: Float, flash: Bool, flashChance: Float, flashRest: Float, flashLead: Float) -> Void {
        this.Defaults();
        this.feintOn = feint;
        this.feintChance = feintChance;
        this.feintShow = feintShow;
        this.crossOn = cross;
        this.crossChance = crossChance;
        this.pairOn = pair;
        this.pairChance = pairChance;
        this.pairAngle = pairAngle;
        this.peekFlashOn = flash;
        this.peekFlashChance = flashChance;
        this.peekFlashRest = flashRest;
        this.peekFlashLead = flashLead;
    }

    public func ConfigureSnap(on: Bool, speed: Float, time: Float) -> Void {
        this.Defaults();
        this.snapOn = on;
        this.snapSpeed = speed;
        this.snapTime = time;
    }

    public func ConfigureWeave(on: Bool, chance: Float, time: Float, most: Int32, rest: Float) -> Void {
        this.Defaults();
        this.weaveOn = on;
        this.weaveChance = chance;
        this.weaveTime = time;
        this.weaveMax = most;
        this.weaveRest = rest;
    }

    public func ConfigureExpose(on: Bool, quiet: Float, grace: Float, rest: Float, most: Int32, aim: Float) -> Void {
        this.Defaults();
        this.exposeAim = aim;
        this.exposeOn = on;
        this.exposeQuiet = quiet;
        this.exposeGrace = grace;
        this.exposeRest = rest;
        this.exposeMax = most;
    }

    public func ConfigureStrike(on: Bool, rest: Float, gap: Float, hold: Float, speed: Float, keren: Bool, holdOther: Float) -> Void {
        this.Defaults();
        this.strikeHoldOther = holdOther;
        this.strikeOn = on;
        this.strikeRest = rest;
        this.strikeGap = gap;
        this.strikeHold = hold;
        this.strikeSpeed = speed;
        this.strikeKeren = keren;
    }

    // (Orders.reds) at most this share of the fighters on our orders at once; 1 = no limit
    public func ConfigureOrders(share: Float, foreign: Bool, fightsV: Bool, look: Float) -> Void {
        this.Defaults();
        this.orderShare = share;
        this.foreignOn = foreign;
        this.fightsVOn = fightsV;
        this.lookNear = look;
    }

    public func ConfigureAvoid(on: Bool, activeRest: Float, chance: Float) -> Void {
        this.Defaults();
        this.avoidSandy = on;
        this.avoidActiveRest = activeRest;
        this.avoidChance = ClampF(chance, 0.0, 1.0);
    }

    public func ConfigureMelee(on: Bool, from: Float) -> Void {
        this.Defaults();
        this.meleeOn = on;
        this.meleeFrom = from;
    }

    public func ConfigureFlank(on: Bool, radius: Float, angle: Float, seconds: Float, maxPath: Float) -> Void {
        this.Defaults();
        this.flankOn = on;
        this.flankRadius = radius;
        this.flankAngle = angle;
        this.flankSeconds = seconds;
        this.flankMaxPath = maxPath;
    }

    // ------------------------------------------------------------------ what happened
    public func Event(text: String) -> Void {
        this.m_events += 1;
        this.m_last = text;
        ArrayPush(this.m_eventLog, text);
        if ArraySize(this.m_eventLog) > 32 {
            ArrayErase(this.m_eventLog, 0);
        }
    }

    // event number n (1 = the first of this session), or "" when it is no longer kept (the last 32 are)
    public func EventText(n: Int32) -> String {
        let i: Int32 = n - 1 - (this.m_events - ArraySize(this.m_eventLog));
        if i < 0 || i >= ArraySize(this.m_eventLog) {
            return "";
        }
        return this.m_eventLog[i];
    }

    public func Events() -> Int32 = this.m_events;
    public func LastEvent() -> String = this.m_last;
    // (the names the first version of the log reader used)
    public func Count() -> Int32 = this.m_events;
    public func Last() -> String = this.m_last;

    // Why no breach started this second. One counter per reason, so a play session shows where the time went:
    //   0 resting  1 squad too small  2 nobody to send  3 officer just fell  4 V keeps moving  5 too many see V
    //   6 fell back  7 held by V's cloak / slowed time  8 this faction only comes when V is blinded
    //   9 the breach is ready and waits for its grenade
    private func Why(reason: Int32, fighters: Int32, seeing: Int32, sendable: Int32, doctrine: String, now: Float) -> Void {
        if ArraySize(this.m_why) < 10 {
            ArrayResize(this.m_why, 10);
        }
        if reason >= 0 && reason < 10 {
            this.m_why[reason] += 1;
        }
        this.m_status = IntToString(fighters) + " fighting (" + IntToString(seeing) + " see V), " + IntToString(sendable) + " could be sent, " + this.m_squadLine + " -> " + doctrine
            + ", posture " + this.postureName + ", " + LFOfficers.Word(this, now) + " | seconds without a breach because: resting " + IntToString(this.m_why[0])
            + ", squad too small " + IntToString(this.m_why[1]) + ", nobody to send " + IntToString(this.m_why[2]) + ", officer just fell " + IntToString(this.m_why[3])
            + ", V keeps moving " + IntToString(this.m_why[4]) + ", too many see V " + IntToString(this.m_why[5]) + ", fell back " + IntToString(this.m_why[6])
            + ", V cloaked or time slowed " + IntToString(this.m_why[7]) + ", faction waits for a blinded V " + IntToString(this.m_why[8])
            + ", waiting for the grenade " + IntToString(this.m_why[9]);
    }

    // the fight as the last look saw it, and where the seconds without a breach went (empty out of combat)
    public func Status() -> String {
        // (2026-12-02 21:40) no V in the world = the session is ending or a save is loading: the last fight's squad is stale
        let vNow: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if !this.inCombat || !IsDefined(vNow) || !vNow.IsAttached() {
            return "";
        }
        let cover: String = " | in cover now " + IntToString(this.lfCoverNow) + ", in cover " + IntToString(this.lfCoverSeconds) + " of "
            + IntToString(this.lfFighterSeconds) + " fighter-seconds since the load; at a shooting spot " + IntToString(this.lfSpotSeconds)
            + ", heading to a cover " + IntToString(this.lfHeadSeconds) + ", in the open " + IntToString(this.lfOpenSeconds);
        // (Sight.reds) the conditions, and one fighter's live sight shapes against the records
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if IsDefined(player) && player.IsAttached() {
            cover += " | conditions: " + LFSight.Conditions(player.GetGame(), player) + LFSight.Sample(this, player);
        }
        // (the shot check, 2026-12-02) did the open-ground rule see V's shots, and through which of the two
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        cover += " | V's shots: last " + (this.lfVShotAt > 0.0 && now >= this.lfVShotAt ? IntToString(RoundF(now - this.lfVShotAt)) + " s ago" : "never") + ", by the trigger "
            + IntToString(this.lfVTriggerShots) + ", by the magazine " + IntToString(this.lfVMagShots) + ", counted as shooting " + IntToString(this.lfVHotSeconds) + " s";
        if IsDefined(this.cost) {
            return this.m_status + cover + LFSquadLook.Line(this) + this.cost.Line();
        }
        return this.m_status + cover + LFSquadLook.Line(this);
    }

    // (GaitMix.reds: an enemy chasing V from farther away than the look reaches is one the modules cannot see)
    public func NoteGaitDistance(distance: Float) -> Void {
        if distance > this.scanRadius {
            this.m_gaitFar += 1;
        }
    }

    public func CountTopUp() -> Void {
        this.m_topups += 1;
    }

    public func CountGrenade() -> Void {
        this.m_grenades += 1;
    }

    public func CountLateGrenade() -> Void {
        this.m_grenadesLate += 1;
    }

    public func CountHop() -> Void {
        this.m_hops += 1;
    }

    public func CountBend() -> Void {
        this.m_bends += 1;
    }

    public func CountMeleeRush() -> Void {
        this.m_meleeRush += 1;
    }

    public func CountTopUpDone() -> Void {
        this.m_topupsDone += 1;
    }

    public func CountFlankWhy(why: Int32) -> Void {
        if ArraySize(this.m_flankWhy) < 9 {
            ArrayResize(this.m_flankWhy, 9);
        }
        if why >= 0 && why < 9 {
            this.m_flankWhy[why] += 1;
        }
    }

    private func FlankWhyLine() -> String {
        if ArraySize(this.m_flankWhy) < 9 {
            return "";
        }
        return ", not sent around because: no walkable side spot " + IntToString(this.m_flankWhy[2]) + ", already there " + IntToString(this.m_flankWhy[3] + this.m_flankWhy[1])
            + ", kill zone " + IntToString(this.m_flankWhy[4]) + ", no route " + IntToString(this.m_flankWhy[5]) + ", route too long " + IntToString(this.m_flankWhy[6])
            + ", order refused " + IntToString(this.m_flankWhy[7]) + ", six already out " + IntToString(this.m_flankWhy[8]);
    }

    public func CountFlank(arrived: Bool) -> Void {
        if arrived {
            this.m_flankArrived += 1;
        } else {
            this.m_flankLate += 1;
        }
    }

    public func CountGait(gait: Int32) -> Void {
        if gait == 2 {
            this.m_sprint += 1;
        } else if gait == 1 {
            this.m_run += 1;
        } else {
            this.m_walk += 1;
        }
    }

    public func GaitLine() -> String {
        return "gait: walk " + IntToString(this.m_walk) + " / run " + IntToString(this.m_run) + " / sprint " + IntToString(this.m_sprint)
            + ", breaches " + IntToString(this.m_breaches) + ", faction temperaments set: " + IntToString(this.m_settled)
            + ", moves from beyond the look: " + IntToString(this.m_gaitFar)
            + ", early reloads " + IntToString(this.m_topups) + " told / " + IntToString(this.m_topupsDone) + " started, grenades thrown on order "
            + IntToString(this.m_grenades) + " in time / " + IntToString(this.m_grenadesLate) + " late, sent around: " + IntToString(this.m_flankArrived)
            + " arrived / " + IntToString(this.m_flankLate) + " ran out of time, melee sprints " + IntToString(this.m_meleeRush)
            + ", sidesteps " + IntToString(this.m_hops) + LFEvade.Line(this) + LFSandyAvoid.Line(this) + LFBlind.Line(this) + LFStrike.Line(this) + LFDiscipline.Line(this) + LFWeave.Line(this) + LFJiggle.Line(this) + LFDuel.Line(this) + LFRush.Line(this) + LFPursuit.Line(this) + LFChrome.Line(this) + LFLook.Line(this) + ", sprints without a line of fire " + IntToString(this.lfBlindFast) + " of "
            + IntToString(this.lfBlindMoves) + ", ring moves run " + IntToString(this.lfRingFast) + " of " + IntToString(this.lfRingMoves)
            + ", curved approaches " + IntToString(this.m_bends) + LFForeign.Line(this) + this.FlankWhyLine();
    }

    // the session ends (a save loads, the game quits to the menu): let go of every world effect of ours first
    private final func OnPlayerDetach(player: ref<PlayerPuppet>) -> Void {
        LFLook.LetGoAll(this);
    }

    // ------------------------------------------------------------------ the tick
    private final func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
        this.Defaults();
        this.m_gen += 1;
        this.m_anchorSince = 0.0;
        this.m_unseenSince = 0.0;
        this.m_nextAllowed = 0.0;
        this.m_wasBlind = false;
        this.inCombat = false;
        this.leaderAlive = false;
        this.leaderKnown = false;
        this.leaderLostAt = 0.0;
        this.punishNext = 0.0;
        this.zoneUntil = 0.0;
        this.peak = 0;
        this.fellBack = false;
        this.commitNext = 0.0;
        this.lfOtherMod = 0;
        this.lfOtherFight = 0;
        this.lfOtherHeld = 0;
        this.lfCeHeld = 0;
        this.postureName = "standard";
        this.postureWalk = 1.0;
        this.postureSprint = 1.0;
        ArrayClear(this.hacksAt);
        ArrayClear(this.nearNpc);
        ArrayClear(this.nearDist);
        ArrayClear(this.marked);
        ArrayClear(this.markedUntil);
        ArrayClear(this.alive);
        ArrayClear(this.deathPos);
        ArrayClear(this.deathAt);
        this.m_evadeTicking = false;
        this.evadeNext = 0.0;
        LFEvade.Reset(this);
        this.reloadNext = 0.0;
        this.grenadeCmd = null;
        this.grenadeThrower = null;
        this.grenadeThrownAt = 0.0;
        this.grenadeNext = 0.0;
        this.grenadeLate = null;
        LFCheckIn.Reset(this);
        this.checkRestUntil = 0.0;
        ArrayClear(this.flankNpc);
        ArrayClear(this.flankCmd);
        ArrayClear(this.flankUntil);
        this.cost = LFCost.Make();
        this.lfStrikeTicking = false;
        LFStrike.Recall(this);
        LFBlind.Recall(this);
        LFDiscipline.Recall(this);
        LFWeave.Recall(this);
        LFJiggle.Recall(this);
        LFDuel.Recall(this);
        LFRush.Recall(this);
        this.lfDuelTicking = false;
        this.lfDuelHelpNext = 0.0;
        this.lfVBusyAt = 0.0;
        // (2026-12-02 21:50) timers from the old clock: a value ahead of the new clock would hold for minutes
        this.lfBlindNextAny = 0.0;
        this.lfStrikeNextAny = 0.0;
        this.lfPeekFlashNext = 0.0;
        this.lfVShotAt = 0.0;
        this.lfVTriggerAt = 0.0;
        this.lfDuelShotSeen = 0.0;
        this.lfDuelTickAt = 0.0;
        this.lfDuelPinNext = 0.0;
        // (12-06 02:22) the pursuit's track and timers from the old clock
        ArrayClear(this.pvPos);
        ArrayClear(this.pvT);
        this.pvMoving = false;
        this.pvFastSince = 0.0;
        this.pvSlowSince = 0.0;
        this.pvEndAt = 0.0;
        this.pvPend = false;
        this.pvSnapNext = 0.0;
        this.pvHighSince = 0.0;
        this.pvHighNext = 0.0;
        this.pvGapNext = 0.0;
        this.pvGuessNext = 0.0;
        this.pvCutRel = 0.0;
        this.pvSeenAt = 0.0;
        this.pvNear0Rel = 0.0;
        this.pvBlinkNext = 0.0;
        this.pvBlinkNoted = 0.0;
        this.pvChaseAt = 0.0;
        this.pvChaseLast = 0.0;
        this.pvGaveUp = false;
        LFPursuit.Recall(this);   // (10b) cut-off runners
        this.scOn = false;   // (Score.reds) a fight from before the load is not scored
        this.Schedule();
    }

    // (Evade.reds) the look at the enemy under V's crosshair: three times a second, only while a fight is on
    // (Strike.reds) every 0.1 s while a hit-and-run runs
    public func ScheduleStrike() -> Void {
        if this.lfStrikeTicking {
            return;
        }
        this.lfStrikeTicking = true;
        let tick: ref<LFStrikeTick> = new LFStrikeTick();
        tick.sys = this;
        tick.gen = this.m_gen;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(tick, 0.1, false);
    }

    public func StrikeTick(gen: Int32) -> Void {
        this.lfStrikeTicking = false;
        if gen != this.m_gen {
            return;
        }
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
        let strikes: Bool = LFStrike.Fast(this, player, now);
        let weaves: Bool = LFWeave.Fast(this, player, now);
        let jiggles: Bool = LFJiggle.Fast(this, player, now);
        if strikes || weaves || jiggles {
            this.ScheduleStrike();
        }
    }

    private func ScheduleEvade() -> Void {
        let tick: ref<LFEvadeTick> = new LFEvadeTick();
        tick.sys = this;
        tick.gen = this.m_gen;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(tick, 0.3, false);
    }

    public func EvadeTick(gen: Int32) -> Void {
        if gen != this.m_gen || !this.inCombat || !this.evadeHop {
            this.m_evadeTicking = false;
            return;
        }
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if IsDefined(player) && player.IsAttached() {
            let t0: Double = LFCost.Now();
            LFEvade.Look(this, player, EngineTime.ToFloat(GameInstance.GetSimTime(player.GetGame())));
            if IsDefined(this.cost) {
                this.cost.Look(t0);
            }
        }
        this.ScheduleEvade();
    }

    // (Duel.reds) every 0.1 s while a fight is on and the duel is switched on
    private func ScheduleDuel() -> Void {
        let tick: ref<LFDuelTick> = new LFDuelTick();
        tick.sys = this;
        tick.gen = this.m_gen;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(tick, 0.1, false);
    }

    public func DuelTick(gen: Int32) -> Void {
        if gen != this.m_gen {
            return;
        }
        if !this.inCombat || (!this.duelOn && !this.rushOn) {
            LFDuel.Close(this, EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance())));   // (23:00) the duels' log lines
            LFDuel.Recall(this);
            LFRush.Recall(this);
            LFPursuit.Recall(this);
            LFPursuit.Forget(this);
            LFLook.Recall(this);
            this.lfDuelTicking = false;
            return;
        }
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if IsDefined(player) && player.IsAttached() {
            let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(player.GetGame()));
            // (12-06 02:22) item 10: V's track, before the duel reads it
            if this.pursuitLog || this.pursuitKeep || this.pursuitFire || this.pursuitTail || this.pursuitCut || this.pursuitBlink || this.pursuitUp || this.pursuitArrive {
                LFPursuit.Track(this, player, now);   // (16:15, review) the blink alone needs her track too
            } else {
                LFPursuit.Forget(this);
            }
            LFPursuit.Cuts(this, player, now);   // (12-06 02:55, 10b) the cut-off runners
            LFPursuit.Ups(this, player, now);    // (12-07, 10c) the movers-up
            LFLook.Trails(this, player, now);    // (12-06 19:50) a trail on every enemy whose own time runs fast
            // (2026-12-05 21:30) the brawler rush shares this tick; either may be switched off alone
            if this.duelOn {
                LFDuel.Fast(this, player, now);
            } else if ArraySize(this.duelNpc) > 0 {
                LFDuel.Recall(this);
            }
            if this.rushOn {
                LFRush.Fast(this, player, now);
            } else if ArraySize(this.rushNpc) > 0 {
                LFRush.Recall(this);
            }
        }
        this.ScheduleDuel();
    }

    private func Schedule() -> Void {
        let tick: ref<LFBreachTick> = new LFBreachTick();
        tick.sys = this;
        tick.gen = this.m_gen;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(tick, 1.0, false);
    }

    public func Tick(gen: Int32) -> Void {
        if gen != this.m_gen {
            return;
        }
        let player: ref<PlayerPuppet> = GetPlayer(this.GetGameInstance());
        if IsDefined(player) {
            let t0: Double = LFCost.Now();
            this.Evaluate(player);
            if IsDefined(this.cost) {
                this.cost.Squad(t0, this.inCombat, ArraySize(this.alive), this.looked);
            }
        }
        this.Schedule();
    }

    private static func IsMarksman(npc: ref<NPCPuppet>) -> Bool {
        let weapon: ref<WeaponObject> = ScriptedPuppet.GetWeaponRight(npc);
        if !IsDefined(weapon) {
            return false;
        }
        let kind: gamedataItemType = RPGManager.GetItemType(weapon.GetItemID());
        return Equals(kind, gamedataItemType.Wea_SniperRifle) || Equals(kind, gamedataItemType.Wea_PrecisionRifle);
    }

    private func Evaluate(player: ref<PlayerPuppet>) -> Void {
        this.Defaults();
        let game: GameInstance = player.GetGame();
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        LFPunish.Expire(this, now);
        if !player.IsAttached() {
            return;
        }
        // (Sight.reds) a log only: how long enemies take from noticing V to fighting her, and in what conditions
        LFSight.Watch(this, player, now);
        // (Chrome.reds) Cyber Enemies' abilities on more enemies - in and out of fights, every 2 s
        LFChrome.Pass(this, player, now);
        if !player.IsInCombat() {
            this.m_anchorSince = 0.0;
            this.m_unseenSince = 0.0;
            this.m_wasBlind = false;
            this.inCombat = false;
            this.peak = 0;
            this.fellBack = false;
            this.postureName = "standard";
            this.postureWalk = 1.0;
            this.postureSprint = 1.0;
            ArrayClear(this.nearNpc);
            ArrayClear(this.nearDist);
            ArrayClear(this.alive);
            if LFGrenade.Pending(this) {
                LFGrenade.Drop(this, now, true);
            }
            LFFlank.Recall(this);
            LFBlind.Recall(this);
            LFStrike.Recall(this);
            LFDiscipline.Recall(this);
            LFWeave.Recall(this);
            LFJiggle.Recall(this);
            LFDuel.Close(this, now);
            LFDuel.Recall(this);
            LFRush.Recall(this);
            LFPursuit.Recall(this);
            LFPursuit.Forget(this);   // (16:15, review) her track and the chase do not carry into the next fight
            LFScore.Off(this, player, now);   // (Score.reds) the scorecard line 10 s after the fight
            // (CheckIn.reds: the quiet side of the fight - a guard that went down unseen is missed after a while)
            LFCheckIn.Tick(this, player, now);
            return;
        }
        this.inCombat = true;
        if this.evadeHop && !this.m_evadeTicking {
            this.m_evadeTicking = true;
            this.ScheduleEvade();
        }
        LFCheckIn.Reset(this);
        LFFlank.Tick(this, now);
        // (Blindside.reds) runs to V's back while she is not looking
        LFBlind.Tick(this, player, now);
        LFBlind.Try(this, player, now);
        // (Strike.reds) hit and run from cover
        LFPeek.Expire(this, now);
        LFStrike.Try(this, player, now);
        // (Discipline.reds) no open ground under fire
        LFDiscipline.Tick(this, player, now);
        // (Jiggle.reds) micro-strafing for whoever stands still in the open
        LFJiggle.Try(this, player, now);
        // (Duel.reds) duel mode: near enemies start one; helpers; its own 0.1 s tick for the crosshair
        // (Rush.reds) brawlers sprint at V - before the duel, which hands its brawlers over anyway
        LFRush.Try(this, player, now);
        LFDuel.Try(this, player, now);
        LFPursuit.Try(this, player, now);   // (12-06 02:22) item 10: seen counts, charge leaps, the height probe
        if (this.duelOn || this.rushOn) && !this.lfDuelTicking {
            this.lfDuelTicking = true;
            this.ScheduleDuel();
        }
        let pos: Vector4 = player.GetWorldPosition();
        if this.m_anchorSince <= 0.0 || Vector4.Distance(pos, this.m_anchor) > this.holdRadius {
            this.m_anchor = pos;
            this.m_anchorSince = now;
        }
        // how V fights right now (Playstyle.reds): changes the numbers below and the gait mix
        let style: LFPosture = LFPlaystyle.Read(this, player, now);
        if NotEquals(style.name, this.postureName) {
            this.Event("posture: " + style.name + " (was " + this.postureName + ")");
        }
        this.postureName = style.name;
        this.postureWalk = style.walk;
        this.postureSprint = style.sprint;
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let squad: array<ref<NPCPuppet>>;
        let fighters: Int32 = 0;
        let seeing: Int32 = 0;
        let leaderHere: Bool = false;
        let pool: array<ref<NPCPuppet>>;
        let score: array<Float>;
        let aliveNow: array<EntityID>;
        let factions: array<String>;
        let factionCount: array<Int32>;
        let types: array<Int32>;
        ArrayResize(types, 6);
        ArrayClear(this.nearNpc);
        ArrayClear(this.nearDist);
        // The look reaches 40 m past the farthest enemy that may be sent (80 m; 100 m against a marksman). It was a flat
        // 45 m until 2026-12-01: a squad V was sniping from farther away counted as "0 fighting", and the
        // marksman posture's longer reach (enemies sent from up to 60 m) had nobody to work with.
        // (+40 since the session of 2026-12-01 15:52: on open ground 33 moves towards V came from farther out than
        // the +20 look reached - enemies in the fight that the squad count did not have)
        this.scanRadius = this.maxPush + style.reach + 40.0;
        let maimed: Int32 = 0;
        let rescuing: Int32 = 0;
        let offOther: Int32 = 0;   // in a fight, but not hostile to V (or the other way round): seen, not counted
        let offIdle: Int32 = 0;
        let reloading: Int32 = 0;
        let topUp: ref<NPCPuppet>;
        let topMag: Float = 2.0;
        if IsDefined(this.grenadeLate) && now - this.grenadeLateSince > 12.0 {
            this.grenadeLate = null;   // (its order has run out: an ordinary fighter again)
        }
        let grenadeReady: Bool = LFGrenade.Ready(this, now);
        let thrower: ref<NPCPuppet>;
        let throwScore: Float = 0.0;
        // (Squad.reds: the search for characters, V's threat list and last second's fighters, merged)
        this.lfCoverNow = 0;
        this.lfSpotNow = 0;
        this.lfHeadNow = 0;
        this.lfOpenNow = 0;
        let npcs: array<ref<ScriptedPuppet>> = LFSquadLook.Around(this, player, this.scanRadius);
        this.looked = ArraySize(npcs);
        for sp in npcs {
            let npc: ref<NPCPuppet> = sp as NPCPuppet;
            // (attached first: nothing is asked of an entity that is leaving the world - see CombatAwareness.reds, Collect)
            // Street gang members count: they are "crowd" to the game, and were left out until 2026-12-01 19:16 - a
            // whole fight with Tyger Claws on the street (the Crowd Gangers mod's) was logged as "0 fighting" for 98 s.
            // Hostile to V and in the fight is what makes a fighter - and nothing else. The "civilian" mark is not
            // asked any more (2026-12-01 19:45): the game sets it once, from how a character reacts when it appears,
            // and Crowd Gangers' people appear as peaceful passers-by; the mark stays when they draw on V. A second
            // fight with Tyger Claws was logged as "nobody" because of it, the line below included. A real
            // civilian is not hostile and not in a fight, so none gets in.
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && !ScriptedPuppet.IsUnconscious(npc)
                && npc.IsHumanoid() && NPCPuppet.IsInCombat(npc)
                && Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile) {
                // (Wounded.reds) 1 = a limb gone: no fighter any more, and not in "alive" - which is how the kill-zone
                // memory and the officers module learn that it went down. 2 = rescuing a comrade: a fighter, but not sent.
                let hurt: Int32 = LFWounded.State(this, npc);
                if hurt == 1 {
                    maimed += 1;
                } else {
                    if hurt == 2 {
                        rescuing += 1;
                    }
                    if this.factionOn && LFTemperament.Settle(npc) {
                        this.m_settled += 1;
                    }
                    fighters += 1;
                    // (2026-12-02, next round item K - cover: the share of fighters in cover, measured before changing it)
                    // (2026-12-02 18:10, the cover diagnostic) in cover / at a shooting spot / heading to a cover / in the open
                    let ck: Int32 = LFCoverLog.Kind(npc);
                    if ck == 1 {
                        this.lfCoverNow += 1;
                    } else if ck == 2 {
                        this.lfSpotNow += 1;
                    } else if ck == 3 {
                        this.lfHeadNow += 1;
                    } else {
                        this.lfOpenNow += 1;
                    }
                    types[LFTemperament.Raw(npc) + 1] += 1;
                    ArrayPush(squad, npc);
                    ArrayPush(aliveNow, npc.GetEntityID());
                    let leader: Bool = LFOfficers.IsLeader(this, npc);
                    if leader {
                        leaderHere = true;
                        this.leaderId = npc.GetEntityID();
                    }
                    LFDoctrines.Tally(npc, factions, factionCount);
                    let senses: ref<SenseComponent> = npc.GetSensesComponent();
                    let sees: Bool = IsDefined(senses) && senses.IsAgentVisible(player);
                    if sees {
                        seeing += 1;
                    }
                    let distance: Float = Vector4.Distance(pos, npc.GetWorldPosition());
                    let afraid: Bool = Equals(npc.GetHighLevelStateFromBlackboard(), gamedataNPCHighLevelState.Fear);
                    // (Reload.reds) who is reloading, and who could top up while V cannot see it
                    if this.reloadOn {
                        if LFReload.IsReloading(npc) {
                            reloading += 1;
                        } else if !sees && hurt == 0 {
                            let mag: Float = LFReload.Magazine(npc);
                            if mag > 0.49 && mag <= this.reloadBelow && mag < topMag && LFReload.Settled(npc) {
                                topMag = mag;
                                topUp = npc;
                            }
                        }
                    }
                    // (Grenade.reds) the best thrower, should a breach want one
                    if grenadeReady && hurt == 0 && !afraid && !LFOrders.Busy(this, npc) {
                        let throwing: Float = LFGrenade.Score(this, npc, distance);
                        if throwing > throwScore {
                            throwScore = throwing;
                            thrower = npc;
                        }
                    }
                    // never sent: bosses, netrunners, marksmen, and anyone who has lost their nerve (the game's own
                    // fear state - which is also how Cyberbane's morale makes an enemy run)
                    // (and not the ones already on their way round - Flank.reds - nor the enemy that has been told to throw
                    // a grenade: sent on a breach it sprints, and the game throws nothing from a sprint. Session of
                    // 2026-12-01 15:14: two of four ordered grenades were still "being carried out" when the breach went,
                    // and never came.)
                    let usable: Bool = hurt == 0 && !LFBossRule.OwnFight(npc) && !npc.IsNetrunnerPuppet() && !LFBreach.IsMarksman(npc)
                        && !afraid && !LFOrders.Busy(this, npc);   // (Orders.reds: flank, behind V, hit and run, open ground, dash and fire, throwers)
                    if usable && LFKillZone.Blocks(this, npc.GetWorldPosition(), pos, now) {
                        // the straight way to V runs through where their people just died: this one holds
                        usable = false;
                        StatusEffectHelper.RemoveStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush");
                        StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.LF_Wary");
                    }
                    if usable && distance >= 3.0 && distance <= this.punishRange && LFTemperament.Of(npc) <= 2
                        && !(leader && this.officersBack) {
                        ArrayPush(this.nearNpc, npc);
                        ArrayPush(this.nearDist, distance);
                    }
                    if usable && distance >= this.minPush && distance <= this.maxPush + style.reach
                        && !StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush") {
                        // Sandevistan users go first, then the nearest; officers last
                        if stats.GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.HasSandevistan) > 0.0 {
                            distance -= 100.0;
                        }
                        if leader && this.officersBack {
                            distance += 1000.0;
                        }
                        ArrayPush(pool, npc);
                        ArrayPush(score, distance);
                    }
                }
            } else if IsDefined(npc) && npc.IsAttached() && npc.IsHumanoid() && !npc.IsDead() {
                // (for the status line only: who is near and armed, and why the squad count does not have them)
                if NPCPuppet.IsInCombat(npc) {
                    offOther += 1;
                } else if Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile) {
                    offIdle += 1;
                }
            }
        }
        LFKillZone.Track(this, game, aliveNow, now);
        this.alive = aliveNow;
        this.lfFighterSeconds += fighters;
        this.lfCoverSeconds += this.lfCoverNow;
        this.lfSpotSeconds += this.lfSpotNow;
        this.lfHeadSeconds += this.lfHeadNow;
        this.lfOpenSeconds += this.lfOpenNow;
        LFOfficers.Note(this, game, leaderHere, now);
        if fighters > this.peak {
            this.peak = fighters;
        }
        LFScore.Tick(this, player, fighters, LFDoctrines.Main(factions, factionCount), now);   // (Score.reds)
        let doctrine: LFDoctrine = LFDoctrines.Pick(this, factions, factionCount);
        this.m_squadLine = LFDoctrines.Main(factions, factionCount) + "; types: reckless " + IntToString(types[1]) + ", aggressive " + IntToString(types[2])
            + ", balanced " + IntToString(types[3]) + ", defensive " + IntToString(types[4]) + ", cautious " + IntToString(types[5]) + ", none " + IntToString(types[0]);
        if offOther > 0 || offIdle > 0 {
            this.m_squadLine += "; near but not counted: " + IntToString(offOther) + " fighting someone else or down, " + IntToString(offIdle) + " hostile but not in the fight";
        }
        if maimed > 0 || rescuing > 0 {
            this.m_squadLine += "; out of it: " + IntToString(maimed) + " maimed, " + IntToString(rescuing) + " rescuing";
        }
        if fighters > 0 && Cast<Float>(seeing) <= this.unseenShare * Cast<Float>(fighters) {
            if this.m_unseenSince <= 0.0 {
                this.m_unseenSince = now;
            }
        } else {
            this.m_unseenSince = 0.0;
        }
        let blind: Bool = StatusEffectSystem.ObjectHasStatusEffectWithTag(player, n"Blind");
        let flashed: Bool = blind && !this.m_wasBlind;
        this.m_wasBlind = blind;
        LFReload.Stagger(this, fighters, reloading, topUp, now);
        // nearly wiped: the last ones hold (Resolve.reds)
        if LFResolve.FallBack(this, squad, now) {
            // (2026-12-02 22:20, cross-check) they hold - but holding is peeking, ducking out of her line and stepping, not
            // standing: hit and run, out of her line, dash and fire and micro-strafing go on; the runs at V stop
            LFFlank.Recall(this);
            LFBlind.Recall(this);
            if LFGrenade.Pending(this) {
                LFGrenade.Drop(this, now, true);
            }
            ArrayClear(this.nearNpc);
            ArrayClear(this.nearDist);
            this.Why(6, fighters, seeing, 0, doctrine.name, now);
            return;
        }
        if !this.breachOn {
            if LFGrenade.Pending(this) {
                LFGrenade.Drop(this, now, true);   // (an order out when the switch went off is taken back)
            }
            this.m_status = "breach switched off";
            return;
        }
        let needed: Int32 = this.minFighters;
        if doctrine.minFighters > needed {
            needed = doctrine.minFighters;
        }
        let pace: Float = LFOfficers.Pace(this, now);
        let hold: Float = this.holdSeconds * doctrine.hold * style.hold * MinF(pace, 1.0);
        // (12-07, 10c P7) she just landed after a long run: the squad pushes her new spot sooner
        let arrive: Float = 1.0;
        if this.pursuitArrive && this.pvArriveAt > 0.0 && !this.pvMoving && this.m_anchorSince >= this.pvArriveFrom
            && Vector4.Distance(this.m_anchor, this.pvArrivePos) <= this.holdRadius {
            arrive = LFPursuit.Arrival(this, doctrine.name, types[1] + types[2], types[4] + types[5], fighters);
            hold *= arrive;
        }
        // V badly hurt: they come now, whatever else (Resolve.reds)
        let commit: Bool = LFResolve.Commit(this, player, now) && ArraySize(pool) >= 1;
        let reason: Int32 = -1;
        if !style.allow {
            reason = 7;
        } else if !commit {
            if now < this.m_nextAllowed {
                reason = 0;
            } else if fighters < needed {
                reason = 1;
            } else if ArraySize(pool) < 2 {
                reason = 2;
            } else if LFOfficers.InShock(this, now) {
                reason = 3;
            } else if !flashed {
                if !doctrine.onHold {
                    reason = 8;
                } else if now - this.m_anchorSince < hold {
                    reason = 4;
                } else if this.m_unseenSince <= 0.0 || now - this.m_unseenSince < this.unseenSeconds {
                    reason = 5;
                }
            }
        }
        // (Grenade.reds) a breach that is ready first has a grenade thrown, and goes when it is out
        let led: Bool = false;
        if LFGrenade.Pending(this) {
            let go: Int32 = LFGrenade.Poll(this, now);
            if go == 0 {
                this.Why(9, fighters, seeing, ArraySize(pool), doctrine.name, now);
                return;
            }
            // it is in the air, or will not come: they go now, wherever V has moved meanwhile
            if style.allow && ArraySize(pool) >= 1 {
                reason = -1;
                led = go == 1;
            }
        } else if reason < 0 && !flashed && !commit && grenadeReady && IsDefined(thrower) {
            if LFGrenade.Order(this, thrower, now) {
                this.Why(9, fighters, seeing, ArraySize(pool), doctrine.name, now);
                return;
            }
        }
        this.Why(reason, fighters, seeing, ArraySize(pool), doctrine.name, now);
        if reason >= 0 {
            return;
        }
        let want: Int32 = this.breachers;
        if fighters >= 6 {
            want = this.breachersBig;
        }
        want = want + doctrine.extra + style.extra + LFOfficers.Extra(this, now);
        if commit {
            want += 1;
        }
        if want < 2 {
            want = 2;
        }
        if want > 6 {
            want = 6;
        }
        let sent: Int32 = 0;
        let fast: Int32 = 0;
        let around: Int32 = 0;
        let side: Float = 1.0;
        let lead: Vector4;
        while sent < want && ArraySize(pool) > 0 {
            let best: Int32 = 0;
            let i: Int32 = 1;
            while i < ArraySize(pool) {
                if score[i] < score[best] {
                    best = i;
                }
                i += 1;
            }
            LFPunish.Forget(this, pool[best]);
            if pool[best].IsAttached() {
                // (Flank.reds) every second one comes from the side - never an officer. Sandevistan users too since
                // 2026-12-01: Enemies of NC gives most of a squad one, and with them left out nobody was ever sent
                // round (seven breaches against 6th Street, 29 enemies released, 0 sent around).
                if sent == 0 {
                    lead = pool[best].GetWorldPosition();
                }
                if sent % 2 == 1 && score[best] < 500.0 && LFFlank.Send(this, pool[best], pos, lead, side, now) {
                    around += 1;
                    side = -side;
                } else {
                    StatusEffectHelper.ApplyStatusEffect(pool[best], t"BaseStatusEffect.LF_BreachPush");
                }
            }
            if score[best] < 0.0 {
                fast += 1;
            }
            ArrayErase(pool, best);
            ArrayErase(score, best);
            sent += 1;
        }
        this.m_breaches += 1;
        let rest: Float = this.cooldown * doctrine.cool * style.cool * pace;
        this.m_nextAllowed = now + rest;
        if commit {
            this.commitNext = now + this.commitCooldown;
        }
        this.m_anchorSince = now;
        let why: String = "V held one spot unseen";
        if arrive < 0.999 {
            why = "V landed after a run";
            this.lfPvArrivePush += 1;
            this.lfPvArriveSecs += MaxF(0.0, now - this.pvArriveAt);
            this.pvArriveAt = 0.0;   // one push per landing
        }
        if flashed {
            why = "V was blinded";
        }
        if commit {
            why = "V is badly hurt";
        }
        if led {
            why = "behind a " + LFGrenade.Word(this.grenadeKind);
        }
        this.Event("breach: " + why + ": " + IntToString(sent) + " of " + IntToString(fighters) + " released together ("
            + IntToString(fast) + " with Sandevistan, " + IntToString(around) + " sent around), " + IntToString(seeing) + " had her in sight | " + doctrine.name + ", posture "
            + style.name + ", " + LFOfficers.Word(this, now) + ", next in " + IntToString(RoundF(rest)) + " s");
    }
}
