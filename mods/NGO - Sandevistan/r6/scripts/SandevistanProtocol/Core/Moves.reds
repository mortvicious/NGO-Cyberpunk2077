// Sandevistan Protocol - Slide Burst (tree index 3) and Closing Distance (index 2), 2026-12-11, in the new direction:
// the implant's speed stays its own; these change what V's body does inside the time.
// Both ride the game's own moves (the slide, the quick melee's lunge) - no teleport.
module SandevistanProtocol

// Slide Burst: a slide started inside the Sandevistan holds the implant steady for sbSteady s (no stutter, no aim
// sway) and slows less (V's Deceleration x sbDecel while it lasts), Overdrive +sbOverdrive.
@addField(PlayerPuppet)
public let m_spSlideMod: ref<gameStatModifierData>;

@addField(PlayerPuppet)
public let m_spSlideFrom: Vector4;

@addField(PlayerPuppet)
public let m_spSlideAt: Float;

@wrapMethod(SlideEvents)
public func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    SPSlideBurst.Begin(scriptInterface);
}

@wrapMethod(SlideEvents)
public func OnExitHelper(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>, dontStopRumble: Bool) -> Void {
    wrappedMethod(stateContext, scriptInterface, dontStopRumble);
    SPSlideBurst.End(scriptInterface);
}

public abstract class SPSlideBurst {
    public static func Begin(scriptInterface: ref<StateGameScriptInterface>) -> Void {
        let player = scriptInterface.executionOwner as PlayerPuppet;
        if !IsDefined(player) {
            return;
        }
        let sys = SPSystem.Get(player.GetGame());
        let set = SPSettings.Now();
        if !set.sbOn || !IsDefined(sys) || !sys.Running() || sys.Level(3) <= 0 {
            return;
        }
        sys.Steady(set.sbSteady);
        if set.odOn && set.sbOverdrive > 0.0 {
            sys.AddOverdrive(set.sbOverdrive);
        }
        if !IsDefined(player.m_spSlideMod) && set.sbDecel < 1.0 {
            player.m_spSlideMod = RPGManager.CreateStatModifier(gamedataStatType.Deceleration, gameStatModifierType.Multiplier, ClampF(set.sbDecel, 0.05, 1.0));
            scriptInterface.GetStatsSystem().AddModifier(Cast<StatsObjectID>(scriptInterface.executionOwnerEntityID), player.m_spSlideMod);
        }
        player.m_spSlideFrom = player.GetWorldPosition();
        player.m_spSlideAt = sys.RealNow();
        GameObjectEffectHelper.StartEffectEvent(player, n"dash", false, null, true);
    }

    public static func End(scriptInterface: ref<StateGameScriptInterface>) -> Void {
        let player = scriptInterface.executionOwner as PlayerPuppet;
        if !IsDefined(player) {
            return;
        }
        if IsDefined(player.m_spSlideMod) {
            scriptInterface.GetStatsSystem().RemoveModifier(Cast<StatsObjectID>(scriptInterface.executionOwnerEntityID), player.m_spSlideMod);
            player.m_spSlideMod = null;
        }
        if player.m_spSlideAt > 0.0 {
            let sys = SPSystem.Get(player.GetGame());
            let secs = IsDefined(sys) ? sys.RealNow() - player.m_spSlideAt : 0.0;
            let d = player.GetWorldPosition() - player.m_spSlideFrom;
            d.Z = 0.0;
            SPLog.Line("slide burst: " + FloatToStringPrec(Vector4.Length(d), 1) + " m in " + FloatToStringPrec(secs, 2) + " s (real), steady " + FloatToStringPrec(SPSettings.Now().sbSteady, 1) + " s");
            player.m_spSlideAt = 0.0;
        }
    }
}

