// Sandevistan Protocol - the first perks of the new direction (2026-12-10: speed is the implant's; perks change what V
// does inside its time). Tree indices: 0 Afterstep, 1 Slipstream (UI\TreeData.reds order). Numbers in Settings ->
// Mods -> Sandevistan -> Perks.
module SandevistanProtocol

public abstract class SPAfterstep {
    // Afterstep (index 0): inside the Sandevistan a dash carries farther - push x(1 + asPush a level); level 2 also
    // holds it asHold2 longer and costs half the Overdrive. Returns the push factor (1 = no change).
    public static func Push(sys: ref<SPSystem>) -> Float {
        if !IsDefined(sys) || !sys.Running() {
            return 1.0;
        }
        let lvl = sys.Level(0);
        return lvl > 0 ? 1.0 + MaxF(SPSettings.Now().asPush, 0.0) * Cast<Float>(lvl) : 1.0;
    }

    public static func Hold(sys: ref<SPSystem>) -> Float {
        return IsDefined(sys) && sys.Running() && sys.Level(0) >= 2 ? MaxF(SPSettings.Now().asHold2, 1.0) : 1.0;
    }

    public static func Cost(sys: ref<SPSystem>) -> Float {
        return IsDefined(sys) && sys.Running() && sys.Level(0) >= 2 ? 0.5 : 1.0;
    }
}

// Slipstream (index 1): inside the Sandevistan, moving across her own view makes shots miss - Evasion grows with her
// real sideways speed (slFrom m/s none, slFull m/s the most, slMax %). Its own modifier, beside Point I's.
public class SPSlipstream {
    private let m_mod: ref<gameStatModifierData>;
    private let m_value: Float;
    private let m_lastPos: Vector4;
    private let m_lastAt: Float;
    private let m_side: Float;
    private let m_logAt: Float;

    public final func Reset() -> Void {
        this.m_mod = null;
        this.m_value = 0.0;
        this.m_lastAt = 0.0;
        this.m_side = 0.0;
    }

    public final func Run(sys: ref<SPSystem>, player: ref<PlayerPuppet>) -> Void {
        let set = SPSettings.Now();
        let now = sys.RealNow();
        let pos = player.GetWorldPosition();
        if this.m_lastAt > 0.0 && now - this.m_lastAt > 0.001 {
            let fwd = GameInstance.GetCameraSystem(player.GetGame()).GetActiveCameraForward();
            let right = new Vector4(fwd.Y, -fwd.X, 0.0, 0.0);
            let d = pos - this.m_lastPos;
            d.Z = 0.0;
            let side = AbsF(Vector4.Dot(d, Vector4.Normalize(right))) / (now - this.m_lastAt);
            this.m_side = this.m_side * 0.7 + side * 0.3;
        }
        this.m_lastPos = pos;
        this.m_lastAt = now;
        let want: Float = 0.0;
        if sys.Level(1) > 0 && set.slMax > 0.0 {
            want = set.slMax * ClampF((this.m_side - set.slFrom) / MaxF(set.slFull - set.slFrom, 0.5), 0.0, 1.0);
        }
        // re-sent in 5 % steps
        if AbsF(want - this.m_value) >= 5.0 || (want <= 0.0 && this.m_value > 0.0) {
            this.Set(player, want);
            if want > 0.0 && now - this.m_logAt > 3.0 {
                this.m_logAt = now;
                SPLog.Line("slipstream: " + FloatToStringPrec(want, 0) + " % evasion at " + FloatToStringPrec(this.m_side, 1) + " m/s sideways");
            }
        }
    }

    public final func Off(player: ref<PlayerPuppet>) -> Void {
        if IsDefined(player) {
            this.Set(player, 0.0);
        }
        this.m_lastAt = 0.0;
        this.m_side = 0.0;
    }

    private final func Set(player: ref<PlayerPuppet>, percent: Float) -> Void {
        let stats = GameInstance.GetStatsSystem(player.GetGame());
        let id = Cast<StatsObjectID>(player.GetEntityID());
        if IsDefined(this.m_mod) {
            stats.RemoveModifier(id, this.m_mod);
            this.m_mod = null;
        }
        this.m_value = 0.0;
        if percent > 0.0 {
            this.m_mod = RPGManager.CreateStatModifier(gamedataStatType.Evasion, gameStatModifierType.Additive, percent);
            stats.AddModifier(id, this.m_mod);
            this.m_value = percent;
        }
    }
}

