// Look.reds - what V sees when an enemy teleports, and a trail on every enemy whose own time runs fast (2026-12-06 19:50)
// Part of "Local Fixes - Game 2.5 compatibility". Settings: Enemy Tactics -> Pursuit -> "How teleports look" (ConfigureLook).
//
// The player (12-06 19:40, after the first play of "teleports only in her view"): "enemies teleported into my view but lack
// of animations and effects make it look like they instantly appear/spawn, need some really visible effect - can we create
// some sort of trail? Like enemy is coming from some side, for example from left or right with its trail so user 100% see
// it?"; "add trail effect to all sandy/kerenzikov enemy effects to have one basic new effect for enemy in time fastings";
// "compute possible path trails to blink to make it natural for example from the bottom, up, left, to the roof sort of thing
// or imitate it?"
//
// A blink (Pursuit.reds) now runs in four visible steps:
//   1 vanish (lookVanishTime, 0.7 s): a glitch burst where it stands, the cloak shimmer (the game's own camo shader and
//     its sound, from our status effect LF_BlinkShimmer - no "Cloak" tag, so nobody treats it as cloaked) and the
//     Sandevistan flash; it dashes off 3.5 m sped up;
//   2 the way it came (lookPath): a quick line of glitch afterimages (0.35 s) ending at its entry point - up the wall below
//     a roof when it comes from the street, down from above, else in from the side;
//   3 the dash in (lookDashIn): it appears at the entry point lookDashSide (7) m to the left or right of its spot, inside
//     her view, and sprints to the spot at x lookDashSpeed (2.5) own time with its trail;
//   4 appear (lookAppearTime, 0.5 s): a glitch burst, the flash, the shimmer off; then it fights.
// Cyber Enemies' flash step gets steps 1 and 4 and a short trail (it moves itself; Chrome.reds).
//
// The trail (lookTrailFx) is one look for every enemy whose own time runs fast (lookTrailAll): the game's Sandevistan and
// Kerenzikov actions, Enemies of NC's / Combat Evolved's, and every burst of ours (strikes, behind V, dash and fire, duels,
// rushes, blinks) - read every 0.1 s on the duel tick from HasIndividualTimeDilation(), so nothing has to report it.
// Parts: the game's Sandevistan events on the enemy (fx_sandevistan_loop - faint on ordinary enemies), Oda's Sandevistan
// trail (ch_oda_sandevistan_loop.effect fitted to the enemy's own effect list the way Cyber Ghost fits it: placement on the
// enemy's Trajectory and Hips; Codeware), and glitch afterimages left behind every lookTrailGap seconds (Johnny's glitch
// effect spawned in the world, the way True Cyberpsychosis spawns it).
//
// Not proven: how each effect looks on an ordinary enemy (Oda's trail and Johnny's glitch were made for them); the counters
// say whether Oda's trail could be fitted at all (lfLookOda / lfLookOdaFail).

public abstract class LFLook {

    // ---- the pickers ----
    // vanish / appear: 0 Sandevistan flash, 1 glitch, 2 glitch + flash, 3 cloak shimmer, 4 everything
    public static func HasFlash(fx: Int32) -> Bool {
        return fx == 0 || fx == 2 || fx == 4;
    }
    public static func HasGlitch(fx: Int32) -> Bool {
        return fx == 1 || fx == 2 || fx == 4;
    }
    public static func HasShimmer(fx: Int32) -> Bool {
        return fx == 3 || fx == 4;
    }
    // trail: 0 off, 1 Sandevistan, 2 Oda's trail, 3 glitch afterimages, 4 Oda's trail + afterimages, 5 everything
    public static func TrailSandy(fx: Int32) -> Bool {
        return fx == 1 || fx == 5;
    }
    public static func TrailOda(fx: Int32) -> Bool {
        return fx == 2 || fx == 4 || fx == 5;
    }
    public static func TrailGhosts(fx: Int32) -> Bool {
        return fx >= 3;
    }

    // ---- effects in the world (Codeware's ResourceAsyncRef) ----
    // (12-06 20:00, the player: "I don't see difference") the 19:50 build dropped the effect instance SpawnEffect hands back;
    // the mods whose world effects are seen in play (Chrome Pit, Blackwall Suite) keep it until they end it themselves, build
    // the resource in a local ref first and ignore time dilation. Now the same: every effect is kept and let go / killed later.
    // kind 0 glitch out (Johnny's teleport start), 1 glitch in (his teleport end), 2 a leap's landing dust (charged jump),
    // 3 Oda's Sandevistan loop (the trail, moved with the enemy)
    // (20:40) kind 0 / 1 = the world picker (lookWorldFx: 0 Blackwall impact - Midnight Borg's rounds, 1 Blackwall zap - the
    // Phantom Liberty ambush, which Blackwall Suite spawns the same way, 2 electric sparks - the game's electric impact add-on,
    // 3 Johnny's teleport glitch - the 19:50 choice; it showed nothing in the 20:14 test, most likely because it is drawn on
    // Johnny's own body); 2 landing dust, 3 Oda's loop; 10-13 one world choice each (the test)
    public static func WorldPath(game: GameInstance, kind: Int32) -> ResRef {
        let w: Int32 = kind - 10;
        if kind < 10 {
            let sys: ref<LFBreach> = LFLook.Sys(game);
            w = IsDefined(sys) ? sys.lookWorldFx : 0;
        }
        if kind == 2 {
            return r"base\\fx\\characters\\common\\charged_jump\\charged_jump.effect";
        }
        if kind == 3 {
            return r"base\\fx\\characters\\boss_cyberninja\\sandevistan\\ch_oda_sandevistan_loop.effect";
        }
        if w == 1 {
            return r"ep1\\fx\\quest\\q305\\ambush\\q305_blackwall_zap_05.effect";
        }
        if w == 2 {
            return r"base\\fx\\weapons\\impacts\\_elemental\\electric\\imp_add_on_electric.effect";
        }
        if w == 3 {
            return kind == 1 ? r"base\\fx\\characters\\main_npc\\johnny_silverhand\\johnny_teleport_end.effect"
                : r"base\\fx\\characters\\main_npc\\johnny_silverhand\\johnny_teleport_start.effect";
        }
        return r"ep1\\fx\\weapons\\firearms\\smg\\midnight_borg4a\\w_smg_borg4_blackwall_impact.effect";
    }

    // does the game have this file (Codeware) - the test says so for every world effect
    @if(ModuleExists("Codeware"))
    public static func Exists(path: ResRef) -> Bool {
        return GameInstance.GetResourceDepot().ResourceExists(path);
    }
    @if(!ModuleExists("Codeware"))
    public static func Exists(path: ResRef) -> Bool {
        return false;
    }

    @if(ModuleExists("Codeware"))
    public static func Spawn(game: GameInstance, pos: Vector4, kind: Int32) -> ref<FxInstance> {
        let ar: ResourceAsyncRef;
        ResourceAsyncRef.SetPath(ar, LFLook.WorldPath(game, kind));
        let res: FxResource;
        res.effect = ar;
        let t: WorldTransform;
        WorldTransform.SetPosition(t, pos);
        WorldTransform.SetOrientation(t, new Quaternion(0.0, 0.0, 0.0, 1.0));
        return GameInstance.GetFxSystem(game).SpawnEffect(res, t, true);
    }
    @if(!ModuleExists("Codeware"))
    public static func Spawn(game: GameInstance, pos: Vector4, kind: Int32) -> ref<FxInstance> {
        return null;
    }

