// Enemy tactics: a breach that throws its own grenade (2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// When a breach is about to start on a corner V is holding, one enemy of the squad is first ORDERED to throw a
// grenade at her, and the breachers go the moment it is in the air (or after grenadeWait seconds, if the throw
// does not happen - a breach is never lost to this). Then grenadeRest seconds before the next breach may be led
// by a grenade again.
// An order the breach stopped waiting for is NOT taken back: the grenade may still come, a little after the
// breachers, and the log then says "thrown late" - which is how to tell a wait that is too short from an order
// that is not carried out at all (the "not thrown" line also says what the order was doing at that moment).
//
// The order is the game's own "throw a grenade now" AI command (AIThrowGrenadeForcedCommand, the one quest scenes
// use), aimed at the player; the throw itself is the game's command-throw action, in and out of cover. Much
// Better AI's grenadier steps aside for an enemy that carries an outside command, and its block of the stock
// grenade actions does not cover the command ones; Combat Revolution and Enemies of NC both keep the command
// throw in their weapon handling.
// What is thrown is decided by the game, from what the enemy is able to throw, in this order: frag, flash, EMP,
// biohazard, incendiary, smoke. The thrower is therefore picked for it: first an enemy that will throw a flash,
// then one that will throw smoke, then anyone with a grenade. It must stand 11-28 m from V (the game's throwing
// range) and - except for smoke - hold a gun.
// A flash that lands blinds V, and a blinded V is what every doctrine breaches on at once.
// Never ordered: bosses, the maimed and rescuers (Wounded.reds), anyone in fear.
// Log lines: "grenade: flash ordered ...", "grenade: thrown after N s", "grenade: not thrown in N s - they go in without".
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Breach grenade.

public abstract class LFGrenade {
    // true = this file is compiled and loaded
    public static func Hooked() -> Bool {
        return true;
    }

    private static func Can(stats: ref<StatsSystem>, id: StatsObjectID, stat: gamedataStatType) -> Bool {
        return stats.GetStatValue(id, stat) > 0.0;
    }

    // What this enemy throws when ordered: 0 nothing, 1 a flash, 2 smoke, 3 something that hurts.
    // (the order of the game's command-throw list: frag, flash, EMP, biohazard, incendiary, smoke)
    public static func Kind(npc: ref<NPCPuppet>) -> Int32 {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        if LFGrenade.Can(stats, id, gamedataStatType.CanUseFragGrenades) {
            return 3;
        }
        if LFGrenade.Can(stats, id, gamedataStatType.CanUseFlashbangGrenades) {
            return 1;
        }
        if LFGrenade.Can(stats, id, gamedataStatType.CanUseEMPGrenades) || LFGrenade.Can(stats, id, gamedataStatType.CanUseBiohazardGrenades)
            || LFGrenade.Can(stats, id, gamedataStatType.CanUseIncendiaryGrenades) {
            return 3;
        }
        if LFGrenade.Can(stats, id, gamedataStatType.CanUseSmokeGrenades) {
            return 2;
        }
        return 0;
    }

    public static func Word(kind: Int32) -> String {
        if kind == 1 {
            return "flash";
        }
        if kind == 2 {
            return "smoke";
        }
        return "grenade";
    }

