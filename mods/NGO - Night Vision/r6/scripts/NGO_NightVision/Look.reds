// NGO - Night Vision: the screen effects (2026-12-13).
//
// Our effect files (archive NGO_NightVision.archive, built by dev_tools\make_night_vision_effects.py) are added to V's
// fx_status_effects component under names of our own (ngonv_*), the way the package's Sprint FX adds vanilla ones
// (Codeware: the component's effect list). Started with StartEffectEvent (loop), released with BreakEffectLoopEvent
// (plays the file's fade-out), cut with StopEffectEvent.
//
// Retuning: Codeware's Resource/Load callback hands us each of our tunable files as it loads; NGONVLook.Tune writes the
// values from the settings into its curves (the hold points; shapes in the builder's header). To make a change show,
// the files are loaded once more: the cache entry is dropped (ResourceDepot.RemoveResourceFromCache) and the file is
// loaded again (ResourceDepot.LoadResource; the token is held so the tuned copy stays in the cache for the effect).
// That happens when the settings' LookKey changes, i.e. on coming back from the settings menu.
module NGONightVision

// the values the tunable files are written with (computed on the main thread, read in the load callback)
public class NGONVTune {
    // night colour file (Reaper / Night City / custom)
    public let nSat: Float;
    public let nContrast: Float;
    public let nGain: Vector4;
    public let nGamma: Float;
    public let nShadow: Vector4;
    public let nMid: Vector4;
    public let nHigh: Vector4;
    public let nVig: Float;
    public let nFringe: Float;
    // fusion colour file
    public let fSat: Float;
    public let fContrast: Float;
    public let fGain: Vector4;
    public let fShadow: Vector4;
    public let fMid: Vector4;
    public let fHigh: Vector4;
    public let fFringe: Float;
    // thermal
    public let tExposure: Float;
    public let tGlow: Float;
    public let tContrast: Float;
    public let tGamma: Float;
    public let tHigh: Vector4;
    public let tVig: Float;
    public let tFringe: Float;
    // gain steps: step i = floor + (ceiling - floor) * i / 9
    public let gFloor: Float = 1.0;
    public let gCeil: Float = 4.0;
    public let gGlow: Float = 1.6;
    public let gScene: Float = 1.15;
    public let night: Int32;     // which night file is tuned as the night colour: 0 Reaper, 1 Night City
    public let custom: Bool;
    public let tuned: Int32;     // files tuned since the start (log)
}

public abstract class NGONVLook {
    public static func Steps() -> Int32 {
        return 10;
    }

    public static func Path(file: String) -> ResRef {
        return ResRef.FromString("base\\ngo\\night_vision\\" + file + ".effect");
    }

    public static func FxName(file: String) -> CName {
        return StringToName("ngonv_" + file);
    }

    public static func GainFile(step: Int32) -> String {
        return "nv_gain_" + IntToString(step);
    }

    // the night colour file for a resolved palette (0 Reaper, 1 Night City, 3 custom = the Reaper file retuned)
    public static func NightFile(palette: Int32) -> String {
        return palette == 1 ? "nv_nightcity" : "nv_reaper";
    }

    public static func Available() -> Bool {
        return GameInstance.GetResourceDepot().ResourceExists(NGONVLook.Path("nv_reaper"));
    }

    // ------------------------------------------------------------------------------------------------ on V
    public static func Start(player: ref<GameObject>, name: CName) -> Void {
        if IsDefined(player) && IsNameValid(name) {
            GameObjectEffectHelper.StartEffectEvent(player, name, false, null, true);
        }
    }

    public static func Release(player: ref<GameObject>, name: CName) -> Void {
        if IsDefined(player) && IsNameValid(name) {
            GameObjectEffectHelper.BreakEffectLoopEvent(player, name);
        }
    }

    public static func Stop(player: ref<GameObject>, name: CName) -> Void {
        if IsDefined(player) && IsNameValid(name) {
            GameObjectEffectHelper.StopEffectEvent(player, name);
        }
    }

    // a one-shot effect started again from its beginning
    public static func Restart(player: ref<GameObject>, name: CName) -> Void {
        if IsDefined(player) && IsNameValid(name) {
            GameObjectEffectHelper.StopEffectEvent(player, name);
            GameObjectEffectHelper.StartEffectEvent(player, name, false, null, false);
        }
    }

