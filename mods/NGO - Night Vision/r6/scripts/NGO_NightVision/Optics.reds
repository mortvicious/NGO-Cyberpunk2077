// NGO - Night Vision: what each mode senses, as numbers and strings for the overlay (2026-12-13).
// Scan() runs 4 times a second while a mode is on and keeps weak references; Lines() projects them to the screen
// every time Lua asks (Targets()). The mode's row (Modes.reds) decides what is looked for.
module NGONightVision

@addField(ScriptedPuppet) public let m_ngonvShotAt: Float;   // engine time of its last shot (0 never) - the hot gun

public class NGONVTarget {
    public let obj: wref<GameObject>;
    public let eid: EntityID;
    public let id: String;
    public let kind: String;
    public let dist: Float;
    public let heat: Float;
    public let flags: String;
    public let name: String;
    public let extra: String;      // the info field: key=value;key=value
    public let link: String;       // the id it hangs on (net view), "V" for a trace into V
    public let prio: Float;
    public let threat: Float;
    public let seen: Bool;
    public let up: Float;            // height above its origin the mark sits at
    public let hlType: Int32;      // set to -1 when made   // the outline applied (EFocusForcedHighlightType), -1 none
    public let hl: ref<FocusForcedHighlightData>;
    public let keep: Bool;
}

public class NGONVOptics {
    public let targets: array<ref<NGONVTarget>>;
    public let links: array<String>;     // idA|idB|kind (projected in Links())
    public let windows: Int32;
    private let m_projLogged: Bool;

    // ------------------------------------------------------------------------------------------------ ids
    public static func Id(eid: EntityID) -> String {
        return EntityID.ToDebugStringDecimal(eid);
    }

    public static func Clean(s: String) -> String {
        let out: String = StrReplaceAll(s, "|", "/");
        out = StrReplaceAll(out, "\n", " ");
        return StrReplaceAll(out, ";", ",");
    }

    private func Find(eid: EntityID) -> ref<NGONVTarget> {
        for t in this.targets {
            if Equals(t.eid, eid) {
                return t;
            }
        }
        return null;
    }

    // ------------------------------------------------------------------------------------------------ the scan
    private static func Query(player: ref<PlayerPuppet>, filter: TargetSearchFilter, range: Float, visibleOnly: Bool) -> array<ref<GameObject>> {
        let out: array<ref<GameObject>>;
        let query: TargetSearchQuery;
        query.testedSet = visibleOnly ? TargetingSet.Visible : TargetingSet.Complete;
        query.searchFilter = filter;
        query.maxDistance = range;
        query.filterObjectByDistance = true;
        query.includeSecondaryTargets = false;
        query.ignoreInstigator = true;
        let parts: array<TS_TargetPartInfo>;
        GameInstance.GetTargetingSystem(player.GetGame()).GetTargetParts(player, query, parts);
        let seen: array<EntityID>;
        let i: Int32 = 0;
        while i < ArraySize(parts) {
            let comp: ref<TargetingComponent> = TS_TargetPartInfo.GetComponent(parts[i]);
            i += 1;
            if IsDefined(comp) {
                let obj: ref<GameObject> = comp.GetEntity() as GameObject;
                if IsDefined(obj) && obj.IsAttached() && !ArrayContains(seen, obj.GetEntityID()) {
                    ArrayPush(seen, obj.GetEntityID());
                    ArrayPush(out, obj);
                }
            }
        }
        return out;
    }

    private static func Ids(objs: script_ref<array<ref<GameObject>>>) -> array<EntityID> {
        let out: array<EntityID>;
        for o in Deref(objs) {
            ArrayPush(out, o.GetEntityID());
        }
        return out;
    }

