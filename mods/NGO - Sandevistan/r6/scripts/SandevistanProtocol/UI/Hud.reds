// Sandevistan Protocol - the three meters on the HUD (phase 2, 2026-12-09). Overdrive, Phase and Distortion as thin
// bars in the tree screen's look (toxic green on near-black, violet for Distortion), on the game's HUD layer (Codeware's
// ink layer access, the way Blackwall Suite draws its overlay). Shown while any meter is above zero. Settings -> Mods ->
// Sandevistan Protocol -> HUD. Drawn in the HUD's 3840 x 2160 space.
module SandevistanProtocol

public class SPHud {
    private let m_root: wref<inkCanvas>;
    private let m_fill: array<wref<inkRectangle>>;
    private let m_mark: array<wref<inkRectangle>>;
    private let m_value: array<wref<inkText>>;
    private let m_shown: Bool;
    private let m_x: Float;
    private let m_y: Float;
    private let m_scale: Float;

    private static func BarW() -> Float {
        return 420.0;
    }

    private final func Build(set: ref<SPSettings>) -> Bool {
        let layer = GameInstance.GetInkSystem().GetLayer(n"inkHUDLayer");
        if !IsDefined(layer) {
            return false;
        }
        let window = layer.GetVirtualWindow();
        if !IsDefined(window) {
            return false;
        }
        let root = new inkCanvas();
        root.SetName(n"sp_meters");
        root.SetInteractive(false);
        root.SetAnchor(inkEAnchor.TopLeft);
        root.SetSize(new Vector2(700.0, 260.0));
        root.Reparent(window);
        this.m_root = root;
        ArrayClear(this.m_fill);
        ArrayClear(this.m_mark);
        ArrayClear(this.m_value);
        let names: array<String> = ["OVERDRIVE", "PHASE", "DISTORTION"];
        let w = SPHud.BarW();
        let i = 0;
        while i < 3 {
            let y = 70.0 * Cast<Float>(i);
            let color = i == 2 ? SPInk.Rot() : (i == 1 ? SPInk.Bile() : SPInk.Acc());
            SPInk.Text(root, names[i], 0.0, y, 26, SPInk.Mute(), n"Medium", 0.0);
            ArrayPush(this.m_value, SPInk.Text(root, "0", 150.0 + w, y, 26, SPInk.Lit(), n"Semi-Bold", 1.0));
            SPInk.Rect(root, 0.0, y + 36.0, w, 10.0, SPInk.Night(), 0.85);
            SPInk.Rect(root, 0.0, y + 36.0, w, 1.0, SPInk.Dim(), 1.0);
            ArrayPush(this.m_fill, SPInk.Rect(root, 0.0, y + 37.0, 0.0, 8.0, color, 1.0));
            // Overdrive: the 80 mark; Phase / Distortion: the next degree
            ArrayPush(this.m_mark, SPInk.Rect(root, 0.0, y + 30.0, 3.0, 22.0, SPInk.Lit(), 0.8));
            i += 1;
        }
        this.m_x = -1.0;
        this.m_shown = true;
        return true;
    }

    // 10 times a second (SPSystem.Tick)
    public final func Update(sys: ref<SPSystem>, set: ref<SPSettings>) -> Void {
        let any = sys.Overdrive() > 0.5 || sys.Phase() > 0.005 || sys.Distortion() > 0.005 || sys.Running();
        let want = set.hudOn && (any || set.hudAlways) && !(set.hudReaperHides && sys.ReaperDraws());
        if !want {
            if IsDefined(this.m_root) && this.m_shown {
                this.m_root.SetVisible(false);
                this.m_shown = false;
            }
            return;
        }
        if !IsDefined(this.m_root) && !this.Build(set) {
            return;
        }
        if !this.m_shown {
            this.m_root.SetVisible(true);
            this.m_shown = true;
        }
        if this.m_x != set.hudX || this.m_y != set.hudY || this.m_scale != set.hudScale {
            this.m_x = set.hudX;
            this.m_y = set.hudY;
            this.m_scale = set.hudScale;
            this.m_root.SetMargin(new inkMargin(set.hudX, set.hudY, 0.0, 0.0));
            this.m_root.SetScale(new Vector2(set.hudScale, set.hudScale));
        }
        let w = SPHud.BarW();
        // Overdrive against the next Fluctuation Point (the cap without Let Go), the mark at 80
        let od = sys.Overdrive();
        let top = SPDepth.Point(SPDepth.PointAt(od) + 1);
        this.Set(0, od / top, SPDepth.SafeLimit() / top, FloatToStringPrec(od, 0) + (sys.PointNow() > 0 ? "  " + SPDepth.Roman(sys.PointNow()) : ""));
        // Phase and Distortion: within the current degree, the degree in roman numerals
        this.Set(1, sys.Phase() / MaxF(1.0, Cast<Float>(FloorF(sys.Phase())) + 1.0), -1.0, SPHud.Degree(sys.Phase()));
        this.Set(2, sys.Distortion() / MaxF(1.0, Cast<Float>(FloorF(sys.Distortion())) + 1.0), -1.0, SPHud.Degree(sys.Distortion()));
        if sys.InComedown() {
            this.m_fill[0].SetTintColor(SPInk.Bile());
        } else {
            this.m_fill[0].SetTintColor(od >= SPDepth.SafeLimit() ? SPInk.Lit() : SPInk.Acc());
        }
    }

    private final func Set(i: Int32, share: Float, mark: Float, text: String) -> Void {
        let w = SPHud.BarW();
        this.m_fill[i].SetSize(new Vector2(w * ClampF(share, 0.0, 1.0), 8.0));
        let m = this.m_mark[i];
        if mark >= 0.0 && mark <= 1.0 {
            m.SetVisible(true);
            m.SetMargin(new inkMargin(w * mark - 1.0, 70.0 * Cast<Float>(i) + 30.0, 0.0, 0.0));
        } else {
            m.SetVisible(false);
        }
        this.m_value[i].SetText(text);
    }

    private static func Degree(v: Float) -> String {
        let d = FloorF(v);
        return (d > 0 ? SPDepth.Roman(d) + "  " : "") + FloatToStringPrec(v, 2);
    }

    public final func Remove() -> Void {
        if IsDefined(this.m_root) {
            this.m_root.RemoveAllChildren();
            let parent = this.m_root.GetParentWidget() as inkCompoundWidget;
            if IsDefined(parent) {
                parent.RemoveChild(this.m_root);
            }
        }
        this.m_root = null;
    }
}
