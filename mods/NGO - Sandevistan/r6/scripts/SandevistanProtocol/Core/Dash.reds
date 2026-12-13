// Sandevistan Protocol - the base ability (2026-12-09): with any Sandevistan installed, V's standard dodge and dash
// go 2-3 times farther. The game's own move, pushed harder and held longer - no teleport. Its look: the game's dash
// effect on every dodge, and Sandevistan Addons' dash trail, which already follows every dodge (its "dash trails"
// switch; nothing to patch). The game's dodge sounds stay. Each dash's length goes to the log to tune the numbers.
module SandevistanProtocol

// real time until which the ground dodge is kept going (0 = the game's own 0.2 s)
@addField(PlayerPuppet)
public let m_spDodgeUntil: Float;

// the dodge being measured: where and when it started, whether it was the longer one
@addField(PlayerPuppet)
public let m_spDodgeFrom: Vector4;

@addField(PlayerPuppet)
public let m_spDodgeAt: Float;

@addField(PlayerPuppet)
public let m_spDodgeLonger: Bool;

// Afterstep's push factor on the dodge being measured (1 = none)
@addField(PlayerPuppet)
public let m_spDodgeAfter: Float;

// share of the dash's Overdrive cost there was room for under the cap (1 = all, 0 = none: the short dash)
@addField(PlayerPuppet)
public let m_spDodgeRoom: Float;

@wrapMethod(DodgeEvents)
public func OnExit(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPDash.Done(scriptInterface, false);
}

@wrapMethod(DodgeAirEvents)
protected func OnExit(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPDash.Done(scriptInterface, true);
}

@wrapMethod(DodgeEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    let hold = SPDash.Begin(stateContext, scriptInterface, false);
    let player = scriptInterface.executionOwner as PlayerPuppet;
    if IsDefined(player) {
        player.m_spDodgeUntil = hold > 0.0 ? SPDash.Now(scriptInterface) + hold : 0.0;
    }
}

// keep the dodge going: its ground exits wait for the game's DodgeBuff (0.2 s); ours also for the hold. A fall stays
// the game's, so a dodge off a ledge drops as before.
@wrapMethod(DodgeDecisions)
protected const func ToStand(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    return wrappedMethod(stateContext, scriptInterface) && !SPDash.Holding(scriptInterface);
}

@wrapMethod(DodgeDecisions)
protected const func ToCrouch(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    return wrappedMethod(stateContext, scriptInterface) && !SPDash.Holding(scriptInterface);
}

@wrapMethod(DodgeDecisions)
protected const func ToSlide(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    return wrappedMethod(stateContext, scriptInterface) && !SPDash.Holding(scriptInterface);
}

@wrapMethod(DodgeAirEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPDash.Begin(stateContext, scriptInterface, true);
}

// Endless dashes (2026-12-10, the player: "make them infinite both in air and on land"). Every dash is a short
// Sandevistan and costs Overdrive; the game's limits are lifted while Overdrive drives and V has a Sandevistan:
//  * the dash cooldown (BaseStatusEffect.DodgeCooldown / DodgeAirCooldown, 0.4 s) comes off after dashGap;
//  * the one-air-dash rule ('disableAirDash', 'currentNumberOfAirDodges') and Gemini III's own count
//    ('Gemini3AirDashesUsed') are reset before each check;
//  * dashes cost no stamina (IsDodgeStaminaFree, SPSystem's modifier).
// The air-dash perk (Reflexes_Central_Milestone_3) is still needed for air dashes.
@wrapMethod(LocomotionTransition)
protected final const func WantsToDodge(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    SPDash.Unlimit(stateContext, scriptInterface);
    return wrappedMethod(stateContext, scriptInterface);
}

@wrapMethod(DodgeAirDecisions)
protected const func EnterCondition(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    SPDash.Unlimit(stateContext, scriptInterface);
    return wrappedMethod(stateContext, scriptInterface);
}

