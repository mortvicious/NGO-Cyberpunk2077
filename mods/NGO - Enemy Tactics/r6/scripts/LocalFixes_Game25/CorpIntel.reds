// Faction intel - game side of the corporate / System Reaper bodycam designs of the CET mod "CombatAwareness".
// Part of "Local Fixes - Game 2.5 compatibility".
//
//   Track()  living members of the chosen factions near V, with what the overlay needs to read them
//            (state, faction, health, armour, rank, weapon class, netrunner / boss, level), and marks them:
//              mark 1 = map pin  (minimap + world) - MappinSystem.RegisterMappinWithObject with
//                       Mappins.DefaultStaticMappin / HuntForPsychoVariant on "poi_mappin" (as Max-Tac Merc)
//              mark 2 = outline  - ForceVisionApperanceEvent with our own FocusForcedHighlightData, removed with
//                       the same data (as Preem Night Vision's thermal outlines). Line of sight only unless
//                       "through walls"; "glow" pulses it now and then instead of keeping it on.
//   Harvest() how many tracked hostiles went down near V this session.
//   LFQuickDeck.Deck()  V's quickhack deck as QuickhackData (title + icon), for the QuickHack bar's standby.

public class LFIntelMark extends IScriptable {
    public let id: EntityID;
    public let obj: wref<GameObject>;
    public let pin: NewMappinID;
    public let data: ref<FocusForcedHighlightData>;
    public let lit: Bool;
    public let phase: Int32;
}

public class LFCorpIntel extends ScriptableSystem {
    private let m_marks: array<ref<LFIntelMark>>;
    private let m_hostile: array<EntityID>;
    private let m_harvest: Int32;
    private let m_key: String;
    private let m_tick: Int32;
    private let m_lastId: EntityID;
    private let m_lastSet: Bool;

