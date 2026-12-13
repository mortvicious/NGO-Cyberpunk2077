// Gait mix (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: enemies near V only ever walked towards her. Three walk-only moves caused it:
//   - "move to best range" (MovementActions.CatchUpDistance): a sprint in the game, but Much Better AI swaps its
//     movement for a walk-only copy (MBAI.FootworkCatchUpWalkPolicy) whenever its Contact Approach is on - and
//     Combat Revolution lets this move start at any distance, also while V is in sight;
//   - Enemies of NC's walk out of cover towards V (CoverWalkToTargetPolicy), its only choice inside 6 m and
//     whenever its sprint is on cooldown;
//   - the game's catch-up walk (MovementActions.CatchUpWalk), the fallback when the catch-up sprint is cooling.
// What: each time one of those moves starts against V the enemy picks walk, run or sprint and keeps that choice
// for a few seconds. The shares depend on its temperament (reckless enemies mostly run and sprint, cautious ones
// mostly walk) and on the distance (further than NearMeters() fewer walk). A walk is left exactly as the mods
// set it; run and sprint only change the pace of the same move. Sprinting needs the enemy's own sprint ability
// and some room. Only enemies moving on V are touched; companions and fights between NPCs are not.
// How: a wrap of AIActionMovePolicy.Add, the one place every AI move gets its movement settings (Much Better AI
// wraps the same method; the two wraps work in either order: since 2026-12-02 21:40 a walk move is only touched while
// the policy still says walk, so a sprint MBAI kept is never lowered).
// Settings -> Mods -> NGO - Enemy Tactics -> Gait mix: the switch, how far "near V" reaches, and a multiplier each for
// the share that walks and the share that sprints. The shares per temperament are the functions of LFGaitMix
// (a change there needs dev_tools\deploy_reds_checked.py and a game restart).
// Counted in EnemyTactics\tactics_log.txt ("gait: walk / run / sprint").
//
// Since 2026-12-02 00:10 (next round item S, "sprint more"): two more kinds of move.
//   - Much Better AI's "pursue" (find a firing line again) and "contact approach" (to where V was last seen): its
//     runs. They only start when the enemy has no line of fire, so a sprint costs no shooting: gaitBlindSprint of
//     them sprint (the same sprint ability and room as above).
//   - The squad rings around V (the game's walk that keeps its line of sight and faces V): gaitRingRun of them run.
//     Never a sprint - a sprinting enemy cannot shoot, a running one can.
// Counted on the gait line: "sprints without a line of fire N of N, ring moves run N of N".

public abstract class LFGaitMix {
    // true = this file is compiled and loaded (read by MBAIBridge\init.lua for its report)
    public static func Hooked() -> Bool {
        return true;
    }

    // (the switch, "near V" in metres and the two share multipliers are settings: Enemy Tactics -> Gait mix)

    // no sprint for a move shorter than this
    public static func SprintMinMeters() -> Float {
        return 4.0;
    }

    // an enemy keeps its choice for a random time between these (seconds)
    public static func HoldMin() -> Float {
        return 3.0;
    }

    public static func HoldMax() -> Float {
        return 6.0;
    }

    // Share of moves near V that stay a walk, by temperament (0 reckless .. 4 cautious, see Temperament.reds)
    public static func WalkShare(temper: Int32) -> Float {
        switch temper {
            case 0: return 0.25;
            case 1: return 0.30;
            case 3: return 0.50;
            case 4: return 0.60;
            default: return 0.40;
        }
    }

    // Share that becomes a sprint; what is left of 1.0 is a run
    public static func SprintShare(temper: Int32) -> Float {
        switch temper {
            case 0: return 0.35;
            case 1: return 0.25;
            case 3: return 0.15;
            case 4: return 0.10;
            default: return 0.20;
        }
    }

