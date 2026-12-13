// Sandevistan Protocol - how V feels it (2026-12-13). The player, after the 12-13 session: "when V feels bad, nothing
// happened - no camera sway, no shake". The old shakes were hit flinches at bullet strength (0.25-0.4 on a scale where
// a melee hit is 0.8 and an explosion 2.0) and the "smear" was a faint colour grade, so nothing read on screen.
//
// Two channels, both the game's own:
//  * Camera animations of V's first-person camera, driven live: AnimFeature_CameraBreathing on the names the game's
//    breathing / shaking status effects use (BaseStatusEffect.BreathingSick = Johnny's Relic sickness sway,
//    DrillingShake* = the drilling shakes; PlayBreathingAnimationEffector applies exactly this from script). The weight
//    can be changed any time; the anim graph eases to it at the given speeds.
//  * Named full-screen effects already on V (status_drunk_level_1, status_dizziness_light, hacking_glitch_low ...),
//    started by name and released after a time (the game's own drunk screen works this way, player.script).
// Everything here is asked again each tick (SPSystem.Tick, 10 a second): holds are set every tick, pulses end by time.
module SandevistanProtocol

public class SPFeel {
    // camera channels (index -> anim feature name)
    public static func SwaySick() -> Int32 { return 0; }    // CameraBreathingSick - slow, sick sway
    public static func SwayDepth() -> Int32 { return 1; }   // CameraBreathingMedium - the sway of depth
    public static func Breath() -> Int32 { return 2; }      // CameraBreathingHeavy - heaving breath
    public static func ShakeLight() -> Int32 { return 3; }  // DrillingShakeNormal - tremor
    public static func Shake() -> Int32 { return 4; }       // DrillingShakeMedium
    public static func ShakeHard() -> Int32 { return 5; }   // DrillingShakeHeavy - a jolt

    private let m_names: array<CName>;
    private let m_hold: array<Float>;
    private let m_pulse: array<Float>;
    private let m_until: array<Float>;
    private let m_in: array<Float>;
    private let m_out: array<Float>;
    private let m_sent: array<Float>;
    // timed screen effects
    private let m_looks: array<CName>;
    private let m_lookUntil: array<Float>;
    // the debug strip's TEST FEEL
    private let m_test: Int32;
    private let m_testAt: Float;
    // how unwell V feels (0 = fine, 1 = sick, up to 1.5): every bodily event raises it, it eases back down to the floor
    // Phase gives. It drives a slow sick sway of the camera and the game's drunk screen (levels 1-3), both growing and
    // fading with it - the player, 12-13: "tremor, coughing and other physical effects tied to a slow camera shake /
    // drunk effect, but dynamic"
    private let m_unwell: Float;
    private let m_floor: Float;
    private let m_drunk: Int32;
    private let m_lastAt: Float;
    private let m_unwellLog: Float;
    // last short circuit (real time), so a held button does not machine-gun it
    private let m_scAt: Float;

    public final func Reset() -> Void {
        this.m_names = [n"CameraBreathingSick", n"CameraBreathingMedium", n"CameraBreathingHeavy",
                        n"DrillingShakeNormal", n"DrillingShakeMedium", n"DrillingShakeHeavy"];
        ArrayClear(this.m_hold);
        ArrayClear(this.m_pulse);
        ArrayClear(this.m_until);
        ArrayClear(this.m_in);
        ArrayClear(this.m_out);
        ArrayClear(this.m_sent);
        for n in this.m_names {
            ArrayPush(this.m_hold, 0.0);
            ArrayPush(this.m_pulse, 0.0);
            ArrayPush(this.m_until, 0.0);
            ArrayPush(this.m_in, 1.0);
            ArrayPush(this.m_out, 1.0);
            ArrayPush(this.m_sent, -1.0);
        }
        ArrayClear(this.m_looks);
        ArrayClear(this.m_lookUntil);
        this.m_test = 0;
        this.m_unwell = 0.0;
        this.m_floor = 0.0;
        this.m_drunk = 0;
        this.m_lastAt = 0.0;
    }

    // a bodily event: tremor, coughing fit, glitch, stutter, come-down
    public final func Bump(amount: Float) -> Void {
        if amount > 0.0 && SPSettings.Now().feelOn {
            this.m_unwell = MinF(this.m_unwell + amount, 1.5);
        }
    }

    // the level V never drops below right now (Phase), set every tick
    public final func Floor(level: Float) -> Void {
        this.m_floor = ClampF(level, 0.0, 1.0);
    }

    public final func Unwell() -> Float {
        return this.m_unwell;
    }

