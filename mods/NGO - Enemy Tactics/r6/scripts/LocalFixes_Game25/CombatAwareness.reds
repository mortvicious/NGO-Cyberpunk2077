// Combat Awareness - game-side helpers for the CET mod "CombatAwareness"
// Part of "Local Fixes - Game 2.5 compatibility".
//   Scan()         nearby NPCs that are noticing V, for the directional attention indicator
//   CancelCombat() force V out of a stuck combat (FenixRebirth's ClearCombat recipe, without invisibility)

// (2026-12-03 23:45) One pass of the squad look, written on the puppet itself. The look's two searches and its two
// lists were merged with ArrayContains over a list of ids: with 100-128 characters on a crowded street that is up to
// ~16,000 id comparisons a second, and the squad check was measured at 1.0-1.4 ms (peak 3.1) there against 0.3-0.8 ms
// in a building. One number on the puppet answers "already in this pass?" at once. The stamp counts up per pass and
// carries the generation, so a puppet from before a load cannot look as if it had been seen in this one. 0 is never a
// stamp: every other caller of the search (the HUD) keeps the old id comparison.
@addField(ScriptedPuppet)
public let m_lfLookStamp: Int32;

public abstract class LFCombatAwareness {

    // Living NPCs within maxDistance whose detection of V is at least minDetection (0-100).
    // Returned packed as [x, y, z, detection] per NPC so CET can read it as a flat number list.
    public static func Scan(player: ref<PlayerPuppet>, maxDistance: Float, minDetection: Float) -> array<Float> {
        let out: array<Float>;
        let npcs: array<ref<ScriptedPuppet>> = LFCombatAwareness.Nearby(player, maxDistance);
        if ArraySize(npcs) == 0 {
            return out;
        }
        let pid: EntityID = player.GetEntityID();
        let i: Int32 = 0;
        while i < ArraySize(npcs) {
            let senses: ref<SenseComponent> = npcs[i].GetSensesComponent();
            if IsDefined(senses) {
                let d: Float = senses.GetDetection(pid);
                if d >= minDetection {
                    let p: Vector4 = npcs[i].GetWorldPosition();
                    ArrayPush(out, p.X);
                    ArrayPush(out, p.Y);
                    ArrayPush(out, p.Z);
                    ArrayPush(out, d);
                }
            }
            i += 1;
        }
        return out;
    }

    // Where V is headed, for the bodycam compass: [x, y, z, kind] - kind 2 = manual waypoint,
    // 1 = tracked quest objective (its nearest pin). Empty when nothing is tracked.
    public static func Objective(player: ref<PlayerPuppet>) -> array<Float> {
        let out: array<Float>;
        if !IsDefined(player) {
            return out;
        }
        let game: GameInstance = player.GetGame();
        let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(game);
        if !IsDefined(ms) {
            return out;
        }
        let manual: NewMappinID = ms.GetManuallyTrackedMappinID();
        if manual.value != 0ul {
            let pins: array<ref<IMappin>>;
            ms.GetMappins(gamemappinsMappinTargetType.Map, pins);
            for pin in pins {
                if IsDefined(pin) && pin.GetNewMappinID().value == manual.value {
                    let wp: Vector4 = pin.GetWorldPosition();
                    ArrayPush(out, wp.X);
                    ArrayPush(out, wp.Y);
                    ArrayPush(out, wp.Z);
                    ArrayPush(out, 2.0);
                    return out;
                }
            }
        }
        let journal: ref<JournalManager> = GameInstance.GetJournalManager(game);
        if IsDefined(journal) {
            let tracked: ref<JournalQuestObjectiveBase> = journal.GetTrackedEntry() as JournalQuestObjectiveBase;
            if IsDefined(tracked) {
                let positions: array<Vector3>;
                if ms.GetQuestMappinPositionsByObjective(Cast<Uint32>(journal.GetEntryHash(tracked)), positions) {
                    let here: Vector4 = player.GetWorldPosition();
                    let best: Float = -1.0;
                    let bestPos: Vector4;
                    for p3 in positions {
                        let p: Vector4 = Vector4.Vector3To4(p3);
                        let d: Float = Vector4.Distance(here, p);
                        if best < 0.0 || d < best {
                            best = d;
                            bestPos = p;
                        }
                    }
                    if best >= 0.0 {
                        ArrayPush(out, bestPos.X);
                        ArrayPush(out, bestPos.Y);
                        ArrayPush(out, bestPos.Z);
                        ArrayPush(out, 1.0);
                    }
                }
            }
        }
        return out;
    }