    // ------------------------------------------------------------------------------------------------ registration
    private static func FxList(player: ref<PlayerPuppet>) -> ref<entEffectSpawnerComponent> {
        for comp in player.GetComponents() {
            let spawner: ref<entEffectSpawnerComponent> = comp as entEffectSpawnerComponent;
            if IsDefined(spawner) && Equals(comp.GetName(), n"fx_status_effects") {
                return spawner;
            }
        }
        return null;
    }

    private static func Add(list: script_ref<array<ref<entEffectDesc>>>, name: CName, path: ResRef) -> Bool {
        for desc in Deref(list) {
            if Equals(desc.effectName, name) {
                return false;
            }
        }
        let desc: ref<entEffectDesc> = new entEffectDesc();
        desc.effectName = name;
        desc.effect *= path;
        ArrayPush(Deref(list), desc);
        return true;
    }

    // every file the mod plays, under its ngonv_ name; returns how many of ours V carries afterwards (0 = no component).
    // Asked again after every load: a loaded save brings a new player object with the vanilla list.
    public static func Register(player: ref<PlayerPuppet>) -> Int32 {
        if !IsDefined(player) {
            return 0;
        }
        let spawner: ref<entEffectSpawnerComponent> = NGONVLook.FxList(player);
        if !IsDefined(spawner) {
            return 0;
        }
        let list: array<ref<entEffectDesc>> = spawner.effectDescs;
        let added: Int32 = 0;
        let files: array<String> = NGONVLook.Files();
        for f in files {
            if NGONVLook.Add(list, NGONVLook.FxName(f), NGONVLook.Path(f)) {
                added += 1;
            }
        }
        // the game's own short UI glitch (the "light" glitch style)
        if NGONVLook.Add(list, n"ngonv_glitch_light", r"base\\fx\\camera\\inventory_screen\\camera_inventory_screen_switch_glitch.effect") {
            added += 1;
        }
        if added > 0 {
            spawner.effectDescs = list;
        }
        let ours: Int32 = 0;
        for desc in spawner.effectDescs {
            if StrBeginsWith(NameToString(desc.effectName), "ngonv_") {
                ours += 1;
            }
        }
        return ours;
    }

    public static func Files() -> array<String> {
        let out: array<String>;
        ArrayPush(out, "nv_reaper");
        ArrayPush(out, "nv_nightcity");
        ArrayPush(out, "nv_thermal");
        ArrayPush(out, "nv_fusion");
        ArrayPush(out, "nv_chrome");
        ArrayPush(out, "nv_net");
        ArrayPush(out, "nv_echo");
        ArrayPush(out, "nv_deepscan");
        ArrayPush(out, "nv_switch");
        ArrayPush(out, "nv_drain");
        ArrayPush(out, "nv_refuse");
        let i: Int32 = 0;
        while i < NGONVLook.Steps() {
            ArrayPush(out, NGONVLook.GainFile(i));
            i += 1;
        }
        return out;
    }

    // the files whose values come from the settings (reloaded when the settings change)
    public static func Tunable() -> array<String> {
        let out: array<String>;
        ArrayPush(out, "nv_reaper");
        ArrayPush(out, "nv_nightcity");
        ArrayPush(out, "nv_thermal");
        ArrayPush(out, "nv_fusion");
        let i: Int32 = 0;
        while i < NGONVLook.Steps() {
            ArrayPush(out, NGONVLook.GainFile(i));
            i += 1;
        }
        return out;
    }

    // ------------------------------------------------------------------------------------------------ the values
    // what make_night_vision_effects.py bakes into the files (LOOKS) - keep in step
    public static func BakedSat(file: Int32) -> Float {
        switch file {
            case 1: return -0.75;
            case 3: return -0.6;
        }
        return -0.85;
    }

    public static func BakedContrast(file: Int32) -> Float {
        switch file {
            case 1: return 0.20;
            case 3: return 0.25;
        }
        return 0.18;
    }

    public static func BakedGain(file: Int32) -> Vector4 {
        switch file {
            case 1: return new Vector4(0.88, 1.04, 1.10, 0.0);
            case 3: return new Vector4(1.05, 1.0, 0.92, 0.0);
        }
        return new Vector4(1.10, 0.97, 0.86, 0.0);
    }