    // a one-shot effect at a spot, kept for `life` s, then let go and cut 1.5 s later; counted made / not made
    public static func World(game: GameInstance, pos: Vector4, kind: Int32) -> Bool {
        let fx: ref<FxInstance> = LFLook.Spawn(game, pos, kind);
        let sys: ref<LFBreach> = LFLook.Sys(game);
        if !IsDefined(fx) {
            if IsDefined(sys) {
                sys.lfLookFxNone += 1;
            }
            return false;
        }
        if IsDefined(sys) {
            sys.lfLookFxMade += 1;
        }
        LFLook.EndLater(game, fx, kind == 2 ? 2.5 : 2.0);
        return true;
    }

    public static func EndLater(game: GameInstance, fx: ref<FxInstance>, life: Float) -> Void {
        if !IsDefined(fx) {
            return;
        }
        let sys: ref<LFBreach> = LFLook.Sys(game);
        if IsDefined(sys) {
            // at most 96 held: the oldest is cut first
            if ArraySize(sys.lookFxHeld) >= 96 {
                let old: ref<FxInstance> = sys.lookFxHeld[0];
                ArrayErase(sys.lookFxHeld, 0);
                if IsDefined(old) {
                    old.Kill();
                }
            }
            ArrayPush(sys.lookFxHeld, fx);
        }
        let end: ref<LFLookFxEnd> = new LFLookFxEnd();
        end.fx = fx;
        GameInstance.GetDelaySystem(game).DelayCallback(end, life, false);
    }

    // one effect is done: out of the list
    public static func LetGo(fx: ref<FxInstance>) -> Void {
        let sys: ref<LFBreach> = LFLook.Sys(GetGameInstance());
        if IsDefined(sys) && IsDefined(fx) {
            ArrayRemove(sys.lookFxHeld, fx);
        }
    }

    // the session ends: cut them all and hold none
    public static func LetGoAll(sys: ref<LFBreach>) -> Void {
        for fx in sys.lookFxHeld {
            if IsDefined(fx) {
                fx.Kill();
            }
        }
        ArrayClear(sys.lookFxHeld);
    }

