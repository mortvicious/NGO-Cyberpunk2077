// Sandevistan Protocol - the tree screen (2026-12-09).
//
// A Codeware popup opened from the button on the game's perk screen (TreeButton.reds), drawn with the game's own
// perk-screen shapes (perks_new.inkatlas: milestone / perk / master cells, glows, lock) and our icons
// (sp_perk_icons.inkatlas). Look: toxic green on near-black, the dark in faint violet; same layout as
// Sandevistan Protocol - design\tree_mockup.html. Positions are 4K ink units on a 3840 x 2160 canvas.
//
// Learn: left click (or the game's buy-perk key). Forget: right click (or sell-perk). Esc closes.
// Debug (Settings -> Mods -> Sandevistan Protocol -> Debug, and the strip under the perk panel): reveal all, unlock
// all, +5 Insight, forget all, and the meters set by hand to see how the screen answers them.
module SandevistanProtocol

import Codeware.UI.*

public abstract class SPInk {
    public static func Acc() -> HDRColor {
        return new HDRColor(0.624, 0.827, 0.416, 1.0);
    }
    public static func Lit() -> HDRColor {
        return new HDRColor(0.824, 0.961, 0.604, 1.0);
    }
    public static func Dim() -> HDRColor {
        return new HDRColor(0.247, 0.353, 0.220, 1.0);
    }
    public static func Mute() -> HDRColor {
        return new HDRColor(0.435, 0.541, 0.388, 1.0);
    }
    public static func Bile() -> HDRColor {
        return new HDRColor(0.788, 0.812, 0.388, 1.0);
    }
    public static func Rot() -> HDRColor {
        return new HDRColor(0.604, 0.420, 0.690, 1.0);
    }
    public static func Black() -> HDRColor {
        return new HDRColor(0.0, 0.0, 0.0, 1.0);
    }
    public static func Night() -> HDRColor {
        return new HDRColor(0.012, 0.024, 0.016, 1.0);
    }

    public static func Perks() -> ResRef {
        return r"base\\gameplay\\gui\\fullscreen\\perks\\perks_new.inkatlas";
    }
    public static func Icons() -> ResRef {
        return r"sandevistanprotocol\\gui\\perks\\sp_perk_icons.inkatlas";
    }

    // an image centred on (x, y) of a canvas
    public static func Img(parent: wref<inkCompoundWidget>, atlas: ResRef, part: CName, x: Float, y: Float, w: Float, h: Float,
                           color: HDRColor, opacity: Float) -> ref<inkImage> {
        let i = new inkImage();
        i.SetAtlasResource(atlas);
        i.SetTexturePart(part);
        i.SetAnchor(inkEAnchor.TopLeft);
        i.SetAnchorPoint(new Vector2(0.5, 0.5));
        i.SetMargin(new inkMargin(x, y, 0.0, 0.0));
        i.SetSize(new Vector2(w, h));
        i.SetTintColor(color);
        i.SetOpacity(opacity);
        i.Reparent(parent);
        return i;
    }

    // an image centred in its parent
    public static func Mid(parent: wref<inkCompoundWidget>, atlas: ResRef, part: CName, w: Float, h: Float, color: HDRColor,
                           opacity: Float) -> ref<inkImage> {
        let i = new inkImage();
        i.SetAtlasResource(atlas);
        i.SetTexturePart(part);
        i.SetAnchor(inkEAnchor.Centered);
        i.SetAnchorPoint(new Vector2(0.5, 0.5));
        i.SetSize(new Vector2(w, h));
        i.SetTintColor(color);
        i.SetOpacity(opacity);
        i.Reparent(parent);
        return i;
    }

    // a rectangle from its top-left corner
    public static func Rect(parent: wref<inkCompoundWidget>, x: Float, y: Float, w: Float, h: Float, color: HDRColor,
                            opacity: Float) -> ref<inkRectangle> {
        let r = new inkRectangle();
        r.SetAnchor(inkEAnchor.TopLeft);
        r.SetAnchorPoint(new Vector2(0.0, 0.0));
        r.SetMargin(new inkMargin(x, y, 0.0, 0.0));
        r.SetSize(new Vector2(w, h));
        r.SetTintColor(color);
        r.SetOpacity(opacity);
        r.Reparent(parent);
        return r;
    }

    // text; ax = which part of it stands on x (0 left, 0.5 centre, 1 right)
    public static func Text(parent: wref<inkCompoundWidget>, text: String, x: Float, y: Float, size: Int32, color: HDRColor,
                            style: CName, ax: Float) -> ref<inkText> {
        let t = new inkText();
        t.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        t.SetFontStyle(style);
        t.SetFontSize(size);
        t.SetLetterCase(textLetterCase.UpperCase);
        t.SetText(text);
        t.SetTintColor(color);
        t.SetAnchor(inkEAnchor.TopLeft);
        t.SetAnchorPoint(new Vector2(ax, 0.0));
        t.SetMargin(new inkMargin(x, y, 0.0, 0.0));
        t.Reparent(parent);
        return t;
    }

    // endless soft pulse of a widget's opacity between two values
    public static func Pulse(w: wref<inkWidget>, low: Float, high: Float, seconds: Float) -> Void {
        let a = new inkAnimTransparency();
        a.SetStartTransparency(high);
        a.SetEndTransparency(low);
        a.SetDuration(seconds);
        a.SetType(inkanimInterpolationType.Sinusoidal);
        a.SetMode(inkanimInterpolationMode.EasyInOut);
        let def = new inkAnimDef();
        def.AddInterpolator(a);
        let o: inkAnimOptions;
        o.loopType = inkanimLoopType.PingPong;
        o.loopInfinite = true;
        w.PlayAnimationWithOptions(def, o);
    }
}

public class SPTreePopup extends CustomPopup {
    protected let m_player: wref<PlayerPuppet>;
    protected let m_defs: array<ref<SPPerkDef>>;
    protected let m_cur: Int32;

    protected let m_vignette: wref<inkImage>;
    protected let m_stage: wref<inkCanvas>;

