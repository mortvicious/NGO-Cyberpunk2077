// Sandevistan Protocol - phase 2 (2026-12-09): what depth does to V's body, and what Point I gives her.
//
//  * SPBody      - Phase on the body. Degree I: tremor (a camera shake; the perk Steady Hands takes it away at I-II) and
//                  coughing fits out of the Sandevistan. Degree II: the Sandevistan glitches (screen flicker), sometimes
//                  fails to start, and stray slow pulses stutter time out of it. Grit makes every degree one milder.
//                  Sounds are the game's own placeholders until the player's picks (design\sounds\sound_picker.html).
//  * SPPointOne  - past Point I (only with the perk Let Go): while V sprints her own time runs faster and the screen
//                  blurs; while she moves fast a share of the hits on her miss (the game's own Evasion roll on V).
// Numbers: Settings -> Mods -> Sandevistan Protocol -> The body (Phase) / Point I (Let Go).
module SandevistanProtocol

public class SPBody {
    private let m_nextTremor: Float;
    private let m_nextCough: Float;
    private let m_nextGlitch: Float;
    private let m_nextPulse: Float;
    private let m_failUntil: Float;
    private let m_rolledUntil: Float;

    public final func Reset() -> Void {
        this.m_nextTremor = 0.0;
        this.m_nextCough = 0.0;
        this.m_nextGlitch = 0.0;
        this.m_nextPulse = 0.0;
        this.m_failUntil = 0.0;
        this.m_rolledUntil = 0.0;
    }

    private static func Later(now: Float, gap: Float) -> Float {
        return now + MaxF(gap, 1.0) * RandRangeF(0.6, 1.4);
    }

    // 10 times a second (SPSystem.Tick)
    public final func Tick(sys: ref<SPSystem>, player: ref<PlayerPuppet>, set: ref<SPSettings>) -> Void {
        let now = sys.RealNow();
        let deg = sys.FeltDegree();
        let feel = sys.Feel();
        // Phase keeps V a little unwell all the time (each felt degree raises the floor of the unwell level)
        feel.Floor(set.bodyOn ? MaxF(set.feelBase, 0.0) * Cast<Float>(Max(deg, 0)) : 0.0);
        if !set.bodyOn || deg < 1 {
            this.m_nextTremor = 0.0;
            this.m_nextCough = 0.0;
            this.m_nextGlitch = 0.0;
            this.m_nextPulse = 0.0;
            return;
        }
        let f = Cast<Float>(deg);
        if this.m_nextTremor <= 0.0 {
            this.m_nextTremor = SPBody.Later(now, set.trGap / f);
            this.m_nextCough = SPBody.Later(now, set.coughGap);
            this.m_nextGlitch = SPBody.Later(now, set.glGap);
            this.m_nextPulse = SPBody.Later(now, set.pulseGap);
        }
        // tremor: Steady Hands (tree index 7) keeps the hands still at I-II
        if now >= this.m_nextTremor {
            this.m_nextTremor = SPBody.Later(now, set.trGap / f);
            if !(sys.Level(7) > 0 && deg <= 2) && set.trWeight > 0.0 {
                feel.Pulse(sys, SPFeel.ShakeLight(), set.trWeight * (0.7 + 0.3 * f), 0.9, 0.1, 0.35);
                feel.Bump(0.12 * f);
            }
        }
        // coughing fit: the breath heaves (heavy breathing camera, 3 s), a hard shake and a flinch, the view swims
        // (dizziness screen); sound: V's fast breathing as a placeholder - the game has no cough of hers in script
        if now >= this.m_nextCough {
            this.m_nextCough = SPBody.Later(now, set.coughGap);
            if !sys.Running() {
                GameObject.PlaySoundEvent(player, n"ono_v_breath_fast");
                feel.Pulse(sys, SPFeel.Breath(), 1.0, 3.0, 0.3, 1.5);
                feel.Pulse(sys, SPFeel.Shake(), 0.8, 0.8, 0.05, 0.3);
                feel.Bump(MaxF(set.coughFeel, 0.0));
                SPFeel.Kick(player, 0.9);
                SPLog.Line("body: coughing fit (Phase " + FloatToStringPrec(sys.Phase(), 2) + ")");
            }
        }
        if deg < 2 {
            return;
        }
        if now >= this.m_nextGlitch {
            this.m_nextGlitch = SPBody.Later(now, set.glGap);
            this.Glitch(sys, player, 0.35);
            SPLog.Line("body: Sandevistan glitch (Phase " + FloatToStringPrec(sys.Phase(), 2) + ")");
        }
        if now >= this.m_nextPulse {
            this.m_nextPulse = SPBody.Later(now, set.pulseGap);
            if !sys.Running() && !sys.InComedown() && set.pulseSecs > 0.0 {
                GameInstance.GetTimeSystem(player.GetGame()).SetTimeDilation(n"sp_pulse", ClampF(set.pulseWorld, 0.05, 1.0), set.pulseSecs);
                GameObject.PlaySoundEvent(player, n"g_sc_bd_rewind_pause");
                SPLog.Line("body: stray slow pulse " + FloatToStringPrec(set.pulseSecs, 1) + " s");
            }
        }
    }

    // the screen glitches like a hacked implant (the game's netrunner-hack glitch), a flinch, the malfunction sound
    public final func Glitch(sys: ref<SPSystem>, player: ref<PlayerPuppet>, seconds: Float) -> Void {
        sys.Feel().Look(sys, player, n"hacking_glitch_medium", MaxF(seconds, 0.6));
        sys.Feel().Bump(0.2);
        SPFeel.Kick(player, 0.6);
        GameObject.PlaySoundEvent(player, n"hacks_cyberware_malfunction");
    }

