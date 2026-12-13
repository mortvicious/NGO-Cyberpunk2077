// Enemy sight on the minimap, as it really is (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// The game's minimap cone is one picture per enemy, sized from a single cone. An enemy really sees through
// several shapes at once - the ones in its current sense preset: wedges (an angle and a range, e.g. the wide side
// vision the Enemy Vision mod tunes, or Much Better AI's forward wedge) and cones (the game's own forward vision).
// This draws those live shapes (SenseComponent.GetSenseShapes) as thin outlines on the enemy's minimap marker,
// turned the way the enemy faces and at the minimap's own scale, so the map shows how wide and how far each
// enemy sees from where V stands. Wedges: two edges and the far arc. Cones: two sides and the far end. A shape
// that reaches further than MaxRange is drawn open (edges only, to MaxRange) so it does not swamp the map.
//
// How: a wrap of MinimapStealthMappinController.Update, the script that runs for every enemy marker.
//   - place: the outlines are children of the marker itself;
//   - scale: nothing in the game's scripts tells how many map units a metre is, and the map zooms on its own,
//     so every marker reads it off its own place on the map each frame (LFVisionCones.Measure; or set by hand:
//     scaleFixed);
//   - direction: where the enemy looks, as the game's own sense cone has it (on the sheet north points right).
// Settings come from the CET mod CombatAwareness (cones.lua -> Configure): until it has called Configure this
// draws nothing. Diag() is what cones.lua writes to combat_awareness.log ("cones: ...") for calibrating.

public class LFVisionCones extends ScriptableSystem {
    private let m_mode: Int32;          // 0 off, 1 when the game shows its own cone, 2 for every hostile marker on the map
    private let m_hideGame: Bool;       // hide the game's own cone picture while ours is drawn
    private let m_maxRange: Float;      // metres drawn
    private let m_scaleFixed: Float;    // > 0: map pixels per metre, by hand
    private let m_scale: Float;         // measured
    private let m_samples: Int32;
    private let m_turn: Float;          // degrees added to every marker's direction
    private let m_flip: Bool;           // mirror the direction
    private let m_opacity: Float;
    private let m_tone: Int32;
    private let m_diag: String;
    private let m_diagAt: Float;
    private let m_refAt: Float;         // when the reference marker below was read (-1: none)
    private let m_refMap: Vector2;
    private let m_refWorld: Vector2;
    private let m_scaleAt: Float;       // when the scale was last measured

    public static func Get(game: GameInstance) -> ref<LFVisionCones> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"LFVisionCones") as LFVisionCones;
    }

    public func Configure(mode: Int32, hideGame: Bool, maxRange: Float, scaleFixed: Float, turn: Float, flip: Bool, opacity: Float, tone: Int32) -> Void {
        if this.m_mode == 0 && this.m_samples == 0 {
            this.m_refAt = -1.0;
        }
        this.m_mode = mode;
        this.m_hideGame = hideGame;
        this.m_maxRange = maxRange;
        this.m_scaleFixed = scaleFixed;
        this.m_turn = turn;
        this.m_flip = flip;
        this.m_opacity = opacity;
        this.m_tone = tone;
    }

    public func Mode() -> Int32 = this.m_mode;
    public func HideGame() -> Bool = this.m_hideGame;
    public func MaxRange() -> Float = this.m_maxRange;
    public func Turn() -> Float = this.m_turn;
    public func Flip() -> Bool = this.m_flip;
    public func Opacity() -> Float = this.m_opacity;
    public func Diag() -> String = this.m_diag;
    public func Measured() -> Float = this.m_scale;

    public func Scale() -> Float {
        if this.m_scaleFixed > 0.0 {
            return this.m_scaleFixed;
        }
        return this.m_scale;
    }

    public func ByHand() -> Bool = this.m_scaleFixed > 0.0;

    // a measured scale is only good for a moment: the map zooms on its own (in a fight, indoors)
    public func Fresh(now: Float) -> Bool {
        return this.m_scaleFixed > 0.0 || (this.m_scale > 0.0 && now - this.m_scaleAt <= 4.0 && now >= this.m_scaleAt);
    }

    public func Color() -> HDRColor {
        switch this.m_tone {
            case 1: return new HDRColor(1.20, 0.75, 0.20, 1.0);   // amber
            case 2: return new HDRColor(1.20, 0.25, 0.20, 1.0);   // red
            case 3: return new HDRColor(0.37, 0.96, 1.00, 1.0);   // the HUD's blue
            default: return new HDRColor(0.92, 0.88, 0.74, 1.0);  // bone
        }
    }

    // The map's scale, read off one marker (third run, 2026-11-30 - seven readings agree): the map places a
    // marker at  x = k * worldY,  y = k * worldX  - the enemy's place in the world, north pointing to the right of
    // the sheet, times k, the map's zoom at that moment (3.2 on foot outdoors, 2.4 zoomed out, 7 to 8 zoomed
    // in). So k is how far the marker is from the sheet's origin over how far the enemy is from the world's:
    //   world -2160.5, -2045.4 -> map -6508.3, -6874.7:  k = 9466.6 / 2975.1 = 3.18,  and 3.18 * -2045.4 = -6504
    // Each marker gives its own k every frame, so the shapes follow the zoom at once. Returns 0 when it cannot
    // tell (within 100 m of the world's origin, where the ratio is unsteady).
    public func Measure(mapX: Float, mapY: Float, worldX: Float, worldY: Float, now: Float) -> Float {
        let far: Float = worldX * worldX + worldY * worldY;
        if far < 10000.0 {
            return 0.0;
        }
        let k: Float = SqrtF((mapX * mapX + mapY * mapY) / far);
        if k < 0.3 || k > 40.0 {
            return 0.0;
        }
        this.m_scale = k;
        this.m_scaleAt = now;
        this.m_samples += 1;
        return k;
    }

    // at most one line every 2 s, from whichever marker asks first
    public func WantsDiag(now: Float) -> Bool {
        if now >= this.m_diagAt || now < this.m_diagAt - 10.0 {
            this.m_diagAt = now + 2.0;
            return true;
        }
        return false;
    }

    public func SetDiag(line: String) -> Void {
        this.m_diag = "scale " + FloatToString(this.Scale()) + " px/m (measured " + FloatToString(this.m_scale) + " from "
            + IntToString(this.m_samples) + " readings, by hand " + FloatToString(this.m_scaleFixed) + ") | " + line;
    }
}