    // one entry per perk, same order as m_defs
    protected let m_glow: array<wref<inkImage>>;
    protected let m_ibg: array<wref<inkImage>>;
    protected let m_ofg: array<wref<inkImage>>;
    protected let m_ifg: array<wref<inkImage>>;
    protected let m_hov: array<wref<inkImage>>;
    protected let m_icon: array<wref<inkImage>>;
    protected let m_lock: array<wref<inkImage>>;
    protected let m_q: array<wref<inkText>>;
    protected let m_name: array<wref<inkText>>;
    protected let m_pips: array<wref<inkHorizontalPanel>>;

    protected let m_wireA: array<Int32>;
    protected let m_wireB: array<Int32>;
    protected let m_wire: array<wref<inkRectangle>>;
    protected let m_tierText: array<wref<inkText>>;
    protected let m_tierLine: array<wref<inkRectangle>>;

    protected let m_refl: wref<inkText>;
    protected let m_deep: wref<inkText>;
    protected let m_insight: wref<inkText>;
    protected let m_arrow: wref<inkImage>;
    protected let m_now: wref<inkRectangle>;

    protected let m_odValue: wref<inkText>;
    protected let m_odFill: wref<inkRectangle>;
    protected let m_phValue: wref<inkText>;
    protected let m_phText: wref<inkText>;
    protected let m_phSeg: array<wref<inkRectangle>>;
    protected let m_diValue: wref<inkText>;
    protected let m_diText: wref<inkText>;
    protected let m_diSeg: array<wref<inkRectangle>>;

    protected let m_infoBranch: wref<inkText>;
    protected let m_infoName: wref<inkText>;
    protected let m_infoPips: wref<inkHorizontalPanel>;
    protected let m_infoWhat: wref<inkText>;
    protected let m_infoVal: array<wref<inkText>>;
    protected let m_infoDarkHead: wref<inkText>;
    protected let m_infoDark: wref<inkText>;

    protected let m_dbgText: array<wref<inkText>>;

    // geometry
    private let m_odW: Float;

    public func Open(requester: wref<inkGameController>, player: wref<PlayerPuppet>) -> Void {
        this.m_player = player;
        this.m_defs = SPTree.Defs();
        this.m_cur = 4;
        super.Open(requester);
    }

    public func UseCursor() -> Bool {
        return true;
    }

    // ------------------------------------------------------------------ building
    protected cb func OnCreate() -> Void {
        super.OnCreate();
        let root = this.GetRootCompoundWidget();
        root.SetAnchor(inkEAnchor.Centered);
        root.SetSize(3840.0, 2160.0);

        let bg = new inkRectangle();
        bg.SetAnchor(inkEAnchor.Fill);
        bg.SetTintColor(SPInk.Night());
        bg.SetOpacity(SPSettings.Opacity());
        bg.Reparent(root);

        let grid = new inkImage();
        grid.SetAtlasResource(r"base\\gameplay\\gui\\fullscreen\\inventory\\atlas_inventory.inkatlas");
        grid.SetTexturePart(n"BLUEPRINT_3slot");
        grid.SetBrushTileType(inkBrushTileType.Both);
        grid.SetAnchor(inkEAnchor.Fill);
        grid.SetTintColor(SPInk.Acc());
        grid.SetOpacity(0.05);
        grid.Reparent(root);

        let vig = new inkImage();
        vig.SetAtlasResource(r"base\\gameplay\\gui\\widgets\\notifications\\vignette.inkatlas");
        vig.SetTexturePart(n"vignette_1");
        vig.SetNineSliceScale(true);
        vig.SetAnchor(inkEAnchor.Fill);
        vig.SetTintColor(new HDRColor(0.30, 0.42, 0.14, 1.0));
        vig.SetOpacity(0.35);
        vig.Reparent(root);
        this.m_vignette = vig;

        let stage = new inkCanvas();
        stage.SetName(n"spStage");
        stage.SetAnchor(inkEAnchor.Fill);
        stage.Reparent(root);
        this.m_stage = stage;
        this.SetContainerWidget(stage);

        this.BuildHeader();
        this.BuildGauge();
        this.BuildTiers();
        this.BuildWires();
        this.BuildNodes();
        this.BuildInfo();
        this.BuildMeters();
        if SPSettings.Strip() {
            this.BuildDebug();
        }
        this.Refresh();
    }

    private func BuildHeader() -> Void {
        let s = this.m_stage;
        SPInk.Text(s, "REFLEXES // KIROSHI-SIDE OS // 0x5A-DESCENT", 128.0, 64.0, 26, SPInk.Mute(), n"Medium", 0.0);
        let t = SPInk.Text(s, "SANDEVISTAN", 124.0, 92.0, 112, SPInk.Lit(), n"Semi-Bold", 0.0);
        t.SetTracking(6);
        SPInk.Text(s, "MODEL " + this.ModelName(), 128.0, 214.0, 34, SPInk.Acc(), n"Medium", 0.0);
        SPInk.Rect(s, 128.0, 272.0, 1120.0, 2.0, SPInk.Acc(), 0.6);
        SPInk.Text(s, "FLUCTUATION INDEX · DEPTH IS PAID FOR · THERE IS NO BOTTOM", 128.0, 282.0, 22, SPInk.Dim(), n"Medium", 0.0);

        this.m_refl = SPInk.Text(s, "0", 3060.0, 70.0, 88, SPInk.Lit(), n"Semi-Bold", 1.0);
        SPInk.Text(s, "REFLEXES", 3060.0, 168.0, 24, SPInk.Mute(), n"Medium", 1.0);
        this.m_deep = SPInk.Text(s, "0", 3360.0, 70.0, 88, SPInk.Rot(), n"Semi-Bold", 1.0);
        SPInk.Text(s, "DEEPEST POINT", 3360.0, 168.0, 24, SPInk.Mute(), n"Medium", 1.0);
        this.m_insight = SPInk.Text(s, "0", 3712.0, 70.0, 88, SPInk.Lit(), n"Semi-Bold", 1.0);
        SPInk.Img(s, SPInk.Perks(), n"ico_points_spy", 3560.0, 124.0, 72.0, 60.0, SPInk.Acc(), 1.0);
        SPInk.Text(s, "INSIGHT", 3712.0, 168.0, 24, SPInk.Mute(), n"Medium", 1.0);
    }