    // V's own vehicle pin (the car / bike icon on the map), for the compass: [x, y, z] or empty.
    public static func PlayerVehicle(player: ref<PlayerPuppet>) -> array<Float> {
        let out: array<Float>;
        if !IsDefined(player) {
            return out;
        }
        let ms: ref<MappinSystem> = GameInstance.GetMappinSystem(player.GetGame());
        if !IsDefined(ms) {
            return out;
        }
        let pins: array<ref<IMappin>>;
        ms.GetMappins(gamemappinsMappinTargetType.Map, pins);
        for pin in pins {
            if IsDefined(pin) && Equals(pin.GetVariant(), gamedataMappinVariant.VehicleVariant) {
                let p: Vector4 = pin.GetWorldPosition();
                ArrayPush(out, p.X);
                ArrayPush(out, p.Y);
                ArrayPush(out, p.Z);
                return out;
            }
        }
        return out;
    }

    // Clears every hostile's threat on V and V's own threat list, then leaves combat.
    // Returns how many NPCs were reset, or -1 if V is dead / missing.
    public static func CancelCombat(player: ref<PlayerPuppet>) -> Int32 {
        if !IsDefined(player) || player.IsDead() {
            return -1;
        }
        let game: GameInstance = player.GetGame();
        let reset: array<EntityID>;

        let ttc: ref<TargetTrackerComponent> = player.GetTargetTrackerComponent();
        if IsDefined(ttc) {
            let threats: array<TrackedLocation> = ttc.GetHostileThreats(false);
            let j: Int32 = 0;
            while j < ArraySize(threats) {
                LFCombatAwareness.Calm(threats[j].entity as ScriptedPuppet, player, reset);
                j += 1;
            }
        }
        // Enemies that lock onto V without being on V's own list (the usual "stuck combat" cause).
        let pid: EntityID = player.GetEntityID();
        let npcs: array<ref<ScriptedPuppet>> = LFCombatAwareness.Nearby(player, 150.0);
        let i: Int32 = 0;
        while i < ArraySize(npcs) {
            let senses: ref<SenseComponent> = npcs[i].GetSensesComponent();
            if IsDefined(senses) && senses.GetDetection(pid) >= 100.0 {
                LFCombatAwareness.Calm(npcs[i], player, reset);
            }
            i += 1;
        }

        if IsDefined(ttc) {
            ttc.ClearThreats();
        }
        StatusEffectHelper.RemoveStatusEffect(player, t"BaseStatusEffect.InCombat");
        GameInstance.GetAudioSystem(game).NotifyGameTone(n"LeaveCombat");
        FastTravelSystem.RemoveFastTravelLock(n"InCombat", game);
        player.SetWarningMessage("Combat cleared - " + ToString(ArraySize(reset)) + " enemies reset");
        return ArraySize(reset);
    }

    private static func Calm(npc: ref<ScriptedPuppet>, player: ref<PlayerPuppet>, out reset: array<EntityID>) -> Void {
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ArrayContains(reset, npc.GetEntityID()) {
            return;
        }
        let ntc: ref<TargetTrackerComponent> = npc.GetTargetTrackerComponent();
        if IsDefined(ntc) {
            ntc.DeactivateThreat(player);
        }
        StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.MemoryWipeExitCombat");
        ArrayPush(reset, npc.GetEntityID());
    }

    // ---- V's status effects, as plain numbers and text ----
    // Why these exist (crash of 2026-12-01 18:55:49, access violation at Cyberpunk2077.exe+0x260dc2e, in a free):
    // the Lua side used to ask the game for V's status effects and got the effect OBJECTS. Lua keeps what it is
    // handed until its memory sweep - seconds or minutes. An effect that ran out in that time was by then held
    // only by Lua, and the sweep destroying it crashed the game: MBAIBridge's V check at 18:55:25 listed an effect
    // with 23.7 s left, it ran out at 18:55:48.7, the crash came 0.9 s later, out of Lua's sweep.
    // Here the objects never leave the script: they are read and let go inside the call.

    // [seconds left, full length] of the first effect on V that carries this tag; empty when there is none.
    public static func EffectTimes(player: ref<PlayerPuppet>, tag: CName) -> array<Float> {
        let out: array<Float>;
        if !IsDefined(player) || !player.IsAttached() {
            return out;
        }
        let effects: array<ref<StatusEffect>>;
        GameInstance.GetStatusEffectSystem(player.GetGame()).GetAppliedEffectsWithTag(player.GetEntityID(), tag, effects);
        if ArraySize(effects) > 0 && IsDefined(effects[0]) {
            ArrayPush(out, effects[0].GetRemainingDuration());
            ArrayPush(out, effects[0].GetTotalDuration());
        }
        return out;
    }

    // One line per status effect on V: "<record>  left <seconds> s" (-1 = no clock). For MBAIBridge's vcheck.txt.
    public static func EffectLines(player: ref<PlayerPuppet>) -> array<String> {
        let out: array<String>;
        if !IsDefined(player) || !player.IsAttached() {
            return out;
        }
        let effects: array<ref<StatusEffect>>;
        GameInstance.GetStatusEffectSystem(player.GetGame()).GetAppliedEffects(player.GetEntityID(), effects);
        for effect in effects {
            if IsDefined(effect) && IsDefined(effect.GetRecord()) {
                ArrayPush(out, TDBID.ToStringDEBUG(effect.GetRecord().GetID()) + "  left " + FloatToStringPrec(effect.GetRemainingDuration(), 1) + " s");
            }
        }
        return out;
    }