    // the drunk screen step for a level, with a little give on the way down so it does not flicker at a border
    private final func DrunkStep(level: Float) -> Int32 {
        let up: array<Float> = [0.3, 0.65, 1.05];
        let n: Int32 = 0;
        let i: Int32 = 0;
        while i < 3 {
            let at = up[i];
            if i < this.m_drunk {
                at -= 0.08;
            }
            if level >= at {
                n = i + 1;
            }
            i += 1;
        }
        return n;
    }

    private final func Unwelling(sys: ref<SPSystem>, player: ref<PlayerPuppet>, now: Float) -> Void {
        let set = SPSettings.Now();
        let dt = this.m_lastAt > 0.0 ? ClampF(now - this.m_lastAt, 0.0, 0.5) : 0.0;
        this.m_lastAt = now;
        if !set.feelOn {
            this.m_unwell = 0.0;
        } else {
            let floor = this.m_floor;
            if this.m_unwell > floor {
                this.m_unwell = MaxF(floor, this.m_unwell - dt * MaxF(set.feelFade, 0.01));
            } else {
                // the floor rises slowly too (Phase grows over a fight, it should not snap)
                this.m_unwell = MinF(floor, this.m_unwell + dt * 0.05);
            }
        }
        // the slow sick sway belongs to this level alone (pulses on the channel still add on top)
        let sway = this.m_unwell * MaxF(set.feelSway, 0.0);
        this.m_hold[SPFeel.SwaySick()] = sway;
        this.m_in[SPFeel.SwaySick()] = 2.0;
        this.m_out[SPFeel.SwaySick()] = 3.0;
        // the drunk screen, one step at a time
        let step = set.feelOn && set.feelScreen ? this.DrunkStep(this.m_unwell) : 0;
        if step != this.m_drunk {
            if this.m_drunk > 0 {
                GameObjectEffectHelper.BreakEffectLoopEvent(player, SPFeel.DrunkName(this.m_drunk));
            }
            if step > 0 {
                GameObjectEffectHelper.StartEffectEvent(player, SPFeel.DrunkName(step), false, null, true);
            }
            SPLog.Line("feel: unwell " + FloatToStringPrec(this.m_unwell, 2) + " - drunk screen " + IntToString(this.m_drunk) + " -> " + IntToString(step));
            this.m_drunk = step;
        }
        if this.m_unwell > 0.05 && now - this.m_unwellLog > 10.0 {
            this.m_unwellLog = now;
            SPLog.Line("feel: unwell " + FloatToStringPrec(this.m_unwell, 2) + " (floor " + FloatToStringPrec(this.m_floor, 2) + "), sway " + FloatToStringPrec(sway, 2));
        }
    }

    // 2026-12-13, the player: "a tiny electrical, wired sound and a light glitch each time the Sandevistan refuses or
    // turns off by itself" - also a dash with no room left in Overdrive. The Short Circuit quickhack's zap (or the
    // pick in Settings), a brief electric spark on screen, a small jolt; V gets a touch more unwell.
    public final func ShortCircuit(sys: ref<SPSystem>, player: ref<PlayerPuppet>, why: String) -> Void {
        let set = SPSettings.Now();
        if !set.scOn || !IsDefined(player) {
            return;
        }
        let now = sys.RealNow();
        if now - this.m_scAt < 0.6 {
            return;
        }
        this.m_scAt = now;
        let snd = SPFeel.ScSound(set.scSound);
        if IsNameValid(snd) {
            GameObject.PlaySoundEvent(player, snd);
        }
        let secs = ClampF(set.scSecs, 0.1, 2.0);
        if set.scScreen == 1 || set.scScreen == 3 {
            this.Look(sys, player, n"status_electrocuted", secs);
        }
        if set.scScreen == 2 || set.scScreen == 3 {
            this.Look(sys, player, n"hacking_glitch_low", secs);
        }
        this.Pulse(sys, SPFeel.ShakeLight(), 0.6, 0.25, 0.03, 0.15);
        SPFeel.Kick(player, 0.3);
        this.Bump(0.05);
        SPLog.Line("short circuit: " + why);
    }

    public static func ScSound(pick: Int32) -> CName {
        switch pick {
            case 1: return n"quickhack_shortcircuit";
            case 2: return n"hacks_cyberware_malfunction";
            case 3: return n"vfx_fullscreen_electrocuted_start";
        }
        return n"";
    }

    public static func DrunkName(step: Int32) -> CName {
        switch step {
            case 1: return n"status_drunk_level_1";
            case 2: return n"status_drunk_level_2";
            case 3: return n"status_drunk_level_3";
        }
        return n"";
    }