    // the depth gauge on the left: 0 .. 460 Overdrive, the Fluctuation Points marked
    private func GaugeY(v: Float) -> Float {
        return 380.0 + 1400.0 - MinF(v, 460.0) / 460.0 * 1400.0;
    }

    private func BuildGauge() -> Void {
        let s = this.m_stage;
        SPInk.Text(s, "DEPTH", 140.0, 1800.0, 24, SPInk.Mute(), n"Medium", 0.0);
        SPInk.Rect(s, 216.0, 380.0, 4.0, 1400.0, SPInk.Dim(), 1.0);
        let v: Float = 0.0;
        while v <= 460.0 {
            SPInk.Rect(s, 200.0, this.GaugeY(v), 36.0, 2.0, SPInk.Dim(), 1.0);
            v += 20.0;
        }
        SPInk.Rect(s, 188.0, this.GaugeY(80.0), 60.0, 3.0, SPInk.Bile(), 1.0);
        SPInk.Text(s, "80 SAFE", 256.0, this.GaugeY(80.0) - 16.0, 26, SPInk.Bile(), n"Medium", 0.0);
        let n: Int32 = 1;
        while n <= 5 {
            let y = this.GaugeY(SPDepth.Point(n));
            SPInk.Rect(s, 188.0, y, 60.0, 3.0, n > 3 ? SPInk.Rot() : SPInk.Acc(), 1.0);
            SPInk.Text(s, SPDepth.Roman(n) + " · " + IntToString(RoundF(SPDepth.Point(n))), 256.0, y - 16.0, 26,
                n > 3 ? SPInk.Rot() : SPInk.Acc(), n"Medium", 0.0);
            n += 1;
        }
        this.m_arrow = SPInk.Img(s, SPInk.Perks(), n"gauge_arrow", 176.0, this.GaugeY(0.0), 32.0, 46.0, SPInk.Rot(), 1.0);
        this.m_arrow.SetRotation(-90.0);
        this.m_now = SPInk.Rect(s, 200.0, this.GaugeY(0.0), 40.0, 6.0, SPInk.Lit(), 1.0);
    }

    private func BuildTiers() -> Void {
        let t: Int32 = 1;
        while t <= 4 {
            let y = SPTree.RowY(t) + (t == 4 ? 232.0 : 196.0);
            ArrayPush(this.m_tierLine, SPInk.Rect(this.m_stage, 380.0, y, 2420.0, 2.0, SPInk.Acc(), 0.16));
            ArrayPush(this.m_tierText, SPInk.Text(this.m_stage, SPTree.TierLabel(t) + " · " + SPTree.TierNeed(t), 380.0, y + 12.0, 26,
                SPInk.Mute(), n"Medium", 0.0));
            t += 1;
        }
    }

    private func Index(id: CName) -> Int32 {
        let i: Int32 = 0;
        while i < ArraySize(this.m_defs) {
            if Equals(this.m_defs[i].id, id) {
                return i;
            }
            i += 1;
        }
        return -1;
    }

    private func BuildWires() -> Void {
        let w = SPTree.Wires();
        let i: Int32 = 0;
        while i + 1 < ArraySize(w) {
            let a = this.Index(w[i]);
            let b = this.Index(w[i + 1]);
            if a >= 0 && b >= 0 {
                let pa = this.m_defs[a];
                let pb = this.m_defs[b];
                let r: ref<inkRectangle>;
                if AbsF(pa.y - pb.y) < 1.0 {
                    r = SPInk.Rect(this.m_stage, MinF(pa.x, pb.x), pa.y - 1.5, AbsF(pa.x - pb.x), 3.0, SPInk.Dim(), 1.0);
                } else {
                    r = SPInk.Rect(this.m_stage, pa.x - 1.5, MinF(pa.y, pb.y), 3.0, AbsF(pa.y - pb.y), SPInk.Dim(), 1.0);
                }
                ArrayPush(this.m_wireA, a);
                ArrayPush(this.m_wireB, b);
                ArrayPush(this.m_wire, r);
            }
            i += 2;
        }
    }

    private func BuildNodes() -> Void {
        let i: Int32 = 0;
        while i < ArraySize(this.m_defs) {
            this.BuildNode(i);
            i += 1;
        }
    }

