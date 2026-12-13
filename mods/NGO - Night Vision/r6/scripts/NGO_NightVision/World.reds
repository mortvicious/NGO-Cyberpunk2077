// NGO - Night Vision: what the optics read of the world around V (2026-12-13).
//
// LIGHT (the adaptive gain's input). What a script can and cannot measure, found 2026-12-13:
//  * The renderer's own brightness (its eye adaptation, the scene's luminance) is not readable from script.
//  * Most street and room lights are static world nodes, not entities: no script can list them or ask their state.
//  * Lights that belong to an entity CAN be read: light devices (ElectricLight and other devices carrying
//    gameLightComponent - street lamps, neon, room lamps made as devices), and any other device with such a component.
//    gameLightComponent.IsOn() and GetCurrentSettings() (strength, intensity, radius) are public.
// So the reading is the brightest of three:
//  1. ambient: time of day (smooth dawn / dusk), rain dimming the day, indoors = a set level;
//  2. the probe: up to 24 devices within the radius (the targeting system's search for devices), each one's lights
//     that are on, weighted (1 - d / reach)^2 and by strength; summed and squashed to 0-1 (raw sum logged for calibration);
//  3. V's own muzzle flash (her upper body in the shoot state) - a short spike.
// The gain then follows: target = floor + (ceiling - floor) * darkness^curve, down fast, up slowly (System.reds).
module NGONightVision

public class NGONVWorld {
    public let ambient: Float;     // 0-1 light from time / weather / indoors
    public let probe: Float;       // 0-1 light from entity lights near V
    public let probeRaw: Float;    // the unsquashed sum (log)
    public let probeLights: Int32; // lights counted in the last probe (log)
    public let flash: Float;       // 0-1 V's muzzle flash, decaying
    public let light: Float;       // the brightest of the three
    public let indoors: Bool;
    public let exposure: Float;    // 0-1 how visible V is right now
    public let aim: Float;         // -1 none (Reset)  // metres to what the crosshair rests on (-1 none)
    private let m_probeAt: Float;
    private let m_exposureAt: Float;
    private let m_ambientAt: Float;

    public func Reset() -> Void {
        this.m_probeAt = 0.0;
        this.m_exposureAt = 0.0;
        this.m_ambientAt = 0.0;
        this.flash = 0.0;
        this.aim = -1.0;
    }

    public func Update(player: ref<PlayerPuppet>, s: ref<NGONVSettings>, now: Float, dt: Float, shooting: Bool) -> Void {
        if !IsDefined(player) || !player.IsAttached() {
            return;
        }
        let game: GameInstance = player.GetGame();
        if now - this.m_ambientAt >= 1.0 || this.m_ambientAt == 0.0 {
            this.m_ambientAt = now;
            this.indoors = IsEntityInInteriorArea(player);
            this.ambient = NGONVWorld.Ambient(game, player, s);
        }
        if !s.ngoNVProbe {
            this.probe = 0.0;
            this.probeRaw = 0.0;
            this.probeLights = 0;
        } else if now - this.m_probeAt >= 0.5 || this.m_probeAt == 0.0 {
            this.m_probeAt = now;
            this.Probe(player, s);
        }
        if shooting && s.ngoNVFlashClamp {
            this.flash = 1.0;
        } else {
            this.flash = MaxF(0.0, this.flash - dt / 0.18);
        }
        this.light = MaxF(this.ambient, MaxF(this.probe, this.flash * 0.9));
        if now - this.m_exposureAt >= 0.5 || this.m_exposureAt == 0.0 {
            this.m_exposureAt = now;
            this.exposure = NGONVWorld.Exposure(player);
        }
        this.aim = NGONVWorld.Aim(player, s.ngoNVAimReach);
    }

    // ------------------------------------------------------------------------------------------------ ambient
    public static func Ambient(game: GameInstance, player: ref<PlayerPuppet>, s: ref<NGONVSettings>) -> Float {
        if IsEntityInInteriorArea(player) {
            return ClampF(s.ngoNVIndoorLight, 0.0, 1.0);
        }
        let t: GameTime = GameInstance.GetTimeSystem(game).GetGameTime();
        let h: Float = Cast<Float>(GameTime.Hours(t)) + Cast<Float>(GameTime.Minutes(t)) / 60.0;
        // 0 at night, 1 by day: dawn 5:00-7:30, dusk 18:30-21:00
        let day: Float;
        if h < 5.0 || h >= 21.0 {
            day = 0.0;
        } else if h < 7.5 {
            day = (h - 5.0) / 2.5;
        } else if h < 18.5 {
            day = 1.0;
        } else {
            day = 1.0 - (h - 18.5) / 2.5;
        }
        day = day * day * (3.0 - 2.0 * day);
        let rain: Float = ClampF(GameInstance.GetWeatherSystem(game).GetRainIntensity(), 0.0, 1.0);
        // the city's own glow keeps a night street at 0.08
        return ClampF(0.08 + 0.92 * day * (1.0 - 0.35 * rain), 0.0, 1.0);
    }