    private final func Ok(ch: Int32) -> Bool {
        return ch >= 0 && ch < ArraySize(this.m_hold) && (SPSettings.Now().feelOn || this.m_test > 0);
    }

    // a weight held while the owner keeps asking (set every tick; 0 lets it go)
    public final func Hold(ch: Int32, weight: Float, blendIn: Float, blendOut: Float) -> Void {
        if ch < 0 || ch >= ArraySize(this.m_hold) {
            return;
        }
        if !this.Ok(ch) {
            weight = 0.0;
        }
        this.m_hold[ch] = MaxF(weight, 0.0);
        if weight > 0.0 {
            this.m_in[ch] = blendIn;
            this.m_out[ch] = blendOut;
        }
    }

    // a weight for a while (a stronger or longer one wins)
    public final func Pulse(sys: ref<SPSystem>, ch: Int32, weight: Float, secs: Float, blendIn: Float, blendOut: Float) -> Void {
        if !this.Ok(ch) || weight <= 0.0 || secs <= 0.0 {
            return;
        }
        let now = sys.RealNow();
        if now < this.m_until[ch] && this.m_pulse[ch] > weight {
            this.m_until[ch] = MaxF(this.m_until[ch], now + secs * 0.5);
            return;
        }
        this.m_pulse[ch] = weight;
        this.m_until[ch] = MaxF(this.m_until[ch], now + secs);
        this.m_in[ch] = blendIn;
        this.m_out[ch] = blendOut;
    }

    // a named screen effect on V for a while; asking again keeps it on longer
    public final func Look(sys: ref<SPSystem>, player: ref<PlayerPuppet>, name: CName, secs: Float) -> Void {
        if !IsDefined(player) || secs <= 0.0 || !(SPSettings.Now().feelOn || this.m_test > 0) {
            return;
        }
        let until = sys.RealNow() + secs;
        let i = ArrayFindFirst(this.m_looks, name);
        if i >= 0 {
            this.m_lookUntil[i] = MaxF(this.m_lookUntil[i], until);
            return;
        }
        ArrayPush(this.m_looks, name);
        ArrayPush(this.m_lookUntil, until);
        GameObjectEffectHelper.StartEffectEvent(player, name, false, null, true);
    }

    public final func LookOff(player: ref<PlayerPuppet>, name: CName) -> Void {
        let i = ArrayFindFirst(this.m_looks, name);
        if i < 0 {
            return;
        }
        ArrayErase(this.m_looks, i);
        ArrayErase(this.m_lookUntil, i);
        if IsDefined(player) {
            GameObjectEffectHelper.BreakEffectLoopEvent(player, name);
            GameObjectEffectHelper.StopEffectEvent(player, name);
        }
    }

    // one jolt of the hit-reaction camera (the game's own flinch), from the left or the right
    public static func Kick(player: ref<PlayerPuppet>, strength: Float) -> Void {
        if !IsDefined(player) || strength <= 0.0 || !SPSettings.Now().feelOn {
            return;
        }
        let f = new AnimFeature_PlayerHitReactionData();
        f.hitDirection = RandF() < 0.5 ? 90.0 : 270.0;
        f.hitStrength = MinF(strength, 3.0);
        AnimationControllerComponent.ApplyFeature(player, n"HitReactionData", f);
        AnimationControllerComponent.PushEvent(player, n"Hit");
    }