    // living NPCs near V (used by LFCorpIntel)
    public static func NearbyPuppets(player: ref<PlayerPuppet>, maxDistance: Float) -> array<ref<ScriptedPuppet>> {
        return LFCombatAwareness.Collect(player, maxDistance, false);
    }

    // (2026-12-03) the squad look's two searches: living characters near V, then the hostile ones from farther out.
    // Both mark what they hand back with the pass's stamp, so the second only returns what the first did not.
    public static func StampedPuppets(player: ref<PlayerPuppet>, maxDistance: Float, stamp: Int32) -> array<ref<ScriptedPuppet>> {
        return LFCombatAwareness.Query(player, maxDistance, TSF_NPC(), false, stamp);
    }

    public static func StampedHostiles(player: ref<PlayerPuppet>, maxDistance: Float, stamp: Int32) -> array<ref<ScriptedPuppet>> {
        return LFCombatAwareness.Query(player, maxDistance, TSF_EnemyNPC(), false, stamp);
    }

    // NPCs near V, the dead included (bodies, for the situation report)
    public static func NearbyWithDead(player: ref<PlayerPuppet>, maxDistance: Float) -> array<ref<ScriptedPuppet>> {
        return LFCombatAwareness.Collect(player, maxDistance, true);
    }

    // living characters hostile to V only (Squad.reds): on a crowded street the general search stops at 128 (seen twice
    // on 2026-12-01 23:42 and 23:48), and a fighter can be among those left out
    public static func NearbyHostiles(player: ref<PlayerPuppet>, maxDistance: Float) -> array<ref<ScriptedPuppet>> {
        return LFCombatAwareness.Query(player, maxDistance, TSF_EnemyNPC(), false);
    }

    private static func Nearby(player: ref<PlayerPuppet>, maxDistance: Float) -> array<ref<ScriptedPuppet>> {
        return LFCombatAwareness.Collect(player, maxDistance, false);
    }

    private static func Collect(player: ref<PlayerPuppet>, maxDistance: Float, withDead: Bool) -> array<ref<ScriptedPuppet>> {
        if withDead {
            return LFCombatAwareness.Query(player, maxDistance, TSF_And(TSF_All(TSFMV.Obj_Puppet), TSF_Not(TSFMV.Obj_Player)), true);
        }
        return LFCombatAwareness.Query(player, maxDistance, TSF_NPC(), false);
    }

    private static func Query(player: ref<PlayerPuppet>, maxDistance: Float, filter: TargetSearchFilter, withDead: Bool, opt stamp: Int32) -> array<ref<ScriptedPuppet>> {
        let out: array<ref<ScriptedPuppet>>;
        if !IsDefined(player) {
            return out;
        }
        let query: TargetSearchQuery;
        query.testedSet = TargetingSet.Complete;
        // Characters only (2026-12-01 21:10). It was TSF_Not(Obj_Player) - everything that can be targeted, cars and
        // devices included - and on a crowded street the people were crowded out: a squad of 7 Tyger Claws was
        // "0 looked at". TSF_NPC is the game's own filter (living puppets, not the player); with the dead: puppets.
        query.searchFilter = filter;
        query.maxDistance = maxDistance;
        query.filterObjectByDistance = true;
        query.includeSecondaryTargets = false;
        query.ignoreInstigator = true;
        let parts: array<TS_TargetPartInfo>;
        GameInstance.GetTargetingSystem(player.GetGame()).GetTargetParts(player, query, parts);
        let seen: array<EntityID>;
        let i: Int32 = 0;
        while i < ArraySize(parts) {
            let component: ref<TargetingComponent> = TS_TargetPartInfo.GetComponent(parts[i]);
            if IsDefined(component) {
                let npc: ref<ScriptedPuppet> = component.GetEntity() as ScriptedPuppet;
                // Attached first (crash of 2026-12-01 01:20: a Lua call four script levels deep ended in the game
                // reading from a null game reference - what GetGame() hands back on an entity that is leaving the
                // world, and IsDead() starts with GetGame()). Nothing is asked of an entity that is not attached.
                if IsDefined(npc) && npc.IsAttached() && (withDead || !npc.IsDead()) {
                    if stamp != 0 {
                        if npc.m_lfLookStamp != stamp {
                            npc.m_lfLookStamp = stamp;
                            ArrayPush(out, npc);
                        }
                    } else if !ArrayContains(seen, npc.GetEntityID()) {
                        ArrayPush(seen, npc.GetEntityID());
                        ArrayPush(out, npc);
                    }
                }
            }
            i += 1;
        }
        return out;
    }
}