@addField(MinimapStealthMappinController)
private let m_lfCones: wref<inkCanvas>;

@addField(MinimapStealthMappinController)
private let m_lfLines: array<wref<inkRectangle>>;

@addField(MinimapStealthMappinController)
private let m_lfUsed: Int32;

@addField(MinimapStealthMappinController)
private let m_lfNext: Float;

@addField(MinimapStealthMappinController)
private let m_lfSys: wref<LFVisionCones>;

@wrapMethod(MinimapStealthMappinController)
protected func Update() -> Void {
    wrappedMethod();
    this.LFDrawCones();
}

@addMethod(MinimapStealthMappinController)
private final func LFHideCones() -> Void {
    if IsDefined(this.m_lfCones) {
        this.m_lfCones.SetVisible(false);
    }
}

@addMethod(MinimapStealthMappinController)
private final func LFDrawCones() -> Void {
    if !IsDefined(this.m_stealthMappin) {
        return;
    }
    let obj: wref<GameObject> = this.m_stealthMappin.GetGameObject();
    if !IsDefined(obj) || !obj.IsAttached() {
        this.LFHideCones();
        return;
    }
    let game: GameInstance = obj.GetGame();
    if !IsDefined(this.m_lfSys) {
        this.m_lfSys = LFVisionCones.Get(game);
    }
    let sys: ref<LFVisionCones> = this.m_lfSys;
    if !IsDefined(sys) {
        return;
    }
    let mode: Int32 = sys.Mode();
    let show: Bool = mode > 0 && this.m_isAlive && this.m_wasVisible && !this.IsClamped();
    if show {
        if mode == 1 {
            show = this.m_shouldShowVisionCone;
        } else {
            show = this.m_isAggressive || this.m_isDevice;
        }
    }
    if !show {
        this.LFHideCones();
        return;
    }
    let player: ref<PlayerPuppet> = GetPlayer(game);
    let root: wref<inkCompoundWidget> = this.GetRootCompoundWidget();
    if !IsDefined(player) || !player.IsAttached() || !IsDefined(root) {
        return;
    }
    if sys.HideGame() {
        inkImageRef.SetVisible(this.visionConeWidget, false);
    }
    // the map's scale, read off this marker (see Measure)
    let here: Vector4 = obj.GetWorldPosition();
    let there: Vector4 = player.GetWorldPosition();
    let metres: Float = SqrtF((here.X - there.X) * (here.X - there.X) + (here.Y - there.Y) * (here.Y - there.Y));
    let moved: Vector2 = root.GetTranslation();
    let margin: inkMargin = root.GetMargin();
    let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
    let measured: Float = sys.Measure(moved.X, moved.Y, here.X, here.Y, now);
    // Which way the enemy faces, clockwise from north. The marker lies on the map's sheet, which has north at
    // its top and is turned as a whole with the camera - so no camera term here (first run: the game turns its
    // own cone by exactly this angle).
    // The game's own figure for it is used: the direction its sense cone points (where the enemy looks, which
    // is not always where its body faces). Second run: the game turns its cone picture by minus that angle.
    // On the sheet north points right, and the shapes are laid out with "ahead" pointing up: a quarter turn more.
    let gameCone: gamemappinsSenseCone = this.m_stealthMappin.GetSenseCone();
    let turn: Float = 90.0 - gameCone.angleDegrees;
    if sys.Flip() {
        turn = -turn;
    }
    // the marker itself may be scaled (the game sizes markers on its own): undo that for what hangs on it
    let own: Vector2 = root.GetScale();
    if sys.WantsDiag(now) {
        let cone: wref<inkWidget> = inkWidgetRef.Get(this.visionConeWidget);
        let facing: Vector4 = obj.GetWorldForward();
        let coneLine: String = "no cone widget";
        if IsDefined(cone) {
            let size: Vector2 = cone.GetSize();
            let coneScale: Vector2 = cone.GetScale();
            coneLine = "body faces " + FloatToString(Rad2Deg(AtanF(facing.X, facing.Y))) + " | game cone: turned " + FloatToString(cone.GetRotation())
                + ", scale " + FloatToString(coneScale.X) + " x " + FloatToString(coneScale.Y) + ", size " + FloatToString(size.X) + " x " + FloatToString(size.Y)
                + ", sense cone " + FloatToString(gameCone.length) + " m long, " + FloatToString(gameCone.width) + " m wide, " + FloatToString(gameCone.angleDegrees) + " deg";
        }
        sys.SetDiag("a marker " + FloatToString(metres) + " m from V at world " + FloatToString(here.X) + ", " + FloatToString(here.Y)
            + ": on the map at " + FloatToString(moved.X) + ", " + FloatToString(moved.Y)
            + ", margin " + FloatToString(margin.left) + ", " + FloatToString(margin.top) + ", marker turned " + FloatToString(root.GetRotation())
            + ", marker scale " + FloatToString(own.X) + ", our direction " + FloatToString(turn) + " | " + coneLine);
    }
    // this marker's own reading; by hand when set; the last reading of any marker when this one cannot tell
    let scale: Float = sys.Scale();
    if !sys.ByHand() && measured > 0.0 {
        scale = measured;
    } else if !sys.Fresh(now) {
        scale = 0.0;
    }
    if own.X > 0.01 {
        scale = scale / own.X;
    }
    if scale <= 0.0 {
        // no scale: better nothing than shapes of the wrong size
        this.LFHideCones();
        return;
    }
    if !IsDefined(this.m_lfCones) {
        let canvas: ref<inkCanvas> = new inkCanvas();
        canvas.SetName(n"lf_cones");
        canvas.SetAnchor(inkEAnchor.Centered);
        canvas.SetAnchorPoint(new Vector2(0.5, 0.5));
        canvas.SetSize(new Vector2(0.0, 0.0));
        canvas.Reparent(root, 0);
        this.m_lfCones = canvas;
        this.m_lfNext = 0.0;
    }
    this.m_lfCones.SetRotation(turn + sys.Turn());
    this.m_lfCones.SetVisible(true);
    // the shapes change rarely (a new alert state, a new zoom): lay them out twice a second
    if now >= this.m_lfNext || now < this.m_lfNext - 5.0 {
        this.m_lfNext = now + 0.5;
        this.LFLayoutCones(obj, scale, sys);
    }
}