    public static func Sys(game: GameInstance) -> ref<LFBreach> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"LFBreach") as LFBreach;
    }

    // ---- (20:40) the glitch on its own body: the game's hack visuals, which every human enemy carries (a hack on it plays them) ----
    public static func BodyName(style: Int32) -> CName {
        switch style {
            case 1: return n"vfx_blackwall_hack_npc_upload";
            case 2: return n"hacks_cyberware_malfunction";
            case 3: return n"status_electrocuted";
            case 4: return n"hacks_optics_malfunction";
            case 5: return n"hacks_overheat_lvl1";
            case 6: return n"status_emp";
        }
        return n"";
    }

    public static func BodyLabel(style: Int32) -> String {
        switch style {
            case 1: return "Blackwall glitch";
            case 2: return "cyberware malfunction";
            case 3: return "electric arcs";
            case 4: return "optics glitch";
            case 5: return "overheat";
            case 6: return "EMP";
        }
        return "off";
    }

    // plays it for `seconds` (0 = until stopped by the caller)
    public static func Body(npc: ref<NPCPuppet>, style: Int32, seconds: Float) -> Bool {
        let name: CName = LFLook.BodyName(style);
        if !IsDefined(npc) || !npc.IsAttached() || Equals(name, n"") {
            return false;
        }
        GameObjectEffectHelper.StartEffectEvent(npc, name);
        let sys: ref<LFBreach> = LFLook.Sys(npc.GetGame());
        if IsDefined(sys) {
            sys.lfLookBody += 1;
        }
        if seconds > 0.0 {
            let end: ref<LFLookBodyEnd> = new LFLookBodyEnd();
            end.npc = npc;
            end.name = name;
            GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(end, seconds, false);
        }
        return true;
    }

    public static func BodyOff(npc: ref<NPCPuppet>, name: CName) -> Void {
        if IsDefined(npc) && npc.IsAttached() && NotEquals(name, n"") {
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, name);
            GameObjectEffectHelper.StopEffectEvent(npc, name);
        }
    }

    // ---- (20:40) Sandevistan Addons' ghost copies of the enemy (its own pose copies, its colours and settings). It draws them
    // while an enemy "has an active Sandevistan": the game's own Sandevistan actions, or its public flag for other mods' abilities
    // (m_davidEnemyAbilityBuffActive) followed by its refresh. Reached by reflection: its scripts are compiled from its plugin's
    // folder, and nothing happens without it. Its own switch: Sandevistan Addons -> Enemy Sandevistan trails.
    @if(ModuleExists("Codeware"))
    public static func Ghosts(npc: ref<NPCPuppet>, on: Bool) -> Bool {
        let player: ref<PlayerPuppet> = GetPlayer(npc.GetGame());
        if !IsDefined(player) {
            return false;
        }
        // (21:20) 85 of 85 could not be asked at 21:01-21:14 with its scripts compiled: the lookup by name most likely wants the full
        // name (with the parameter types); now the class's function list is searched by short name too, and the reason is logged
        let sys: ref<LFBreach> = LFLook.Sys(npc.GetGame());
        let pc = Reflection.GetClass(n"PlayerPuppet");
        let nc = Reflection.GetClass(n"NPCPuppet");
        if !IsDefined(pc) || !IsDefined(nc) {
            LFLook.GhostWhy(sys, "no class");
            return false;
        }
        let fn = pc.GetFunction(n"DavidEnemyGhostTrailRefresh");
        if !IsDefined(fn) {
            for f in pc.GetFunctions() {
                if !IsDefined(fn) && Equals(f.GetName(), n"DavidEnemyGhostTrailRefresh") {
                    fn = f;
                }
            }
        }
        if !IsDefined(fn) {
            LFLook.GhostWhy(sys, "its refresh not found (Sandevistan Addons not loaded?)");
            return false;
        }
        // (21:40) at 21:19-21:31 the refresh was found but the flag was not ("its flag not found", 6 of 6): a field another mod adds
        // to a game class may not be listed by name. Now: the flag by name, else by the class's property list, else its own entry
        // for the game's Sandevistan effect (DavidEnemyGhostTrailStartSandyFX / StopSandyFX with our record LFLook.GhostFx, named
        // fx_sandevistan_loop - the name it counts as a running Sandevistan); m_lfDavidFx keeps start and stop paired
        let route: String = "";
        let flag = nc.GetProperty(n"m_davidEnemyAbilityBuffActive");
        if !IsDefined(flag) {
            for pr in nc.GetProperties() {
                if !IsDefined(flag) && Equals(pr.GetName(), n"m_davidEnemyAbilityBuffActive") {
                    flag = pr;
                }
            }
        }
        if IsDefined(flag) {
            flag.SetValue(ToVariant(npc), ToVariant(on));
            route = "its flag";
        } else {
            if Equals(npc.m_lfDavidFx, on) {
                return true;
            }
            let fxName: CName = on ? n"DavidEnemyGhostTrailStartSandyFX" : n"DavidEnemyGhostTrailStopSandyFX";
            let fx = nc.GetFunction(fxName);
            if !IsDefined(fx) {
                for g in nc.GetFunctions() {
                    if !IsDefined(fx) && Equals(g.GetName(), fxName) {
                        fx = g;
                    }
                }
            }
            let rec: wref<AISubActionSpawnFX_Record> = TweakDBInterface.GetAISubActionSpawnFXRecord(t"LFLook.GhostFx");
            if !IsDefined(fx) || !IsDefined(rec) {
                LFLook.GhostWhy(sys, !IsDefined(fx) ? "neither its flag nor its Sandevistan entry found" : "our record LFLook.GhostFx missing (breach.yaml)");
                return false;
            }
            let fxArgs: array<Variant>;
            ArrayPush(fxArgs, ToVariant(rec));
            let fxOk: Bool = false;
            fx.Call(npc, fxArgs, fxOk);
            if !fxOk {
                LFLook.GhostWhy(sys, "its Sandevistan entry was called, the call said no (" + NameToString(fx.GetFullName()) + ")");
                return false;
            }
            npc.m_lfDavidFx = on;
            route = "its Sandevistan entry";
        }
        let args: array<Variant>;
        ArrayPush(args, ToVariant(npc));
        ArrayPush(args, ToVariant(n"LocalFixesTrail"));
        let ok: Bool = false;
        fn.Call(player, args, ok);
        LFLook.GhostWhy(sys, ok ? "asked through " + route : "its refresh was called through " + route + ", the call said no (" + NameToString(fn.GetFullName()) + ")");
        return ok;
    }

    public static func GhostWhy(sys: ref<LFBreach>, why: String) -> Void {
        if IsDefined(sys) && NotEquals(sys.lookDavidWhy, why) {
            sys.lookDavidWhy = why;
            sys.Event("look: Sandevistan Addons' ghosts - " + why);
        }
    }
    @if(!ModuleExists("Codeware"))
    public static func Ghosts(npc: ref<NPCPuppet>, on: Bool) -> Bool {
        return false;
    }

    // ---- (20:40) fitting an effect onto the enemy's own meshes, the way ESDE fits its dash ghost onto V and Oda: the effect's
    // events name the mesh components (up to 16) instead of body placements. A mesh trail with no mesh named has nothing to draw -
    // most likely why the 19:50 fit of Oda's trail (placements only, as Cyber Ghost does) never showed. randomWeight 1 as both do.
    @if(ModuleExists("Codeware"))
    public static func Meshes(npc: ref<NPCPuppet>) -> array<CName> {
        let names: array<CName>;
        for comp in npc.GetComponents() {
            if ArraySize(names) < 16 {
                let a: ref<entSkinnedMeshComponent> = comp as entSkinnedMeshComponent;
                let b: ref<entMorphTargetSkinnedMeshComponent> = comp as entMorphTargetSkinnedMeshComponent;
                let c: ref<MeshComponent> = comp as MeshComponent;
                if (IsDefined(a) || IsDefined(b) || IsDefined(c)) && !ArrayContains(names, comp.GetName()) {
                    ArrayPush(names, comp.GetName());
                }
            }
        }
        return names;
    }

    @if(ModuleExists("Codeware"))
    public static func MeshFit(npc: ref<NPCPuppet>, name: CName, path: ResRef, ruid1: Uint64, ruid2: Uint64) -> Bool {
        let spawner: ref<entEffectSpawnerComponent>;
        for comp in npc.GetComponents() {
            let s: ref<entEffectSpawnerComponent> = comp as entEffectSpawnerComponent;
            if IsDefined(s) && Equals(comp.GetName(), n"fx_status_effects") {
                spawner = s;
            }
        }
        if !IsDefined(spawner) {
            return false;
        }
        let list: array<ref<entEffectDesc>> = spawner.effectDescs;
        for d in list {
            if Equals(d.effectName, name) {
                return true;
            }
        }
        let meshes: array<CName> = LFLook.Meshes(npc);
        if ArraySize(meshes) == 0 {
            return false;
        }
        let mask: Uint64 = 0ul;
        let i: Int32 = 0;
        while i < ArraySize(meshes) {
            mask = mask | Cast<Uint64>(PowF(2.0, Cast<Float>(i)));
            i += 1;
        }
        let desc: ref<entEffectDesc> = new entEffectDesc();
        desc.effectName = name;
        desc.effect *= path;
        desc.randomWeight = Cast<Uint8>(1);
        let ci: worldCompiledEffectInfo = desc.compiledEffectInfo;
        ci.componentNames = meshes;
        let e0: worldCompiledEffectEventInfo;
        e0.eventRUID = CreateCRUID(ruid1);
        e0.componentIndexMask = mask;
        e0.placementIndexMask = 0ul;
        e0.flags = Cast<Uint8>(1);
        let e1: worldCompiledEffectEventInfo;
        e1.eventRUID = CreateCRUID(ruid2);
        e1.componentIndexMask = mask;
        e1.placementIndexMask = 0ul;
        e1.flags = Cast<Uint8>(1);
        ArrayClear(ci.eventsSortedByRUID);
        ArrayPush(ci.eventsSortedByRUID, e0);
        ArrayPush(ci.eventsSortedByRUID, e1);
        desc.compiledEffectInfo = ci;
        desc.isAutoSpawn = false;
        ArrayPush(list, desc);
        spawner.effectDescs = list;
        return true;
    }
    @if(!ModuleExists("Codeware"))
    public static func MeshFit(npc: ref<NPCPuppet>, name: CName, path: ResRef, ruid1: Uint64, ruid2: Uint64) -> Bool {
        return false;
    }

    // ESDE's dash ghost ("Default Smasher" colour, 0.25 s) on the enemy's meshes - only when ESDE's file is in the game
    public static func EsdeFit(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        if npc.m_lfEsdeFit != 0 {
            return npc.m_lfEsdeFit > 0;
        }
        npc.m_lfEsdeFit = -1;
        let path: ResRef = r"v_ghost_dummy_body\\colors\\esde_dash_0_1.effect";
        if !LFLook.Exists(path) || !LFLook.MeshFit(npc, n"lf_esde_ghost", path, 4107658665465827328ul, 4115970409419440128ul) {
            sys.lfLookEsdeNone += 1;
            return false;
        }
        npc.m_lfEsdeFit = 1;
        sys.lfLookEsde += 1;
        return true;
    }

    // ---- the cloak shimmer (our status effect: the camo shader and its sound, nothing else) ----
    public static func Shimmer(npc: ref<NPCPuppet>, on: Bool) -> Void {
        if on {
            if !npc.m_lfShimmer {
                npc.m_lfShimmer = true;
                StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.LF_BlinkShimmer");
                let sys: ref<LFBreach> = LFLook.Sys(npc.GetGame());
                if IsDefined(sys) {
                    if StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BlinkShimmer") {
                        sys.lfLookShimmerOn += 1;
                    } else {
                        sys.lfLookShimmerNone += 1;
                    }
                }
            }
        } else if npc.m_lfShimmer || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BlinkShimmer") {
            npc.m_lfShimmer = false;
            StatusEffectHelper.RemoveStatusEffect(npc, t"BaseStatusEffect.LF_BlinkShimmer");
        }
    }

    // ---- Oda's Sandevistan trail on an ordinary enemy (fitted once per enemy; Cyber Ghost's mapping) ----
    @if(ModuleExists("Codeware"))
    public static func OdaFit(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        if npc.m_lfOdaFit != 0 {
            return npc.m_lfOdaFit > 0;
        }
        npc.m_lfOdaFit = -1;
        let spawner: ref<entEffectSpawnerComponent>;
        for comp in npc.GetComponents() {
            let s: ref<entEffectSpawnerComponent> = comp as entEffectSpawnerComponent;
            if IsDefined(s) && Equals(comp.GetName(), n"fx_status_effects") {
                spawner = s;
            }
        }
        if !IsDefined(spawner) {
            sys.lfLookOdaFail += 1;
            return false;
        }
        let list: array<ref<entEffectDesc>> = spawner.effectDescs;
        for d in list {
            if Equals(d.effectName, n"lf_oda_trail") {
                npc.m_lfOdaFit = 1;
                return true;
            }
        }
        let desc: ref<entEffectDesc> = new entEffectDesc();
        desc.effectName = n"lf_oda_trail";
        desc.effect *= r"base\\fx\\characters\\boss_cyberninja\\sandevistan\\ch_oda_sandevistan_loop.effect";
        let ci: worldCompiledEffectInfo = desc.compiledEffectInfo;
        ArrayClear(ci.componentNames);
        ArrayClear(ci.placementTags);
        ArrayPush(ci.placementTags, n"Trajectory");
        ArrayPush(ci.placementTags, n"Hips");
        ArrayClear(ci.relativePositions);
        ArrayPush(ci.relativePositions, new Vector3(0.0, 0.0, 0.0));
        ArrayClear(ci.relativeRotations);
        ArrayPush(ci.relativeRotations, new Quaternion(0.0, 0.0, 0.0, 1.0));
        let p0: worldCompiledEffectPlacementInfo;
        p0.flags = Cast<Uint8>(3);
        p0.placementTagIndex = Cast<Uint8>(0);
        p0.relativePositionIndex = Cast<Uint8>(0);
        p0.relativeRotationIndex = Cast<Uint8>(0);
        let p1: worldCompiledEffectPlacementInfo;
        p1.flags = Cast<Uint8>(3);
        p1.placementTagIndex = Cast<Uint8>(1);
        p1.relativePositionIndex = Cast<Uint8>(0);
        p1.relativeRotationIndex = Cast<Uint8>(0);
        ArrayClear(ci.placementInfos);
        ArrayPush(ci.placementInfos, p0);
        ArrayPush(ci.placementInfos, p1);
        let e0: worldCompiledEffectEventInfo;
        e0.eventRUID = CreateCRUID(1811425352572706816ul);
        e0.placementIndexMask = 1ul;
        e0.componentIndexMask = 0ul;
        e0.flags = Cast<Uint8>(1);
        let e1: worldCompiledEffectEventInfo;
        e1.eventRUID = CreateCRUID(2849061056490119168ul);
        e1.placementIndexMask = 2ul;
        e1.componentIndexMask = 0ul;
        e1.flags = Cast<Uint8>(1);
        ArrayClear(ci.eventsSortedByRUID);
        ArrayPush(ci.eventsSortedByRUID, e0);
        ArrayPush(ci.eventsSortedByRUID, e1);
        desc.compiledEffectInfo = ci;
        desc.isAutoSpawn = false;
        desc.randomWeight = Cast<Uint8>(1);   // (20:40) as Cyber Ghost sets it; 0 may never be picked
        ArrayPush(list, desc);
        spawner.effectDescs = list;
        // (20:40) and the same trail on its meshes, the way ESDE fits its ghost
        LFLook.MeshFit(npc, n"lf_oda_mesh", r"base\\fx\\characters\\boss_cyberninja\\sandevistan\\ch_oda_sandevistan_loop.effect",
            1811425352572706816ul, 2849061056490119168ul);
        npc.m_lfOdaFit = 1;
        sys.lfLookOda += 1;
        return true;
    }
    @if(!ModuleExists("Codeware"))
    public static func OdaFit(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return false;
    }

    // ---- the trail ----
    public static func TrailOn(sys: ref<LFBreach>, npc: ref<NPCPuppet>, until: Float) -> Void {
        if sys.lookTrailFx <= 0 || !npc.IsAttached() {
            return;
        }
        npc.m_lfTrailUntil = MaxF(npc.m_lfTrailUntil, until);
        if npc.m_lfTrailOn {
            return;
        }
        npc.m_lfTrailOn = true;
        npc.m_lfTrailFx = sys.lookTrailFx;
        npc.m_lfGhostAt = 0.0;
        npc.m_lfGhostPos = npc.GetWorldPosition();
        ArrayPush(sys.lookTrailing, npc);
        sys.lfLookTrails += 1;
        if LFLook.TrailSandy(npc.m_lfTrailFx) {
            GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_center");
            GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_loop");
        }
        if LFLook.TrailOda(npc.m_lfTrailFx) {
            if LFLook.OdaFit(sys, npc) {
                GameObjectEffectHelper.StartEffectEvent(npc, n"lf_oda_trail");
                GameObjectEffectHelper.StartEffectEvent(npc, n"lf_oda_mesh");
            }
            // (20:40) the 20:00 copy of it spawned in the world is gone: the test made it and nobody saw it
        }
        LFLook.TrailExtras(sys, npc);
    }

    // (20:40) Sandevistan Addons' ghost copies, ESDE's dash ghost, the glitch on its body
    private static func TrailExtras(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Void {
        if sys.lookGhosts {
            if LFLook.Ghosts(npc, true) {
                npc.m_lfDavid = true;
                sys.lfLookDavid += 1;
            } else {
                sys.lfLookDavidNone += 1;
            }
        }
        if sys.lookEsde && LFLook.EsdeFit(sys, npc) {
            GameObjectEffectHelper.StartEffectEvent(npc, n"lf_esde_ghost");
            npc.m_lfEsdeAt = EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame()));
        }
        if sys.lookBodyTrail && sys.lookBodyFx > 0 && LFLook.Body(npc, sys.lookBodyFx, 0.0) {
            npc.m_lfBodyName = LFLook.BodyName(sys.lookBodyFx);
        }
    }

    public static func Hips(npc: ref<NPCPuppet>) -> Vector4 {
        let p: Vector4 = npc.GetWorldPosition();
        return new Vector4(p.X, p.Y, p.Z + 1.0, 1.0);
    }

    public static func TrailOff(npc: ref<NPCPuppet>) -> Void {
        if !npc.m_lfTrailOn {
            return;
        }
        npc.m_lfTrailOn = false;
        npc.m_lfTrailUntil = 0.0;
        if IsDefined(npc.m_lfOdaFx) {
            LFLook.EndLater(npc.GetGame(), npc.m_lfOdaFx, 0.01);   // its loop let go now, cut 1.5 s later
            npc.m_lfOdaFx = null;
        }
        if !npc.IsAttached() {
            return;
        }
        if LFLook.TrailSandy(npc.m_lfTrailFx) {
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"fx_sandevistan_loop");
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"fx_sandevistan_center");
        }
        if npc.m_lfDavid {
            npc.m_lfDavid = false;
            LFLook.Ghosts(npc, false);
        }
        if npc.m_lfEsdeFit > 0 {
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"lf_esde_ghost");
        }
        if NotEquals(npc.m_lfBodyName, n"") {
            LFLook.BodyOff(npc, npc.m_lfBodyName);
            npc.m_lfBodyName = n"";
        }
        if LFLook.TrailOda(npc.m_lfTrailFx) && npc.m_lfOdaFit > 0 {
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"lf_oda_trail");
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"lf_oda_mesh");
            let stop: ref<LFLookStop> = new LFLookStop();   // the loop fades; whatever is left is cut 0.6 s later
            stop.npc = npc;
            GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(stop, 0.6, false);
        }
    }

    // every 0.1 s on the duel tick: who runs fast now, and the afterimages of those who do
    public static func Trails(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        let game: GameInstance = player.GetGame();
        if sys.lookTrailAll && sys.lookTrailFx > 0 {
            for id in sys.alive {
                let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
                if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && npc.HasIndividualTimeDilation() && !LFDecoy.Is(npc) {
                    LFLook.TrailOn(sys, npc, now + 0.25);
                }
            }
        }
        if sys.lookFast && sys.lookTrailFx > 0 {
            LFLook.Fast(sys, game, now);
        }
        let ghosts: Int32 = 0;
        let i: Int32 = ArraySize(sys.lookTrailing) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.lookTrailing[i];
            if !IsDefined(npc) {
                ArrayErase(sys.lookTrailing, i);
            } else if !npc.IsAttached() || npc.IsDead() || now > npc.m_lfTrailUntil || !npc.m_lfTrailOn {
                LFLook.TrailOff(npc);
                ArrayErase(sys.lookTrailing, i);
            } else {
                if IsDefined(npc.m_lfOdaFx) {
                    let wt: WorldTransform;
                    WorldTransform.SetPosition(wt, LFLook.Hips(npc));
                    WorldTransform.SetOrientation(wt, npc.GetWorldOrientation());
                    npc.m_lfOdaFx.UpdateTransform(wt);
                }
                LFLook.Ghost(sys, npc, now, ghosts);
                if npc.m_lfEsdeFit > 0 && now - npc.m_lfEsdeAt >= 0.35 {
                    GameObjectEffectHelper.StartEffectEvent(npc, n"lf_esde_ghost");   // ESDE's ghost is one dash long: fired again
                    npc.m_lfEsdeAt = now;
                }
            }
            i -= 1;
        }
    }

    // (12-07 00:30, the player: "some moves have the Sandevistan effect and some do not") a trail only came with fast own time,
    // so a Sandevistan owner's plain dash, hop, dodge or sprint-in (ours, Much Better AI's, the game's) had none. Now every
    // fighter that owns a Sandevistan gets it while it moves faster than lookFastSpeed (measured between 0.1 s ticks)
    private static func Fast(sys: ref<LFBreach>, game: GameInstance, now: Float) -> Void {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !LFDecoy.Is(npc) {
                if npc.m_lfSandyOwn == 0 {
                    npc.m_lfSandyOwn = stats.GetStatValue(Cast<StatsObjectID>(id), gamedataStatType.HasSandevistan) > 0.0 ? 1 : -1;
                }
                let p: Vector4 = npc.GetWorldPosition();
                let dt: Float = now - npc.m_lfFastAt;
                if npc.m_lfSandyOwn > 0 && dt >= 0.05 && dt <= 0.5 && Vector4.Distance2D(p, npc.m_lfFastPos) / dt >= sys.lookFastSpeed {
                    if !npc.m_lfTrailOn {
                        sys.lfLookFast += 1;
                    }
                    LFLook.TrailOn(sys, npc, now + 0.35);
                }
                npc.m_lfFastPos = p;
                npc.m_lfFastAt = now;
            }
        }
    }

    // an afterimage left where it was, every lookTrailGap s once it moved 0.8 m (at most 6 per tick)
    private static func Ghost(sys: ref<LFBreach>, npc: ref<NPCPuppet>, now: Float, out ghosts: Int32) -> Void {
        if LFLook.TrailGhosts(npc.m_lfTrailFx) && ghosts < 6 && now - npc.m_lfGhostAt >= sys.lookTrailGap {
            let p: Vector4 = npc.GetWorldPosition();
            if Vector4.Distance(p, npc.m_lfGhostPos) >= 0.8 {
                LFLook.World(npc.GetGame(), npc.m_lfGhostPos, 0);   // left behind where it was
                npc.m_lfGhostPos = p;
                npc.m_lfGhostAt = now;
                ghosts += 1;
                sys.lfLookGhosts += 1;
            }
        }
    }

    // the fight is over: every trail and shimmer off
    public static func Recall(sys: ref<LFBreach>) -> Void {
        for w in sys.lookTrailing {
            let npc: ref<NPCPuppet> = w;
            if IsDefined(npc) {
                LFLook.TrailOff(npc);
                if npc.IsAttached() {
                    LFLook.Shimmer(npc, false);
                }
            }
        }
        ArrayClear(sys.lookTrailing);
    }

    // ---- a blink's steps (Pursuit.reds) ----
    // 1: it vanishes where it stands
    public static func Vanish(sys: ref<LFBreach>, npc: ref<NPCPuppet>, shimmer: Bool) -> Void {
        let fx: Int32 = sys.lookVanishFx;
        if LFLook.HasGlitch(fx) {
            LFLook.World(npc.GetGame(), npc.GetWorldPosition(), 0);
            LFLook.Body(npc, sys.lookBodyFx, sys.lookVanishTime + 0.3);
        }
        if LFLook.HasFlash(fx) {
            GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_center");
        }
        if shimmer && LFLook.HasShimmer(fx) {
            LFLook.Shimmer(npc, true);
        }
    }

    // 3: it shows up at its entry point (the dash in starts): glitch in, a leap's dust after a climb; the shimmer goes
    // unless the appear picker keeps it to the landing
    public static func Emerge(sys: ref<LFBreach>, npc: ref<NPCPuppet>, at: Vector4, kind: Int32) -> Void {
        let game: GameInstance = npc.GetGame();
        LFLook.World(game, at, 1);
        LFLook.Body(npc, sys.lookBodyFx, 0.5);
        if kind == 2 {
            LFLook.World(game, at, 2);
        }
        if !LFLook.HasShimmer(sys.lookAppearFx) {
            LFLook.Shimmer(npc, false);
        }
    }

    // 4: it appears where it fights from
    public static func Appear(sys: ref<LFBreach>, npc: ref<NPCPuppet>, at: Vector4, kind: Int32) -> Void {
        let fx: Int32 = sys.lookAppearFx;
        let game: GameInstance = npc.GetGame();
        if LFLook.HasGlitch(fx) {
            LFLook.World(game, at, 1);
            LFLook.Body(npc, sys.lookBodyFx, sys.lookAppearTime + 0.3);
        }
        if kind == 2 && !sys.lookDashIn {
            LFLook.World(game, at, 2);   // came up the wall straight onto its spot
        }
        if LFLook.HasFlash(fx) {
            GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_center");
        }
        LFLook.Shimmer(npc, false);
    }

    // its entry point: lookDashSide m to the left or right of the spot (across her view), on the navmesh, on the spot's
    // level, inside her view, with a clear straight line to the spot; the chain's side first, then the other, then nearer
    public static func Entry(sys: ref<LFBreach>, npc: ref<NPCPuppet>, spot: Vector4, side: Int32, out entry: Vector4) -> Bool {
        let game: GameInstance = npc.GetGame();
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        let cp: Vector4;
        let f: Vector4;
        if !IsDefined(nav) || !LFSeen.Cam(game, cp, f) {
            return false;
        }
        let fl: Float = SqrtF(f.X * f.X + f.Y * f.Y);
        if fl < 0.1 {
            return false;
        }
        let rx: Float = f.Y / fl;
        let ry: Float = -f.X / fl;
        let first: Int32 = side != 0 ? side : (RandF() < 0.5 ? -1 : 1);
        let sides: array<Int32> = [ first, -first ];
        let parts: array<Float> = [ 1.0, 0.75, 0.5 ];
        for s in sides {
            for k in parts {
                let d: Float = sys.lookDashSide * k;
                let want: Vector4 = new Vector4(spot.X + rx * Cast<Float>(s) * d, spot.Y + ry * Cast<Float>(s) * d, spot.Z, 1.0);
                let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.5, npc);
                if Equals(found.status, worldNavigationRequestStatus.OK) && AbsF(found.point.Z - spot.Z) <= 1.5
                    && Vector4.Distance2D(found.point, spot) >= 2.5 && LFSeen.InViewBy(sys, game, found.point, sys.teleportView + 15.0) && !LFStrike.Blocked(game, found.point, spot) {
                    entry = found.point;
                    return true;
                }
            }
        }
        return false;
    }

    // 2: the way it came, as a quick line of afterimages ending at its entry point (it cannot climb - this only draws it).
    // Returns 1 in from the side, 2 up the wall from below, 3 down from above (0 nothing drawn).
    public static func Path(sys: ref<LFBreach>, npc: ref<NPCPuppet>, from: Vector4, entry: Vector4, spot: Vector4, time: Float) -> Int32 {
        let game: GameInstance = npc.GetGame();
        // outward: from the spot to the entry point, else across her view
        let sx: Float = entry.X - spot.X;
        let sy: Float = entry.Y - spot.Y;
        let sl: Float = SqrtF(sx * sx + sy * sy);
        if sl < 0.5 {
            let cp: Vector4;
            let f: Vector4;
            if !LFSeen.Cam(game, cp, f) {
                return 0;
            }
            sx = f.Y;
            sy = -f.X;
            if RandF() < 0.5 {
                sx = -sx;
                sy = -sy;
            }
            sl = SqrtF(sx * sx + sy * sy);
            if sl < 0.1 {
                return 0;
            }
        }
        sx = sx / sl;
        sy = sy / sl;
        let pts: array<Vector4>;
        let kind: Int32 = 1;
        if from.Z < entry.Z - 2.5 {
            // from below: find the drop beside the entry point (the wall under a roof's edge) and climb it
            let foot: Vector4;
            let found: Bool = false;
            let outs: array<Float> = [ 1.5, 3.0, 4.5, 6.0 ];
            for k in outs {
                if !found {
                    let p: Vector4 = new Vector4(entry.X + sx * k, entry.Y + sy * k, entry.Z, 1.0);
                    let tr: TraceResult;
                    let hit: Bool = GameInstance.GetSpatialQueriesSystem(game).SyncRaycastByCollisionGroup(new Vector4(p.X, p.Y, p.Z + 1.0, 1.0),
                        new Vector4(p.X, p.Y, p.Z - 25.0, 1.0), n"Static", tr, true, false);
                    if !hit || tr.position.Z < entry.Z - 2.5 {
                        foot = new Vector4(p.X, p.Y, hit ? tr.position.Z : MaxF(from.Z, entry.Z - 12.0), 1.0);
                        found = true;
                    }
                }
            }
            if !found {
                foot = new Vector4(entry.X + sx * 3.0, entry.Y + sy * 3.0, MaxF(from.Z, entry.Z - 12.0), 1.0);
            }
            ArrayPush(pts, foot);
            ArrayPush(pts, new Vector4(foot.X, foot.Y, entry.Z + 0.8, 1.0));
            ArrayPush(pts, entry);
            kind = 2;
        } else if from.Z > entry.Z + 2.5 {
            ArrayPush(pts, new Vector4(entry.X + sx * 3.0, entry.Y + sy * 3.0, entry.Z + MinF(from.Z - entry.Z, 8.0), 1.0));
            ArrayPush(pts, entry);
            kind = 3;
        } else {
            ArrayPush(pts, new Vector4(entry.X + sx * 6.0, entry.Y + sy * 6.0, entry.Z, 1.0));
            ArrayPush(pts, entry);
        }
        // afterimages every ~1.5 m along the line, at most 14, spread over `time`
        let total: Float = 0.0;
        let j: Int32 = 1;
        while j < ArraySize(pts) {
            total += Vector4.Distance(pts[j - 1], pts[j]);
            j += 1;
        }
        let n: Int32 = Max(3, Min(14, CeilF(total / 1.5)));
        let delays: ref<DelaySystem> = GameInstance.GetDelaySystem(game);
        let c: Int32 = 0;
        while c <= n {
            let at: Float = total * Cast<Float>(c) / Cast<Float>(n);
            let ghost: ref<LFLookGhost> = new LFLookGhost();
            ghost.npc = npc;
            ghost.pos = LFLook.Along(pts, at);
            ghost.kind = c == n ? 1 : 0;
            delays.DelayCallback(ghost, MaxF(0.01, time * Cast<Float>(c) / Cast<Float>(n)), false);
            c += 1;
        }
        sys.lfLookPaths += 1;
        if kind == 2 {
            sys.lfLookClimb += 1;
        } else if kind == 3 {
            sys.lfLookDrop += 1;
        }
        return kind;
    }

    private static func Along(pts: array<Vector4>, at: Float) -> Vector4 {
        let j: Int32 = 1;
        while j < ArraySize(pts) {
            let seg: Float = Vector4.Distance(pts[j - 1], pts[j]);
            if at <= seg || j == ArraySize(pts) - 1 {
                let t: Float = seg > 0.01 ? ClampF(at / seg, 0.0, 1.0) : 1.0;
                return Vector4.Interpolate(pts[j - 1], pts[j], t);
            }
            at -= seg;
            j += 1;
        }
        return pts[ArraySize(pts) - 1];
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        return ", look: teleports dashed in " + IntToString(sys.lfLookDashed) + " / straight " + IntToString(sys.lfLookStraight) + " (paths drawn "
            + IntToString(sys.lfLookPaths) + ": up a wall " + IntToString(sys.lfLookClimb) + ", down " + IntToString(sys.lfLookDrop) + "), trails "
            + IntToString(sys.lfLookTrails) + ", afterimages " + IntToString(sys.lfLookGhosts) + ", Oda's trail fitted " + IntToString(sys.lfLookOda)
            + " / could not " + IntToString(sys.lfLookOdaFail) + ", world effects made " + IntToString(sys.lfLookFxMade) + " / not made "
            + IntToString(sys.lfLookFxNone) + ", shimmer on " + IntToString(sys.lfLookShimmerOn) + " / did not take " + IntToString(sys.lfLookShimmerNone)
            + ", body glitches " + IntToString(sys.lfLookBody) + ", fast moves of Sandevistan owners " + IntToString(sys.lfLookFast) + ", Sandevistan Addons' ghosts asked " + IntToString(sys.lfLookDavid) + " / could not ask "
            + IntToString(sys.lfLookDavidNone) + ", ESDE's ghost fitted " + IntToString(sys.lfLookEsde) + " / could not " + IntToString(sys.lfLookEsdeNone);
    }

    // ---- the menu's test: every effect in turn on one person, so the player can say which ones show. (20:40) 17 steps 2.5 s
    // apart, each named on screen ("Effects test 5/17: ..."); on the person under the crosshair, else the person nearest the
    // crosshair; world effects say whether their file is in the game. Starts 3 s after the menu closes (the delay system waits
    // while the game is paused). The 20:14 test found nobody under the crosshair and showed nothing.
    public static func Test(sys: ref<LFBreach>) -> Void {
        let step: ref<LFLookTest> = new LFLookTest();
        step.sys = sys;
        step.n = 0;
        GameInstance.GetDelaySystem(sys.GetGameInstance()).DelayCallback(step, 3.0, false);
        sys.Event("look test: pressed - 17 effects follow 2.5 s apart, 3 s after the menu closes, each named on screen");
    }

    public static func Say(game: GameInstance, text: String) -> Void {
        let msg: SimpleScreenMessage;
        msg.isShown = true;
        msg.duration = 2.3;
        msg.message = text;
        msg.isInstant = true;
        GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UI_Notifications).SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage,
            ToVariant(msg), true);
    }

    public static func TestName(n: Int32) -> String {
        switch n {
            case 0: return "Blackwall glitch on its body";
            case 1: return "cyberware malfunction on its body";
            case 2: return "electric arcs on its body";
            case 3: return "optics glitch on its body";
            case 4: return "overheat on its body";
            case 5: return "EMP on its body";
            case 6: return "Blackwall impact in the world";
            case 7: return "Blackwall zap in the world";
            case 8: return "electric sparks in the world";
            case 9: return "Johnny's glitch in the world";
            case 10: return "a leap's landing dust";
            case 11: return "cloak shimmer";
            case 12: return "the game's Sandevistan effect on it";
            case 13: return "Oda's trail (body placements)";
            case 14: return "Oda's trail on its meshes";
            case 15: return "ESDE's dash ghost on its meshes";
            case 16: return "Sandevistan Addons' ghost copies";
        }
        return "";
    }

    // what the step before left running
    private static func TestClear(npc: ref<NPCPuppet>, n: Int32) -> Void {
        if n >= 1 && n <= 6 {
            LFLook.BodyOff(npc, LFLook.BodyName(n));
        } else if n == 12 {
            LFLook.Shimmer(npc, false);
        } else if n == 13 {
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"fx_sandevistan_loop");
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"fx_sandevistan_center");
        } else if n == 14 {
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"lf_oda_trail");
            GameObjectEffectHelper.StopEffectEvent(npc, n"lf_oda_trail");
        } else if n == 15 {
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"lf_oda_mesh");
            GameObjectEffectHelper.StopEffectEvent(npc, n"lf_oda_mesh");
        } else if n == 16 {
            GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"lf_esde_ghost");
        } else if n == 17 {
            LFLook.Ghosts(npc, false);
        }
    }

    public static func TestStep(sys: ref<LFBreach>, n: Int32) -> Void {
        let game: GameInstance = sys.GetGameInstance();
        let player: ref<PlayerPuppet> = GetPlayer(game);
        if !IsDefined(player) {
            return;
        }
        if n == 0 {
            let npc0: ref<NPCPuppet> = GameInstance.GetTargetingSystem(game).GetLookAtObject(player, false, false) as NPCPuppet;
            let how: String = "under the crosshair";
            if !IsDefined(npc0) {
                let angle: EulerAngles;
                npc0 = GameInstance.GetTargetingSystem(game).GetObjectClosestToCrosshair(player, angle, TSQ_NPC()) as NPCPuppet;
                how = "nearest the crosshair";
            }
            sys.lookTestNpc = npc0;
            let who: String = "nobody in front of V - world effects played 5 m in front of her";
            if IsDefined(npc0) {
                who = TDBID.ToStringDEBUG(npc0.GetRecordID()) + ", " + how + ", "
                    + IntToString(RoundF(Vector4.Distance(npc0.GetWorldPosition(), player.GetWorldPosition()))) + " m";
            }
            sys.Event("look test: on " + who);
        }
        let npc: ref<NPCPuppet> = sys.lookTestNpc;
        let has: Bool = IsDefined(npc) && npc.IsAttached();
        if has && n > 0 {
            LFLook.TestClear(npc, n);
        }
        let at: Vector4;
        if has {
            at = npc.GetWorldPosition();
        } else {
            let f: Vector4 = player.GetWorldForward();
            let vp: Vector4 = player.GetWorldPosition();
            at = new Vector4(vp.X + f.X * 5.0, vp.Y + f.Y * 5.0, vp.Z, 1.0);
        }
        let what: String = IntToString(n + 1) + "/17 " + LFLook.TestName(n);
        LFLook.Say(game, "Effects test " + what);
        let made: Bool = false;
        let note: String = "";
        if n <= 5 {
            made = has && LFLook.Body(npc, n + 1, 2.2);
        } else if n <= 10 {
            let kind: Int32 = n <= 9 ? n + 4 : 2;   // 10-13 the world choices, 2 the dust
            let p: Vector4 = new Vector4(at.X, at.Y, at.Z + (n <= 9 ? 1.0 : 0.0), 1.0);
            note = LFLook.Exists(LFLook.WorldPath(game, kind)) ? ", file found" : ", FILE NOT FOUND";
            made = LFLook.World(game, p, kind);
        } else if n == 11 {
            if has {
                npc.m_lfShimmer = false;
                LFLook.Shimmer(npc, true);
                made = StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BlinkShimmer");
            }
        } else if n == 12 {
            if has {
                GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_center");
                GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_loop");
                made = true;
            }
        } else if n == 13 || n == 14 {
            if has {
                made = LFLook.OdaFit(sys, npc);
                if made {
                    GameObjectEffectHelper.StartEffectEvent(npc, n == 13 ? n"lf_oda_trail" : n"lf_oda_mesh");
                }
                note = ", meshes " + IntToString(ArraySize(LFLook.Meshes(npc)));
            }
        } else if n == 15 {
            note = LFLook.Exists(r"v_ghost_dummy_body\\colors\\esde_dash_0_1.effect") ? ", ESDE found" : ", ESDE NOT FOUND";
            if has {
                made = LFLook.EsdeFit(sys, npc);
                if made {
                    GameObjectEffectHelper.StartEffectEvent(npc, n"lf_esde_ghost");
                    let again: ref<LFLookEsdeAgain> = new LFLookEsdeAgain();
                    again.npc = npc;
                    again.left = 5;
                    GameInstance.GetDelaySystem(game).DelayCallback(again, 0.4, false);
                }
            }
        } else if n == 16 {
            if has {
                made = LFLook.Ghosts(npc, true);
                note = made ? "" : " (Sandevistan Addons not reached)";
            }
        }
        sys.Event("look test " + what + " - " + (made ? "made" : "NOT made") + note);
        if n < 16 {
            let next: ref<LFLookTest> = new LFLookTest();
            next.sys = sys;
            next.n = n + 1;
            GameInstance.GetDelaySystem(game).DelayCallback(next, 2.5, false);
        } else {
            let last: ref<LFLookTestEnd> = new LFLookTestEnd();
            last.sys = sys;
            GameInstance.GetDelaySystem(game).DelayCallback(last, 2.5, false);
        }
    }
}

