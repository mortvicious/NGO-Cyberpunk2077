// NGO - Night Vision: the system (2026-12-13). One key cycles the modes (Modes.reds), the optics run on a charge, the
// night amplification follows the light, and the overlay (CET Lua, NGO_NightVision) reads everything through the
// getters at the bottom - numbers and strings only (Night Vision - design\CONTRACT.md).
// Lua: Game.GetScriptableSystemsContainer():Get("NGONightVision.NGONVSystem")
module NGONightVision

public class NGONVTick extends DelayCallback {
    public let sys: wref<NGONVSystem>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.Tick(this.gen);
        }
    }
}

public class NGONVHoldCheck extends DelayCallback {
    public let sys: wref<NGONVSystem>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.HoldCheck(this.gen);
        }
    }
}

public class NGONVSystem extends ScriptableSystem {
    private let m_modes: array<ref<NGONVMode>>;
    private let m_mode: Int32;              // the mode switched to (0 normal)
    private let m_from: Int32;              // the mode of the last switch's start
    private let m_phase: Int32;             // 0 off, 1 boot, 2 on, 3 shutdown, 4 switching
    private let m_phaseAt: Float;
    private let m_phaseLen: Float;
    private let m_files: array<String>;     // look files running now (colour / thermal and the like)
    private let m_gain: Float = 1.0;        // the night amplification right now (eased)
    private let m_gainStep: Int32;     // the gain step file running (-1 none)
    private let m_gainFrac: Float;          // where the gain sits between floor and ceiling (0-1)
    // the charge
    private let m_power: Float = 100.0;
    private let m_usedAt: Float;
    private let m_locked: Bool;
    private let m_refusedAt: Float;
    private let m_drainedAt: Float;
    private let m_glitchUntil: Float;
    // pause (menus, photo mode, scenes)
    private let m_paused: Bool;
    private let m_pausedMode: Int32;
    private let m_resumedAt: Float;
    // the key
    private let m_keyDown: Bool;
    private let m_keyGen: Int32;
    private let m_holdDone: Bool;
    // world, senses
    private let m_world: ref<NGONVWorld>;
    private let m_optics: ref<NGONVOptics>;
    private let m_echo: ref<NGONVEcho>;
    private let m_scanAt: Float;
    private let m_events: array<String>;
    private let m_eventFrom: array<String>;
    private let m_eventAt: array<Float>;
    // the rest
    private let m_tickGen: Int32;
    private let m_last: Float;
    private let m_registered: Int32;
    private let m_registerAt: Float;
    private let m_lookKey: String;
    private let m_hudDesign: Int32;
    private let m_hudPalette: Int32;
    private let m_logAt: Float;
    private let m_effectsMissing: Bool;
    private let m_inputOn: Bool;