    private func BuildNode(i: Int32) -> Void {
        let p = this.m_defs[i];
        let ow: Float; let oh: Float; let iw: Float; let ih: Float; let gw: Float; let gh: Float;
        let obg: CName; let ofg: CName; let ibg: CName; let ifg: CName; let glow: CName; let hov: CName;
        if p.kind == 0 {
            ow = 224.0; oh = 224.0; iw = 177.0; ih = 177.0; gw = 600.0; gh = 600.0;
            obg = n"milestone_cell_outer_bg"; ofg = n"milestone_cell_outer_fg"; ibg = n"milestone_cell_inner_bg";
            ifg = n"milestone_cell_inner_fg"; glow = n"milestone_cell_glow"; hov = n"hover_milestone_cell_inner_fg_14";
        } else if p.kind == 2 {
            ow = 316.0; oh = 316.0; iw = 243.0; ih = 243.0; gw = 560.0; gh = 560.0;
            obg = n"master_cell_outer_bg"; ofg = n"master_cell_outer_fg"; ibg = n"master_cell_inner_bg";
            ifg = n"master_cell_inner_fg"; glow = n"master_cell_glow"; hov = n"hover_master_cell_inner_fg_14";
        } else {
            ow = 133.0; oh = 142.0; iw = 125.0; ih = 116.0; gw = 290.0; gh = 278.0;
            obg = n"Perk_Cell_outer_bg"; ofg = n"Perk_Cell_outer_fg"; ibg = n"Perk_Cell_inner_bg";
            ifg = n"Perk_Cell_inner_fg"; glow = n"cell_glow"; hov = n"hover_spy_cell_inner_fg_14";
        }
        let node = new inkCanvas();
        node.SetName(p.id);
        node.SetAnchor(inkEAnchor.TopLeft);
        node.SetAnchorPoint(new Vector2(0.5, 0.5));
        node.SetMargin(new inkMargin(p.x, p.y, 0.0, 0.0));
        node.SetSize(new Vector2(ow, oh));
        node.SetInteractive(true);
        node.Reparent(this.m_stage);

        let g = SPInk.Mid(node, SPInk.Perks(), glow, gw, gh, SPInk.Acc(), 0.4);
        SPInk.Pulse(g, 0.08, 0.42, 1.3);
        ArrayPush(this.m_glow, g);
        SPInk.Mid(node, SPInk.Perks(), obg, ow, oh, SPInk.Black(), 0.6);
        ArrayPush(this.m_ibg, SPInk.Mid(node, SPInk.Perks(), ibg, iw, ih, SPInk.Acc(), 0.0));
        ArrayPush(this.m_ofg, SPInk.Mid(node, SPInk.Perks(), ofg, ow, oh, SPInk.Acc(), 0.75));
        ArrayPush(this.m_ifg, SPInk.Mid(node, SPInk.Perks(), ifg, iw, ih, SPInk.Acc(), 0.35));
        ArrayPush(this.m_hov, SPInk.Mid(node, SPInk.Perks(), hov, iw, ih, SPInk.Lit(), 0.0));
        ArrayPush(this.m_icon, SPInk.Mid(node, SPInk.Icons(), p.icon, iw, ih, SPInk.Acc(), 0.85));
        let lock = SPInk.Img(node, SPInk.Perks(), n"ico_lock", ow / 2.0, oh - 4.0, 36.0, 48.0, SPInk.Dim(), 0.0);
        ArrayPush(this.m_lock, lock);
        let q = SPInk.Text(node, "?", ow / 2.0, oh / 2.0 - 52.0, 84, SPInk.Dim(), n"Semi-Bold", 0.5);
        SPInk.Pulse(q, 0.2, 0.7, 2.1);
        ArrayPush(this.m_q, q);

        let pips = new inkHorizontalPanel();
        pips.SetAnchor(inkEAnchor.TopLeft);
        pips.SetAnchorPoint(new Vector2(0.5, 0.0));
        pips.SetMargin(new inkMargin(p.x, p.y + oh / 2.0 + 12.0, 0.0, 0.0));
        pips.SetChildMargin(new inkMargin(3.0, 0.0, 3.0, 0.0));
        pips.SetFitToContent(true);
        pips.Reparent(this.m_stage);
        ArrayPush(this.m_pips, pips);
        ArrayPush(this.m_name, SPInk.Text(this.m_stage, p.name, p.x, p.y + oh / 2.0 + 30.0, 24, SPInk.Mute(), n"Medium", 0.5));

        node.RegisterToCallback(n"OnHoverOver", this, n"OnNodeHoverOver");
        node.RegisterToCallback(n"OnHoverOut", this, n"OnNodeHoverOut");
        node.RegisterToCallback(n"OnRelease", this, n"OnNodeRelease");
    }

    private func BuildInfo() -> Void {
        let s = this.m_stage;
        SPInk.Rect(s, 2880.0, 340.0, 840.0, 1040.0, SPInk.Black(), 0.62);
        SPInk.Rect(s, 2880.0, 340.0, 4.0, 1040.0, SPInk.Acc(), 1.0);
        SPInk.Img(s, r"base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas", n"tooltip_c_bracket_fg", 3700.0, 360.0, 40.0, 40.0, SPInk.Acc(), 0.6);
        this.m_infoBranch = SPInk.Text(s, "", 2936.0, 384.0, 24, SPInk.Mute(), n"Medium", 0.0);
        this.m_infoName = SPInk.Text(s, "", 2932.0, 416.0, 68, SPInk.Lit(), n"Semi-Bold", 0.0);
        let pips = new inkHorizontalPanel();
        pips.SetAnchor(inkEAnchor.TopLeft);
        pips.SetMargin(new inkMargin(2936.0, 510.0, 0.0, 0.0));
        pips.SetChildMargin(new inkMargin(0.0, 0.0, 12.0, 0.0));
        pips.SetFitToContent(true);
        pips.Reparent(s);
        this.m_infoPips = pips;
        this.m_infoWhat = SPInk.Text(s, "", 2936.0, 556.0, 36, new HDRColor(0.81, 0.91, 0.72, 1.0), n"Regular", 0.0);
        this.m_infoWhat.SetLetterCase(textLetterCase.OriginalCase);
        this.m_infoWhat.SetWrapping(true, 740.0);
        let keys: array<String> = ["PRICE", "NEEDS", "INSIGHT", "STATE"];
        let k: Int32 = 0;
        while k < 4 {
            SPInk.Text(s, keys[k], 2936.0, 840.0 + Cast<Float>(k) * 58.0, 24, SPInk.Mute(), n"Medium", 0.0);
            ArrayPush(this.m_infoVal, SPInk.Text(s, "", 3110.0, 836.0 + Cast<Float>(k) * 58.0, 28, SPInk.Acc(), n"Medium", 0.0));
            k += 1;
        }
        this.m_infoDarkHead = SPInk.Text(s, "", 2936.0, 1090.0, 24, SPInk.Rot(), n"Semi-Bold", 0.0);
        this.m_infoDark = SPInk.Text(s, "", 2936.0, 1126.0, 30, new HDRColor(0.84, 0.75, 0.89, 1.0), n"Regular", 0.0);
        this.m_infoDark.SetLetterCase(textLetterCase.OriginalCase);
        this.m_infoDark.SetWrapping(true, 740.0);
        SPInk.Text(s, "[LMB] LEARN    [RMB] FORGET    [ESC] CLOSE", 2936.0, 1326.0, 24, SPInk.Mute(), n"Medium", 0.0);
    }