    public func Scan(player: ref<PlayerPuppet>, mode: ref<NGONVMode>, s: ref<NGONVSettings>, now: Float) -> Void {
        if !IsDefined(player) || !player.IsAttached() || !IsDefined(mode) {
            this.Clear(player);
            return;
        }
        for t in this.targets {
            t.keep = false;
        }
        ArrayClear(this.links);
        let limit: Int32 = Clamp(s.ngoNVThMax, 4, 60);
        let range: Float = MaxF(mode.range, 5.0);
        let count: Int32 = 0;
        if mode.people || mode.machines {
            let all: array<ref<GameObject>> = NGONVOptics.Query(player, TSF_NPC(), range, false);
            let visObjs: array<ref<GameObject>> = NGONVOptics.Query(player, TSF_NPC(), range, true);
            let vis: array<EntityID> = NGONVOptics.Ids(visObjs);
            for o in all {
                if count >= limit {
                    break;
                }
                let npc: ref<ScriptedPuppet> = o as ScriptedPuppet;
                if !(!IsDefined(npc) || npc.IsDead() || ScriptedPuppet.IsDefeated(npc)) {
                    let machine: Bool = NGONVOptics.IsMachine(npc);
                    if !((machine && !mode.machines) || (!machine && !mode.people)) {
                        let seen: Bool = ArrayContains(vis, npc.GetEntityID());
                        if this.Person(player, npc, mode, s, now, seen) {
                            count += 1;
                        }
                    }
                }
            }
        }
        if mode.devices || mode.net {
            let devs: array<ref<GameObject>> = NGONVOptics.Query(player, TSF_Any(TSFMV.Obj_Sensor | TSFMV.Obj_Device), range, false);
            let visDevs: array<ref<GameObject>> = NGONVOptics.Query(player, TSF_Any(TSFMV.Obj_Sensor | TSFMV.Obj_Device), range, true);
            let vis: array<EntityID> = NGONVOptics.Ids(visDevs);
            for o in devs {
                if count >= limit {
                    break;
                }
                let dev: ref<Device> = o as Device;
                if IsDefined(dev) && this.Machine(player, dev, mode, s, ArrayContains(vis, dev.GetEntityID())) {
                    count += 1;
                }
            }
        }
        // gone from the scan: outline off, out of the list
        let i: Int32 = ArraySize(this.targets) - 1;
        while i >= 0 {
            let t: ref<NGONVTarget> = this.targets[i];
            if !t.keep {
                NGONVOptics.Outline(t, -1);
                ArrayErase(this.targets, i);
            }
            i -= 1;
        }
        if mode.deep {
            this.Windows(player, s);
        }
    }

    public static func IsMachine(npc: ref<ScriptedPuppet>) -> Bool {
        let t: gamedataNPCType = npc.GetNPCType();
        return Equals(t, gamedataNPCType.Drone) || Equals(t, gamedataNPCType.Mech) || Equals(t, gamedataNPCType.Spiderbot);
    }