    // 0 walk, 1 run, 2 sprint
    public static func Pick(npc: ref<NPCPuppet>, distance: Float, sys: ref<LFBreach>) -> Int32 {
        // a limb gone (Wounded.reds): nobody runs or sprints like that
        if LFWounded.State(sys, npc) == 1 {
            return 0;
        }
        let temper: Int32 = LFTemperament.Of(npc);
        // (the posture multipliers come from how V fights: Playstyle.reds)
        let walk: Float = ClampF(LFGaitMix.WalkShare(temper) * sys.gaitWalk * sys.postureWalk, 0.0, 1.0);
        let sprint: Float = ClampF(LFGaitMix.SprintShare(temper) * sys.gaitSprint * sys.postureSprint, 0.0, 1.0);
        if distance > sys.gaitNear {
            walk = walk * 0.5;
            sprint = sprint + 0.10;
        }
        let canSprint: Bool = distance >= LFGaitMix.SprintMinMeters()
            && GameInstance.GetStatsSystem(npc.GetGame()).GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.CanSprint) > 0.0;
        let roll: Float = RandF();
        if roll < walk {
            return 0;
        }
        if canSprint && roll < walk + sprint {
            return 2;
        }
        return 1;
    }

    private static func HasGun(npc: ref<NPCPuppet>) -> Bool {
        let weapon: ref<WeaponObject> = ScriptedPuppet.GetWeaponRight(npc);
        return IsDefined(weapon) && !WeaponObject.IsMelee(weapon.GetItemID());
    }

    // Much Better AI's moves for an enemy without a line of fire (pursue, contact approach)
    public static func IsBlindMove(record: wref<MovementPolicy_Record>) -> Bool {
        let rid: TweakDBID = record.GetID();
        return rid == t"MBAI.FootworkPursuitPolicy" || rid == t"MBAI.FootworkContactPolicy";
    }

    // a squad ring around the combat target at a walk (the game's, keeping its line of sight)
    public static func IsRingWalk(record: wref<MovementPolicy_Record>) -> Bool {
        let target: wref<AIActionTarget_Record> = record.Target();
        if !IsDefined(target) || target.GetID() != t"AIActionTarget.CombatTarget" || !IsDefined(record.Ring()) {
            return false;
        }
        return Equals(record.MovementType(), n"Walk") && NotEquals(record.KeepLineOfSight(), n"Avoid");
    }

    // the two kinds above: kind 1 = without a line of fire (sprint share), 2 = ring (run share). The choice is kept a few s.
    public static func ApplyMove(npc: ref<NPCPuppet>, target: wref<GameObject>, policy: ref<MovePolicies>, kind: Int32) -> Void {
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if !IsDefined(sys) {
            return;
        }
        sys.Defaults();
        if !sys.gaitOn || LFWounded.State(sys, npc) == 1 {
            return;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame()));
        if now >= npc.m_lfMoveUntil || now < npc.m_lfMoveUntil - 30.0 || npc.m_lfMoveKind != kind {
            npc.m_lfMoveKind = kind;
            npc.m_lfMoveUntil = now + RandRangeF(LFGaitMix.HoldMin(), LFGaitMix.HoldMax());
            npc.m_lfMoveFast = false;
            if kind == 1 {
                let distance: Float = Vector4.Distance(npc.GetWorldPosition(), target.GetWorldPosition());
                let canSprint: Bool = distance >= LFGaitMix.SprintMinMeters()
                    && GameInstance.GetStatsSystem(npc.GetGame()).GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.CanSprint) > 0.0;
                npc.m_lfMoveFast = canSprint && RandF() < ClampF(sys.gaitBlindSprint * sys.postureSprint, 0.0, 1.0);
            } else {
                npc.m_lfMoveFast = RandF() < ClampF(sys.gaitRingRun, 0.0, 1.0);
            }
            sys.CountMove(kind, npc.m_lfMoveFast);
        }
        if npc.m_lfMoveFast {
            policy.SetMovementType(kind == 1 ? moveMovementType.Sprint : moveMovementType.Run);
        }
    }

    // Is this movement one of the walk-only moves towards V?
    public static func IsWalkSource(record: wref<MovementPolicy_Record>, npc: ref<NPCPuppet>) -> Bool {
        let rid: TweakDBID = record.GetID();
        // this wrap ran inside Much Better AI's: its walk-only copy is what arrives here
        if rid == t"MBAI.FootworkCatchUpWalkPolicy" {
            return true;
        }
        if rid == t"CoverWalkToTargetPolicy" || rid == t"MovementActions.CatchUpWalk_inline6" {
            return Equals(record.MovementType(), n"Walk");
        }
        if rid == t"MovementActions.CatchUpDistance_inline5" {
            if Equals(record.MovementType(), n"Walk") {
                return true;
            }
            // this wrap ran outside Much Better AI's: the record still says "Sprint", but MBAI has made the move
            // a walk for the enemies it steers (gun in hand, its Contact Approach setting on)
            return TweakDBInterface.GetBool(t"MBAI.NativeSettings.FootworkCatchUp", false) && LFGaitMix.HasGun(npc);
        }
        return false;
    }

    public static func Apply(npc: ref<NPCPuppet>, target: wref<GameObject>, policy: ref<MovePolicies>) -> Void {
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if !IsDefined(sys) {
            return;
        }
        sys.Defaults();
        if !sys.gaitOn {
            return;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame()));
        if now >= npc.m_lfGaitUntil || now < npc.m_lfGaitUntil - 30.0 {
            let distance: Float = Vector4.Distance(npc.GetWorldPosition(), target.GetWorldPosition());
            npc.m_lfGait = LFGaitMix.Pick(npc, distance, sys);
            sys.NoteGaitDistance(distance);
            npc.m_lfGaitUntil = now + RandRangeF(LFGaitMix.HoldMin(), LFGaitMix.HoldMax());
            sys.CountGait(npc.m_lfGait);
        }
        if npc.m_lfGait == 1 {
            policy.SetMovementType(moveMovementType.Run);
        } else if npc.m_lfGait == 2 {
            policy.SetMovementType(moveMovementType.Sprint);
        }
        // (Evade.reds) whoever runs or sprints at V from a distance does not take the straight line
        if npc.m_lfGait >= 1 {
            LFEvade.Bend(sys, npc, target, policy);
        }
    }
}