    private func BuildMeters() -> Void {
        let s = this.m_stage;
        // Overdrive: a bar over 0 .. 460 with the safe limit and the points
        this.m_odW = 1420.0;
        SPInk.Text(s, "OVERDRIVE", 380.0, 1880.0, 26, SPInk.Mute(), n"Medium", 0.0);
        this.m_odValue = SPInk.Text(s, "0", 380.0 + this.m_odW, 1862.0, 60, SPInk.Lit(), n"Semi-Bold", 1.0);
        SPInk.Rect(s, 380.0, 1940.0, this.m_odW, 32.0, SPInk.Acc(), 0.07);
        SPInk.Rect(s, 380.0, 1980.0, this.m_odW, 2.0, SPInk.Dim(), 1.0);
        this.m_odFill = SPInk.Rect(s, 380.0, 1940.0, 0.0, 32.0, SPInk.Acc(), 0.9);
        let n: Int32 = 0;
        while n <= 5 {
            let v = n == 0 ? 80.0 : SPDepth.Point(n);
            let x = 380.0 + v / 460.0 * this.m_odW;
            SPInk.Rect(s, x, 1928.0, 2.0, 56.0, n == 0 ? SPInk.Bile() : SPInk.Rot(), 1.0);
            SPInk.Text(s, n == 0 ? "80" : SPDepth.Roman(n), x, 1990.0, 22, SPInk.Mute(), n"Medium", 0.5);
            n += 1;
        }
        // Phase and Distortion: four degrees each
        this.BuildSegments(1882.0, "PHASE", false);
        this.BuildSegments(2851.0, "DISTORTION", true);
    }

    private func BuildSegments(x: Float, title: String, dark: Bool) -> Void {
        let s = this.m_stage;
        SPInk.Text(s, title, x, 1880.0, 26, SPInk.Mute(), n"Medium", 0.0);
        let value = SPInk.Text(s, "0", x + 889.0, 1862.0, 60, SPInk.Lit(), n"Semi-Bold", 1.0);
        let text = SPInk.Text(s, "", x, 1990.0, 22, SPInk.Mute(), n"Medium", 0.0);
        let w: Float = (889.0 - 30.0) / 4.0;
        let i: Int32 = 0;
        while i < 4 {
            SPInk.Rect(s, x + Cast<Float>(i) * (w + 10.0), 1940.0, w, 32.0, SPInk.Acc(), 0.07);
            let f = SPInk.Rect(s, x + Cast<Float>(i) * (w + 10.0), 1940.0, 0.0, 32.0, dark ? SPInk.Rot() : SPInk.Bile(), 0.9);
            if dark {
                ArrayPush(this.m_diSeg, f);
            } else {
                ArrayPush(this.m_phSeg, f);
            }
            i += 1;
        }
        if dark {
            this.m_diValue = value;
            this.m_diText = text;
        } else {
            this.m_phValue = value;
            this.m_phText = text;
        }
    }

    private func BuildDebug() -> Void {
        let s = this.m_stage;
        SPInk.Rect(s, 2880.0, 1432.0, 840.0, 2.0, SPInk.Bile(), 0.4);
        SPInk.Text(s, "DEBUG", 2880.0, 1446.0, 24, SPInk.Bile(), n"Semi-Bold", 0.0);
        let names: array<CName> = [n"dbg_reveal", n"dbg_unlock", n"dbg_insight", n"dbg_forget", n"dbg_od", n"dbg_phase", n"dbg_dist",
                                   n"dbg_deep", n"dbg_clear", n"dbg_probe", n"dbg_blink", n"dbg_feel"];
        let labels: array<String> = ["REVEAL ALL", "UNLOCK ALL", "+5 INSIGHT", "FORGET ALL", "OVERDRIVE +40", "PHASE +1",
                                     "DISTORTION +1", "DEEPEST +1", "CLEAR METERS", "RUN PROBE", "PROBE: BLINK", "TEST FEEL"];
        let i: Int32 = 0;
        while i < ArraySize(names) {
            let col = i % 3;
            let row = i / 3;
            let b = new inkCanvas();
            b.SetName(names[i]);
            b.SetAnchor(inkEAnchor.TopLeft);
            b.SetMargin(new inkMargin(2880.0 + Cast<Float>(col) * 284.0, 1490.0 + Cast<Float>(row) * 70.0, 0.0, 0.0));
            b.SetSize(new Vector2(268.0, 56.0));
            b.SetInteractive(true);
            b.Reparent(s);
            let f = new inkImage();
            f.SetAtlasResource(r"base\\gameplay\\gui\\common\\shapes\\atlas_shapes_sync.inkatlas");
            f.SetTexturePart(n"cell_fg");
            f.SetNineSliceScale(true);
            f.SetAnchor(inkEAnchor.Fill);
            f.SetTintColor(SPInk.Bile());
            f.SetOpacity(0.5);
            f.Reparent(b);
            let t = SPInk.Text(b, labels[i], 134.0, 12.0, 26, SPInk.Bile(), n"Medium", 0.5);
            ArrayPush(this.m_dbgText, t);
            b.RegisterToCallback(n"OnRelease", this, n"OnDebugRelease");
            i += 1;
        }
    }

    // ------------------------------------------------------------------ state
    private func System() -> ref<SPSystem> {
        return SPSystem.Get(this.m_player.GetGame());
    }

    private func Reflexes() -> Int32 {
        if !IsDefined(this.m_player) {
            return 0;
        }
        return RoundF(GameInstance.GetStatsSystem(this.m_player.GetGame())
            .GetStatValue(Cast<StatsObjectID>(this.m_player.GetEntityID()), gamedataStatType.Reflexes));
    }

    private func ModelName() -> String {
        return "NOT READ YET · PHASE 4 GIVES EACH SANDEVISTAN ITS JOB";
    }

    private func Lv(i: Int32) -> Int32 {
        let sys = this.System();
        return IsDefined(sys) ? sys.Level(i) : 0;
    }

    private func Visible(i: Int32) -> Bool {
        if SPSettings.Reveal() {
            return true;
        }
        let sys = this.System();
        return this.m_defs[i].tier < 4 || (IsDefined(sys) && sys.DeepestPoint() >= 3);
    }

    private func DarkOn(i: Int32) -> Bool {
        let sys = this.System();
        return NotEquals(this.m_defs[i].darkIcon, n"") && this.Lv(i) > 0 && IsDefined(sys) && sys.Distortion() >= 2.0;
    }