// (20:40) the test's end: the ghosts off, the counters written
public class LFLookTestEnd extends DelayCallback {
    public let sys: wref<LFBreach>;

    public func Call() -> Void {
        let sys: ref<LFBreach> = this.sys;
        if !IsDefined(sys) {
            return;
        }
        let npc: ref<NPCPuppet> = sys.lookTestNpc;
        if IsDefined(npc) && npc.IsAttached() {
            LFLook.Ghosts(npc, false);
        }
        LFLook.Say(sys.GetGameInstance(), "Effects test done");
        sys.Event("look test: done" + LFLook.Line(sys));
    }
}

// (20:40) ESDE's ghost is one dash long: fired a few more times in the test
public class LFLookEsdeAgain extends DelayCallback {
    public let npc: wref<NPCPuppet>;
    public let left: Int32;

    public func Call() -> Void {
        let npc: ref<NPCPuppet> = this.npc;
        if !IsDefined(npc) || !npc.IsAttached() || this.left <= 0 {
            return;
        }
        GameObjectEffectHelper.StartEffectEvent(npc, n"lf_esde_ghost");
        let again: ref<LFLookEsdeAgain> = new LFLookEsdeAgain();
        again.npc = npc;
        again.left = this.left - 1;
        GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(again, 0.4, false);
    }
}

