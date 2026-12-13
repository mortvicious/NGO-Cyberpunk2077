// NGO - Night Vision: retunes our effect files from the settings as they load (2026-12-13). Needs Codeware.
// Codeware's Resource/Load event hands each tunable file over before the game uses it; NGONVLook.Tune writes the values.
// Reload() drops the files from the resource cache and loads them again (tokens held, so the tuned copies stay),
// so a settings change shows the next time an effect starts.
module NGONightVision

public class NGONVTuner extends ScriptableService {
    private let m_tune: ref<NGONVTune>;
    private let m_tokens: array<ref<ResourceToken>>;
    private let m_paths: array<ResRef>;
    private let m_which: array<Int32>;
    private let m_seen: Int32;

    private cb func OnLoad() {
        this.m_tune = NGONVLook.Compute(NGONVSettings.Now(), 0);
        ArrayClear(this.m_paths);
        ArrayClear(this.m_which);
        this.Watch("nv_reaper", 0);
        this.Watch("nv_nightcity", 0);
        this.Watch("nv_thermal", 1);
        this.Watch("nv_fusion", 2);
        let i: Int32 = 0;
        while i < NGONVLook.Steps() {
            this.Watch(NGONVLook.GainFile(i), 10 + i);
            i += 1;
        }
        let handler: ref<CallbackSystemHandler> = GameInstance.GetCallbackSystem().RegisterCallback(n"Resource/Load", this, n"OnFx");
        for p in this.m_paths {
            handler.AddTarget(ResourceTarget.Path(p));
        }
    }

    private func Watch(file: String, which: Int32) -> Void {
        ArrayPush(this.m_paths, NGONVLook.Path(file));
        ArrayPush(this.m_which, which);
    }

    public static func Get() -> ref<NGONVTuner> {
        return GameInstance.GetScriptableServiceContainer().GetService(n"NGONightVision.NGONVTuner") as NGONVTuner;
    }

    private cb func OnFx(event: ref<ResourceEvent>) {
        let fx: ref<worldEffect> = event.GetResource() as worldEffect;
        if !IsDefined(fx) {
            return;
        }
        let path: ResRef = event.GetPath();
        let i: Int32 = 0;
        while i < ArraySize(this.m_paths) {
            if Equals(this.m_paths[i], path) {
                let t: ref<NGONVTune> = this.m_tune;
                // the night colour file the palette does not use keeps its baked look (it is not shown)
                let which: Int32 = this.m_which[i];
                if which == 0 && i != t.night {
                    return;
                }
                NGONVLook.Tune(fx, which, t);
                this.m_seen += 1;
                return;
            }
            i += 1;
        }
    }

    // new values; the files are dropped from the cache and loaded again
    public func Reload(t: ref<NGONVTune>) -> Void {
        if !IsDefined(t) {
            return;
        }
        this.m_tune = t;
        let depot: ref<ResourceDepot> = GameInstance.GetResourceDepot();
        ArrayClear(this.m_tokens);
        for p in this.m_paths {
            depot.RemoveResourceFromCache(p);
        }
        for p in this.m_paths {
            ArrayPush(this.m_tokens, depot.LoadResource(p));
        }
    }

    public func Tuned() -> Int32 {
        return this.m_seen;
    }
}