    public static func BakedShadow(file: Int32) -> Vector4 {
        switch file {
            case 1: return new Vector4(0.08, -0.02, -0.01, 0.0);
            case 3: return new Vector4(0.02, -0.01, 0.04, 0.0);
        }
        return new Vector4(0.09, -0.015, -0.02, 0.0);
    }

    public static func BakedMid(file: Int32) -> Vector4 {
        switch file {
            case 1: return new Vector4(-0.01, 0.015, 0.02, 0.0);
            case 3: return new Vector4(0.01, 0.0, 0.0, 0.0);
        }
        return new Vector4(0.02, 0.005, -0.01, 0.0);
    }

    public static func BakedHigh(file: Int32) -> Vector4 {
        switch file {
            case 1: return new Vector4(-0.03, 0.03, 0.05, 0.0);
            case 3: return new Vector4(0.06, 0.03, -0.02, 0.0);
        }
        return new Vector4(0.03, 0.02, -0.01, 0.0);
    }

    public static func BakedFringe(file: Int32) -> Float {
        switch file {
            case 1: return 0.6;
        }
        return 0.5;
    }

    private static func Toward(base: Vector4, neutral: Float, k: Float) -> Vector4 {
        return new Vector4(neutral + (base.X - neutral) * k, neutral + (base.Y - neutral) * k, neutral + (base.Z - neutral) * k, 0.0);
    }

    // the values for the current settings; palette already resolved (0 Reaper, 1 Night City, 3 custom)
    public static func Compute(s: ref<NGONVSettings>, palette: Int32) -> ref<NGONVTune> {
        let t: ref<NGONVTune> = new NGONVTune();
        let tint: Float = ClampF(s.ngoNVTint, 0.0, 3.0);
        let file: Int32 = palette == 1 ? 1 : 0;
        t.night = file;
        t.custom = palette == 3;
        t.nSat = NGONVLook.BakedSat(file) * ClampF(s.ngoNVDesat, 0.0, 1.2);
        t.nContrast = NGONVLook.BakedContrast(file) + s.ngoNVContrast;
        t.nGamma = ClampF(s.ngoNVGamma, 0.5, 2.0);
        if t.custom {
            // the sliders are colours 0-1; 0.5 neutral for shadows, the highlight colour is a multiply (0.5 = x1)
            let hi: Vector4 = new Vector4(s.ngoNVHiR, s.ngoNVHiG, s.ngoNVHiB, 0.0);
            let sh: Vector4 = new Vector4(s.ngoNVShR, s.ngoNVShG, s.ngoNVShB, 0.0);
            t.nGain = NGONVLook.Toward(new Vector4(0.75 + 0.5 * hi.X, 0.75 + 0.5 * hi.Y, 0.75 + 0.5 * hi.Z, 0.0), 1.0, tint);
            t.nHigh = new Vector4((hi.X - 0.6) * 0.1 * tint, (hi.Y - 0.6) * 0.1 * tint, (hi.Z - 0.6) * 0.1 * tint, 0.0);
            t.nShadow = new Vector4((sh.X - 0.5) * 0.25 * tint, (sh.Y - 0.5) * 0.25 * tint, (sh.Z - 0.5) * 0.25 * tint, 0.0);
            t.nMid = new Vector4(0.0, 0.0, 0.0, 0.0);
        } else {
            t.nGain = NGONVLook.Toward(NGONVLook.BakedGain(file), 1.0, tint);
            t.nShadow = NGONVLook.Toward(NGONVLook.BakedShadow(file), 0.0, tint);
            t.nMid = NGONVLook.Toward(NGONVLook.BakedMid(file), 0.0, tint);
            t.nHigh = NGONVLook.Toward(NGONVLook.BakedHigh(file), 0.0, tint);
        }
        t.nVig = 0.06 * ClampF(s.ngoNVVignette, 0.0, 4.0);
        t.nFringe = NGONVLook.BakedFringe(file) * ClampF(s.ngoNVFringe, 0.0, 5.0);
        // fusion: its own palette, the same levers
        t.fSat = NGONVLook.BakedSat(3) * ClampF(s.ngoNVDesat, 0.0, 1.2);
        t.fContrast = NGONVLook.BakedContrast(3) + s.ngoNVContrast;
        t.fGain = NGONVLook.Toward(NGONVLook.BakedGain(3), 1.0, tint);
        t.fShadow = NGONVLook.Toward(NGONVLook.BakedShadow(3), 0.0, tint);
        t.fMid = NGONVLook.Toward(NGONVLook.BakedMid(3), 0.0, tint);
        t.fHigh = NGONVLook.Toward(NGONVLook.BakedHigh(3), 0.0, tint);
        t.fFringe = 0.5 * ClampF(s.ngoNVFringe, 0.0, 5.0);
        // thermal
        t.tExposure = ClampF(s.ngoNVThBright, 0.2, 3.0);
        t.tGlow = ClampF(s.ngoNVThGlow, 1.0, 5.0);
        t.tContrast = ClampF(s.ngoNVThContrast, 0.0, 1.0);
        t.tGamma = ClampF(s.ngoNVThGamma, 0.5, 2.0);
        if s.ngoNVThCustom {
            t.tHigh = new Vector4((s.ngoNVThR - 0.5) * 0.15, (s.ngoNVThG - 0.5) * 0.15, (s.ngoNVThB - 0.5) * 0.15, 0.0);
        } else {
            t.tHigh = palette == 1 ? new Vector4(-0.01, 0.02, 0.04, 0.0) : new Vector4(0.04, 0.02, -0.02, 0.0);
        }
        t.tVig = 0.04 * ClampF(s.ngoNVVignette, 0.0, 4.0);
        t.tFringe = 0.3 * ClampF(s.ngoNVFringe, 0.0, 5.0);
        // gain steps
        t.gCeil = ClampF(s.ngoNVAmpMax, 1.0, 10.0);
        t.gFloor = ClampF(MinF(s.ngoNVAmpMin, t.gCeil), 0.3, 10.0);
        t.gGlow = ClampF(s.ngoNVGlow, 1.0, 5.0);
        t.gScene = ClampF(s.ngoNVScene, 0.5, 4.0);
        return t;
    }