    // "" when one more level can be learnt now, else why not
    private func Why(i: Int32) -> String {
        let p = this.m_defs[i];
        let sys = this.System();
        if !IsDefined(sys) {
            return "NO SYSTEM";
        }
        if this.Lv(i) >= p.levels {
            return "LEARNT";
        }
        if SPSettings.Unlock() {
            return "";
        }
        if this.Reflexes() < SPTree.TierReflexes(p.tier) {
            return "NEEDS REFLEXES " + IntToString(SPTree.TierReflexes(p.tier));
        }
        if sys.DeepestPoint() < SPTree.TierPoint(p.tier) {
            return "NEEDS POINT " + SPDepth.Roman(SPTree.TierPoint(p.tier)) + " TOUCHED";
        }
        for n in p.needs {
            let k = this.Index(n);
            if k >= 0 && this.Lv(k) == 0 {
                return "NEEDS " + StrUpper(this.m_defs[k].name);
            }
        }
        if sys.Insight() < p.Cost() {
            return "NOT ENOUGH INSIGHT";
        }
        return "";
    }

    private func Learn(i: Int32) -> Void {
        let sys = this.System();
        if !IsDefined(sys) || !this.Visible(i) || NotEquals(this.Why(i), "") {
            this.PlaySound(n"Button", n"OnHover");
            return;
        }
        sys.SetLevel(i, this.Lv(i) + 1);
        if !SPSettings.Unlock() {
            sys.AddInsight(-this.m_defs[i].Cost());
        }
        GameObject.PlaySoundEvent(this.m_player, n"ui_menu_perk_buy");
        this.Ripple(i);
        this.Refresh();
    }

    private func Forget(i: Int32) -> Void {
        let sys = this.System();
        if !IsDefined(sys) || this.Lv(i) == 0 {
            return;
        }
        sys.SetLevel(i, this.Lv(i) - 1);
        if !SPSettings.Unlock() {
            sys.AddInsight(this.m_defs[i].Cost());
        }
        this.PlaySound(n"Button", n"OnRelease");
        this.Refresh();
    }

    // a ring that opens from the cell when a level is learnt
    private func Ripple(i: Int32) -> Void {
        let p = this.m_defs[i];
        let r = SPInk.Img(this.m_stage, SPInk.Perks(), n"milestone_cell_outer_fg", p.x, p.y, 224.0, 224.0, SPInk.Lit(), 0.9);
        let sc = new inkAnimScale();
        sc.SetStartScale(new Vector2(0.5, 0.5));
        sc.SetEndScale(new Vector2(2.2, 2.2));
        sc.SetDuration(0.6);
        sc.SetType(inkanimInterpolationType.Quadratic);
        sc.SetMode(inkanimInterpolationMode.EasyOut);
        let fade = new inkAnimTransparency();
        fade.SetStartTransparency(0.9);
        fade.SetEndTransparency(0.0);
        fade.SetDuration(0.6);
        let def = new inkAnimDef();
        def.AddInterpolator(sc);
        def.AddInterpolator(fade);
        r.PlayAnimation(def);
    }

    // ------------------------------------------------------------------ drawing the state
    private func Refresh() -> Void {
        let sys = this.System();
        let od: Float = IsDefined(sys) ? sys.Overdrive() : 0.0;
        let ph: Float = IsDefined(sys) ? sys.Phase() : 0.0;
        let di: Float = IsDefined(sys) ? sys.Distortion() : 0.0;
        let deep: Int32 = IsDefined(sys) ? sys.DeepestPoint() : 0;
        let refl = this.Reflexes();

        this.m_refl.SetText(IntToString(refl));
        this.m_deep.SetText(deep > 0 ? SPDepth.Roman(deep) : "-");
        this.m_insight.SetText(IntToString(IsDefined(sys) ? sys.Insight() : 0));
        this.m_vignette.SetOpacity(0.3 + MinF(ph, 4.0) * 0.12);
        this.m_vignette.SetTintColor(di >= 2.0 ? new HDRColor(0.36, 0.22, 0.42, 1.0) : new HDRColor(0.30, 0.42, 0.14, 1.0));

        let t: Int32 = 1;
        while t <= 4 {
            let open = SPSettings.Unlock() || (refl >= SPTree.TierReflexes(t) && deep >= SPTree.TierPoint(t));
            this.m_tierText[t - 1].SetText(SPTree.TierLabel(t) + " · " + SPTree.TierNeed(t) + (open ? "" : "  //  SEALED"));
            this.m_tierText[t - 1].SetTintColor(open ? SPInk.Acc() : SPInk.Dim());
            this.m_tierLine[t - 1].SetOpacity(open ? 0.22 : 0.08);
            t += 1;
        }

        let i: Int32 = 0;
        while i < ArraySize(this.m_defs) {
            this.DrawNode(i);
            i += 1;
        }
        i = 0;
        while i < ArraySize(this.m_wire) {
            let a = this.Lv(this.m_wireA[i]) > 0;
            let b = this.Lv(this.m_wireB[i]) > 0;
            this.m_wire[i].SetTintColor(a && b ? SPInk.Lit() : (a || b ? SPInk.Acc() : SPInk.Dim()));
            this.m_wire[i].SetOpacity(a && b ? 0.95 : (a || b ? 0.55 : 0.8));
            i += 1;
        }

        // gauge and meters
        let deepV = deep > 0 ? SPDepth.Point(Min(deep, 5)) : 0.0;
        this.m_arrow.SetMargin(new inkMargin(176.0, this.GaugeY(deepV), 0.0, 0.0));
        this.m_now.SetMargin(new inkMargin(200.0, this.GaugeY(od) - 3.0, 0.0, 0.0));
        this.m_odValue.SetText(IntToString(RoundF(od)));
        this.m_odFill.SetWidth(MinF(od, 460.0) / 460.0 * this.m_odW);
        this.m_odFill.SetTintColor(od >= 100.0 ? SPInk.Rot() : (od >= 80.0 ? SPInk.Bile() : SPInk.Acc()));
        this.DrawSegments(this.m_phSeg, ph);
        this.DrawSegments(this.m_diSeg, di);
        this.m_phValue.SetText(ph >= 1.0 ? SPDepth.Roman(FloorF(ph)) : "0");
        this.m_diValue.SetText(di >= 1.0 ? SPDepth.Roman(FloorF(di)) : "0");
        this.m_diValue.SetTintColor(di >= 1.0 ? SPInk.Rot() : SPInk.Lit());
        this.m_phText.SetText(this.PhaseText(ph));
        this.m_diText.SetText(di < 1.0 ? "CLEAN 0 / 10 DAYS" : (di >= 2.0 ? "DARK FORMS OPEN" : "DARK FORMS STIRRING") + " · CLEAN 0 / 10 DAYS");

        if ArraySize(this.m_dbgText) >= 2 {
            this.m_dbgText[0].SetTintColor(SPSettings.Reveal() ? new HDRColor(0.95, 0.96, 0.69, 1.0) : SPInk.Dim());
            this.m_dbgText[1].SetTintColor(SPSettings.Unlock() ? new HDRColor(0.95, 0.96, 0.69, 1.0) : SPInk.Dim());
        }
        this.Info(this.m_cur);
    }