// Pre-aim (index 13): starting the Sandevistan with a gun out turns the aim onto the nearest head within paAngle deg -
// an eased turn by the game's own aim request (TargetingSystem.LookAt, as Restricted Hardware's head aim), never a jump.
// Level 2: each kill by V inside the Sandevistan turns onto the next head within paNext deg. Overdrive +paOverdrive a turn.
public abstract class SPPreAim {
    public static func Snap(sys: ref<SPSystem>, player: ref<PlayerPuppet>, maxDeg: Float, why: String) -> Bool {
        let set = SPSettings.Now();
        if !set.paOn || !IsDefined(sys) || !IsDefined(player) || sys.Level(13) <= 0 || SPTechnique.Kind(player) != 2 {
            return false;
        }
        let ts = GameInstance.GetTargetingSystem(player.GetGame());
        let ang: EulerAngles;
        let t = ts.GetObjectClosestToCrosshair(player, ang, TSQ_EnemyNPC()) as NPCPuppet;
        if !IsDefined(t) || t.IsDead() || !t.IsAttached() {
            return false;
        }
        let off = SqrtF(ang.Yaw * ang.Yaw + ang.Pitch * ang.Pitch);
        let dist = Vector4.Distance(t.GetWorldPosition(), player.GetWorldPosition());
        if off > maxDeg || dist > set.paRange || !ts.IsVisibleTarget(player, t) {
            return false;
        }
        let req: AimRequest;
        req.lookAtTarget = SPPreAim.Head(t);
        req.duration = MaxF(set.paSecs, 0.03);
        req.maxDuration = MaxF(set.paSecs, 0.03) * 2.0;
        req.easeIn = true;
        req.easeOut = true;
        req.precision = 0.01;
        req.adjustPitch = true;
        req.adjustYaw = true;
        req.checkRange = false;
        req.endOnCameraInputApplied = false;
        req.endOnTargetReached = true;
        req.endOnTimeExceeded = true;
        req.endOnAimingStopped = false;
        req.processAsInput = true;
        ts.LookAt(player, req);
        if set.odOn && set.paOverdrive > 0.0 {
            sys.AddOverdrive(set.paOverdrive);
        }
        SPLog.Line("pre-aim (" + why + "): turned " + FloatToStringPrec(off, 1) + " deg onto a head at " + FloatToStringPrec(dist, 0) + " m");
        return true;
    }

    public static func Head(npc: ref<NPCPuppet>) -> Vector4 {
        let wt: WorldTransform;
        if npc.GetSlotComponent().GetSlotTransform(n"Head", wt) {
            return WorldPosition.ToVector4(WorldTransform.GetWorldPosition(wt));
        }
        return npc.GetWorldPosition() + new Vector4(0.0, 0.0, 1.65, 0.0);
    }
}

public class SPPreAimNext extends DelayCallback {
    public let player: wref<PlayerPuppet>;

    public func Call() -> Void {
        if !IsDefined(this.player) {
            return;
        }
        let sys = SPSystem.Get(this.player.GetGame());
        if IsDefined(sys) && sys.Running() {
            SPPreAim.Snap(sys, this.player, SPSettings.Now().paNext, "kill");
        }
    }
}

// level 2: a kill by V inside the Sandevistan - the next head, a moment later (the dead one leaves the target list)
@wrapMethod(NPCPuppet)
protected cb func OnDeath(evt: ref<gameDeathEvent>) -> Bool {
    let r = wrappedMethod(evt);
    let player = evt.instigator as PlayerPuppet;
    if IsDefined(player) {
        let sys = SPSystem.Get(player.GetGame());
        if IsDefined(sys) && sys.Running() && sys.Level(13) >= 2 && SPSettings.Now().paOn {
            let cb = new SPPreAimNext();
            cb.player = player;
            GameInstance.GetDelaySystem(player.GetGame()).DelayCallback(cb, 0.05, false);
        }
    }
    return r;
}