@addField(NPCPuppet)
public let m_lfGait: Int32;

@addField(NPCPuppet)
public let m_lfGaitUntil: Float;

@addField(NPCPuppet)
public let m_lfMoveKind: Int32;

@addField(NPCPuppet)
public let m_lfMoveUntil: Float;

@addField(NPCPuppet)
public let m_lfMoveFast: Bool;

@wrapMethod(AIActionMovePolicy)
public final static func Add(const context: ScriptExecutionContext, record: wref<MovementPolicy_Record>, out policy: ref<MovePolicies>) -> Void {
    wrappedMethod(context, record, policy);
    if !IsDefined(record) || !IsDefined(policy) {
        return;
    }
    let npc: ref<NPCPuppet> = ScriptExecutionContext.GetOwner(context) as NPCPuppet;
    // (2026-12-03) bosses move as their own fight says: no gait mix, melee sprint or curve (Boss Fights owns them)
    if !IsDefined(npc) || !npc.IsAttached() || LFBossRule.OwnFight(npc) {
        return;
    }
    // (Melee.reds) an enemy with a blade or a bat that is closing on V from a distance sprints
    if LFMeleeRush.Approach(record) && LFMeleeRush.HoldsMelee(npc) {
        let prey: wref<GameObject> = ScriptExecutionContext.GetArgumentObject(context, n"CombatTarget");
        if IsDefined(prey) && prey.IsAttached() && prey.IsPlayer() {
            LFMeleeRush.Apply(npc, prey, policy);
        }
        return;
    }
    let kind: Int32 = 0;
    if LFGaitMix.IsBlindMove(record) {
        kind = 1;
    } else if LFGaitMix.IsRingWalk(record) {
        kind = 2;
    } else if !LFGaitMix.IsWalkSource(record, npc) {
        return;
    }
    let target: wref<GameObject> = ScriptExecutionContext.GetArgumentObject(context, n"CombatTarget");
    if !IsDefined(target) || !target.IsAttached() || !target.IsPlayer() {
        return;
    }
    if kind > 0 {
        LFGaitMix.ApplyMove(npc, target, policy, kind);
        return;
    }
    // only ever raise the pace: a move that is not a walk now (e.g. MBAI kept the catch-up sprint for its grenadier or
    // an enemy on an order, and this wrap ran outside MBAI's) is left as it is (2026-12-02 21:40, cross-check)
    if NotEquals(policy.GetMovementType(), moveMovementType.Walk) {
        return;
    }
    LFGaitMix.Apply(npc, target, policy);
}