@wrapMethod(PlayerPuppet)
protected cb func OnStatusEffectApplied(evt: ref<ApplyStatusEffectEvent>) -> Bool {
    let r = wrappedMethod(evt);
    if IsDefined(evt.staticData) {
        let id = evt.staticData.GetID();
        if id == t"BaseStatusEffect.DodgeCooldown" || id == t"BaseStatusEffect.DodgeAirCooldown" {
            SPDash.ShortenCooldown(this);
        }
    }
    return r;
}

public class SPDashCooldownOff extends DelayCallback {
    public let player: wref<PlayerPuppet>;

    public func Call() -> Void {
        if IsDefined(this.player) {
            SPDash.CooldownOff(this.player);
        }
    }
}

public abstract class SPDash {
    public static func Endless(scriptInterface: ref<StateGameScriptInterface>) -> Bool {
        let set = SPSettings.Now();
        return set.dashEndless && set.odOn && scriptInterface.HasStatFlag(gamedataStatType.HasSandevistan);
    }

    public static func Unlimit(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Void {
        if !SPDash.Endless(scriptInterface) {
            return;
        }
        stateContext.SetPermanentBoolParameter(n"disableAirDash", false, true);
        stateContext.SetPermanentIntParameter(n"currentNumberOfAirDodges", 0, true);
        stateContext.SetPermanentIntParameter(n"Gemini3AirDashesUsed", 0, true);
    }

    public static func ShortenCooldown(player: ref<PlayerPuppet>) -> Void {
        let set = SPSettings.Now();
        if !set.dashEndless || !set.odOn {
            return;
        }
        if set.dashGap <= 0.01 {
            SPDash.CooldownOff(player);
            return;
        }
        let cb = new SPDashCooldownOff();
        cb.player = player;
        GameInstance.GetDelaySystem(player.GetGame()).DelayCallback(cb, set.dashGap, false);
    }

    public static func CooldownOff(player: ref<PlayerPuppet>) -> Void {
        StatusEffectHelper.RemoveStatusEffect(player, t"BaseStatusEffect.DodgeCooldown");
        StatusEffectHelper.RemoveStatusEffect(player, t"BaseStatusEffect.DodgeAirCooldown");
    }

    public static func Now(scriptInterface: ref<StateGameScriptInterface>) -> Float {
        return EngineTime.ToFloat(GameInstance.GetEngineTime(scriptInterface.GetGame()));
    }

    public static func Holding(scriptInterface: ref<StateGameScriptInterface>) -> Bool {
        let player = scriptInterface.executionOwner as PlayerPuppet;
        return IsDefined(player) && player.m_spDodgeUntil > 0.0 && SPDash.Now(scriptInterface) < player.m_spDodgeUntil;
    }

    // returns how long the ground dodge should be held (0 = the game's own)
    public static func Begin(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>, air: Bool) -> Float {
        let player = scriptInterface.executionOwner as PlayerPuppet;
        if !IsDefined(player) {
            return 0.0;
        }
        let set = SPSettings.Now();
        let on = set.dashOn && scriptInterface.HasStatFlag(gamedataStatType.HasSandevistan);
        if set.dashLog {
            player.m_spDodgeFrom = player.GetWorldPosition();
            player.m_spDodgeAt = SPDash.Now(scriptInterface);
            player.m_spDodgeLonger = false;
            player.m_spDodgeAfter = 1.0;
        }
        player.m_spDodgeRoom = 1.0;
        // every dash is a short Sandevistan: it costs Overdrive, also outside one, also the game's own dodge.
        // 2026-12-13 (the player): with no room left under the cap the implant cannot carry it - the dash comes out
        // shorter than the game's own and the implant sparks (short circuit); part of the room = part of the way
        let sys = SPSystem.Get(player.GetGame());
        let room: Float = 1.0;
        if IsDefined(sys) && set.odOn && scriptInterface.HasStatFlag(gamedataStatType.HasSandevistan) {
            let cost = set.dashOverdrive * SPAfterstep.Cost(sys);
            if set.dashRoomOn && cost > 0.0 {
                room = ClampF((sys.Cap() - sys.Overdrive()) / cost, 0.0, 1.0);
            }
            sys.AddOverdrive(cost);
        }
        player.m_spDodgeRoom = room;
        if room < 1.0 {
            sys.Feel().ShortCircuit(sys, player, "dash with room for " + IntToString(RoundF(room * 100.0)) + " % of its cost (Overdrive "
                + FloatToStringPrec(sys.Overdrive(), 0) + ", cap " + FloatToStringPrec(sys.Cap(), 0) + ")");
        }
        // Afterstep: farther inside the Sandevistan (also the game's own dodge when the base ability is off)
        let after = room < 1.0 ? 1.0 : SPAfterstep.Push(sys);
        if !on && after <= 1.0 && room >= 1.0 {
            return 0.0;
        }
        // no push from the game (its leap to a target, an air dash it refused): leave that dodge as it is
        let r = stateContext.GetTemporaryVectorParameter(n"impulse");
        if !r.valid {
            return 0.0;
        }
        let full = (on ? set.dashPush : 1.0) * after;
        let short = ClampF(set.dashNoRoom, 0.1, 1.0);
        let push = short + (full - short) * room;
        stateContext.SetTemporaryVectorParameter(n"impulse", r.value * push, true);
        if room < 1.0 {
            player.m_spDodgeAfter = 1.0;
            player.m_spDodgeLonger = room > 0.0;
            // no hold of ours (part of it for part of the room); the game's own dodge ends it
            return air ? 0.0 : (on ? set.dashHold : 0.2) * room;
        }
        player.m_spDodgeAfter = after;
        player.m_spDodgeLonger = true;
        // the dodge's own top speed (25 m/s) would cut the push; the game clears this flag when the dodge ends
        // (ground only: the air dodge's exit does not clear it)
        if !air {
            stateContext.SetPermanentBoolParameter(n"TemporarySpeedLimitIgnore", true, true);
        }
        if set.dashFx {
            GameObjectEffectHelper.StartEffectEvent(player, n"dash", false, null, true);
        }
        return air ? 0.0 : (on ? set.dashHold : 0.2) * SPAfterstep.Hold(sys);
    }

    // the dodge ended: how far it carried V and for how long (the dodge itself, not the running after it)
    public static func Done(scriptInterface: ref<StateGameScriptInterface>, air: Bool) -> Void {
        let player = scriptInterface.executionOwner as PlayerPuppet;
        if !IsDefined(player) || player.m_spDodgeAt <= 0.0 || !SPSettings.Now().dashLog {
            return;
        }
        let secs = SPDash.Now(scriptInterface) - player.m_spDodgeAt;
        let d = player.GetWorldPosition() - player.m_spDodgeFrom;
        d.Z = 0.0;
        let m = Vector4.Length(d);
        player.m_spDodgeAt = 0.0;
        let set = SPSettings.Now();
        SPLog.Line("dodge " + (air ? "air " : "") + FloatToStringPrec(m, 2) + " m in " + FloatToStringPrec(secs, 2) + " s, "
            + FloatToStringPrec(m / MaxF(secs, 0.01), 1) + " m/s ("
            + (player.m_spDodgeLonger ? "longer: push x" + FloatToStringPrec(set.dashPush, 2) + ", hold " + FloatToStringPrec(set.dashHold, 2) + " s" : "the game's own")
            + (player.m_spDodgeAfter > 1.0 ? ", Afterstep x" + FloatToStringPrec(player.m_spDodgeAfter, 2) : "")
            + (player.m_spDodgeRoom < 1.0 ? ", NO ROOM: " + IntToString(RoundF(player.m_spDodgeRoom * 100.0)) + " % room, push x"
                + FloatToStringPrec(ClampF(set.dashNoRoom, 0.1, 1.0) + ((set.dashOn ? set.dashPush : 1.0) - ClampF(set.dashNoRoom, 0.1, 1.0)) * player.m_spDodgeRoom, 2) : "") + ")");
    }
}