    private final func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
        ArrayClear(this.m_marks);
        ArrayClear(this.m_hostile);
        this.m_harvest = 0;
        this.m_key = "";
        this.m_lastSet = false;
    }

    public func Harvest() -> Int32 = this.m_harvest;
    public func MarkCount() -> Int32 = ArraySize(this.m_marks);

    // Index of the NPC's affiliation in the comma-separated list ("Arasaka,Maelstrom,Hostile,~,TygerClaws,..."),
    // -1 if it isn't tracked. Names before "~" are tracked; "Hostile" there tracks anyone hostile to V. Names
    // after "~" are for display only: a hostile tracked through "Hostile" reports its own affiliation's index
    // when that is listed there, so the overlay can name it.
    private static func FactionIndex(npc: ref<ScriptedPuppet>, names: array<String>, hostile: Bool) -> Int32 {
        let aff: String = "";
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            aff = EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        let sep: Int32 = ArraySize(names);
        let hostileAt: Int32 = -1;
        let i: Int32 = 0;
        while i < ArraySize(names) {
            if Equals(names[i], "~") {
                sep = i;
                break;
            }
            if NotEquals(aff, "") && Equals(names[i], aff) {
                return i;
            }
            if Equals(names[i], "Hostile") {
                hostileAt = i;
            }
            i += 1;
        }
        if !hostile || hostileAt < 0 {
            return -1;
        }
        i = sep + 1;
        while i < ArraySize(names) {
            if NotEquals(aff, "") && Equals(names[i], aff) {
                return i;
            }
            i += 1;
        }
        return hostileAt;
    }

    // our own rank scale: 0 trash / weak, 1 normal, 2 rare / officer, 3 elite, 4 boss, 5 MaxTac
    private static func Rank(r: gamedataNPCRarity) -> Float {
        if Equals(r, gamedataNPCRarity.MaxTac) { return 5.0; }
        if Equals(r, gamedataNPCRarity.Boss) { return 4.0; }
        if Equals(r, gamedataNPCRarity.Elite) { return 3.0; }
        if Equals(r, gamedataNPCRarity.Rare) || Equals(r, gamedataNPCRarity.Officer) { return 2.0; }
        if Equals(r, gamedataNPCRarity.Normal) { return 1.0; }
        return 0.0;
    }

    // Per member, 11 numbers: x, y, z, state (0 calm, 1 noticing V, 2 hostile), faction index, health 0..1,
    // armour, rank (see Rank), weapon (0 none, 1 melee, 2 ranged), flags (1 netrunner, 2 boss, 4 sees through optical camo),
    // level. mark: 0 none, 1 pin, 2 outline. color: 0 white, 1 pale gold, 2 red, 3 aqua, 4 violet.
    public func Track(player: ref<PlayerPuppet>, maxDistance: Float, factions: String, mark: Int32, throughWalls: Bool, color: Int32, glow: Bool) -> array<Float> {
        let out: array<Float>;
        let keep: array<EntityID>;
        let hostileNow: array<EntityID>;
        if !IsDefined(player) {
            return out;
        }
        let game: GameInstance = player.GetGame();
        // a different mark setting: take every mark off and start again
        let key: String = IntToString(mark) + "|" + IntToString(color) + "|" + BoolToString(throughWalls) + "|" + BoolToString(glow) + "|" + factions;
        if NotEquals(key, this.m_key) {
            this.ClearAll(player);
            this.m_key = key;
        }
        this.m_tick += 1;
        let names: array<String> = StrSplit(factions, ",");
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let pools: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(game);
        let pid: EntityID = player.GetEntityID();
        let npcs: array<ref<ScriptedPuppet>> = LFCombatAwareness.NearbyPuppets(player, maxDistance);
        for npc in npcs {
            if IsDefined(npc) && npc.IsAttached() && !ScriptedPuppet.IsDefeated(npc) && !ScriptedPuppet.IsUnconscious(npc) {
                let hostile: Bool = Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile);
                let fi: Int32 = LFCorpIntel.FactionIndex(npc, names, hostile);
                if fi >= 0 {
                    let id: EntityID = npc.GetEntityID();
                    let sid: StatsObjectID = Cast<StatsObjectID>(id);
                    let p: Vector4 = npc.GetWorldPosition();
                    let state: Float = 0.0;
                    if hostile {
                        state = 2.0;
                        ArrayPush(hostileNow, id);
                    } else {
                        let senses: ref<SenseComponent> = npc.GetSensesComponent();
                        if IsDefined(senses) && senses.GetDetection(pid) >= 1.0 {
                            state = 1.0;
                        }
                    }
                    let weapon: Float = 0.0;
                    let w: ref<WeaponObject> = ScriptedPuppet.GetWeaponRight(npc);
                    if IsDefined(w) {
                        weapon = WeaponObject.IsMelee(w.GetItemID()) ? 1.0 : 2.0;
                    }
                    let flags: Float = 0.0;
                    let np: ref<NPCPuppet> = npc as NPCPuppet;
                    if IsDefined(np) {
                        if np.IsNetrunnerPuppet() {
                            flags += 1.0;
                        }
                        if np.IsBoss() {
                            flags += 2.0;
                        }
                    }
                    // 4: sees through optical camo (the game's own ability; System Reaper's shroud warns of it)
                    if stats.GetStatBoolValue(sid, gamedataStatType.CanSeeThroughOpticalCamos) {
                        flags += 4.0;
                    }
                    ArrayPush(out, p.X);
                    ArrayPush(out, p.Y);
                    ArrayPush(out, p.Z);
                    ArrayPush(out, state);
                    ArrayPush(out, Cast<Float>(fi));
                    ArrayPush(out, pools.GetStatPoolValue(sid, gamedataStatPoolType.Health, true) / 100.0);
                    ArrayPush(out, stats.GetStatValue(sid, gamedataStatType.Armor));
                    ArrayPush(out, LFCorpIntel.Rank(npc.GetNPCRarity()));
                    ArrayPush(out, weapon);
                    ArrayPush(out, flags);
                    ArrayPush(out, stats.GetStatValue(sid, gamedataStatType.PowerLevel));
                    ArrayPush(keep, id);
                    if mark > 0 {
                        this.Mark(player, npc, mark, throughWalls, color, glow);
                    }
                }
            }
        }
        // hostiles from the last pass that are now down count as harvested
        for hid in this.m_hostile {
            if !ArrayContains(hostileNow, hid) {
                let gone: ref<ScriptedPuppet> = GameInstance.FindEntityByID(game, hid) as ScriptedPuppet;
                if IsDefined(gone) && gone.IsAttached() && (gone.IsDead() || ScriptedPuppet.IsDefeated(gone) || ScriptedPuppet.IsUnconscious(gone)) {
                    this.m_harvest += 1;
                }
            }
        }
        this.m_hostile = hostileNow;
        this.Prune(player, keep, mark);
        return out;
    }

    private func Find(id: EntityID) -> Int32 {
        let i: Int32 = 0;
        while i < ArraySize(this.m_marks) {
            if this.m_marks[i].id == id {
                return i;
            }
            i += 1;
        }
        return -1;
    }

    private static func MakeData(player: ref<PlayerPuppet>, color: Int32, throughWalls: Bool) -> ref<FocusForcedHighlightData> {
        let data = new FocusForcedHighlightData();
        data.sourceID = player.GetEntityID();
        data.sourceName = n"LocalFixes.Reaper";
        switch color {
            case 1:
                data.highlightType = EFocusForcedHighlightType.QUEST;
                data.outlineType = EFocusOutlineType.QUEST;
                break;
            case 2:
                data.highlightType = EFocusForcedHighlightType.HOSTILE;
                data.outlineType = EFocusOutlineType.HOSTILE;
                break;
            case 3:
                data.highlightType = EFocusForcedHighlightType.CLUE;
                data.outlineType = EFocusOutlineType.CLUE;
                break;
            case 4:
                data.highlightType = EFocusForcedHighlightType.ENEMY_NETRUNNER;
                data.outlineType = EFocusOutlineType.ENEMY_NETRUNNER;
                break;
            default:
                data.highlightType = EFocusForcedHighlightType.DISTRACTION;
                data.outlineType = EFocusOutlineType.DISTRACTION;
        }
        data.priority = EPriority.VeryLow;
        data.inTransitionTime = 0.6;
        data.outTransitionTime = 0.9;
        data.isSavable = false;
        data.isRevealed = throughWalls;
        return data;
    }

    private func SendOutline(m: ref<LFIntelMark>, player: ref<PlayerPuppet>, apply: Bool) {
        let ev = new ForceVisionApperanceEvent();
        ev.forcedHighlight = m.data;
        ev.apply = apply;
        if IsDefined(m.obj) {
            m.obj.QueueEvent(ev);
        } else {
            player.QueueEventForEntityID(m.id, ev);
        }
        m.lit = apply;
    }

    private func Mark(player: ref<PlayerPuppet>, npc: ref<ScriptedPuppet>, mark: Int32, throughWalls: Bool, color: Int32, glow: Bool) {
        let i: Int32 = this.Find(npc.GetEntityID());
        let m: ref<LFIntelMark>;
        if i < 0 {
            m = new LFIntelMark();
            m.id = npc.GetEntityID();
            m.obj = npc;
            m.phase = ArraySize(this.m_marks) % 7;
            if mark == 1 {
                let pd: MappinData;
                pd.mappinType = t"Mappins.DefaultStaticMappin";
                pd.variant = gamedataMappinVariant.HuntForPsychoVariant;
                pd.active = true;
                pd.visibleThroughWalls = throughWalls;
                m.pin = GameInstance.GetMappinSystem(npc.GetGame()).RegisterMappinWithObject(pd, npc, n"poi_mappin", new Vector3(0.0, 0.0, 2.0));
                if m.pin.value == 0ul {
                    return;
                }
            } else {
                m.data = LFCorpIntel.MakeData(player, color, throughWalls);
            }
            ArrayPush(this.m_marks, m);
        } else {
            m = this.m_marks[i];
        }
        if mark == 2 && IsDefined(m.data) {
            // glow: lit for one pass (about a second, plus the fade) every 7 passes, staggered per NPC
            let want: Bool = true;
            if glow {
                want = (this.m_tick + m.phase) % 7 == 0;
            }
            if NotEquals(want, m.lit) {
                this.SendOutline(m, player, want);
            }
        }
    }

    private func Unmark(player: ref<PlayerPuppet>, m: ref<LFIntelMark>) {
        if m.pin.value != 0ul {
            GameInstance.GetMappinSystem(player.GetGame()).UnregisterMappin(m.pin);
        }
        if IsDefined(m.data) && m.lit {
            this.SendOutline(m, player, false);
        }
    }

    private func Prune(player: ref<PlayerPuppet>, keep: array<EntityID>, mark: Int32) {
        let i: Int32 = ArraySize(this.m_marks) - 1;
        while i >= 0 {
            if mark == 0 || !ArrayContains(keep, this.m_marks[i].id) {
                this.Unmark(player, this.m_marks[i]);
                ArrayErase(this.m_marks, i);
            }
            i -= 1;
        }
    }

    // What is going on around V, as short records "kind|a|b|n1|n2":
    //   war|A|B|nA|nB    two affiliations in combat and hostile to each other (A, B gamedataAffiliation names)
    //   onv|A||n|        n of affiliation A in combat against V
    //   maxtac||n||  ncpd||n||  panic||n||  bodies||n||   (MaxTac / NCPD units around, civilians in fear, dead)
    //   vip|Name|A||     a boss / high-value target nearby (display name, affiliation)
    public func Situation(player: ref<PlayerPuppet>, maxDistance: Float) -> array<String> {
        let out: array<String>;
        if !IsDefined(player) {
            return out;
        }
        let affs: array<String>;          // per fighter
        let fighters: array<ref<NPCPuppet>>;
        let onV: array<String>;
        let onVn: array<Int32>;
        let maxtac: Int32 = 0;
        let ncpd: Int32 = 0;
        let panic: Int32 = 0;
        let bodies: Int32 = 0;
        let vipDone: Bool = false;
        let all: array<ref<ScriptedPuppet>> = LFCombatAwareness.NearbyWithDead(player, maxDistance);
        for sp in all {
            let np: ref<NPCPuppet> = sp as NPCPuppet;
            if IsDefined(np) && np.IsAttached() {
                if np.IsDead() {
                    bodies += 1;
                } else if !ScriptedPuppet.IsDefeated(np) {
                    let aff: String = "Unaffiliated";
                    let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(np.GetRecordID());
                    if IsDefined(rec) && IsDefined(rec.Affiliation()) {
                        aff = EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
                    }
                    let rarity: gamedataNPCRarity = np.GetNPCRarity();
                    if Equals(rarity, gamedataNPCRarity.MaxTac) {
                        maxtac += 1;
                    } else if Equals(aff, "NCPD") {
                        ncpd += 1;
                    }
                    // (a street gang member that is in a fight is a fighter, not a bystander)
                    let civ: Bool = (np.IsCharacterCivilian() || np.IsCrowd()) && !NPCPuppet.IsInCombat(np);
                    if civ && Equals(np.GetHighLevelStateFromBlackboard(), gamedataNPCHighLevelState.Fear) {
                        panic += 1;
                    }
                    if !vipDone && (np.IsBoss() || Equals(rarity, gamedataNPCRarity.Boss)) {
                        vipDone = true;
                        ArrayPush(out, "vip|" + np.GetDisplayName() + "|" + aff + "||");
                    }
                    if !civ && NPCPuppet.IsInCombat(np) {
                        if Equals(GameObject.GetAttitudeTowards(np, player), EAIAttitude.AIA_Hostile) {
                            let k: Int32 = ArrayFindFirst(onV, aff);
                            if k < 0 {
                                ArrayPush(onV, aff);
                                ArrayPush(onVn, 1);
                            } else {
                                onVn[k] += 1;
                            }
                        }
                        ArrayPush(affs, aff);
                        ArrayPush(fighters, np);
                    }
                }
            }
        }
        // wars: pairs of different affiliations among the fighters that are hostile to each other
        let done: array<String>;
        let i: Int32 = 0;
        while i < ArraySize(fighters) {
            let j: Int32 = i + 1;
            while j < ArraySize(fighters) {
                if NotEquals(affs[i], affs[j]) {
                    let a: String = affs[i];
                    let b: String = affs[j];
                    let key: String = a + "|" + b;
                    if !ArrayContains(done, key) && !ArrayContains(done, b + "|" + a) && Equals(GameObject.GetAttitudeTowards(fighters[i], fighters[j]), EAIAttitude.AIA_Hostile) {
                        ArrayPush(done, key);
                        let na: Int32 = 0;
                        let nb: Int32 = 0;
                        for f in affs {
                            if Equals(f, a) {
                                na += 1;
                            } else if Equals(f, b) {
                                nb += 1;
                            }
                        }
                        ArrayPush(out, "war|" + a + "|" + b + "|" + IntToString(na) + "|" + IntToString(nb));
                    }
                }
                j += 1;
            }
            i += 1;
        }
        let v: Int32 = 0;
        while v < ArraySize(onV) {
            ArrayPush(out, "onv|" + onV[v] + "||" + IntToString(onVn[v]) + "|");
            v += 1;
        }
        if maxtac > 0 { ArrayPush(out, "maxtac||" + IntToString(maxtac) + "||"); }
        if ncpd > 0 { ArrayPush(out, "ncpd||" + IntToString(ncpd) + "||"); }
        if panic > 0 { ArrayPush(out, "panic||" + IntToString(panic) + "||"); }
        if bodies > 0 { ArrayPush(out, "bodies||" + IntToString(bodies) + "||"); }
        return out;
    }

    // The last NPC V aimed at (the one under the crosshair, kept until another replaces it), scanner-style:
    // [name, affiliation, rank (Rank), level, health 0..1, armour, weapon (0/1/2), flags (1 netrunner, 2 boss),
    //  distance, state (0 calm, 1 noticing, 2 hostile, 3 down), thermal / electric / chemical resistance,
    //  "1" while V is aiming at it right now]
    // Empty until V has aimed at someone this session.
    public func LastTarget(player: ref<PlayerPuppet>) -> array<String> {
        let out: array<String>;
        if !IsDefined(player) {
            return out;
        }
        let game: GameInstance = player.GetGame();
        let look: ref<NPCPuppet> = GameInstance.GetTargetingSystem(game).GetLookAtObject(player, true, false) as NPCPuppet;
        let looking: Bool = false;
        if IsDefined(look) && look.IsAttached() && !look.IsDead() && ((!look.IsCharacterCivilian() && !look.IsCrowd()) || NPCPuppet.IsInCombat(look)) {
            this.m_lastId = look.GetEntityID();
            this.m_lastSet = true;
            looking = true;
        }
        if !this.m_lastSet {
            return out;
        }
        let np: ref<NPCPuppet> = GameInstance.FindEntityByID(game, this.m_lastId) as NPCPuppet;
        if !IsDefined(np) || !np.IsAttached() {
            this.m_lastSet = false;
            return out;
        }
        let sid: StatsObjectID = Cast<StatsObjectID>(np.GetEntityID());
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let aff: String = "Unaffiliated";
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(np.GetRecordID());
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            aff = EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        let weapon: Int32 = 0;
        let w: ref<WeaponObject> = ScriptedPuppet.GetWeaponRight(np);
        if IsDefined(w) {
            weapon = WeaponObject.IsMelee(w.GetItemID()) ? 1 : 2;
        }
        let flags: Int32 = 0;
        if np.IsNetrunnerPuppet() { flags += 1; }
        if np.IsBoss() { flags += 2; }
        let state: Int32 = 0;
        if np.IsDead() || ScriptedPuppet.IsDefeated(np) || ScriptedPuppet.IsUnconscious(np) {
            state = 3;
        } else if Equals(GameObject.GetAttitudeTowards(np, player), EAIAttitude.AIA_Hostile) {
            state = 2;
        } else {
            let senses: ref<SenseComponent> = np.GetSensesComponent();
            if IsDefined(senses) && senses.GetDetection(player.GetEntityID()) >= 1.0 {
                state = 1;
            }
        }
        ArrayPush(out, np.GetDisplayName());
        ArrayPush(out, aff);
        ArrayPush(out, FloatToString(LFCorpIntel.Rank(np.GetNPCRarity())));
        ArrayPush(out, FloatToString(stats.GetStatValue(sid, gamedataStatType.PowerLevel)));
        ArrayPush(out, FloatToString(GameInstance.GetStatPoolsSystem(game).GetStatPoolValue(sid, gamedataStatPoolType.Health, true) / 100.0));
        ArrayPush(out, FloatToString(stats.GetStatValue(sid, gamedataStatType.Armor)));
        ArrayPush(out, IntToString(weapon));
        ArrayPush(out, IntToString(flags));
        ArrayPush(out, FloatToString(Vector4.Distance(player.GetWorldPosition(), np.GetWorldPosition())));
        ArrayPush(out, IntToString(state));
        ArrayPush(out, FloatToString(stats.GetStatValue(sid, gamedataStatType.ThermalResistance)));
        ArrayPush(out, FloatToString(stats.GetStatValue(sid, gamedataStatType.ElectricResistance)));
        ArrayPush(out, FloatToString(stats.GetStatValue(sid, gamedataStatType.ChemicalResistance)));
        ArrayPush(out, looking ? "1" : "0");
        return out;
    }

    public func ClearAll(player: ref<PlayerPuppet>) {
        if IsDefined(player) {
            for m in this.m_marks {
                this.Unmark(player, m);
            }
        }
        ArrayClear(this.m_marks);
    }
}