public class LFLookTest extends DelayCallback {
    public let sys: wref<LFBreach>;
    public let n: Int32;

    public func Call() -> Void {
        let sys: ref<LFBreach> = this.sys;
        if IsDefined(sys) {
            LFLook.TestStep(sys, this.n);
        }
    }
}

// a world effect we keep: its loop let go at `life`, then cut 1.5 s later
public class LFLookFxEnd extends DelayCallback {
    public let fx: wref<FxInstance>;   // (12-13) weak: LFBreach.lookFxHeld is the one strong holder
    public let cut: Bool;

    public func Call() -> Void {
        let fx: ref<FxInstance> = this.fx;
        if !IsDefined(fx) {
            return;
        }
        if this.cut {
            fx.Kill();
            LFLook.LetGo(fx);
            return;
        }
        fx.BreakLoop();
        let end: ref<LFLookFxEnd> = new LFLookFxEnd();
        end.fx = this.fx;
        end.cut = true;
        GameInstance.GetDelaySystem(GetGameInstance()).DelayCallback(end, 1.5, false);
    }
}

// one afterimage of a drawn path
public class LFLookGhost extends DelayCallback {
    public let npc: wref<NPCPuppet>;
    public let pos: Vector4;
    public let kind: Int32;

    public func Call() -> Void {
        let npc: ref<NPCPuppet> = this.npc;
        if IsDefined(npc) && npc.IsAttached() {
            LFLook.World(npc.GetGame(), this.pos, this.kind);
        }
    }
}

