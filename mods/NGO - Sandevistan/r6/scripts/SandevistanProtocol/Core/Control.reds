// Sandevistan Protocol - control at depth (2026-12-10, the new direction: speed is the implant's, depth costs control).
// Above Overdrive 60 (setting) the hands lose their hold: the held gun's own aim sway (the game's Sway* weapon stats,
// seen while aiming down sights) grows and quickens with depth, and a fast turn of the camera smears the screen.
// Input is never delayed. Steady Hands (tree index 7) halves the sway; a steady window (Flow State, Slide Burst)
// holds both off. Everything comes off when the Sandevistan ends.
module SandevistanProtocol

public class SPControl {
    private let m_weaponId: EntityID;
    private let m_mods: array<ref<gameStatModifierData>>;
    private let m_applied: Float;
    private let m_lastFwd: Vector4;
    private let m_lastAt: Float;
    private let m_turn: Float;
    private let m_smearUntil: Float;
    private let m_smear: Bool;
    private let m_smears: Int32;
    private let m_logAt: Float;

    public final func Reset() -> Void {
        ArrayClear(this.m_mods);
        this.m_applied = 0.0;
        this.m_lastAt = 0.0;
        this.m_turn = 0.0;
        this.m_smearUntil = 0.0;
        this.m_smear = false;
        this.m_smears = 0;
    }

    // 0 at the start (csAbove), 1 at 100 above it, up to 1.5
    public static func Depth(sys: ref<SPSystem>, set: ref<SPSettings>) -> Float {
        if !set.csOn || sys.IsSteady() {
            return 0.0;
        }
        return ClampF((sys.Overdrive() - set.csAbove) / 100.0, 0.0, 1.5);
    }

    // every frame while the Sandevistan runs
    public final func Run(sys: ref<SPSystem>, player: ref<PlayerPuppet>, set: ref<SPSettings>) -> Void {
        let f = SPControl.Depth(sys, set);
        let now = sys.RealNow();
        // aim sway: Steady Hands halves it
        let sway = f * MaxF(set.swAmp, 0.0);
        if sys.Level(7) > 0 {
            sway *= 0.5;
        }
        this.Sway(player, sway, f, set);
        // smear: a fast turn at depth; the turn needed drops as she goes deeper
        let fwd = GameInstance.GetCameraSystem(player.GetGame()).GetActiveCameraForward();
        if this.m_lastAt > 0.0 && now - this.m_lastAt > 0.001 {
            let c = ClampF(Vector4.Dot(Vector4.Normalize(fwd), Vector4.Normalize(this.m_lastFwd)), -1.0, 1.0);
            let deg = Rad2Deg(AcosF(c)) / (now - this.m_lastAt);
            this.m_turn = this.m_turn * 0.5 + deg * 0.5;
        }
        this.m_lastFwd = fwd;
        this.m_lastAt = now;
        if set.smOn && f > 0.0 {
            let need = MaxF(set.smTurn, 30.0) * (1.2 - 0.6 * MinF(f, 1.0));
            if this.m_turn >= need {
                if now >= this.m_smearUntil {
                    this.m_smears += 1;
                }
                this.m_smearUntil = now + MaxF(set.smHold, 0.05) * (0.6 + 0.4 * MinF(f, 1.5));
            }
        }
        this.Smear(player, now < this.m_smearUntil);
    }

    public final func Off(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) {
            return;
        }
        this.Sway(player, 0.0, 0.0, SPSettings.Now());
        this.m_smearUntil = 0.0;
        this.Smear(player, false);
        this.m_lastAt = 0.0;
    }

    public final func Smears() -> Int32 {
        let n = this.m_smears;
        this.m_smears = 0;
        return n;
    }

    // the held gun's sway: amplitude x(1 + sway), pattern quicker by swFast x depth; re-sent on a 0.1 change
    private final func Sway(player: ref<PlayerPuppet>, sway: Float, f: Float, set: ref<SPSettings>) -> Void {
        let weapon = GameObject.GetActiveWeapon(player);
        let id: EntityID;
        if IsDefined(weapon) && sway > 0.0 {
            id = weapon.GetEntityID();
        }
        let same = EntityID.IsDefined(id) && id == this.m_weaponId;
        if same && AbsF(sway - this.m_applied) < 0.1 {
            return;
        }
        let stats = GameInstance.GetStatsSystem(player.GetGame());
        if ArraySize(this.m_mods) > 0 && EntityID.IsDefined(this.m_weaponId) {
            for m in this.m_mods {
                stats.RemoveModifier(Cast<StatsObjectID>(this.m_weaponId), m);
            }
        }
        ArrayClear(this.m_mods);
        this.m_applied = 0.0;
        this.m_weaponId = id;
        if !EntityID.IsDefined(id) {
            return;
        }
        let sid = Cast<StatsObjectID>(id);
        ArrayPush(this.m_mods, RPGManager.CreateStatModifier(gamedataStatType.SwaySideMaximumAngleDistance, gameStatModifierType.AdditiveMultiplier, sway));
        ArrayPush(this.m_mods, RPGManager.CreateStatModifier(gamedataStatType.SwaySideMinimumAngleDistance, gameStatModifierType.AdditiveMultiplier, sway));
        ArrayPush(this.m_mods, RPGManager.CreateStatModifier(gamedataStatType.SwayCenterMaximumAngleOffset, gameStatModifierType.AdditiveMultiplier, sway));
        ArrayPush(this.m_mods, RPGManager.CreateStatModifier(gamedataStatType.SwayTraversalTime, gameStatModifierType.AdditiveMultiplier, -ClampF(set.swFast * MinF(f, 1.0), 0.0, 0.9)));
        for m in this.m_mods {
            stats.AddModifier(sid, m);
        }
        this.m_applied = sway;
        let now = EngineTime.ToFloat(GameInstance.GetEngineTime(player.GetGame()));
        if now - this.m_logAt > 3.0 {
            this.m_logAt = now;
            SPLog.Line("control: aim sway x" + FloatToStringPrec(1.0 + sway, 2) + " (sway distance now "
                + FloatToStringPrec(stats.GetStatValue(sid, gamedataStatType.SwaySideMaximumAngleDistance), 2) + " deg)");
        }
    }

    // 2026-12-13: the game's dash blur (motion blur + streaks, the one every dodge shows) once per smear - the old
    // colour grade (anesthesia) did not read as a smear at all
    private final func Smear(player: ref<PlayerPuppet>, on: Bool) -> Void {
        if Equals(on, this.m_smear) {
            return;
        }
        this.m_smear = on;
        if on && SPSettings.Now().feelOn {
            GameObjectEffectHelper.StartEffectEvent(player, n"dash", false, null, true);
        }
    }
}