// Closing Distance: the quick melee's own lunge reaches clRange (level 2: clRange2) m to the enemy under the crosshair.
// The game already slides V to a quick-melee target within 3 m (AdjustPlayerPosition); we widen its reach and give the
// slide a time that fits the distance, face the target with an eased turn and play the dash effect at take-off.
// Overdrive +clOverdrive inside the Sandevistan, +clOutside outside it (only a lunge past the game's own 3 m costs).
@addField(QuickMeleeEvents)
private let m_spBaseRange: Float;

@wrapMethod(QuickMeleeEvents)
protected func GetAttackParameters(scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(scriptInterface);
    this.m_spBaseRange = this.m_quickMeleeAttackData.adjustmentRange;
    let reach = SPClosing.Reach(scriptInterface);
    if reach > this.m_quickMeleeAttackData.adjustmentRange {
        this.m_quickMeleeAttackData.shouldAdjust = true;
        this.m_quickMeleeAttackData.adjustmentRange = reach;
    }
}

@wrapMethod(QuickMeleeEvents)
protected func GetQuickMeleeTarget(scriptInterface: ref<StateGameScriptInterface>, opt withinDistance: Float) -> ref<GameObject> {
    let t = wrappedMethod(scriptInterface, withinDistance);
    if !IsDefined(t) || withinDistance <= this.m_spBaseRange {
        return t;
    }
    let player = scriptInterface.executionOwner as PlayerPuppet;
    if !IsDefined(player) {
        return t;
    }
    let dist = Vector4.Distance(player.GetWorldPosition(), t.GetWorldPosition());
    if dist > this.m_spBaseRange {
        let set = SPSettings.Now();
        this.m_quickMeleeAttackData.adjustmentDuration = ClampF(dist / MaxF(set.clSpeed, 5.0), this.m_quickMeleeAttackData.adjustmentDuration, 0.6);
        SPClosing.Leap(player, t, dist, this.m_quickMeleeAttackData.adjustmentDuration);
    }
    return t;
}

public abstract class SPClosing {
    public static func Reach(scriptInterface: ref<StateGameScriptInterface>) -> Float {
        let set = SPSettings.Now();
        let player = scriptInterface.executionOwner as PlayerPuppet;
        if !set.clOn || !IsDefined(player) || !scriptInterface.HasStatFlag(gamedataStatType.HasSandevistan) {
            return 0.0;
        }
        let sys = SPSystem.Get(player.GetGame());
        if !IsDefined(sys) {
            return 0.0;
        }
        let lvl = sys.Level(2);
        if lvl <= 0 {
            return 0.0;
        }
        return lvl >= 2 ? set.clRange2 : set.clRange;
    }

    public static func Leap(player: ref<PlayerPuppet>, t: ref<GameObject>, dist: Float, secs: Float) -> Void {
        let set = SPSettings.Now();
        let sys = SPSystem.Get(player.GetGame());
        let inside = IsDefined(sys) && sys.Running();
        if IsDefined(sys) && set.odOn {
            sys.AddOverdrive(inside ? set.clOverdrive : set.clOutside);
        }
        let npc = t as NPCPuppet;
        if IsDefined(npc) {
            let req: AimRequest;
            req.lookAtTarget = SPPreAim.Head(npc);
            req.duration = MaxF(secs * 0.6, 0.05);
            req.maxDuration = MaxF(secs, 0.1);
            req.easeIn = true;
            req.easeOut = true;
            req.precision = 0.02;
            req.adjustPitch = true;
            req.adjustYaw = true;
            req.checkRange = false;
            req.endOnTargetReached = true;
            req.endOnTimeExceeded = true;
            req.processAsInput = true;
            GameInstance.GetTargetingSystem(player.GetGame()).LookAt(player, req);
        }
        GameObjectEffectHelper.StartEffectEvent(player, n"dash", false, null, true);
        SPLog.Line("closing distance: lunge " + FloatToStringPrec(dist, 1) + " m in " + FloatToStringPrec(secs, 2) + " s ("
            + (inside ? "inside" : "outside") + " the Sandevistan)");
    }
}