    // 10 times a second
    public final func Update(sys: ref<SPSystem>, player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) || ArraySize(this.m_names) == 0 {
            return;
        }
        let now = sys.RealNow();
        this.TestStep(sys, player, now);
        this.Unwelling(sys, player, now);
        let i: Int32 = 0;
        while i < ArraySize(this.m_names) {
            let w = this.m_hold[i];
            if now < this.m_until[i] {
                w = MaxF(w, this.m_pulse[i]);
            }
            w = MinF(w, 3.0);
            if AbsF(w - this.m_sent[i]) > 0.02 {
                let f = new AnimFeature_CameraBreathing();
                f.amplitudeWeight = w;
                f.dampIncreaseSpeed = MaxF(w, 0.05) / MaxF(this.m_in[i], 0.05);
                f.dampDecreaseSpeed = MaxF(this.m_sent[i], 0.05) / MaxF(this.m_out[i], 0.05);
                AnimationControllerComponent.ApplyFeature(player, this.m_names[i], f);
                this.m_sent[i] = w;
            }
            i += 1;
        }
        let k = ArraySize(this.m_looks) - 1;
        while k >= 0 {
            if now >= this.m_lookUntil[k] {
                this.LookOff(player, this.m_looks[k]);
            }
            k -= 1;
        }
    }

    // everything off now (the switch went off, or a load)
    public final func Off(player: ref<PlayerPuppet>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(this.m_names) {
            this.m_hold[i] = 0.0;
            this.m_until[i] = 0.0;
            if this.m_sent[i] > 0.0 && IsDefined(player) {
                let f = new AnimFeature_CameraBreathing();
                f.amplitudeWeight = 0.0;
                f.dampIncreaseSpeed = 9999.0;
                f.dampDecreaseSpeed = MaxF(this.m_sent[i], 0.05) / 0.5;
                AnimationControllerComponent.ApplyFeature(player, this.m_names[i], f);
            }
            this.m_sent[i] = 0.0;
            i += 1;
        }
        while ArraySize(this.m_looks) > 0 {
            this.LookOff(player, this.m_looks[0]);
        }
        if this.m_drunk > 0 && IsDefined(player) {
            GameObjectEffectHelper.BreakEffectLoopEvent(player, SPFeel.DrunkName(this.m_drunk));
        }
        this.m_drunk = 0;
        this.m_unwell = 0.0;
    }

    // ---- TEST FEEL (debug strip): every piece alone for 3 s, named on screen and in the log, after the menus close
    public final func ArmTest() -> Void {
        this.m_test = -1;
        this.m_testAt = 0.0;
        SPLog.Line("feel test armed");
    }

    private final func TestStep(sys: ref<SPSystem>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if this.m_test == 0 {
            return;
        }
        if GameInstance.GetTimeSystem(player.GetGame()).IsPausedState() {
            return;
        }
        if this.m_test < 0 {
            this.m_test = 1;
            this.m_testAt = now + 3.0;
            SPLog.Say(player, "FEEL TEST STARTS IN 3 S - 14 STEPS, 3 S EACH", 3.0);
            return;
        }
        if now < this.m_testAt {
            return;
        }
        let names: array<String> = ["sway: sick (Relic sickness camera)", "sway: depth (medium breathing camera)",
            "sway: heavy breathing camera", "shake: light (tremor)", "shake: medium", "shake: hard (jolt)",
            "kick: hit flinch 1.0", "screen: status_drunk_level_1", "screen: status_dizziness_light",
            "screen: hacking_glitch_low", "screen: hacking_glitch_medium", "screen: dash blur",
            "unwell 1.2 (sick sway + drunk screen 3, then easing back down)", "short circuit (zap + spark + jolt)"];
        let n = this.m_test;
        if n > ArraySize(names) {
            this.m_test = 0;
            SPLog.Say(player, "FEEL TEST DONE - TELL WHICH STEPS SHOWED", 3.0);
            SPLog.Line("feel test done");
            return;
        }
        switch n {
            case 1: this.Pulse(sys, SPFeel.SwaySick(), 1.0, 2.6, 0.3, 0.4); break;
            case 2: this.Pulse(sys, SPFeel.SwayDepth(), 1.0, 2.6, 0.3, 0.4); break;
            case 3: this.Pulse(sys, SPFeel.Breath(), 1.0, 2.6, 0.3, 0.4); break;
            case 4: this.Pulse(sys, SPFeel.ShakeLight(), 1.0, 2.6, 0.1, 0.3); break;
            case 5: this.Pulse(sys, SPFeel.Shake(), 1.0, 2.6, 0.1, 0.3); break;
            case 6: this.Pulse(sys, SPFeel.ShakeHard(), 1.0, 2.6, 0.1, 0.3); break;
            case 7: SPFeel.Kick(player, 1.0); break;
            case 8: this.Look(sys, player, n"status_drunk_level_1", 2.6); break;
            case 9: this.Look(sys, player, n"status_dizziness_light", 2.6); break;
            case 10: this.Look(sys, player, n"hacking_glitch_low", 2.6); break;
            case 11: this.Look(sys, player, n"hacking_glitch_medium", 2.6); break;
            case 12: GameObjectEffectHelper.StartEffectEvent(player, n"dash", false, null, true); break;
            case 13: this.m_unwell = 1.2; break;
            case 14: this.m_scAt = 0.0; this.ShortCircuit(sys, player, "feel test"); break;
        }
        SPLog.Say(player, "FEEL TEST " + IntToString(n) + "/" + IntToString(ArraySize(names)) + ": " + names[n - 1], 2.8);
        SPLog.Line("feel test " + IntToString(n) + ": " + names[n - 1]);
        this.m_test = n + 1;
        this.m_testAt = now + 3.0;
    }
}