    // ------------------------------------------------------------------------------------------------ people / bots
    private func Person(player: ref<PlayerPuppet>, npc: ref<ScriptedPuppet>, mode: ref<NGONVMode>, s: ref<NGONVSettings>, now: Float, seen: Bool) -> Bool {
        let game: GameInstance = player.GetGame();
        let eid: EntityID = npc.GetEntityID();
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let sid: StatsObjectID = Cast<StatsObjectID>(eid);
        let hostile: Bool = Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile);
        let machine: Bool = NGONVOptics.IsMachine(npc);
        let senses: ref<SenseComponent> = npc.GetSensesComponent();
        let line: Bool = hostile && IsDefined(senses) && senses.IsAgentVisible(player);
        let aware: Bool = hostile && (NPCPuppet.IsInCombat(npc) || (IsDefined(senses) && senses.GetDetection(player.GetEntityID()) >= 50.0));
        // not seen and the mode needs sight: only hostiles with a line on V stay (the overlay's edge warning)
        if !seen && !mode.walls && !line {
            return false;
        }
        let t: ref<NGONVTarget> = this.Find(eid);
        if !IsDefined(t) {
            t = new NGONVTarget();
            t.eid = eid;
            t.id = NGONVOptics.Id(eid);
            t.obj = npc;
            t.hlType = -1;
            ArrayPush(this.targets, t);
        }
        t.keep = true;
        t.seen = seen;
        t.dist = Vector4.Distance(player.GetWorldPosition(), npc.GetWorldPosition());
        t.name = NGONVOptics.Clean(npc.GetDisplayName());
        if machine {
            t.kind = "D";
            t.up = 0.6;
        } else {
            t.kind = hostile ? "H" : ((npc.IsCivilian() || npc.IsCrowd()) ? "C" : "N");
            t.up = 1.75;
        }
        let sandy: Bool = stats.GetStatValue(sid, gamedataStatType.HasSandevistan) > 0.0;
        let kers: Bool = stats.GetStatValue(sid, gamedataStatType.HasKerenzikov) > 0.0;
        let camo: Bool = StatusEffectSystem.ObjectHasStatusEffectOfType(npc, gamedataStatusEffectType.Cloaked);
        let dilated: Bool = npc.HasIndividualTimeDilation();
        let gunHot: Bool = npc.m_ngonvShotAt > 0.0 && now - npc.m_ngonvShotAt < s.ngoNVGunHot;
        let burning: Bool = StatusEffectSystem.ObjectHasStatusEffectOfType(npc, gamedataStatusEffectType.Burning);
        let bleeding: Bool = StatusEffectSystem.ObjectHasStatusEffectOfType(npc, gamedataStatusEffectType.Bleeding);
        let netrunner: Bool = npc.IsNetrunnerPuppet();
        let hacking: Bool = hostile && npc.IsHackingPlayer();
        let f: String = "";
        if sandy { f += "S"; }
        if kers { f += "K"; }
        if camo { f += "O"; }
        if gunHot { f += "W"; }
        if aware { f += "A"; }
        if line { f += "L"; }
        if npc.IsBoss() { f += "B"; }
        if bleeding { f += "M"; }
        if netrunner { f += "X"; }
        if !seen { f += "I"; }
        if hacking { f += "T"; }
        if dilated || camo { f += "U"; }
        t.flags = f;
        // heat: body by kind, combat, cyberware, a running Sandevistan, a hot gun (fading), fire
        let heat: Float = machine ? 0.55 : (Equals(npc.GetNPCType(), gamedataNPCType.Android) ? 0.30 : 0.40);
        if NPCPuppet.IsInCombat(npc) { heat += 0.10; }
        if sandy { heat += dilated ? 0.35 : 0.20; }
        if kers { heat += 0.15; }
        if gunHot { heat += 0.30 * (1.0 - (now - npc.m_ngonvShotAt) / MaxF(s.ngoNVGunHot, 0.5)); }
        if burning { heat += 0.35; }
        t.heat = ClampF(heat, 0.0, 1.0);
        let extra: String = "";
        if mode.chrome {
            extra = NGONVChrome.Read(npc, stats);
        }
        t.link = "";
        if mode.net {
            let info: String = "dev=" + (machine ? "DRN" : (netrunner ? "RUN" : "NPC"));
            if hacking {
                // the upload bar of the hack it pushes into V (its QuickHackUpload pool, 0-1) - unproven as the right pool
                let up: Float = GameInstance.GetStatPoolsSystem(game).GetStatPoolValue(sid, gamedataStatPoolType.QuickHackUpload, true) / 100.0;
                info += ";trace=" + FloatToStringPrec(ClampF(up, 0.0, 1.0), 2);
                t.link = "V";
                if s.ngoNVNetLinks {
                    ArrayPush(this.links, t.id + "|V|T");
                }
            }
            extra = StrLen(extra) > 0 ? extra + ";" + info : info;
        }
        // deep scan priority: how dangerous x how close, the looked-at bonus comes in Windows()
        let threat: Float = hostile ? NGONVOptics.Rank(npc) : 0.05;
        if aware { threat *= 1.3; }
        if line { threat *= 1.5; }
        t.threat = threat;
        t.prio = threat + 0.6 * (1.0 - ClampF(t.dist / MaxF(mode.range, 1.0), 0.0, 1.0));
        t.extra = extra;
        // outlines
        let want: Int32 = -1;
        if seen || mode.walls {
            want = NGONVOptics.OutlineFor(mode.outline, s, t, hostile, netrunner, hacking, StrLen(extra) > 0, dilated || camo);
        }
        NGONVOptics.Outline(t, want);
        return true;
    }

    public static func Rank(npc: ref<ScriptedPuppet>) -> Float {
        if npc.IsBoss() {
            return 1.0;
        }
        switch npc.GetNPCRarity() {
            case gamedataNPCRarity.MaxTac: return 1.0;
            case gamedataNPCRarity.Elite: return 0.8;
            case gamedataNPCRarity.Officer: return 0.65;
            case gamedataNPCRarity.Rare: return 0.55;
            case gamedataNPCRarity.Normal: return 0.4;
            case gamedataNPCRarity.Weak: return 0.25;
            case gamedataNPCRarity.Trash: return 0.2;
        }
        return 0.4;
    }

    // ------------------------------------------------------------------------------------------------ devices
    private func Machine(player: ref<PlayerPuppet>, dev: ref<Device>, mode: ref<NGONVMode>, s: ref<NGONVSettings>, seen: Bool) -> Bool {
        let kind: String = "E";
        let label: String = "DEV";
        let up: Float = 0.3;
        if IsDefined(dev as SurveillanceCamera) {
            kind = "K";
            label = "CAM";
        } else if IsDefined(dev as SecurityTurret) {
            kind = "T";
            label = "TUR";
            up = 0.8;
        } else if IsDefined(dev as AccessPoint) {
            kind = "P";
            label = "AP";
        }
        let ps: ref<ScriptableDeviceComponentPS> = dev.GetDevicePS();
        if !IsDefined(ps) {
            return false;
        }
        let aps: array<ref<AccessPointControllerPS>> = ps.GetAccessPoints();
        // other devices only when they hang on a network (doors, vending machines and the like are left out)
        if Equals(kind, "E") && ArraySize(aps) == 0 {
            return false;
        }
        if !seen && !mode.walls {
            return false;
        }
        let eid: EntityID = dev.GetEntityID();
        let t: ref<NGONVTarget> = this.Find(eid);
        if !IsDefined(t) {
            t = new NGONVTarget();
            t.eid = eid;
            t.id = NGONVOptics.Id(eid);
            t.obj = dev;
            t.hlType = -1;
            ArrayPush(this.targets, t);
        }
        t.keep = true;
        t.seen = seen;
        t.kind = kind;
        t.up = up;
        t.dist = Vector4.Distance(player.GetWorldPosition(), dev.GetWorldPosition());
        t.name = NGONVOptics.Clean(dev.GetDisplayName());
        let hostile: Bool = Equals(GameObject.GetAttitudeTowards(dev, player), EAIAttitude.AIA_Hostile);
        let on: Bool = ps.IsON();
        let f: String = "";
        if hostile { f += "A"; }
        if !seen { f += "I"; }
        t.flags = f;
        t.heat = on ? 0.35 : 0.1;
        let extra: String = "dev=" + label + ";on=" + (on ? "1" : "0");
        t.link = "";
        if ArraySize(aps) > 0 {
            extra += ";net=" + NGONVOptics.Clean(aps[0].GetNetworkName());
            let first: EntityID = PersistentID.ExtractEntityID(aps[0].GetID());
            if EntityID.IsDefined(first) && !Equals(first, eid) {
                t.link = NGONVOptics.Id(first);
            }
        }
        t.extra = extra;
        t.threat = hostile && (Equals(kind, "T") || Equals(kind, "K")) ? 0.5 : 0.05;
        t.prio = t.threat + 0.4 * (1.0 - ClampF(t.dist / MaxF(mode.range, 1.0), 0.0, 1.0));
        if mode.net && s.ngoNVNetLinks {
            for ap in aps {
                let apId: EntityID = PersistentID.ExtractEntityID(ap.GetID());
                if EntityID.IsDefined(apId) && !Equals(apId, eid) {
                    ArrayPush(this.links, t.id + "|" + NGONVOptics.Id(apId) + "|N");
                }
            }
        }
        let want: Int32 = -1;
        if mode.outline == 4 && !Equals(kind, "E") {
            want = EnumInt(EFocusForcedHighlightType.HACKABLE);
        }
        NGONVOptics.Outline(t, want);
        return true;
    }

    // ------------------------------------------------------------------------------------------------ outlines
    public static func OutlineFor(style: Int32, s: ref<NGONVSettings>, t: ref<NGONVTarget>, hostile: Bool, netrunner: Bool, hacking: Bool, chromed: Bool, running: Bool) -> Int32 {
        switch style {
            case 1:
                if Equals(s.ngoNVThColours, NGONVHeatColours.AllWhite) {
                    return EnumInt(EFocusForcedHighlightType.DISTRACTION);
                }
                if Equals(s.ngoNVThColours, NGONVHeatColours.ByStance) {
                    return hostile ? EnumInt(EFocusForcedHighlightType.HOSTILE) : EnumInt(EFocusForcedHighlightType.DISTRACTION);
                }
                if t.heat >= s.ngoNVHeatBurn {
                    return EnumInt(EFocusForcedHighlightType.HOSTILE);
                }
                if t.heat >= s.ngoNVHeatHot {
                    return EnumInt(EFocusForcedHighlightType.QUEST);
                }
                return EnumInt(EFocusForcedHighlightType.DISTRACTION);
            case 2:
                return hostile ? EnumInt(EFocusForcedHighlightType.HOSTILE) : -1;
            case 3:
                if !chromed {
                    return -1;
                }
                return running ? EnumInt(EFocusForcedHighlightType.HOSTILE) : EnumInt(EFocusForcedHighlightType.QUEST);
            case 4:
                if hacking {
                    return EnumInt(EFocusForcedHighlightType.HOSTILE);
                }
                return netrunner ? EnumInt(EFocusForcedHighlightType.ENEMY_NETRUNNER) : -1;
        }
        return -1;
    }

    private static func OutlineType(h: Int32) -> EFocusOutlineType {
        switch h {
            case 9: return EFocusOutlineType.HOSTILE;
            case 2: return EFocusOutlineType.QUEST;
            case 3: return EFocusOutlineType.DISTRACTION;
            case 12: return EFocusOutlineType.HACKABLE;
            case 13: return EFocusOutlineType.ENEMY_NETRUNNER;
            case 11: return EFocusOutlineType.NEUTRAL;
        }
        return EFocusOutlineType.DISTRACTION;
    }

    // the game's own forced highlight; -1 takes ours off
    public static func Outline(t: ref<NGONVTarget>, want: Int32) -> Void {
        if t.hlType == want {
            return;
        }
        let obj: ref<GameObject> = t.obj;
        if !IsDefined(obj) || !obj.IsAttached() {
            t.hlType = -1;
            t.hl = null;
            return;
        }
        if IsDefined(t.hl) {
            let off: ref<ForceVisionApperanceEvent> = new ForceVisionApperanceEvent();
            off.forcedHighlight = t.hl;
            off.apply = false;
            obj.QueueEvent(off);
            t.hl = null;
        }
        t.hlType = want;
        if want < 0 {
            return;
        }
        let d: ref<FocusForcedHighlightData> = new FocusForcedHighlightData();
        d.sourceID = obj.GetEntityID();
        d.sourceName = n"NGONightVision";
        d.highlightType = IntEnum<EFocusForcedHighlightType>(want);
        d.outlineType = NGONVOptics.OutlineType(want);
        d.priority = EPriority.High;
        d.inTransitionTime = 0.25;
        d.outTransitionTime = 0.25;
        d.isRevealed = true;
        d.isSavable = false;
        let on: ref<ForceVisionApperanceEvent> = new ForceVisionApperanceEvent();
        on.forcedHighlight = d;
        on.apply = true;
        obj.QueueEvent(on);
        t.hl = d;
    }

    public func Clear(player: ref<PlayerPuppet>) -> Void {
        for t in this.targets {
            NGONVOptics.Outline(t, -1);
        }
        ArrayClear(this.targets);
        ArrayClear(this.links);
    }

    // ------------------------------------------------------------------------------------------------ deep scan
    // the few targets that get a data window: nearest, looked at, most dangerous, then by priority
    private func Windows(player: ref<PlayerPuppet>, s: ref<NGONVSettings>) -> Void {
        let n: Int32 = Clamp(s.ngoNVDeepWindows, 1, 6);
        let chosen: array<String>;
        let roles: array<String>;
        let look: ref<GameObject> = GameInstance.GetTargetingSystem(player.GetGame()).GetLookAtObject(player, false, false);
        let near: ref<NGONVTarget>;
        let danger: ref<NGONVTarget>;
        let looked: ref<NGONVTarget>;
        for t in this.targets {
            if !(Equals(t.kind, "C")) {
                if !IsDefined(near) || t.dist < near.dist {
                    near = t;
                }
                if !IsDefined(danger) || t.threat > danger.threat {
                    danger = t;
                }
                if IsDefined(look) && Equals(look.GetEntityID(), t.eid) {
                    looked = t;
                }
            }
        }
        if IsDefined(looked) {
            ArrayPush(chosen, looked.id);
            ArrayPush(roles, "look");
        }
        if IsDefined(danger) && !ArrayContains(chosen, danger.id) && ArraySize(chosen) < n {
            ArrayPush(chosen, danger.id);
            ArrayPush(roles, "threat");
        }
        if IsDefined(near) && !ArrayContains(chosen, near.id) && ArraySize(chosen) < n {
            ArrayPush(chosen, near.id);
            ArrayPush(roles, "near");
        }
        while ArraySize(chosen) < n {
            let best: ref<NGONVTarget>;
            for t in this.targets {
                if !ArrayContains(chosen, t.id) && (!IsDefined(best) || t.prio > best.prio) {
                    best = t;
                }
            }
            if !IsDefined(best) {
                break;
            }
            ArrayPush(chosen, best.id);
            ArrayPush(roles, "prio");
        }
        for t in this.targets {
            let k: Int32 = ArrayFindFirst(chosen, t.id);
            let add: String = "p=" + FloatToStringPrec(t.prio, 2) + (k >= 0 ? ";win=" + roles[k] : "");
            t.extra = StrLen(t.extra) > 0 ? t.extra + ";" + add : add;
        }
        this.windows = ArraySize(chosen);
    }

    // ------------------------------------------------------------------------------------------------ projection
    public static func Bearing(cam: ref<CameraSystem>, from: Vector4, p: Vector4) -> Float {
        let fwd: Vector4 = cam.GetActiveCameraForward();
        let right: Vector4 = cam.GetActiveCameraRight();
        let d: Vector4 = p - from;
        let x: Float = Vector4.Dot(d, right);
        let y: Float = Vector4.Dot(d, fwd);
        let len: Float = SqrtF(x * x + y * y);
        if len < 0.01 {
            return 0.0;
        }
        let a: Float = Rad2Deg(AcosF(ClampF(y / len, -1.0, 1.0)));
        return x < 0.0 ? 360.0 - a : a;
    }

    // screen position 0-1 (x right, y down), or (-1, -1) off screen / behind
    public func Project(cam: ref<CameraSystem>, from: Vector4, p: Vector4, own: Bool) -> Vector4 {
        let fwd: Vector4 = cam.GetActiveCameraForward();
        let d: Vector4 = p - from;
        let z: Float = Vector4.Dot(d, fwd);
        if z < 0.1 {
            return new Vector4(-1.0, -1.0, 0.0, 0.0);
        }
        let mine: Vector4 = NGONVOptics.OwnMath(cam, d, z);
        let game: Vector4 = cam.ProjectPoint(p);
        if (AbsF(game.X) > 50.0 || AbsF(game.Y) > 50.0) && AbsF(game.W) > 0.0001 {
            game = new Vector4(game.X / game.W, game.Y / game.W, game.Z, 1.0);
        }
        let ndc: Vector4 = own ? mine : game;
        if !this.m_projLogged && AbsF(mine.X) < 0.8 && AbsF(mine.Y) < 0.8 {
            this.m_projLogged = true;
            ModLog(n"NGONightVision", "projection check: game camera (" + FloatToStringPrec(game.X, 3) + ", " + FloatToStringPrec(game.Y, 3)
                + ") own maths (" + FloatToStringPrec(mine.X, 3) + ", " + FloatToStringPrec(mine.Y, 3) + "), fov " + FloatToStringPrec(cam.GetActiveCameraFOV(), 1)
                + ", aspect " + FloatToStringPrec(cam.GetAspectRatio(), 3));
        }
        let sx: Float = (ndc.X + 1.0) * 0.5;
        let sy: Float = (1.0 - ndc.Y) * 0.5;
        if sx < 0.0 || sx > 1.0 || sy < 0.0 || sy > 1.0 {
            return new Vector4(-1.0, -1.0, 0.0, 0.0);
        }
        return new Vector4(sx, sy, 0.0, 0.0);
    }

    // the camera's angle of view taken as vertical
    public static func OwnMath(cam: ref<CameraSystem>, d: Vector4, z: Float) -> Vector4 {
        let fov: Float = ClampF(cam.GetActiveCameraFOV(), 20.0, 150.0);
        let aspect: Float = MaxF(cam.GetAspectRatio(), 0.5);
        let t: Float = TanF(Deg2Rad(fov * 0.5));
        let x: Float = Vector4.Dot(d, cam.GetActiveCameraRight()) / (z * t * aspect);
        let y: Float = Vector4.Dot(d, cam.GetActiveCameraUp()) / (z * t);
        return new Vector4(x, y, 0.0, 0.0);
    }

    public static func CamPos(cam: ref<CameraSystem>, player: ref<PlayerPuppet>) -> Vector4 {
        let tr: Transform;
        if cam.GetActiveCameraWorldTransform(tr) {
            return Transform.GetPosition(tr);
        }
        return player.GetWorldPosition() + new Vector4(0.0, 0.0, 1.7, 0.0);
    }

    // one line per target: id|kind|x|y|dist|heat|flags|name|bearing|link|info
    public func Lines(player: ref<PlayerPuppet>, s: ref<NGONVSettings>) -> String {
        if !IsDefined(player) || ArraySize(this.targets) == 0 {
            return "";
        }
        let cam: ref<CameraSystem> = GameInstance.GetCameraSystem(player.GetGame());
        if !IsDefined(cam) {
            return "";
        }
        let from: Vector4 = NGONVOptics.CamPos(cam, player);
        let own: Bool = Equals(s.ngoNVProjection, NGONVProjection.OwnMath);
        let out: String = "";
        for t in this.targets {
            let obj: ref<GameObject> = t.obj;
            if !(!IsDefined(obj) || !obj.IsAttached()) {
                let p: Vector4 = obj.GetWorldPosition() + new Vector4(0.0, 0.0, t.up, 0.0);
                let sp: Vector4 = this.Project(cam, from, p, own);
                let line: String = t.id + "|" + t.kind + "|" + FloatToStringPrec(sp.X, 4) + "|" + FloatToStringPrec(sp.Y, 4)
                    + "|" + FloatToStringPrec(t.dist, 1) + "|" + FloatToStringPrec(t.heat, 2) + "|" + t.flags + "|" + t.name
                    + "|" + FloatToStringPrec(NGONVOptics.Bearing(cam, from, p), 1) + "|" + t.link + "|" + t.extra;
                out = StrLen(out) > 0 ? out + "\n" + line : line;
            }
        }
        return out;
    }

    // idA|idB|kind|ax|ay|bx|by (screen 0-1, -1 off screen); idB "V" = V herself (her chest, usually below the screen)
    public func LinkLines(player: ref<PlayerPuppet>, s: ref<NGONVSettings>) -> String {
        if !IsDefined(player) || ArraySize(this.links) == 0 {
            return "";
        }
        let game: GameInstance = player.GetGame();
        let cam: ref<CameraSystem> = GameInstance.GetCameraSystem(game);
        if !IsDefined(cam) {
            return "";
        }
        let from: Vector4 = NGONVOptics.CamPos(cam, player);
        let own: Bool = Equals(s.ngoNVProjection, NGONVProjection.OwnMath);
        let out: String = "";
        for l in this.links {
            let parts: array<String> = StrSplit(l, "|");
            if !(ArraySize(parts) < 3) {
                let a: Vector4 = this.PointOf(game, player, parts[0]);
                let b: Vector4 = this.PointOf(game, player, parts[1]);
                if !(a.W < 0.5 || b.W < 0.5) {
                    let pa: Vector4 = this.Project(cam, from, a, own);
                    let pb: Vector4 = this.Project(cam, from, b, own);
                    let line: String = l + "|" + FloatToStringPrec(pa.X, 4) + "|" + FloatToStringPrec(pa.Y, 4) + "|" + FloatToStringPrec(pb.X, 4) + "|" + FloatToStringPrec(pb.Y, 4);
                    out = StrLen(out) > 0 ? out + "\n" + line : line;
                }
            }
        }
        return out;
    }

    // a world point for an id (W = 1 when found)
    private func PointOf(game: GameInstance, player: ref<PlayerPuppet>, id: String) -> Vector4 {
        if Equals(id, "V") {
            let v: Vector4 = player.GetWorldPosition() + new Vector4(0.0, 0.0, 1.2, 0.0);
            v.W = 1.0;
            return v;
        }
        for t in this.targets {
            if Equals(t.id, id) {
                let o: ref<GameObject> = t.obj;
                if IsDefined(o) && o.IsAttached() {
                    let p: Vector4 = o.GetWorldPosition() + new Vector4(0.0, 0.0, t.up, 0.0);
                    p.W = 1.0;
                    return p;
                }
            }
        }
        // a link's far end that is not in the list (an access point out of range or out of sight)
        let eid: EntityID = EntityID.FromHash(StringToUint64(id));
        let e: ref<Entity> = GameInstance.FindEntityByID(game, eid);
        if IsDefined(e) && e.IsAttached() {
            let q: Vector4 = e.GetWorldPosition() + new Vector4(0.0, 0.0, 0.3, 0.0);
            q.W = 1.0;
            return q;
        }
        return new Vector4(0.0, 0.0, 0.0, 0.0);
    }

    public func ById(id: String) -> ref<NGONVTarget> {
        for t in this.targets {
            if Equals(t.id, id) {
                return t;
            }
        }
        return null;
    }
}