// (20:40) a body glitch stopped after its time
public class LFLookBodyEnd extends DelayCallback {
    public let npc: wref<NPCPuppet>;
    public let name: CName;

    public func Call() -> Void {
        let npc: ref<NPCPuppet> = this.npc;
        if IsDefined(npc) && NotEquals(npc.m_lfBodyName, this.name) {
            LFLook.BodyOff(npc, this.name);
        }
    }
}

// Oda's trail cut after its loop was let go
public class LFLookStop extends DelayCallback {
    public let npc: wref<NPCPuppet>;

    public func Call() -> Void {
        let npc: ref<NPCPuppet> = this.npc;
        if IsDefined(npc) && npc.IsAttached() && !npc.m_lfTrailOn {
            GameObjectEffectHelper.StopEffectEvent(npc, n"lf_oda_trail");
            GameObjectEffectHelper.StopEffectEvent(npc, n"lf_oda_mesh");
            GameObjectEffectHelper.StopEffectEvent(npc, n"lf_esde_ghost");
        }
    }
}

@addField(NPCPuppet)
public let m_lfTrailOn: Bool;       // (12-06 19:50) Look.reds: a trail runs
@addField(NPCPuppet)
public let m_lfTrailUntil: Float;
@addField(NPCPuppet)
public let m_lfTrailFx: Int32;      // ... the trail picker when it started
@addField(NPCPuppet)
public let m_lfGhostAt: Float;
@addField(NPCPuppet)
public let m_lfGhostPos: Vector4;
@addField(NPCPuppet)
public let m_lfOdaFit: Int32;       // ... Oda's trail on its effect list: 0 not tried, 1 yes, -1 could not
@addField(NPCPuppet)
public let m_lfShimmer: Bool;       // ... our cloak shimmer on it
@addField(NPCPuppet)
public let m_lfLookKind: Int32;     // ... a blink's drawn path: 0 none, 1 side, 2 up a wall, 3 down
@addField(NPCPuppet)
public let m_lfLookUntil: Float;    // ... a blink's dash in ends by
@addField(NPCPuppet)
public let m_lfLookDashed: Bool;
@addField(NPCPuppet)
public let m_lfOdaFx: ref<FxInstance>;
@addField(NPCPuppet)
public let m_lfEsdeFit: Int32;      // (12-06 20:40) ESDE's ghost on its meshes: 0 not tried, 1 yes, -1 could not
@addField(NPCPuppet)
public let m_lfEsdeAt: Float;
@addField(NPCPuppet)
public let m_lfDavid: Bool;         // ... Sandevistan Addons asked to draw its ghosts
@addField(NPCPuppet)
public let m_lfSandyOwn: Int32;     // (12-07 00:30) owns a Sandevistan: 0 not read yet, 1 yes, -1 no
@addField(NPCPuppet)
public let m_lfFastPos: Vector4;    // ... where it was on the last 0.1 s tick, and when
@addField(NPCPuppet)
public let m_lfFastAt: Float;
@addField(NPCPuppet)
public let m_lfDavidFx: Bool;       // (21:40) ... through its Sandevistan entry (our effect record counted as running)
@addField(NPCPuppet)
public let m_lfBodyName: CName;     // ... the body glitch running through its trail   // (12-06 20:00) Oda's trail spawned in the world, moved with it