    // asked by the Sandevistan's start condition, only while a start is requested. One roll per press: a failed start
    // blocks 0.6 s; a press again within 1.5 s always starts.
    public final func FailsStart(sys: ref<SPSystem>) -> Bool {
        let set = SPSettings.Now();
        if !set.bodyOn || sys.FeltDegree() < 2 || set.glFail <= 0.0 {
            return false;
        }
        let now = sys.RealNow();
        if now < this.m_failUntil {
            return true;
        }
        if now < this.m_rolledUntil {
            return false;
        }
        this.m_rolledUntil = now + 1.5;
        if RandRangeF(0.0, 100.0) >= set.glFail {
            return false;
        }
        this.m_failUntil = now + 0.6;
        let player = sys.Player();
        if IsDefined(player) {
            this.Glitch(sys, player, 0.5);
            sys.Feel().ShortCircuit(sys, player, "failed start");
            SPLog.Say(player, "THE SANDEVISTAN DID NOT START", 1.5);
        }
        SPLog.Line("body: failed start (Phase " + FloatToStringPrec(sys.Phase(), 2) + ")");
        return true;
    }

}

public class SPPointOne {
    private let m_evasion: ref<gameStatModifierData>;
    private let m_blur: Bool;
    private let m_lastPos: Vector4;
    private let m_lastAt: Float;
    private let m_speed: Float;
    private let m_registered: Bool;

    public final func Reset() -> Void {
        this.m_evasion = null;
        this.m_blur = false;
        this.m_lastAt = 0.0;
        this.m_speed = 0.0;
        this.m_registered = false;
    }

    // every frame while the Sandevistan runs; returns the factor for V's own time (1 = nothing)
    public final func Run(sys: ref<SPSystem>, player: ref<PlayerPuppet>, set: ref<SPSettings>, past: Bool) -> Float {
        let now = sys.RealNow();
        let pos = player.GetWorldPosition();
        if this.m_lastAt > 0.0 && now - this.m_lastAt > 0.001 {
            let d = pos - this.m_lastPos;
            d.Z = 0.0;
            let v = Vector4.Length(d) / (now - this.m_lastAt);
            // smoothed over a few frames: one frame's step is noisy
            this.m_speed = this.m_speed * 0.7 + v * 0.3;
        }
        this.m_lastPos = pos;
        this.m_lastAt = now;
        if !set.p1On || !past {
            this.Off(player);
            return 1.0;
        }
        this.Evasion(player, this.m_speed >= set.p1Speed ? set.p1Evasion : 0.0);
        let sprint = SPPointOne.Sprinting(player);
        this.Blur(player, sprint && set.p1Blur);
        return sprint ? 1.0 + MaxF(set.p1Sprint, 0.0) : 1.0;
    }

    public final func Off(player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) {
            return;
        }
        this.Evasion(player, 0.0);
        this.Blur(player, false);
    }

    public final func Speed() -> Float {
        return this.m_speed;
    }

    public static func Sprinting(player: ref<PlayerPuppet>) -> Bool {
        let bb = player.GetPlayerStateMachineBlackboard();
        return IsDefined(bb) && bb.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Locomotion) == EnumInt(gamePSMLocomotionStates.Sprint);
    }

    private final func Evasion(player: ref<PlayerPuppet>, percent: Float) -> Void {
        let stats = GameInstance.GetStatsSystem(player.GetGame());
        let id = Cast<StatsObjectID>(player.GetEntityID());
        if percent > 0.0 && !IsDefined(this.m_evasion) {
            this.m_evasion = RPGManager.CreateStatModifier(gamedataStatType.Evasion, gameStatModifierType.Additive, percent);
            stats.AddModifier(id, this.m_evasion);
        } else if percent <= 0.0 && IsDefined(this.m_evasion) {
            stats.RemoveModifier(id, this.m_evasion);
            this.m_evasion = null;
        }
    }

    private final func Blur(player: ref<PlayerPuppet>, on: Bool) -> Void {
        if Equals(on, this.m_blur) {
            return;
        }
        if on && !this.m_registered {
            this.m_registered = SPPointOne.Register(player);
        }
        this.m_blur = on;
        if on {
            GameObjectEffectHelper.StartEffectEvent(player, n"sp_blur", false, null, true);
        } else {
            GameObjectEffectHelper.BreakEffectLoopEvent(player, n"sp_blur");
            GameObjectEffectHelper.StopEffectEvent(player, n"sp_blur");
        }
    }

    // the blur is a vanilla full-screen effect (a quest's blurred sight) added to V's effect list under our name -
    // the way Local Fixes' Sprint FX adds its own (a loaded save brings a new list, so it is asked again after a load)
    private static func Register(player: ref<PlayerPuppet>) -> Bool {
        for comp in player.GetComponents() {
            let spawner = comp as entEffectSpawnerComponent;
            if IsDefined(spawner) && Equals(comp.GetName(), n"fx_status_effects") {
                for desc in spawner.effectDescs {
                    if Equals(desc.effectName, n"sp_blur") {
                        return true;
                    }
                }
                let list = spawner.effectDescs;
                let d = new entEffectDesc();
                d.effectName = n"sp_blur";
                d.effect *= r"base\\fx\\quest\\q201\\anesthesia\\anesthesia_light.effect";
                ArrayPush(list, d);
                spawner.effectDescs = list;
                SPLog.Line("point I: blur effect added to V's effects");
                return true;
            }
        }
        SPLog.Line("point I: V's effect list not found - no blur");
        return false;
    }
}