    private func PhaseText(ph: Float) -> String {
        if ph < 1.0 {
            return "CLEAR";
        }
        if ph < 2.0 {
            return "TREMOR · COUGH";
        }
        if ph < 3.0 {
            return "GLITCHES · FAILED STARTS";
        }
        if ph < 4.0 {
            return "NOSEBLEED · HEARING LOSS";
        }
        return "BLACKOUTS";
    }

    private func DrawSegments(segs: array<wref<inkRectangle>>, v: Float) -> Void {
        let w: Float = (889.0 - 30.0) / 4.0;
        let i: Int32 = 0;
        while i < ArraySize(segs) {
            segs[i].SetWidth(MaxF(0.0, MinF(1.0, v - Cast<Float>(i))) * w);
            i += 1;
        }
    }

    private func DrawNode(i: Int32) -> Void {
        let p = this.m_defs[i];
        let lv = this.Lv(i);
        let vis = this.Visible(i);
        let why = this.Why(i);
        let avail = vis && lv < p.levels && Equals(why, "");
        let locked = vis && lv == 0 && !avail && NotEquals(why, "NOT ENOUGH INSIGHT");
        let dark = vis && this.DarkOn(i);
        let color = dark ? SPInk.Rot() : (lv > 0 ? SPInk.Lit() : (locked ? SPInk.Dim() : SPInk.Acc()));

        this.m_glow[i].SetVisible(vis && (avail || lv > 0 || dark));
        this.m_glow[i].SetTintColor(dark ? SPInk.Rot() : SPInk.Acc());
        this.m_ibg[i].SetOpacity(lv > 0 ? 0.16 : 0.0);
        this.m_ibg[i].SetTintColor(color);
        this.m_ofg[i].SetTintColor(color);
        this.m_ofg[i].SetOpacity(lv > 0 || avail ? 1.0 : 0.75);
        this.m_ifg[i].SetTintColor(color);
        this.m_icon[i].SetVisible(vis);
        this.m_icon[i].SetTexturePart(dark ? p.darkIcon : p.icon);
        this.m_icon[i].SetTintColor(color);
        this.m_icon[i].SetOpacity(lv > 0 ? 1.0 : (locked ? 0.28 : 0.85));
        this.m_lock[i].SetOpacity(locked ? 0.8 : 0.0);
        this.m_q[i].SetVisible(!vis);
        this.m_name[i].SetText(vis ? p.name : "UNREAD");
        this.m_name[i].SetTintColor(lv > 0 ? SPInk.Acc() : (vis ? SPInk.Mute() : SPInk.Dim()));

        let pips = this.m_pips[i];
        pips.RemoveAllChildren();
        if vis {
            let k: Int32 = 0;
            while k < p.levels {
                let r = new inkRectangle();
                r.SetSize(new Vector2(20.0, 10.0));
                r.SetTintColor(k < lv ? SPInk.Lit() : SPInk.Dim());
                r.Reparent(pips);
                k += 1;
            }
        }
    }

    private func Info(i: Int32) -> Void {
        if i < 0 || i >= ArraySize(this.m_defs) {
            return;
        }
        this.m_cur = i;
        let p = this.m_defs[i];
        let lv = this.Lv(i);
        this.m_infoPips.RemoveAllChildren();
        if !this.Visible(i) {
            this.m_infoBranch.SetText(SPTree.BranchName(p.branch));
            this.m_infoName.SetText("UNREAD");
            this.m_infoWhat.SetText("Something waits here. It opens to those who have been past the third point.");
            this.SetVals("-", "POINT III TOUCHED", "-", "SEALED", false);
            this.m_infoDarkHead.SetText("");
            this.m_infoDark.SetText("");
            return;
        }
        this.m_infoBranch.SetText(SPTree.BranchName(p.branch) + " · " + SPTree.TierLabel(p.tier));
        this.m_infoName.SetText(p.name);
        let k: Int32 = 0;
        while k < p.levels {
            let r = new inkRectangle();
            r.SetSize(new Vector2(52.0, 16.0));
            r.SetTintColor(k < lv ? SPInk.Lit() : SPInk.Dim());
            r.Reparent(this.m_infoPips);
            k += 1;
        }
        this.m_infoWhat.SetText(p.what);
        let needs = SPTree.TierNeed(p.tier);
        for n in p.needs {
            let j = this.Index(n);
            if j >= 0 {
                needs += " · " + StrUpper(this.m_defs[j].name);
            }
        }
        let why = this.Why(i);
        this.SetVals(StrUpper(p.price), needs, IntToString(p.Cost()) + " A LEVEL", Equals(why, "") ? "CAN BE LEARNT" : why,
            NotEquals(why, "") && NotEquals(why, "LEARNT"));
        if NotEquals(p.dark, "") {
            let sys = this.System();
            let open = IsDefined(sys) && sys.Distortion() >= 2.0;
            this.m_infoDarkHead.SetText(open ? "DARK FORM" : "DARK FORM · SEALED");
            this.m_infoDarkHead.SetTintColor(open ? SPInk.Rot() : SPInk.Dim());
            this.m_infoDark.SetText(open ? p.dark : "Distortion II opens it.");
        } else {
            this.m_infoDarkHead.SetText("");
            this.m_infoDark.SetText("");
        }
    }