    // ------------------------------------------------------------------------------------------------ curves
    // a float curve of the builder's shapes gets its hold value; a constant gets the value
    public static func HoldF(ev: ref<IEvaluatorFloat>, neutral: Float, hold: Float) -> Bool {
        let k: ref<CEvaluatorFloatConst> = ev as CEvaluatorFloatConst;
        if IsDefined(k) {
            k.value = hold;
            return true;
        }
        let c: ref<CEvaluatorFloatCurve> = ev as CEvaluatorFloatCurve;
        if !IsDefined(c) {
            return false;
        }
        let n: Uint32 = CurveDataFloat.GetSize(c.curves);
        let t: Float;
        let v: Float;
        if n == 5u {
            CurveDataFloat.GetPointValue(c.curves, 1u, t, v);
            CurveDataFloat.SetPointValue(c.curves, 1u, t, neutral + (hold - neutral) * 1.35);
            CurveDataFloat.GetPointValue(c.curves, 2u, t, v);
            CurveDataFloat.SetPointValue(c.curves, 2u, t, hold);
            CurveDataFloat.GetPointValue(c.curves, 3u, t, v);
            CurveDataFloat.SetPointValue(c.curves, 3u, t, hold);
            return true;
        }
        if n == 4u || n == 6u {
            let a: Uint32 = n == 4u ? 1u : 2u;
            CurveDataFloat.GetPointValue(c.curves, a, t, v);
            CurveDataFloat.SetPointValue(c.curves, a, t, hold);
            CurveDataFloat.GetPointValue(c.curves, a + 1u, t, v);
            CurveDataFloat.SetPointValue(c.curves, a + 1u, t, hold);
            return true;
        }
        return false;
    }

    public static func HoldV(ev: ref<IEvaluatorVector>, neutral: Float, hold: Vector4) -> Bool {
        let c: ref<CEvaluatorVectorCurve> = ev as CEvaluatorVectorCurve;
        if !IsDefined(c) || CurveDataVector4.GetSize(c.curves) != 5u {
            return false;
        }
        let t: Float;
        let v: Vector4;
        let flare: Vector4 = NGONVLook.Toward(hold, neutral, 1.35);
        CurveDataVector4.GetPointValue(c.curves, 1u, t, v);
        CurveDataVector4.SetPointValue(c.curves, 1u, t, flare);
        CurveDataVector4.GetPointValue(c.curves, 2u, t, v);
        CurveDataVector4.SetPointValue(c.curves, 2u, t, hold);
        CurveDataVector4.GetPointValue(c.curves, 3u, t, v);
        CurveDataVector4.SetPointValue(c.curves, 3u, t, hold);
        return true;
    }