@addMethod(MinimapStealthMappinController)
private final func LFLayoutCones(obj: wref<GameObject>, scale: Float, sys: ref<LFVisionCones>) -> Void {
    this.m_lfUsed = 0;
    let cap: Float = sys.MaxRange();
    let senses: ref<SenseComponent> = obj.GetSensesComponent();
    if IsDefined(senses) {
        let shapes: array<ref<ISenseShape>> = senses.GetSenseShapes();
        for shape in shapes {
            let wedge: ref<SenseAngleRange> = shape as SenseAngleRange;
            let cone: ref<SenseCone> = shape as SenseCone;
            if IsDefined(wedge) {
                this.LFWedge(wedge.position.X, wedge.position.Y, wedge.angle, wedge.range, cap, scale, sys);
            } else if IsDefined(cone) {
                this.LFCone(cone.position1.X, cone.position1.Y, cone.radius1, cone.position2.Y, cone.radius2, cap, scale, sys);
            }
        }
    }
    let i: Int32 = this.m_lfUsed;
    while i < ArraySize(this.m_lfLines) {
        if IsDefined(this.m_lfLines[i]) {
            this.m_lfLines[i].SetVisible(false);
        }
        i += 1;
    }
}

// A wedge: x / y = where it starts (metres right of / ahead of the enemy), angle in degrees, range in metres.
// On the marker "ahead" is up (-Y) and the group is turned as a whole.
@addMethod(MinimapStealthMappinController)
private final func LFWedge(x: Float, y: Float, angle: Float, range: Float, cap: Float, scale: Float, sys: ref<LFVisionCones>) -> Void {
    if angle <= 0.0 || range <= 0.0 {
        return;
    }
    let full: Float = MinF(angle, 360.0);
    let r: Float = MinF(range, cap) * scale;
    let cx: Float = x * scale;
    let cy: Float = -y * scale;
    let half: Float = Deg2Rad(full * 0.5);
    if full < 359.0 {
        this.LFLine(cx, cy, cx + SinF(half) * r, cy - CosF(half) * r, sys);
        this.LFLine(cx, cy, cx - SinF(half) * r, cy - CosF(half) * r, sys);
    }
    if range <= cap {
        let parts: Int32 = CeilF(full / 20.0);
        if parts < 2 {
            parts = 2;
        }
        let step: Float = Deg2Rad(full) / Cast<Float>(parts);
        let i: Int32 = 0;
        while i < parts {
            let a: Float = -half + step * Cast<Float>(i);
            let b: Float = a + step;
            this.LFLine(cx + SinF(a) * r, cy - CosF(a) * r, cx + SinF(b) * r, cy - CosF(b) * r, sys);
            i += 1;
        }
    }
}

