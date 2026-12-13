// Sandevistan Protocol - phase 1: Overdrive drives V's Sandevistan (2026-12-09).
// The game's own state machine (SandevistanDecisions / SandevistanEvents) still starts, runs and ends it - every mod
// that reads that state keeps working. We only set its numbers: on enter, every frame and on exit. Numbers and rules
// are in Core\System.reds (SPSystem), settings in UI\Settings.reds (Settings -> Mods -> Sandevistan Protocol).
module SandevistanProtocol

// no new start during a come-down
@wrapMethod(SandevistanDecisions)
protected const func EnterCondition(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
    if !wrappedMethod(stateContext, scriptInterface) {
        return false;
    }
    let sys = SPSystem.Get(scriptInterface.executionOwner.GetGame());
    // no start during a come-down, nor inside the game's clean-up 1 s after the last run (it would kill the new one)
    if IsDefined(sys) && sys.Drives() && (sys.InComedown() || sys.JustEnded()) {
        sys.Refused(sys.InComedown() ? "start refused in the come-down" : "start refused right after the last run");
        return false;
    }
    // Overdrive already at the cap (Kerenzikov and dashes fill it while the Sandevistan is off): no start that would be
    // thrown out at once
    if IsDefined(sys) && sys.Drives() && sys.RefusesOverCap() {
        return false;
    }
    // Phase II and worse: a start can fail (one roll per press; SPBody.FailsStart)
    if IsDefined(sys) && sys.Drives() && sys.FailsStart() {
        return false;
    }
    return true;
}

@addField(SandevistanEvents)
private let m_spItemScale: Float;

@wrapMethod(SandevistanEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    let player = scriptInterface.executionOwner as PlayerPuppet;
    let sys = SPSystem.Get(scriptInterface.executionOwner.GetGame());
    if !IsDefined(player) || !IsDefined(sys) || !sys.Drives() {
        return;
    }
    sys.Begin(player);
    this.m_spItemScale = scriptInterface.GetStatsSystem().GetStatValue(Cast<StatsObjectID>(scriptInterface.executionOwnerEntityID), gamedataStatType.TimeDilationSandevistanTimeScale);
    this.SPSend(sys, stateContext, scriptInterface);
}

@wrapMethod(SandevistanEvents)
protected func OnUpdate(timeDelta: Float, stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(timeDelta, stateContext, scriptInterface);
    let player = scriptInterface.executionOwner as PlayerPuppet;
    let sys = SPSystem.Get(scriptInterface.executionOwner.GetGame());
    if !IsDefined(player) || !IsDefined(sys) || !sys.Drives() || !sys.Running() {
        return;
    }
    if sys.Run(player) {
        sys.ThrowOut(player);
        return;
    }
    // the item's own scale changed: the game just set its world speed, put ours back at once
    let itemScale = scriptInterface.GetStatsSystem().GetStatValue(Cast<StatsObjectID>(scriptInterface.executionOwnerEntityID), gamedataStatType.TimeDilationSandevistanTimeScale);
    if itemScale != this.m_spItemScale {
        this.m_spItemScale = itemScale;
        sys.Resend();
    }
    this.SPSend(sys, stateContext, scriptInterface);
}

@wrapMethod(SandevistanEvents)
protected func OnExit(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPOverdriveEnd(scriptInterface);
}

@wrapMethod(SandevistanEvents)
protected func OnForcedExit(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPOverdriveEnd(scriptInterface);
}

@wrapMethod(SandevistanEvents)
protected func OnExitToTimeDilationPhotomode(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPOverdriveEnd(scriptInterface);
}

// world time through the game's own call (it also keeps V out of the world's slow), V's own time on the same key, so
// the game's exit clears both
@addMethod(SandevistanEvents)
private func SPSend(sys: ref<SPSystem>, stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    if !sys.TakeChange() {
        return;
    }
    this.SetTimeDilationGlobal(stateContext, scriptInterface, TimeDilationHelper.GetSandevistanKey(), sys.World(), 999.0);
    scriptInterface.GetTimeSystem().SetTimeDilationOnLocalPlayerZero(TimeDilationHelper.GetSandevistanKey(), sys.VSpeed(), 999.0);
}

func SPOverdriveEnd(scriptInterface: ref<StateGameScriptInterface>) -> Void {
    let sys = SPSystem.Get(scriptInterface.executionOwner.GetGame());
    if IsDefined(sys) {
        sys.End(scriptInterface.executionOwner as PlayerPuppet);
    }
}