    // ------------------------------------------------------------------------------------------------ the probe
    private func Probe(player: ref<PlayerPuppet>, s: ref<NGONVSettings>) -> Void {
        let radius: Float = ClampF(s.ngoNVProbeRadius, 2.0, 40.0);
        let query: TargetSearchQuery;
        query.testedSet = TargetingSet.Complete;
        query.searchFilter = TSF_All(TSFMV.Obj_Device);
        query.maxDistance = radius;
        query.filterObjectByDistance = true;
        query.includeSecondaryTargets = false;
        query.ignoreInstigator = true;
        let parts: array<TS_TargetPartInfo>;
        GameInstance.GetTargetingSystem(player.GetGame()).GetTargetParts(player, query, parts);
        let seen: array<EntityID>;
        let here: Vector4 = player.GetWorldPosition();
        let sum: Float = 0.0;
        let lights: Int32 = 0;
        let i: Int32 = 0;
        while i < ArraySize(parts) && ArraySize(seen) < 24 {
            let comp: ref<TargetingComponent> = TS_TargetPartInfo.GetComponent(parts[i]);
            i += 1;
            if IsDefined(comp) {
                let ent: ref<GameObject> = comp.GetEntity() as GameObject;
                if !(!IsDefined(ent) || !ent.IsAttached() || ArrayContains(seen, ent.GetEntityID())) {
                    ArrayPush(seen, ent.GetEntityID());
                    let d: Float = Vector4.Distance(here, ent.GetWorldPosition());
                    for c in ent.GetComponents() {
                        let l: ref<gameLightComponent> = c as gameLightComponent;
                        if IsDefined(l) && l.IsOn() {
                            let st: gameLightSettings = l.GetCurrentSettings();
                            let reach: Float = MaxF(2.0, MinF(st.radius > 0.0 ? st.radius * 1.5 : radius, radius));
                            if d < reach {
                                let k: Float = 1.0 - d / reach;
                                sum += k * k * ClampF(st.strength, 0.0, 1.5) * ClampF(0.4 + st.intensity / 40.0, 0.4, 2.0);
                                lights += 1;
                            }
                        }
                    }
                }
            }
        }
        this.probeRaw = sum;
        this.probeLights = lights;
        this.probe = 1.0 - ExpF(-sum * ClampF(s.ngoNVProbeGain, 0.0, 5.0) * 0.9);
    }

    // ------------------------------------------------------------------------------------------------ exposure
    // how visible V is: the highest detection of her among up to 10 hostiles within 40 m (0-100 -> 0-1), 1 when one in
    // combat has her in sight; her optical camo halves it
    public static func Exposure(player: ref<PlayerPuppet>) -> Float {
        let query: TargetSearchQuery;
        query.testedSet = TargetingSet.Complete;
        query.searchFilter = TSF_EnemyNPC();
        query.maxDistance = 40.0;
        query.filterObjectByDistance = true;
        query.includeSecondaryTargets = false;
        query.ignoreInstigator = true;
        let parts: array<TS_TargetPartInfo>;
        GameInstance.GetTargetingSystem(player.GetGame()).GetTargetParts(player, query, parts);
        let pid: EntityID = player.GetEntityID();
        let best: Float = 0.0;
        let asked: array<EntityID>;
        let i: Int32 = 0;
        while i < ArraySize(parts) && ArraySize(asked) < 10 {
            let comp: ref<TargetingComponent> = TS_TargetPartInfo.GetComponent(parts[i]);
            i += 1;
            if IsDefined(comp) {
                let npc: ref<ScriptedPuppet> = comp.GetEntity() as ScriptedPuppet;
                if !(!IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ArrayContains(asked, npc.GetEntityID())) {
                    ArrayPush(asked, npc.GetEntityID());
                    let senses: ref<SenseComponent> = npc.GetSensesComponent();
                    if IsDefined(senses) {
                        let d: Float = ClampF(senses.GetDetection(pid) / 100.0, 0.0, 1.0);
                        if NPCPuppet.IsInCombat(npc) && senses.IsAgentVisible(player) {
                            d = 1.0;
                        }
                        best = MaxF(best, d);
                    }
                }
            }
        }
        if StatusEffectSystem.ObjectHasStatusEffectOfType(player, gamedataStatusEffectType.Cloaked) {
            best *= 0.5;
        }
        return best;
    }

    // ------------------------------------------------------------------------------------------------ rangefinder
    public static func Aim(player: ref<PlayerPuppet>, reach: Float) -> Float {
        if reach <= 0.0 {
            return -1.0;
        }
        let cam: ref<CameraSystem> = GameInstance.GetCameraSystem(player.GetGame());
        let tr: Transform;
        if !IsDefined(cam) || !cam.GetActiveCameraWorldTransform(tr) {
            return -1.0;
        }
        let from: Vector4 = Transform.GetPosition(tr);
        let fwd: Vector4 = cam.GetActiveCameraForward();
        let to: Vector4 = from + fwd * reach;
        let hit: TraceResult;
        let best: Float = -1.0;
        let sq: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(player.GetGame());
        if sq.SyncRaycastByCollisionPreset(from, to, n"World Static", hit, true, false) {
            best = Vector4.Distance(from, Vector4.Vector3To4(hit.position));
        }
        // a person or a device under the crosshair can be nearer than the wall behind it
        let look: ref<GameObject> = GameInstance.GetTargetingSystem(player.GetGame()).GetLookAtObject(player, true, false);
        if IsDefined(look) && look.IsAttached() {
            let d: Float = Vector4.Distance(from, look.GetWorldPosition());
            if d <= reach && (best < 0.0 || d < best) {
                best = d;
            }
        }
        return best;
    }
}