public abstract class LFQuickDeck {
    // V's quickhack programs (puppet quickhacks, once each) with title and icon - enough for the QuickHack
    // bar to draw them before anything has been targeted.
    public static func Deck(player: ref<PlayerPuppet>) -> array<ref<QuickhackData>> {
        let out: array<ref<QuickhackData>>;
        let seen: array<TweakDBID>;
        if !IsDefined(player) {
            return out;
        }
        let list: array<PlayerQuickhackData> = RPGManager.GetPlayerQuickHackListWithQuality(player);
        let i: Int32 = 0;
        while i < ArraySize(list) {
            let rec: wref<ObjectAction_Record> = list[i].actionRecord;
            if IsDefined(rec) && IsDefined(rec.ObjectActionType()) && Equals(rec.ObjectActionType().Type(), gamedataObjectActionType.PuppetQuickHack)
                && IsDefined(rec.ObjectActionUI()) && !ArrayContains(seen, rec.GetID()) {
                ArrayPush(seen, rec.GetID());
                let d = new QuickhackData();
                d.m_title = LocKeyToString(rec.ObjectActionUI().Caption());
                d.m_icon = rec.ObjectActionUI().CaptionIcon().TexturePartID().GetID();
                ArrayPush(out, d);
            }
            i += 1;
        }
        return out;
    }
}