    // How good a thrower this enemy is right now: 0 = cannot, higher = better (flash > smoke > the rest; then the
    // one standing farther back, so the nearest stay free to go in). Asked only while a grenade could be ordered.
    public static func Score(sys: ref<LFBreach>, npc: ref<NPCPuppet>, distance: Float) -> Float {
        if distance < 11.0 || distance > 28.0 || LFBossRule.OwnFight(npc) {
            return 0.0;
        }
        // (2026-12-03, session 02:57-03:28: 2 thrown, then 6 orders in a row "being carried out" for 6 s and never thrown)
        // The game only starts an ordered throw when the thrower faces V within 60 degrees (ThrowGrenadeCondition, which
        // the bridge keeps): a thrower looking elsewhere stands in the order. And one that just failed is not asked again
        // at once - the same best-placed enemy used to be picked every time.
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame()));
        if now < npc.m_lfNoThrowUntil && now > npc.m_lfNoThrowUntil - 120.0 {
            return 0.0;
        }
        if LFGrenade.Facing(npc) > 60.0 {
            return 0.0;
        }
        let kind: Int32 = LFGrenade.Kind(npc);
        if kind == 0 {
            return 0.0;
        }
        if kind != 2 {
            let weapon: ref<WeaponObject> = GameObject.GetActiveWeapon(npc);
            if !IsDefined(weapon) || WeaponObject.IsMelee(weapon.GetItemID()) {
                return 0.0;
            }
        }
        let base: Float = 100.0;
        if kind == 1 {
            base = 300.0;
        } else if kind == 2 {
            base = 200.0;
        }
        return base + distance;
    }

    // how far the thrower looks away from V, in degrees (flat; 0 = straight at her, 180 = away)
    public static func Facing(npc: ref<NPCPuppet>) -> Float {
        let player: ref<GameObject> = GetPlayer(npc.GetGame());
        if !IsDefined(player) {
            return 180.0;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let to: Vector4 = player.GetWorldPosition();
        let dx: Float = to.X - from.X;
        let dy: Float = to.Y - from.Y;
        let fwd: Vector4 = npc.GetWorldForward();
        let len: Float = SqrtF(dx * dx + dy * dy) * SqrtF(fwd.X * fwd.X + fwd.Y * fwd.Y);
        if len < 0.001 {
            return 0.0;
        }
        return Rad2Deg(AcosF(ClampF((fwd.X * dx + fwd.Y * dy) / len, -1.0, 1.0)));
    }

    // an ordered throw (breach or peek flash) did not come from this one: not picked again for 45 s
    public static func Refused(npc: ref<NPCPuppet>, now: Float) -> Void {
        if IsDefined(npc) {
            npc.m_lfNoThrowUntil = now + 45.0;
        }
    }

    public static func Ready(sys: ref<LFBreach>, now: Float) -> Bool {
        return sys.grenadeOn && !LFGrenade.Pending(sys) && now >= sys.grenadeNext;
    }

    public static func Pending(sys: ref<LFBreach>) -> Bool {
        return IsDefined(sys.grenadeCmd);
    }

    // The breach is ready: order the throw. True = ordered, the breach waits for it.
    public static func Order(sys: ref<LFBreach>, thrower: ref<NPCPuppet>, now: Float) -> Bool {
        if !IsDefined(thrower) || !thrower.IsAttached() {
            return false;
        }
        let controller: ref<AIHumanComponent> = thrower.GetAIControllerComponent();
        if !IsDefined(controller) {
            return false;
        }
        let nobody: array<CName>;
        let cmd: ref<AIThrowGrenadeForcedCommand> = new AIThrowGrenadeForcedCommand();
        cmd.targetOverridePuppetRef = CreateEntityReference("#player", nobody);
        cmd.duration = sys.grenadeWait + 0.5;   // (never 0: the game ends a command of 0 s on its first look; 2026-12-02 21:05:
                                                 // was +6 s - a thrower that never threw stood in the order instead of firing)
        cmd.once = true;
        cmd.immediately = true;
        if !controller.SendCommand(cmd) {
            return false;
        }
        sys.grenadeCmd = cmd;
        sys.grenadeThrower = thrower;
        sys.grenadeSince = now;
        sys.grenadeThrownAt = 0.0;
        sys.grenadeKind = LFGrenade.Kind(thrower);
        sys.Event("grenade: " + LFGrenade.Word(sys.grenadeKind) + " ordered before the breach (the thrower stands "
            + IntToString(RoundF(Vector4.Distance(thrower.GetWorldPosition(), GetPlayer(thrower.GetGame()).GetWorldPosition()))) + " m away)");
        return true;
    }

    // The game's "this enemy is throwing a grenade at someone" event reached the thrower (the wrap below).
    public static func Thrown(npc: ref<NPCPuppet>) -> Void {
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if !IsDefined(sys) {
            return;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame()));
        if sys.grenadeLate == npc && now - sys.grenadeLateSince < 12.0 {
            // the breach had stopped waiting for this one
            sys.grenadeLate = null;
            sys.CountLateGrenade();
            sys.Event("grenade: thrown late, " + IntToString(RoundF(now - sys.grenadeLateSince)) + " s after the order - the breach was already in");
            return;
        }
        if !LFGrenade.Pending(sys) || sys.grenadeThrower != npc || sys.grenadeThrownAt > 0.0 {
            return;
        }
        sys.grenadeThrownAt = now;
        sys.CountGrenade();
        sys.Event("grenade: " + LFGrenade.Word(sys.grenadeKind) + " thrown after " + IntToString(RoundF(now - sys.grenadeSince)) + " s - the breach follows");
    }

    // Once a second while a throw is ordered. 0 = keep waiting, 1 = it is out: go, 2 = no throw: go without.
    public static func Poll(sys: ref<LFBreach>, now: Float) -> Int32 {
        let thrower: ref<NPCPuppet> = sys.grenadeThrower;
        if sys.grenadeThrownAt > 0.0 {
            if now - sys.grenadeThrownAt < 1.0 {
                return 0;
            }
            LFGrenade.Drop(sys, now, true);
            return 1;
        }
        let lost: Bool = !IsDefined(thrower) || !thrower.IsAttached() || thrower.IsDead() || ScriptedPuppet.IsDefeated(thrower);
        let doing: String = "the thrower is down or gone";
        if !lost {
            let controller: ref<AIHumanComponent> = thrower.GetAIControllerComponent();
            let state: AICommandState = AICommandState.Failure;
            if IsDefined(controller) {
                state = controller.GetCommandState(sys.grenadeCmd);
            }
            if Equals(state, AICommandState.Success) {
                // (the command ended as done before the event arrived: count it as thrown now)
                LFGrenade.Thrown(thrower);
                return 0;
            }
            lost = Equals(state, AICommandState.Cancelled) || Equals(state, AICommandState.Interrupted) || Equals(state, AICommandState.Failure);
            doing = "the order was " + LFGrenade.StateWord(state) + " - taken back";
            if AICoverHelper.IsCurrentlyInCover(thrower) {
                doing += ", thrower in cover";
            }
            let pl: ref<GameObject> = GetPlayer(thrower.GetGame());
            if IsDefined(pl) {
                doing += ", thrower " + IntToString(RoundF(Vector4.Distance(thrower.GetWorldPosition(), pl.GetWorldPosition()))) + " m away, looking "
                    + IntToString(RoundF(LFGrenade.Facing(thrower))) + " deg off V";
            }
        }
        if lost || now - sys.grenadeSince >= sys.grenadeWait {
            sys.Event("grenade: not thrown in " + IntToString(RoundF(now - sys.grenadeSince)) + " s (" + doing + ") - they go in without");
            // the order is taken back so the thrower fights again at once (a throw already in the hand may still come: "late")
            if !lost {
                sys.grenadeLate = thrower;
                sys.grenadeLateSince = sys.grenadeSince;
                LFGrenade.Refused(thrower, now);
            }
            LFGrenade.Drop(sys, now, true);
            return 2;
        }
        return 0;
    }

    public static func StateWord(state: AICommandState) -> String {
        switch state {
            case AICommandState.NotExecuting: return "not taken up";
            case AICommandState.Enqueued: return "waiting its turn";
            case AICommandState.Executing: return "being carried out";
            case AICommandState.Cancelled: return "cancelled";
            case AICommandState.Interrupted: return "interrupted";
            case AICommandState.Success: return "done";
            default: return "failed";
        }
    }

    // The order is over, one way or the other: rest. takeBack = also take it off the thrower.
    public static func Drop(sys: ref<LFBreach>, now: Float, takeBack: Bool) -> Void {
        let thrower: ref<NPCPuppet> = sys.grenadeThrower;
        if takeBack && IsDefined(sys.grenadeCmd) && IsDefined(thrower) && thrower.IsAttached() {
            let controller: ref<AIHumanComponent> = thrower.GetAIControllerComponent();
            if IsDefined(controller) {
                let state: AICommandState = controller.GetCommandState(sys.grenadeCmd);
                if Equals(state, AICommandState.Enqueued) {
                    controller.CancelCommand(sys.grenadeCmd);
                } else if Equals(state, AICommandState.Executing) {
                    controller.StopExecutingCommand(sys.grenadeCmd, false);
                }
            }
        }
        sys.grenadeCmd = null;
        sys.grenadeThrower = null;
        sys.grenadeThrownAt = 0.0;
        sys.grenadeNext = now + sys.grenadeRest;
    }
}

@addField(NPCPuppet)
public let m_lfNoThrowUntil: Float;

// (Stealth Runner wraps the same event; wraps chain. The game sends a second, empty copy 5 s later: no target.)
@wrapMethod(NPCPuppet)
protected cb func OnNPCStartThrowingGrenadeEvent(evt: ref<NPCThrowingGrenadeEvent>) -> Bool {
    let result: Bool = wrappedMethod(evt);
    if IsDefined(evt) && IsDefined(evt.target) && this.IsAttached() {
        LFGrenade.Thrown(this);
        LFPeek.Thrown(this);   // (Peek.reds: a flash before a hit and run)
    }
    return result;
}