    // which: 0 night colour, 1 thermal, 2 fusion, 10 + i gain step i
    public static func Tune(fx: ref<worldEffect>, which: Int32, t: ref<NGONVTune>) -> Int32 {
        if !IsDefined(fx) || !IsDefined(t) {
            return 0;
        }
        let n: Int32 = 0;
        let g: Float = which == 1 ? t.tGamma : t.nGamma;
        let gamma: Vector4 = new Vector4(g, g, g, 0.0);
        let f: Float = 0.0;
        if which >= 10 {
            f = Cast<Float>(which - 10) / Cast<Float>(NGONVLook.Steps() - 1);
        }
        for item in fx.events {
            let ex: ref<effectTrackItemExposureScale> = item as effectTrackItemExposureScale;
            if IsDefined(ex) {
                let e: Float = which >= 10 ? t.gFloor + (t.gCeil - t.gFloor) * f : t.tExposure;
                if NGONVLook.HoldF(ex.scale.evaluator, 1.0, e) { n += 1; }
            }
            let bl: ref<effectTrackItemBloom> = item as effectTrackItemBloom;
            if IsDefined(bl) {
                // the glow scales with the step: less bloom as the gain falls in brighter places
                let glow: Float = which >= 10 ? 1.0 + (t.gGlow - 1.0) * f : t.tGlow;
                let scene: Float = which >= 10 ? 1.0 + (t.gScene - 1.0) * f : 1.0;
                if NGONVLook.HoldF(bl.bloomColorScale.evaluator, 1.0, glow) { n += 1; }
                if NGONVLook.HoldF(bl.sceneColorScale.evaluator, 1.0, scene) { n += 1; }
            }
            let cg: ref<effectTrackItemColorGradeV2> = item as effectTrackItemColorGradeV2;
            if IsDefined(cg) {
                if which == 1 {
                    NGONVLook.HoldF(cg.contrast.evaluator, 0.0, t.tContrast);
                    NGONVLook.HoldV(cg.highlight.evaluator, 0.0, t.tHigh);
                } else if which == 2 {
                    NGONVLook.HoldF(cg.saturation.evaluator, 0.0, t.fSat);
                    NGONVLook.HoldF(cg.contrast.evaluator, 0.0, t.fContrast);
                    NGONVLook.HoldV(cg.gain.evaluator, 1.0, t.fGain);
                    NGONVLook.HoldV(cg.shadow.evaluator, 0.0, t.fShadow);
                    NGONVLook.HoldV(cg.midtone.evaluator, 0.0, t.fMid);
                    NGONVLook.HoldV(cg.highlight.evaluator, 0.0, t.fHigh);
                } else {
                    NGONVLook.HoldF(cg.saturation.evaluator, 0.0, t.nSat);
                    NGONVLook.HoldF(cg.contrast.evaluator, 0.0, t.nContrast);
                    NGONVLook.HoldV(cg.gain.evaluator, 1.0, t.nGain);
                    NGONVLook.HoldV(cg.shadow.evaluator, 0.0, t.nShadow);
                    NGONVLook.HoldV(cg.midtone.evaluator, 0.0, t.nMid);
                    NGONVLook.HoldV(cg.highlight.evaluator, 0.0, t.nHigh);
                }
                NGONVLook.HoldV(cg.gamma.evaluator, 1.0, gamma);
                n += 1;
            }
            let ca: ref<effectTrackItemChromaticAberration> = item as effectTrackItemChromaticAberration;
            if IsDefined(ca) {
                let fr: Float = which == 1 ? t.tFringe : (which == 2 ? t.fFringe : t.nFringe);
                if NGONVLook.HoldF(ca.chromaticAberrationOffset.evaluator, 0.0, fr) { n += 1; }
            }
            let vg: ref<effectTrackItemVignette> = item as effectTrackItemVignette;
            if IsDefined(vg) {
                let r: Float = which == 1 ? t.tVig : t.nVig;
                if NGONVLook.HoldF(vg.vignetteRadius.evaluator, 0.0, r) { n += 1; }
            }
        }
        t.tuned += 1;
        return n;
    }
}