    private func SetVals(a: String, b: String, c: String, d: String, bad: Bool) -> Void {
        if ArraySize(this.m_infoVal) < 4 {
            return;
        }
        this.m_infoVal[0].SetText(a);
        this.m_infoVal[1].SetText(b);
        this.m_infoVal[2].SetText(c);
        this.m_infoVal[3].SetText(d);
        this.m_infoVal[3].SetTintColor(bad ? SPInk.Bile() : SPInk.Acc());
    }

    // ------------------------------------------------------------------ input
    protected cb func OnNodeHoverOver(evt: ref<inkPointerEvent>) -> Bool {
        let i = this.Index(evt.GetCurrentTarget().GetName());
        if i >= 0 {
            this.m_hov[i].SetOpacity(0.9);
            this.Info(i);
            this.PlaySound(n"Button", n"OnHover");
        }
        return false;
    }

    protected cb func OnNodeHoverOut(evt: ref<inkPointerEvent>) -> Bool {
        let i = this.Index(evt.GetCurrentTarget().GetName());
        if i >= 0 {
            this.m_hov[i].SetOpacity(0.0);
        }
        return false;
    }

    protected cb func OnNodeRelease(evt: ref<inkPointerEvent>) -> Bool {
        let i = this.Index(evt.GetCurrentTarget().GetName());
        if i < 0 {
            return false;
        }
        if evt.IsAction(n"click") || evt.IsAction(n"buy_perk") {
            this.Learn(i);
            evt.Handle();
        } else if evt.IsAction(n"sell_perk") || evt.IsAction(n"right_click") || evt.IsAction(n"mouse_right") {
            this.Forget(i);
            evt.Handle();
        }
        return false;
    }

    protected cb func OnDebugRelease(evt: ref<inkPointerEvent>) -> Bool {
        if !evt.IsAction(n"click") {
            return false;
        }
        let sys = this.System();
        if !IsDefined(sys) {
            return false;
        }
        let name = evt.GetCurrentTarget().GetName();
        let od = sys.Overdrive();
        let ph = sys.Phase();
        let di = sys.Distortion();
        let deep = sys.DeepestPoint();
        switch name {
            case n"dbg_reveal":
                SPSettings.SetReveal(!SPSettings.Reveal());
                break;
            case n"dbg_unlock":
                SPSettings.SetUnlock(!SPSettings.Unlock());
                break;
            case n"dbg_insight":
                sys.AddInsight(5);
                break;
            case n"dbg_forget":
                let i: Int32 = 0;
                while i < ArraySize(this.m_defs) {
                    if !SPSettings.Unlock() {
                        sys.AddInsight(this.Lv(i) * this.m_defs[i].Cost());
                    }
                    sys.SetLevel(i, 0);
                    i += 1;
                }
                break;
            case n"dbg_od":
                od = od >= 460.0 ? 0.0 : od + 40.0;
                break;
            case n"dbg_phase":
                ph = ph >= 4.0 ? 0.0 : Cast<Float>(FloorF(ph) + 1);
                break;
            case n"dbg_dist":
                di = di >= 4.0 ? 0.0 : Cast<Float>(FloorF(di) + 1);
                break;
            case n"dbg_deep":
                deep = deep >= 5 ? 0 : deep + 1;
                break;
            case n"dbg_probe":
                SPProbe.Arm(this.m_player);
                this.m_dbgText[9].SetText("PROBE ARMED");
                break;
            case n"dbg_blink":
                SPProbe.ArmBlink(this.m_player);
                this.m_dbgText[10].SetText("BLINK ARMED");
                break;
            case n"dbg_feel":
                sys.Feel().ArmTest();
                this.m_dbgText[11].SetText("FEEL ARMED");
                break;
            case n"dbg_clear":
                od = 0.0;
                ph = 0.0;
                di = 0.0;
                deep = 0;
                break;
        }
        sys.DebugSetMeters(od, ph, di, Max(deep, SPDepth.PointAt(od)));
        this.PlaySound(n"Button", n"OnPress");
        this.Refresh();
        evt.Handle();
        return false;
    }

    // ------------------------------------------------------------------ show / hide (as Custom Perk Framework does)
    protected cb func OnShow() -> Void {
        let a = new inkAnimTransparency();
        a.SetStartTransparency(0.0);
        a.SetEndTransparency(1.0);
        a.SetDuration(0.12);
        let def = new inkAnimDef();
        def.AddInterpolator(a);
        this.m_transitionAnimProxy = this.GetContainerWidget().PlayAnimation(def);
        this.m_transitionAnimProxy.RegisterToCallback(inkanimEventType.OnFinish, this, n"OnShowFinish");
        let ui = GameInstance.GetUISystem(this.GetGame());
        ui.PushGameContext(UIGameContext.ModalPopup);
        ui.RequestNewVisualState(n"inkInGameMenuState");
        PopupStateUtils.SetBackgroundBlur(this.m_gameController, true);
        this.PlaySound(n"Button", n"OnPress");
    }

    protected cb func OnHide() -> Void {
        let a = new inkAnimTransparency();
        a.SetStartTransparency(1.0);
        a.SetEndTransparency(0.0);
        a.SetDuration(0.2);
        let def = new inkAnimDef();
        def.AddInterpolator(a);
        this.m_transitionAnimProxy = this.GetContainerWidget().PlayAnimation(def);
        this.m_transitionAnimProxy.RegisterToCallback(inkanimEventType.OnFinish, this, n"OnHideFinish");
        let ui = GameInstance.GetUISystem(this.GetGame());
        ui.PopGameContext(UIGameContext.ModalPopup);
        ui.RestorePreviousVisualState(n"inkInGameMenuState");
        PopupStateUtils.SetBackgroundBlur(this.m_gameController, false);
        this.PlaySound(n"Button", n"OnRelease");
    }
}
