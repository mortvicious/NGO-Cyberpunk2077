// Sandevistan Protocol - V's Kerenzikov as a short Sandevistan (2026-12-10).
// The player: "all time dilation effects work on a person the same way, just the Sandevistan is bigger" - so the
// Kerenzikov is a flick of the same craft: at most krSecs (0.5 s, real time), no cooldown, and each use adds Overdrive
// and Distortion. The game's own state machine still runs it (timeDilationTransitions.script, KerenzikovEvents):
//  * start: after its OnEnter, a real-time callback takes the Kerenzikov buff off V after krSecs; the state machine
//    leaves the state when the buff is gone (KerenzikovDecisions.ToTimeDilationReady);
//  * end: the buff's removal applies BaseStatusEffect.KerenzikovCooldown (an inverted effector); right after the
//    state's exit we take it off again (and SPSystem's tick does too, 10 times a second).
module SandevistanProtocol

@wrapMethod(KerenzikovEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPKerenzikov.Began(scriptInterface);
}

@wrapMethod(KerenzikovEvents)
protected func OnExit(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPKerenzikov.Ended(scriptInterface);
}

@wrapMethod(KerenzikovEvents)
protected func OnForcedExit(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPKerenzikov.Ended(scriptInterface);
}

@addField(PlayerPuppet)
public let m_spKerenGen: Int32;

@addField(PlayerPuppet)
public let m_spKerenAt: Float;

public abstract class SPKerenzikov {
    public static func Began(scriptInterface: ref<StateGameScriptInterface>) -> Void {
        let player = scriptInterface.executionOwner as PlayerPuppet;
        let set = SPSettings.Now();
        if !IsDefined(player) || !set.krOn {
            return;
        }
        let game = player.GetGame();
        player.m_spKerenGen += 1;
        player.m_spKerenAt = EngineTime.ToFloat(GameInstance.GetEngineTime(game));
        let cb = new SPKerenzikovEnd();
        cb.player = player;
        cb.gen = player.m_spKerenGen;
        GameInstance.GetDelaySystem(game).DelayCallback(cb, MaxF(set.krSecs, 0.05), false);
        let sys = SPSystem.Get(game);
        if IsDefined(sys) {
            if set.odOn {
                sys.AddOverdrive(set.krOverdrive);
            }
            sys.AddDistortion(player, set.krDistortion);
            SPLog.Line("kerenzikov: start, " + FloatToStringPrec(set.krSecs, 2) + " s, Overdrive now " + FloatToStringPrec(sys.Overdrive(), 1)
                + ", Distortion " + FloatToStringPrec(sys.Distortion(), 3));
        }
    }

    public static func Ended(scriptInterface: ref<StateGameScriptInterface>) -> Void {
        let player = scriptInterface.executionOwner as PlayerPuppet;
        let set = SPSettings.Now();
        if !IsDefined(player) || !set.krOn {
            return;
        }
        player.m_spKerenGen += 1;
        if set.krNoCooldown {
            StatusEffectHelper.RemoveStatusEffect(player, t"BaseStatusEffect.KerenzikovCooldown");
        }
        let held = EngineTime.ToFloat(GameInstance.GetEngineTime(player.GetGame())) - player.m_spKerenAt;
        SPLog.Line("kerenzikov: end after " + FloatToStringPrec(held, 2) + " s");
    }
}

// krSecs after the start: the buff comes off, the game ends the state
public class SPKerenzikovEnd extends DelayCallback {
    public let player: wref<PlayerPuppet>;
    public let gen: Int32;

    public func Call() -> Void {
        let player = this.player;
        if !IsDefined(player) || player.m_spKerenGen != this.gen {
            return;
        }
        if StatusEffectSystem.ObjectHasStatusEffect(player, t"BaseStatusEffect.KerenzikovPlayerBuff") {
            StatusEffectHelper.RemoveStatusEffect(player, t"BaseStatusEffect.KerenzikovPlayerBuff");
        }
    }
}