// A cone along the enemy's forward axis: from y1 (radius r1) to y2 (radius r2), metres.
@addMethod(MinimapStealthMappinController)
private final func LFCone(x: Float, y1: Float, r1: Float, y2: Float, r2: Float, cap: Float, scale: Float, sys: ref<LFVisionCones>) -> Void {
    if y2 <= y1 || y1 >= cap {
        return;
    }
    let far: Float = y2;
    let wide: Float = r2;
    if y2 > cap {
        far = cap;
        wide = r1 + (r2 - r1) * (cap - y1) / (y2 - y1);
    }
    let cx: Float = x * scale;
    this.LFLine(cx - r1 * scale, -y1 * scale, cx - wide * scale, -far * scale, sys);
    this.LFLine(cx + r1 * scale, -y1 * scale, cx + wide * scale, -far * scale, sys);
    if y2 <= cap {
        this.LFLine(cx - wide * scale, -far * scale, cx + wide * scale, -far * scale, sys);
    }
}

@addMethod(MinimapStealthMappinController)
private final func LFLine(x1: Float, y1: Float, x2: Float, y2: Float, sys: ref<LFVisionCones>) -> Void {
    let index: Int32 = this.m_lfUsed;
    if index >= 96 || !IsDefined(this.m_lfCones) {
        return;
    }
    let line: wref<inkRectangle>;
    if index < ArraySize(this.m_lfLines) && IsDefined(this.m_lfLines[index]) {
        line = this.m_lfLines[index];
    } else {
        let made: ref<inkRectangle> = new inkRectangle();
        made.SetName(n"lf_cone_line");
        made.SetAnchor(inkEAnchor.Centered);
        made.SetAnchorPoint(new Vector2(0.5, 0.5));
        made.Reparent(this.m_lfCones);
        if index < ArraySize(this.m_lfLines) {
            this.m_lfLines[index] = made;
        } else {
            ArrayPush(this.m_lfLines, made);
        }
        line = made;
    }
    let dx: Float = x2 - x1;
    let dy: Float = y2 - y1;
    line.SetSize(new Vector2(SqrtF(dx * dx + dy * dy), 2.0));
    line.SetTranslation(new Vector2((x1 + x2) * 0.5, (y1 + y2) * 0.5));
    line.SetRotation(Rad2Deg(AtanF(dy, dx)));
    line.SetTintColor(sys.Color());
    line.SetOpacity(sys.Opacity());
    line.SetVisible(true);
    this.m_lfUsed += 1;
}