    public static func Get(game: GameInstance) -> ref<NGONVSystem> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"NGONightVision.NGONVSystem") as NGONVSystem;
    }

    private func OnAttach() -> Void {
        this.m_world = new NGONVWorld();
        this.m_optics = new NGONVOptics();
        this.m_echo = new NGONVEcho();
        this.m_world.Reset();
        this.m_gainStep = -1;
        this.m_refusedAt = -100.0;
        this.m_drainedAt = -100.0;
        this.m_resumedAt = -100.0;
        this.m_hudDesign = -1;
        this.m_hudPalette = -1;
        GameInstance.GetCallbackSystem().RegisterCallback(n"Input/Key", this, n"OnKey");
        this.m_inputOn = true;
    }

    private func OnDetach() -> Void {
        if this.m_inputOn {
            GameInstance.GetCallbackSystem().UnregisterCallback(n"Input/Key", this, n"OnKey");
            this.m_inputOn = false;
        }
    }

    private func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
        this.m_mode = 0;
        this.m_from = 0;
        this.m_phase = 0;
        ArrayClear(this.m_files);
        this.m_gainStep = -1;
        this.m_paused = false;
        this.m_registered = 0;
        this.m_registerAt = 0.0;
        this.m_lookKey = "";
        this.m_keyDown = false;
        if IsDefined(this.m_world) { this.m_world.Reset(); }
        if IsDefined(this.m_echo) { this.m_echo.Reset(); }
        if IsDefined(this.m_optics) { ArrayClear(this.m_optics.targets); }
        this.m_last = this.Now();
        this.m_tickGen += 1;
        this.Arm(1.0);
    }

    private func OnPlayerDetach(player: ref<PlayerPuppet>) -> Void {
        if IsDefined(this.m_optics) {
            this.m_optics.Clear(player);
        }
        this.m_tickGen += 1;
    }

    private final func Arm(seconds: Float) -> Void {
        let cb: ref<NGONVTick> = new NGONVTick();
        cb.sys = this;
        cb.gen = this.m_tickGen;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, seconds, false);
    }

    public final func Now() -> Float {
        return EngineTime.ToFloat(GameInstance.GetEngineTime(this.GetGameInstance()));
    }

    public final func Player() -> ref<PlayerPuppet> {
        return GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject() as PlayerPuppet;
    }

    private final func Log(text: String) -> Void {
        if NGONVSettings.Now().ngoNVLog {
            ModLog(n"NGONightVision", text);
        }
    }

    private final func Mode(id: Int32) -> ref<NGONVMode> {
        return NGONVModes.Get(this.m_modes, id);
    }

    // the palette "follow System Reaper HUD" resolves to (Lua tells it), 0 Reaper / 1 Night City / 3 custom
    private final func Palette(s: ref<NGONVSettings>) -> Int32 {
        let p: Int32 = EnumInt(s.ngoNVPalette);
        if p == 2 {
            return this.m_hudPalette == 1 ? 1 : 0;
        }
        return p;
    }

    // ------------------------------------------------------------------------------------------------ the key
    private cb func OnKey(event: ref<KeyInputEvent>) {
        let s: ref<NGONVSettings> = NGONVSettings.Now();
        if !Equals(event.GetKey(), s.ngoNVKey) || Equals(s.ngoNVKey, EInputKey.IK_None) {
            return;
        }
        let action: EInputAction = event.GetAction();
        if Equals(action, EInputAction.IACT_Press) {
            if this.m_keyDown {
                return;     // key repeat
            }
            if !NGONVSystem.ModifierOk(event, s.ngoNVKeyMod) {
                return;
            }
            this.m_keyDown = true;
            this.m_holdDone = false;
            this.m_keyGen += 1;
            if s.ngoNVHoldOff {
                let cb: ref<NGONVHoldCheck> = new NGONVHoldCheck();
                cb.sys = this;
                cb.gen = this.m_keyGen;
                GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, ClampF(s.ngoNVHoldTime, 0.2, 2.0), false);
            } else {
                this.Press();
            }
            return;
        }
        if Equals(action, EInputAction.IACT_Release) && this.m_keyDown {
            this.m_keyDown = false;
            if s.ngoNVHoldOff && !this.m_holdDone {
                this.Press();
            }
        }
    }

    private static func ModifierOk(event: ref<KeyInputEvent>, m: NGONVModifier) -> Bool {
        switch m {
            case NGONVModifier.Shift: return event.IsShiftDown();
            case NGONVModifier.Ctrl: return event.IsControlDown();
            case NGONVModifier.Alt: return event.IsAltDown();
        }
        return true;
    }

    public final func HoldCheck(gen: Int32) -> Void {
        if gen != this.m_keyGen || !this.m_keyDown || this.m_holdDone {
            return;
        }
        this.m_holdDone = true;
        if this.m_mode != 0 && !this.m_paused {
            this.SwitchTo(0, "held");
        }
    }

    private final func Press() -> Void {
        let s: ref<NGONVSettings> = NGONVSettings.Now();
        let player: ref<PlayerPuppet> = this.Player();
        if !s.ngoNVOn || this.m_paused || !IsDefined(player) || !player.IsAttached() {
            return;
        }
        if ArraySize(this.m_modes) == 0 {
            this.m_modes = NGONVModes.Build(s, NGONVLook.NightFile(this.Palette(s)));
        }
        let next: Int32 = NGONVModes.Next(this.m_modes, this.m_mode);
        if next != 0 {
            if s.ngoNVNeedEyes && GameInstance.GetStatsSystem(player.GetGame()).GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.HasCybereye) <= 0.0 {
                this.Refuse(player, s, "no cyber-eyes");
                return;
            }
            if s.ngoNVPowerOn && this.m_power < s.ngoNVPowerMin {
                if this.m_mode == 0 {
                    this.Refuse(player, s, "charge " + IntToString(RoundF(this.m_power)));
                    return;
                }
                next = 0;
            }
        }
        this.SwitchTo(next, "key");
    }

    private final func Refuse(player: ref<PlayerPuppet>, s: ref<NGONVSettings>, why: String) -> Void {
        this.m_refusedAt = this.Now();
        if s.ngoNVSwitchGlitch {
            NGONVLook.Restart(player, NGONVLook.FxName("nv_refuse"));
        }
        if s.ngoNVSounds {
            GameObject.PlaySoundEvent(player, n"ui_menu_perk_buy_fail");
        }
        this.Log("refused: " + why);
    }

    // ------------------------------------------------------------------------------------------------ switching
    private final func SwitchTo(target: Int32, why: String) -> Void {
        let s: ref<NGONVSettings> = NGONVSettings.Now();
        let player: ref<PlayerPuppet> = this.Player();
        if !IsDefined(player) || target == this.m_mode {
            return;
        }
        if ArraySize(this.m_modes) == 0 {
            this.m_modes = NGONVModes.Build(s, NGONVLook.NightFile(this.Palette(s)));
        }
        let now: Float = this.Now();
        let from: Int32 = this.m_mode;
        let quiet: Bool = Equals(why, "resume") || Equals(why, "off");
        let drained: Bool = Equals(why, "drained");
        if from == 0 && target != 0 {
            this.FirstOn(player, s);
        }
        this.Show(player, s, target);
        if target != 0 && s.ngoNVPowerOn && !quiet {
            this.m_power = MaxF(0.0, this.m_power - s.ngoNVSwitchCost);
        }
        // the glitch and the blip
        if drained {
            NGONVLook.Restart(player, NGONVLook.FxName("nv_drain"));
            GameObjectEffectHelper.StartEffectEvent(player, n"hacking_glitch_low", false, null, true);
            if s.ngoNVSounds {
                GameObject.PlaySoundEvent(player, n"quickhack_shortcircuit");
            }
            this.m_glitchUntil = now + 0.9;
        } else if !quiet {
            if s.ngoNVSwitchGlitch {
                NGONVLook.Restart(player, NGONVLook.FxName("nv_switch"));
                this.m_glitchUntil = now + ClampF(s.ngoNVSwitchTime, 0.15, 0.6);
                if from == 0 {
                    switch s.ngoNVGlitch {
                        case NGONVGlitch.Light: NGONVLook.Restart(player, n"ngonv_glitch_light"); break;
                        case NGONVGlitch.Hack: GameObjectEffectHelper.StartEffectEvent(player, n"hacking_glitch_low", false, null, true); break;
                        default: break;
                    }
                }
            }
            if s.ngoNVSounds {
                if target == 0 {
                    GameObject.PlaySoundEvent(player, n"ui_focus_mode_zooming_in_exit");
                } else if from == 0 {
                    GameObject.PlaySoundEvent(player, n"ui_focus_mode_zooming_in_enter");
                }
                let blip: CName = NGONVSystem.Blip(s.ngoNVSwitchSound);
                if IsNameValid(blip) {
                    GameObject.PlaySoundEvent(player, blip);
                }
            }
        }
        if IsDefined(this.m_optics) {
            this.m_optics.Clear(player);
        }
        this.m_scanAt = 0.0;
        this.m_from = from;
        this.m_mode = target;
        this.m_phaseAt = now;
        if from == 0 {
            this.m_phase = 1;
            this.m_phaseLen = 0.8;
        } else if target == 0 {
            this.m_phase = 3;
            this.m_phaseLen = drained ? 0.9 : 0.4;
        } else {
            this.m_phase = 4;
            this.m_phaseLen = ClampF(s.ngoNVSwitchTime, 0.15, 0.6);
        }
        if target != 0 {
            this.m_usedAt = now;
        }
        let m: ref<NGONVMode> = this.Mode(target);
        this.PushEvent("MODE", -1.0, -1.0, "", IsDefined(m) ? m.key : "normal");
        this.Log("mode " + IntToString(from) + " -> " + IntToString(target) + " (" + why + "), charge " + IntToString(RoundF(this.m_power))
            + (target != 0 ? ", gain x" + FloatToStringPrec(this.m_gain, 2) : ""));
    }

    public static func Blip(pick: NGONVBlip) -> CName {
        switch pick {
            case NGONVBlip.Step: return n"ui_focus_mode_zooming_in_step_change";
            case NGONVBlip.Zap: return n"quickhack_shortcircuit";
            case NGONVBlip.Malfunction: return n"hacks_cyberware_malfunction";
        }
        return n"";
    }

    // the first mode after normal: our effects on V, clashing effects off, the gain starts at the light's level
    private final func FirstOn(player: ref<PlayerPuppet>, s: ref<NGONVSettings>) -> Void {
        if this.m_registered == 0 {
            this.m_registered = NGONVLook.Register(player);
        }
        if s.ngoNVStopFx {
            NGONVLook.Stop(player, n"sunglass_custom");
            NGONVLook.Stop(player, n"status_burning");
            NGONVLook.Stop(player, n"fire_damage_indicator");
        }
        this.m_world.Update(player, s, this.Now(), 0.0, false);
        this.m_gain = this.TargetGain(s);
    }

    // the look files of a mode: what the old mode ran and the new one does not is released (fades), the new is started
    private final func Show(player: ref<PlayerPuppet>, s: ref<NGONVSettings>, target: Int32) -> Void {
        let want: array<String>;
        let m: ref<NGONVMode> = this.Mode(target);
        if IsDefined(m) && StrLen(m.file) > 0 {
            ArrayPush(want, m.file);
        }
        for f in this.m_files {
            if !ArrayContains(want, f) {
                NGONVLook.Release(player, NGONVLook.FxName(f));
            }
        }
        for f in want {
            if !ArrayContains(this.m_files, f) {
                NGONVLook.Stop(player, NGONVLook.FxName(f));
                NGONVLook.Start(player, NGONVLook.FxName(f));
            }
        }
        this.m_files = want;
        if IsDefined(m) && m.gain {
            if this.m_gainStep < 0 {
                this.SetStep(player, this.StepFor(s, this.m_gain));
            }
        } else if this.m_gainStep >= 0 {
            NGONVLook.Release(player, NGONVLook.FxName(NGONVLook.GainFile(this.m_gainStep)));
            this.m_gainStep = -1;
        }
    }

    // everything of ours off at once (pause, unload)
    private final func CutAll(player: ref<PlayerPuppet>) -> Void {
        for f in this.m_files {
            NGONVLook.Stop(player, NGONVLook.FxName(f));
        }
        ArrayClear(this.m_files);
        if this.m_gainStep >= 0 {
            NGONVLook.Stop(player, NGONVLook.FxName(NGONVLook.GainFile(this.m_gainStep)));
            this.m_gainStep = -1;
        }
        if IsDefined(this.m_optics) {
            this.m_optics.Clear(player);
        }
    }

    // ------------------------------------------------------------------------------------------------ the gain
    private final func TargetGain(s: ref<NGONVSettings>) -> Float {
        let ceil: Float = ClampF(s.ngoNVAmpMax, 1.0, 10.0);
        let floor: Float = ClampF(MinF(s.ngoNVAmpMin, ceil), 0.3, 10.0);
        if !s.ngoNVAdaptive {
            return ceil;
        }
        let dark: Float = ClampF(1.0 - this.m_world.light, 0.0, 1.0);
        return floor + (ceil - floor) * PowF(dark, ClampF(s.ngoNVGainCurve, 0.3, 4.0));
    }

    private final func StepFor(s: ref<NGONVSettings>, gain: Float) -> Int32 {
        let ceil: Float = ClampF(s.ngoNVAmpMax, 1.0, 10.0);
        let floor: Float = ClampF(MinF(s.ngoNVAmpMin, ceil), 0.3, 10.0);
        if ceil - floor < 0.01 {
            return NGONVLook.Steps() - 1;
        }
        this.m_gainFrac = ClampF((gain - floor) / (ceil - floor), 0.0, 1.0);
        return Clamp(RoundF(this.m_gainFrac * Cast<Float>(NGONVLook.Steps() - 1)), 0, NGONVLook.Steps() - 1);
    }

    private final func SetStep(player: ref<PlayerPuppet>, step: Int32) -> Void {
        if step == this.m_gainStep {
            return;
        }
        let name: CName = NGONVLook.FxName(NGONVLook.GainFile(step));
        NGONVLook.Stop(player, name);
        NGONVLook.Start(player, name);
        if this.m_gainStep >= 0 {
            NGONVLook.Release(player, NGONVLook.FxName(NGONVLook.GainFile(this.m_gainStep)));
        }
        this.m_gainStep = step;
    }

    private final func Gain(player: ref<PlayerPuppet>, s: ref<NGONVSettings>, dt: Float) -> Void {
        let target: Float = this.TargetGain(s);
        let tau: Float = target < this.m_gain ? ClampF(s.ngoNVAdaptDown, 0.03, 3.0) : ClampF(s.ngoNVAdaptUp, 0.1, 10.0);
        // V's muzzle flash: down at once
        if this.m_world.flash > 0.9 && target < this.m_gain {
            tau = 0.03;
        }
        this.m_gain += (target - this.m_gain) * (1.0 - ExpF(-dt / tau));
        let m: ref<NGONVMode> = this.Mode(this.m_mode);
        if IsDefined(m) && m.gain && !this.m_paused {
            let step: Int32 = this.StepFor(s, this.m_gain);
            // a little stickiness: change step only when the gain has moved past the middle of the next one
            if this.m_gainStep < 0 || AbsF(this.m_gainFrac * Cast<Float>(NGONVLook.Steps() - 1) - Cast<Float>(this.m_gainStep)) > 0.65 {
                this.SetStep(player, step);
            }
        }
    }

    // ------------------------------------------------------------------------------------------------ the tick (10 Hz)
    public final func Tick(gen: Int32) -> Void {
        if gen != this.m_tickGen {
            return;
        }
        this.Arm(0.1);
        let now: Float = this.Now();
        let dt: Float = ClampF(now - this.m_last, 0.0, 0.25);
        this.m_last = now;
        let player: ref<PlayerPuppet> = this.Player();
        if !IsDefined(player) || !player.IsAttached() {
            return;
        }
        let s: ref<NGONVSettings> = NGONVSettings.Now();
        let palette: Int32 = this.Palette(s);
        this.m_modes = NGONVModes.Build(s, NGONVLook.NightFile(palette));
        // our effects on V's list (again after every load: a new player object)
        if this.m_registered == 0 && now - this.m_registerAt > 2.0 {
            this.m_registerAt = now;
            this.m_registered = NGONVLook.Register(player);
            this.m_effectsMissing = !NGONVLook.Available();
            this.Log("effects on V: " + IntToString(this.m_registered) + (this.m_effectsMissing ? " - NGO_NightVision.archive NOT FOUND" : ""));
        }
        // settings that shape the effect files changed: retune them (they reload)
        let key: String = s.LookKey() + "/" + IntToString(palette);
        if !Equals(key, this.m_lookKey) {
            this.m_lookKey = key;
            let tuner: ref<NGONVTuner> = NGONVTuner.Get();
            if IsDefined(tuner) {
                tuner.Reload(NGONVLook.Compute(s, palette));
            }
            // a running mode whose night file changed with the palette
            let m: ref<NGONVMode> = this.Mode(this.m_mode);
            if IsDefined(m) && !this.m_paused && this.m_mode != 0 {
                this.Show(player, s, this.m_mode);
            }
        }
        this.Pause(player, s, now);
        if this.m_paused {
            return;
        }
        if !s.ngoNVOn && this.m_mode != 0 {
            this.SwitchTo(0, "off");
        }
        let m: ref<NGONVMode> = this.Mode(this.m_mode);
        if this.m_mode != 0 && (!IsDefined(m) || (!m.cycle && this.m_mode != 0)) {
            // its "in the cycle" switch went off while it ran
            this.SwitchTo(0, "left the cycle");
            m = this.Mode(0);
        }
        this.Power(player, s, now, dt, m);
        // phases
        if (this.m_phase == 1 || this.m_phase == 4) && now - this.m_phaseAt >= this.m_phaseLen {
            this.m_phase = 2;
            this.m_phaseAt = now;
            this.m_phaseLen = 0.0;
        } else if this.m_phase == 3 && now - this.m_phaseAt >= this.m_phaseLen {
            this.m_phase = 0;
            this.m_phaseAt = now;
            this.m_phaseLen = 0.0;
        }
        if this.m_mode == 0 {
            return;
        }
        let shooting: Bool = NGONVSystem.Shooting(player);
        this.m_world.Update(player, s, now, dt, shooting);
        this.Gain(player, s, dt);
        if now - this.m_scanAt >= 0.25 {
            this.m_scanAt = now;
            this.m_optics.Scan(player, m, s, now);
            if m.echo {
                if s.ngoNVEchoSteps {
                    this.m_echo.Steps(player, m.range, now);
                }
                this.m_echo.Forget(now, ClampF(s.ngoNVEchoKeep, 0.5, 15.0));
                this.SoundEvents(player);
            }
        }
        if now - this.m_logAt >= 5.0 {
            this.m_logAt = now;
            this.Log("on: " + m.key + ", light " + FloatToStringPrec(this.m_world.light, 2) + " (ambient " + FloatToStringPrec(this.m_world.ambient, 2)
                + ", lamps " + FloatToStringPrec(this.m_world.probe, 2) + " from " + IntToString(this.m_world.probeLights) + " lights, raw " + FloatToStringPrec(this.m_world.probeRaw, 2)
                + (this.m_world.indoors ? ", indoors" : "") + "), gain x" + FloatToStringPrec(this.m_gain, 2) + " step " + IntToString(this.m_gainStep)
                + ", charge " + IntToString(RoundF(this.m_power)) + ", targets " + IntToString(ArraySize(this.m_optics.targets))
                + ", tuned files " + (IsDefined(NGONVTuner.Get()) ? IntToString(NGONVTuner.Get().Tuned()) : "-"));
        }
    }

    private static func Shooting(player: ref<PlayerPuppet>) -> Bool {
        let bb: ref<IBlackboard> = GameInstance.GetBlackboardSystem(player.GetGame()).GetLocalInstanced(player.GetEntityID(), GetAllBlackboardDefs().PlayerStateMachine);
        if !IsDefined(bb) {
            return false;
        }
        return bb.GetInt(GetAllBlackboardDefs().PlayerStateMachine.ShootState) == EnumInt(gamePSMRangedWeaponStates.Shoot);
    }

    // ------------------------------------------------------------------------------------------------ the charge
    private final func Power(player: ref<PlayerPuppet>, s: ref<NGONVSettings>, now: Float, dt: Float, m: ref<NGONVMode>) -> Void {
        if !s.ngoNVPowerOn {
            this.m_power = 100.0;
            this.m_locked = false;
            return;
        }
        if this.m_mode != 0 && IsDefined(m) {
            this.m_power += (ClampF(s.ngoNVRegenOn, 0.0, 20.0) - MaxF(m.drain, 0.0)) * dt;
            this.m_usedAt = now;
        } else if now - this.m_usedAt >= MaxF(s.ngoNVRegenDelay, 0.0) {
            this.m_power += MaxF(s.ngoNVRegen, 0.0) * dt;
        }
        this.m_power = ClampF(this.m_power, 0.0, 100.0);
        if this.m_mode != 0 && this.m_power <= 0.0 {
            this.m_drainedAt = now;
            this.m_locked = true;
            this.SwitchTo(0, "drained");
            this.PushEvent("DRAINED", -1.0, -1.0, "", "");
        }
        if this.m_locked && this.m_power >= s.ngoNVPowerMin {
            this.m_locked = false;
            this.Log("charge back to " + IntToString(RoundF(this.m_power)));
        }
    }

    // ------------------------------------------------------------------------------------------------ pause
    private final func Pause(player: ref<PlayerPuppet>, s: ref<NGONVSettings>, now: Float) -> Void {
        let game: GameInstance = player.GetGame();
        let bbs: ref<BlackboardSystem> = GameInstance.GetBlackboardSystem(game);
        let defs: ref<AllBlackboardDefinitions> = GetAllBlackboardDefs();
        let want: Bool = false;
        if s.ngoNVPauseMenus {
            let ui: ref<IBlackboard> = bbs.Get(defs.UI_System);
            let photo: ref<IBlackboard> = bbs.Get(defs.PhotoMode);
            want = (IsDefined(ui) && ui.GetBool(defs.UI_System.IsInMenu)) || (IsDefined(photo) && photo.GetBool(defs.PhotoMode.IsActive));
        }
        if !want && s.ngoNVPauseScenes {
            let bd: ref<IBlackboard> = bbs.Get(defs.Braindance);
            let psm: ref<IBlackboard> = bbs.GetLocalInstanced(player.GetEntityID(), defs.PlayerStateMachine);
            want = (IsDefined(bd) && bd.GetBool(defs.Braindance.IsActive)) || (IsDefined(psm) && psm.GetInt(defs.PlayerStateMachine.SceneTier) >= 4);
        }
        if want && !this.m_paused {
            this.m_paused = true;
            this.m_pausedMode = this.m_mode;
            this.CutAll(player);
            if this.m_mode != 0 {
                this.Log("paused (" + IntToString(this.m_mode) + ")");
            }
        } else if !want && this.m_paused {
            this.m_paused = false;
            let back: Int32 = this.m_pausedMode;
            this.m_mode = 0;
            this.m_phase = 0;
            if back != 0 && s.ngoNVOn {
                this.SwitchTo(back, "resume");
                this.m_resumedAt = now;
            }
        }
    }

    // ------------------------------------------------------------------------------------------------ senses -> events
    public final func Listening() -> Bool {
        return this.m_mode != 0 && !this.m_paused;
    }

    private final func PushEvent(kind: String, bearing: Float, dist: Float, id: String, text: String) -> Void {
        let line: String = kind + "|" + FloatToStringPrec(bearing, 1) + "|" + FloatToStringPrec(dist, 1) + "|" + id + "|" + NGONVOptics.Clean(text);
        ArrayPush(this.m_events, line);
        while ArraySize(this.m_events) > 32 {
            ArrayErase(this.m_events, 0);
        }
    }

    // one event per source and kind every 0.4 s at most
    private final func Throttle(key: String, now: Float) -> Bool {
        let i: Int32 = ArrayFindFirst(this.m_eventFrom, key);
        if i >= 0 {
            if now - this.m_eventAt[i] < 0.4 {
                return false;
            }
            this.m_eventAt[i] = now;
            return true;
        }
        ArrayPush(this.m_eventFrom, key);
        ArrayPush(this.m_eventAt, now);
        if ArraySize(this.m_eventFrom) > 64 {
            ArrayErase(this.m_eventFrom, 0);
            ArrayErase(this.m_eventAt, 0);
        }
        return true;
    }

    private final func Where(player: ref<PlayerPuppet>, obj: ref<GameObject>, out bearing: Float, out dist: Float) -> Void {
        let cam: ref<CameraSystem> = GameInstance.GetCameraSystem(player.GetGame());
        let p: Vector4 = obj.GetWorldPosition() + new Vector4(0.0, 0.0, 1.2, 0.0);
        dist = Vector4.Distance(player.GetWorldPosition(), obj.GetWorldPosition());
        bearing = IsDefined(cam) ? NGONVOptics.Bearing(cam, NGONVOptics.CamPos(cam, player), p) : 0.0;
    }

    public final func ShotAtV(shooter: ref<GameObject>, onTarget: Bool) -> Void {
        let player: ref<PlayerPuppet> = this.Player();
        if !IsDefined(player) || !IsDefined(shooter) || !shooter.IsAttached() {
            return;
        }
        let id: String = NGONVOptics.Id(shooter.GetEntityID());
        if !this.Throttle("S" + id, this.Now()) {
            return;
        }
        let b: Float;
        let d: Float;
        this.Where(player, shooter, b, d);
        this.PushEvent("SHOT", b, d, id, onTarget ? "on target" : "miss");
    }

    public final func HitV(from: ref<GameObject>) -> Void {
        let player: ref<PlayerPuppet> = this.Player();
        if !IsDefined(player) || !from.IsAttached() {
            return;
        }
        let id: String = NGONVOptics.Id(from.GetEntityID());
        if !this.Throttle("H" + id, this.Now()) {
            return;
        }
        let b: Float;
        let d: Float;
        this.Where(player, from, b, d);
        this.PushEvent("HIT", b, d, id, NGONVOptics.Clean(from.GetDisplayName()));
    }

    public final func Heard(owner: ref<GameObject>, t: gamedataStimType) -> Void {
        let player: ref<PlayerPuppet> = this.Player();
        if !IsDefined(player) {
            return;
        }
        let now: Float = this.Now();
        if owner.IsPlayer() {
            if Equals(t, gamedataStimType.Gunshot) && IsDefined(this.m_world) {
                this.m_world.flash = 1.0;
            }
            return;
        }
        let s: ref<NGONVSettings> = NGONVSettings.Now();
        let dist: Float = Vector4.Distance(player.GetWorldPosition(), owner.GetWorldPosition());
        let id: String = NGONVOptics.Id(owner.GetEntityID());
        // a hostile's shot within hearing range, seen or not
        if Equals(t, gamedataStimType.Gunshot) && dist <= s.ngoNVHearing && Equals(GameObject.GetAttitudeTowards(owner, player), EAIAttitude.AIA_Hostile) {
            if this.Throttle("S" + id, now) {
                let b: Float;
                let d: Float;
                this.Where(player, owner, b, d);
                this.PushEvent("SHOT", b, d, id, "heard");
            }
        }
        let m: ref<NGONVMode> = this.Mode(this.m_mode);
        if IsDefined(m) && m.echo && dist <= m.range {
            let kind: String = NGONVEcho.Kind(t);
            if StrLen(kind) > 0 {
                this.m_echo.Add(id, kind, owner.GetWorldPosition() + new Vector4(0.0, 0.0, 1.0, 0.0), now, NGONVEcho.Loud(kind));
                this.SoundEvents(player);
            }
        }
    }

    // echo's new sounds as Events() lines: SOUND|bearing|dist|id|KIND:loud (one per source every 0.4 s)
    private final func SoundEvents(player: ref<PlayerPuppet>) -> Void {
        let cam: ref<CameraSystem> = GameInstance.GetCameraSystem(player.GetGame());
        if !IsDefined(cam) {
            return;
        }
        let from: Vector4 = NGONVOptics.CamPos(cam, player);
        let here: Vector4 = player.GetWorldPosition();
        let now: Float = this.Now();
        for snd in this.m_echo.sounds {
            if !snd.sent {
                snd.sent = true;
                if this.Throttle("E" + snd.id + snd.kind, now) {
                    this.PushEvent("SOUND", NGONVOptics.Bearing(cam, from, snd.pos), Vector4.Distance(here, snd.pos), snd.id, snd.kind + ":" + FloatToStringPrec(snd.loud, 2));
                }
            }
        }
    }

    // ------------------------------------------------------------------------------------------------ getters (Lua)
    // mode|phase|phaseT|amp|light|exposure|design|palette|opacity|scan|grain|readouts|textScale|flags|aim|marks|phaseLen
    // |ampMax|fromMode|toMode|power|powerState|powerMin|modeName  (CONTRACT.md)
    public final func State() -> String {
        let s: ref<NGONVSettings> = NGONVSettings.Now();
        let now: Float = this.Now();
        let player: ref<PlayerPuppet> = this.Player();
        let mode: Int32 = this.m_paused ? 0 : this.m_mode;
        let phase: Int32 = this.m_paused ? 0 : this.m_phase;
        // shutting down: the overlay still draws the mode that is going away
        if phase == 3 {
            mode = this.m_from;
        }
        let m: ref<NGONVMode> = this.Mode(mode);
        let amp: Float = 1.0;
        if IsDefined(m) && m.gain {
            amp = this.m_gain;
        } else if mode == 2 {
            amp = s.ngoNVThBright;
        }
        let f: String = "";
        if now < this.m_glitchUntil { f += "G"; }
        if IsDefined(player) && player.IsAttached() {
            let hp: Float = GameInstance.GetStatPoolsSystem(player.GetGame()).GetStatPoolValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatPoolType.Health, true);
            if hp < 35.0 { f += "H"; }
            if GameInstance.GetTimeSystem(player.GetGame()).IsTimeDilationActive() { f += "S"; }
            if player.IsInCombat() { f += "C"; }
            if StatusEffectSystem.ObjectHasStatusEffectOfType(player, gamedataStatusEffectType.Cloaked) { f += "O"; }
            let v: Vector4 = player.GetVelocity();
            if v.X * v.X + v.Y * v.Y > 36.0 { f += "Q"; }
        }
        if now - this.m_refusedAt < 1.0 { f += "R"; }
        if now - this.m_drainedAt < 1.5 { f += "D"; }
        if now - this.m_resumedAt < 1.0 { f += "U"; }
        if this.m_paused { f += "P"; }
        if this.m_effectsMissing { f += "E"; }
        if s.ngoNVNeedEyes && now - this.m_refusedAt < 1.0 && IsDefined(player)
            && GameInstance.GetStatsSystem(player.GetGame()).GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.HasCybereye) <= 0.0 {
            f += "K";
        }
        let powerState: Int32 = 0;
        if s.ngoNVPowerOn {
            if this.m_locked || this.m_power < s.ngoNVPowerMin {
                powerState = 2;
            } else if this.m_power < s.ngoNVPowerLow {
                powerState = 1;
            }
        }
        let design: Int32 = EnumInt(s.ngoNVDesign);
        let palette: Int32 = EnumInt(s.ngoNVPalette);
        return IntToString(mode) + "|" + IntToString(phase) + "|" + FloatToStringPrec(now - this.m_phaseAt, 2)
            + "|" + FloatToStringPrec(amp, 2) + "|" + FloatToStringPrec(1.0 - this.m_world.light, 2) + "|" + FloatToStringPrec(this.m_world.exposure, 2)
            + "|" + IntToString(design) + "|" + IntToString(palette) + "|" + FloatToStringPrec(s.ngoNVOverlay ? s.ngoNVOpacity : 0.0, 2)
            + "|" + IntToString(EnumInt(s.ngoNVScan)) + "|" + FloatToStringPrec(s.ngoNVGrain, 2) + "|" + (s.ngoNVReadouts ? "1" : "0")
            + "|" + FloatToStringPrec(s.ngoNVTextScale, 2) + "|" + f
            + "|" + FloatToStringPrec(mode != 0 ? this.m_world.aim : -1.0, 1) + "|" + IntToString(EnumInt(s.ngoNVMarks)) + "|" + FloatToStringPrec(this.m_phaseLen, 2)
            + "|" + FloatToStringPrec(s.ngoNVAmpMax, 2) + "|" + IntToString(this.m_from) + "|" + IntToString(this.m_mode)
            + "|" + FloatToStringPrec(s.ngoNVPowerOn ? this.m_power : -1.0, 1) + "|" + IntToString(powerState) + "|" + FloatToStringPrec(s.ngoNVPowerMin, 1)
            + "|" + (IsDefined(m) ? m.name : "Normal");
    }

    public final func Targets() -> String {
        if this.m_paused || this.m_mode == 0 || !IsDefined(this.m_optics) {
            return "";
        }
        let s: ref<NGONVSettings> = NGONVSettings.Now();
        let out: String = this.m_optics.Lines(this.Player(), s);
        let m: ref<NGONVMode> = this.Mode(this.m_mode);
        if IsDefined(m) && m.echo && IsDefined(this.m_echo) {
            let snd: String = this.m_echo.TargetLines(this.Player(), s, this.m_optics, this.Now());
            if StrLen(snd) > 0 {
                out = StrLen(out) > 0 ? out + "\n" + snd : snd;
            }
        }
        return out;
    }

    public final func Events() -> String {
        let out: String = "";
        for e in this.m_events {
            out = StrLen(out) > 0 ? out + "\n" + e : e;
        }
        ArrayClear(this.m_events);
        return out;
    }

    // idA|idB|kind|ax|ay|bx|by - net view's network links (N) and netrunner traces into V (T)
    public final func Links() -> String {
        if this.m_paused || this.m_mode == 0 || !IsDefined(this.m_optics) {
            return "";
        }
        return this.m_optics.LinkLines(this.Player(), NGONVSettings.Now());
    }

    // id|kind|bearing|dist|age|loud|x|y - echo's sounds
    public final func Sounds() -> String {
        let m: ref<NGONVMode> = this.Mode(this.m_mode);
        if this.m_paused || !IsDefined(m) || !m.echo || !IsDefined(this.m_echo) {
            return "";
        }
        return this.m_echo.Lines(this.Player(), NGONVSettings.Now(), this.m_optics, this.Now());
    }

    // key=value; pairs for one target of the current scan (deep scan's windows)
    public final func Details(id: String) -> String {
        if this.m_paused || this.m_mode == 0 || !IsDefined(this.m_optics) {
            return "";
        }
        return NGONVDeep.Details(this.Player(), this.m_optics.ById(id));
    }

    // the modes for the overlay: id|key|name|inCycle|drain per line
    public final func Modes() -> String {
        let out: String = "";
        for m in this.m_modes {
            let line: String = IntToString(m.id) + "|" + m.key + "|" + m.name + "|" + (m.cycle ? "1" : "0") + "|" + FloatToStringPrec(m.drain, 2);
            out = StrLen(out) > 0 ? out + "\n" + line : line;
        }
        return out;
    }

    // overlay options, key=value|key=value (CONTRACT.md, Ui())
    public final func Ui() -> String {
        let s: ref<NGONVSettings> = NGONVSettings.Now();
        let out: String = "overlay=" + NGONVSystem.B(s.ngoNVOverlay) + "|design=" + IntToString(EnumInt(s.ngoNVDesign)) + "|palette=" + IntToString(EnumInt(s.ngoNVPalette))
            + "|opacity=" + FloatToStringPrec(s.ngoNVOpacity, 2) + "|markSize=" + FloatToStringPrec(s.ngoNVMarkSize, 2)
            + "|deepWindows=" + IntToString(s.ngoNVDeepWindows) + "|marksMode=" + IntToString(EnumInt(s.ngoNVMarks))
            + "|e_marks=" + NGONVSystem.B(s.ngoNVE_marks) + "|e_behind=" + NGONVSystem.B(s.ngoNVE_behind) + "|e_count=" + NGONVSystem.B(s.ngoNVE_count)
            + "|e_seen=" + NGONVSystem.B(s.ngoNVE_seen) + "|e_chrome=" + NGONVSystem.B(s.ngoNVE_chrome) + "|e_heat=" + NGONVSystem.B(s.ngoNVE_heat)
            + "|e_camo=" + NGONVSystem.B(s.ngoNVE_camo) + "|e_fired=" + NGONVSystem.B(s.ngoNVE_fired) + "|e_bleed=" + NGONVSystem.B(s.ngoNVE_bleed)
            + "|e_shots=" + NGONVSystem.B(s.ngoNVE_shots) + "|e_range=" + NGONVSystem.B(s.ngoNVE_range) + "|e_mode=" + NGONVSystem.B(s.ngoNVE_mode)
            + "|e_gain=" + NGONVSystem.B(s.ngoNVE_gain) + "|e_boot=" + NGONVSystem.B(s.ngoNVE_boot) + "|e_glitch=" + NGONVSystem.B(s.ngoNVE_glitch)
            + "|e_edges=" + NGONVSystem.B(s.ngoNVE_edges) + "|e_implants=" + NGONVSystem.B(s.ngoNVE_implants) + "|e_links=" + NGONVSystem.B(s.ngoNVE_links)
            + "|e_trace=" + NGONVSystem.B(s.ngoNVE_trace) + "|e_ripples=" + NGONVSystem.B(s.ngoNVE_ripples) + "|e_compass=" + NGONVSystem.B(s.ngoNVE_compass)
            + "|e_windows=" + NGONVSystem.B(s.ngoNVE_windows) + "|e_tags=" + NGONVSystem.B(s.ngoNVE_tags);
        let sat: Float = ClampF(s.ngoNVCSat, 0.0, 1.0);
        let val: Float = ClampF(s.ngoNVCVal, 0.0, 1.0);
        out += NGONVSystem.Colour("cMain", s.ngoNVCMain, sat, val) + NGONVSystem.Colour("cDim", s.ngoNVCDim, sat * 0.8, val * 0.6)
            + NGONVSystem.Colour("cThreat", s.ngoNVCThreat, MaxF(sat, 0.6), val) + NGONVSystem.Colour("cHeat", s.ngoNVCHeat, MaxF(sat, 0.6), val)
            + NGONVSystem.Colour("cWarn", s.ngoNVCWarn, MaxF(sat, 0.6), val) + NGONVSystem.Colour("cCold", s.ngoNVCCold, sat, val)
            + NGONVSystem.Colour("cAccent", s.ngoNVCAccent, MaxF(sat, 0.6), val);
        return out;
    }

    private static func B(b: Bool) -> String {
        return b ? "1" : "0";
    }

    // "|cMain=r,g,b" (0-1) from a hue; hue 0 = not set (nothing sent: the palette's own)
    private static func Colour(key: String, hue: Float, sat: Float, val: Float) -> String {
        if hue < 0.5 {
            return "";
        }
        let h: Float = ClampF(hue, 0.0, 359.9) / 60.0;
        let i: Int32 = FloorF(h);
        let f: Float = h - Cast<Float>(i);
        let p: Float = val * (1.0 - sat);
        let q: Float = val * (1.0 - sat * f);
        let t: Float = val * (1.0 - sat * (1.0 - f));
        let r: Float = val;
        let g: Float = t;
        let b: Float = p;
        switch i {
            case 1: r = q; g = val; b = p; break;
            case 2: r = p; g = val; b = t; break;
            case 3: r = p; g = q; b = val; break;
            case 4: r = t; g = p; b = val; break;
            case 5: r = val; g = p; b = q; break;
            default: break;
        }
        return "|" + key + "=" + FloatToStringPrec(r, 3) + "," + FloatToStringPrec(g, 3) + "," + FloatToStringPrec(b, 3);
    }

    // Lua says what "follow System Reaper HUD" resolved to: design 0 Reaper / 1 Classic, palette 0 Reaper / 1 Night City
    public final func Tell(design: Int32, palette: Int32) -> Void {
        this.m_hudDesign = design;
        this.m_hudPalette = palette;
    }
}
