// Chrome.reds - Cyber Enemies' abilities on more enemies, and our modules aware of them (2026-12-06 19:00)
// Part of "Local Fixes - Game 2.5 compatibility". Settings: Enemy Tactics -> "Cyber Enemies' chrome" (ConfigureChrome).
//
// Cyber Enemies (CE) gives its abilities per enemy TYPE: it appends its ability groups to the archetype records of
// about 260 enemy types and to ~40 named enemies, and a once-a-second loop of its own (tickSystem.reds) fires each
// ability for any enemy whose stat says it has it (CE_HasFlashStep, CE_HasRadar, CE_HasAWACS, CE_HasThreatDetector).
// Variants of those types (bls_se_, dtn_ ...) share their base's archetype record, so they have them too; everyone
// else - Enemies of NC's re-pointed types, other mods' enemies, most officers - has none.
//
// 1. Chrome by rank and role: every 2 s the living characters within `chromeReach` of V are looked at once each.
//    Abilities are given as stat modifiers of our own on that one enemy (exactly what CE's ability packages add),
//    never by changing a record, so nothing other mods built is touched; switching off takes them back off.
//      flash step   - every Sandevistan owner (CE's own loop needs a Sandevistan as well): 4-25 m from V and facing
//                     her, it vanishes and reappears 1 m past her, turned round (CE's 15 s rest)
//      radar        - netrunners, and officers and better of corps / police / military: V within its range (out of a
//                     fight) is pinged for 8 s and then known to them; -25 electric resistance as with CE's own
//      AWACS        - officer-and-better netrunners of corps / police / military: radar with more range, buffs its
//                     faction around it, tags V in a fight
//      threat detector - officers and better already hostile to V: before a fight, V's crosshair on it (or a few
//                     glances) starts the fight
//    Who: a person (not crowd, not civilian, not V's friend), not a boss with its own fight; an unaffiliated one only
//    once it is hostile. `chromeShare` % of those who qualify get each ability (drawn once per enemy).
// 2. Cyber Enemies' abilities on Enemies of NC's bosses: CE pointed 9 characters (Brigitte, the 5 Voodoo elders,
//    3 security guards) at archetypes that carry its abilities; Enemies of NC points them at boss brains of its own
//    afterwards, and the abilities were lost. The boss brain stays; CE's ability groups are added to it, and
//    Brigitte gets CE's high-health preset back. (Its other 13 overwritten values are kept as Enemies of NC set them:
//    generic tier-3 brains replaced by bosses' own, loadouts where CE's weapon is still the sidearm, a rank lower.)
// 3. Our modules learn:
//      - an enemy under optical camo counts as unseen for the run behind V (Blindside.reds)
//      - a flash step's landing gets the snap (own time faster for a moment) so the first round comes at once
//      - while a radar / AWACS owner fights within 60 m of V, or V carries AWACS' tag, the squad keeps chasing her
//        (the pursuit's give-up does not run: they know where she is)

@addField(NPCPuppet) public let m_lfChromeGen: Int32;      // the settings generation this enemy was decided under
@addField(NPCPuppet) public let m_lfChromeSeen: Int32;     // abilities decided (bits: 1 flash, 2 radar, 4 threat, 8 AWACS)
@addField(NPCPuppet) public let m_lfChromeHave: Int32;     // abilities given by us (same bits)
@addField(NPCPuppet) public let m_lfChromeMods: array<ref<gameStatModifierData>>;

public abstract class LFChrome {

    // -1 without Cyber Enemies: its stats are added to the game's list by its own data; a name that is not there must
    // never come back as some other stat's number
    public static func Stat(name: CName) -> Int64 {
        let v: Int64 = EnumValueFromName(n"gamedataStatType", name);
        if v < Cast<Int64>(0) || NotEquals(EnumValueToName(n"gamedataStatType", v), name) {
            return Cast<Int64>(-1);
        }
        return v;
    }

    private static func Value(stats: ref<StatsSystem>, npc: ref<NPCPuppet>, stat: Int64) -> Float {
        if stat < Cast<Int64>(0) {
            return 0.0;
        }
        return stats.GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), IntEnum<gamedataStatType>(stat));
    }

    private static func Give(stats: ref<StatsSystem>, npc: ref<NPCPuppet>, stat: Int64, value: Float) -> Void {
        if stat < Cast<Int64>(0) {
            return;
        }
        let m: ref<gameStatModifierData> = RPGManager.CreateStatModifier(IntEnum<gamedataStatType>(stat), gameStatModifierType.Additive, value);
        stats.AddModifier(Cast<StatsObjectID>(npc.GetEntityID()), m);
        ArrayPush(npc.m_lfChromeMods, m);
    }

    private static func Clear(stats: ref<StatsSystem>, npc: ref<NPCPuppet>) -> Void {
        for m in npc.m_lfChromeMods {
            stats.RemoveModifier(Cast<StatsObjectID>(npc.GetEntityID()), m);
        }
        ArrayClear(npc.m_lfChromeMods);
        npc.m_lfChromeHave = 0;
        npc.m_lfChromeSeen = 0;
    }

    public static func Aff(npc: ref<NPCPuppet>) -> String {
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            return EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        return "";
    }

    // corps, police, military: the ones with the budget for radar and AWACS
    private static func Corp(aff: String) -> Bool {
        return Equals(aff, "Arasaka") || Equals(aff, "Militech") || Equals(aff, "KangTao") || Equals(aff, "NCPD") || Equals(aff, "NetWatch")
            || Equals(aff, "TraumaTeam") || Equals(aff, "Biotechnica") || Equals(aff, "Zetatech") || Equals(aff, "Barghest") || Equals(aff, "NUSA")
            || Equals(aff, "NUSA_Myers") || Equals(aff, "Petrochem") || Equals(aff, "UnaffiliatedCorpo") || Equals(aff, "MaxTac");
    }

    // officer and better
    private static func Senior(npc: ref<NPCPuppet>) -> Bool {
        let r: gamedataNPCRarity = npc.GetNPCRarity();
        return Equals(r, gamedataNPCRarity.Officer) || Equals(r, gamedataNPCRarity.Elite) || Equals(r, gamedataNPCRarity.MaxTac) || Equals(r, gamedataNPCRarity.Boss);
    }

    private static func Draw(sys: ref<LFBreach>) -> Bool {
        return RandRangeF(0.0, 100.0) < sys.chromeShare;
    }

    // the once-every-2-s look (Breach.reds' Evaluate, in and out of fights)
    public static func Pass(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if now < sys.m_chromeNext {
            return;
        }
        sys.m_chromeNext = now + 2.0;
        if sys.chromeOn && sys.chromeMerge && !sys.m_chromeMerged {
            sys.m_chromeMerged = true;
            LFChrome.Merge(sys);
        }
        let game: GameInstance = player.GetGame();
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let radarStat: Int64 = LFChrome.Stat(n"CE_HasRadar");
        let pos: Vector4 = player.GetWorldPosition();
        let near: array<ref<ScriptedPuppet>> = LFCombatAwareness.NearbyPuppets(player, MaxF(20.0, sys.chromeReach));
        let radarNear: Int32 = 0;
        for sp in near {
            let npc: ref<NPCPuppet> = sp as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) {
                if npc.m_lfChromeGen != sys.m_chromeGen {
                    LFChrome.Clear(stats, npc);
                    npc.m_lfChromeGen = sys.m_chromeGen;
                }
                if sys.chromeOn && npc.m_lfChromeSeen != 15 {
                    LFChrome.Decide(sys, player, stats, npc);
                }
                if NPCPuppet.IsInCombat(npc) && Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile)
                    && Vector4.Distance(npc.GetWorldPosition(), pos) <= 60.0 && LFChrome.Value(stats, npc, radarStat) > 0.0 {
                    radarNear += 1;
                }
            }
        }
        sys.chromeRadarNear = radarNear;
    }

    private static func Decide(sys: ref<LFBreach>, player: ref<PlayerPuppet>, stats: ref<StatsSystem>, npc: ref<NPCPuppet>) -> Void {
        if !Equals(npc.GetNPCType(), gamedataNPCType.Human) || npc.IsCrowd() || LFBossRule.OwnFight(npc) {
            npc.m_lfChromeSeen = 15;
            return;
        }
        let att: EAIAttitude = GameObject.GetAttitudeTowards(npc, player);
        if Equals(att, EAIAttitude.AIA_Friendly) {
            return;   // (a friend now may be a foe later: looked at again next time)
        }
        let aff: String = LFChrome.Aff(npc);
        if Equals(aff, "Civilian") || Equals(aff, "") {
            npc.m_lfChromeSeen = 15;
            return;
        }
        let hostile: Bool = Equals(att, EAIAttitude.AIA_Hostile);
        if !hostile && (Equals(aff, "Unaffiliated") || Equals(aff, "Unknown")) {
            return;   // an unaffiliated one only once it fights
        }
        let corp: Bool = LFChrome.Corp(aff);
        let senior: Bool = LFChrome.Senior(npc);
        let runner: Bool = npc.IsNetrunnerPuppet();
        let given: String = "";
        // flash step: a Sandevistan owner (CE's loop asks for both)
        if (npc.m_lfChromeSeen & 1) == 0 {
            let sandy: Float = stats.GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.HasSandevistan);
            let fs: Int64 = LFChrome.Stat(n"CE_HasFlashStep");
            if !sys.chromeFlash || fs < Cast<Int64>(0) || LFChrome.Value(stats, npc, fs) > 0.0 {
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 1;
            } else if sandy > 0.0 {
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 1;
                if LFChrome.Draw(sys) {
                    LFChrome.Give(stats, npc, fs, 1.0);
                    npc.m_lfChromeHave = npc.m_lfChromeHave | 1;
                    sys.lfChromeFlash += 1;
                    given += " flash step";
                }
            }
        }
        // AWACS before radar (it brings radar with it)
        if (npc.m_lfChromeSeen & 8) == 0 {
            let aw: Int64 = LFChrome.Stat(n"CE_HasAWACS");
            if !sys.chromeAwacs || aw < Cast<Int64>(0) || LFChrome.Value(stats, npc, aw) > 0.0 || !(runner && corp && senior) {
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 8;
            } else {
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 8;
                if LFChrome.Draw(sys) {
                    LFChrome.Give(stats, npc, aw, 1.0);
                    npc.m_lfChromeHave = npc.m_lfChromeHave | 8;
                    sys.lfChromeAwacs += 1;
                    given += " AWACS";
                }
            }
        }
        if (npc.m_lfChromeSeen & 2) == 0 {
            let rd: Int64 = LFChrome.Stat(n"CE_HasRadar");
            if (npc.m_lfChromeHave & 8) != 0 {
                LFChrome.Give(stats, npc, rd, 1.0);   // AWACS works through the radar stat as well (CE's own AWACS package adds both)
                LFChrome.Give(stats, npc, Cast<Int64>(EnumInt(gamedataStatType.ElectricResistance)), -25.0);
                npc.m_lfChromeHave = npc.m_lfChromeHave | 2;
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 2;
            } else if !sys.chromeRadar || rd < Cast<Int64>(0) || LFChrome.Value(stats, npc, rd) > 0.0 || !(runner || (corp && senior)) {
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 2;
            } else {
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 2;
                if LFChrome.Draw(sys) {
                    LFChrome.Give(stats, npc, rd, 1.0);
                    LFChrome.Give(stats, npc, Cast<Int64>(EnumInt(gamedataStatType.ElectricResistance)), -25.0);
                    npc.m_lfChromeHave = npc.m_lfChromeHave | 2;
                    sys.lfChromeRadar += 1;
                    given += " radar";
                }
            }
        }
        if (npc.m_lfChromeSeen & 4) == 0 {
            let td: Int64 = LFChrome.Stat(n"CE_HasThreatDetector");
            if !sys.chromeThreat || td < Cast<Int64>(0) || LFChrome.Value(stats, npc, td) > 0.0 || !senior {
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 4;
            } else if hostile {
                npc.m_lfChromeSeen = npc.m_lfChromeSeen | 4;
                if LFChrome.Draw(sys) {
                    LFChrome.Give(stats, npc, td, 1.0);
                    npc.m_lfChromeHave = npc.m_lfChromeHave | 4;
                    sys.lfChromeThreat += 1;
                    given += " threat detector";
                }
            }
            // (an officer not hostile yet is looked at again: only one already against V gets the detector)
        }
        if NotEquals(given, "") && sys.chromeLog && sys.lfChromeLines < 30 {
            sys.lfChromeLines += 1;
            sys.Event("chrome: " + TDBID.ToStringDEBUG(npc.GetRecordID()) + " (" + aff + ", rank " + EnumValueToString("gamedataNPCRarity", Cast<Int64>(EnumInt(npc.GetNPCRarity())))
                + (runner ? ", netrunner" : "") + ", " + FloatToStringPrec(Vector4.Distance(npc.GetWorldPosition(), player.GetWorldPosition()), 0) + " m) given:" + given);
        }
    }

    // ---------------------------------------------------------------- 2. CE's abilities on ENC's bosses
    private static func CeGroups() -> array<TweakDBID> {
        // every GameplayAbilityGroup in r6\tweaks\CyberEnemies (44; read 2026-12-06 - check again if Cyber Enemies updates)
        return [t"CEBansheeAbilityGroup", t"CECanSpawnTurretAbilityGroup", t"CECryoBulletsAbilityGroup", t"CEElectricPlatingAbilityGroup",
            t"CEHuskAbilityGroup", t"CEJuiceInjectorAbilityGroup", t"CEKPoisonTankAbilityGroup", t"CEKSmokeTankAbilityGroup",
            t"CEMachineLearningAbilityGroup", t"CEMedusaAbilityGroup", t"CEPhoenixProtocolAbilityGroup", t"CERadarFuckerAbilityGroup",
            t"CESantaMuertaAbilityGroup", t"CEScanShieldAbilityGroup", t"CEScavScanShieldAbilityGroup", t"CEThreatDetectorAbilityGroup",
            t"CE_AWACSAbilityGroup", t"CE_AutoLoaderAbilityGroup", t"CE_BloodPumpAbilityGroup", t"CE_BossHPScalingAbilityGroup",
            t"CE_CanCauseBurnAbilityGroup", t"CE_CanCauseElectrocutionAbilityGroup", t"CE_HasAWACSWyvernAbilityGroup", t"CE_HasAegisAbilityGroup",
            t"CE_HasBombDrone1AbilityGroup", t"CE_HasCombatDronesS1AbilityGroup", t"CE_HasFlameArmorAbilityGroup", t"CE_HasFlashStepAbilityGroup",
            t"CE_HasGorgonAbilityGroup", t"CE_HasHeBombDroneAbilityGroup", t"CE_HasMultiHeAndRadarAbilityGroup", t"CE_HasMultiPoisonAndRadarAbilityGroup",
            t"CE_HasScannerDronesS1AbilityGroup", t"CE_HasShootHasScanDronesAbilityGroup", t"CE_HasVoodooAbilityGroup", t"CE_HeBombAbilityGroup",
            t"CE_HealthBomb", t"CE_InvisGroup", t"CE_PainEditorAbilityGroup", t"CE_PoisonBombAbilityGroup",
            t"CE_PowerPunchAbilityGroup", t"CE_RadarAbilityGroup", t"CE_RapidFireAbilityGroup", t"CE_SynchroniserAbilityGroup"];
    }

    // the 9 characters whose Cyber Enemies archetype Enemies of NC replaces (npcChanges\bosses.yaml) and that archetype
    private static func Merge(sys: ref<LFBreach>) -> Void {
        let who: array<TweakDBID> = [t"Character.Voodoo_Queen", t"Character.q110_vdb_elder_1", t"Character.q110_vdb_elder_2", t"Character.q110_vdb_elder_3",
            t"Character.q110_vdb_elder_4", t"Character.q110_vdb_elder_5", t"Character.sts_cct_cpz_01_enemy_security", t"Character.sts_cct_cpz_01_enemy_security_ajax",
            t"Character.sts_cct_cpz_01_enemy_security_shotgun"];
        let ce: array<TweakDBID> = [t"Character.voodooboys_netrunner2_netrunner2_lexington_ma_rare_inline0", t"Character.voodooboys_netrunner2_netrunner2_lexington_ma_rare_inline0",
            t"Character.voodooboys_netrunner2_netrunner2_lexington_ma_rare_inline0", t"Character.voodooboys_netrunner2_netrunner2_lexington_ma_rare_inline0",
            t"Character.voodooboys_netrunner2_netrunner2_lexington_ma_rare_inline0", t"Character.voodooboys_netrunner2_netrunner2_lexington_ma_rare_inline0",
            t"Character.militech_ranger2_ranged2_ajax_ma_inline4", t"Character.militech_enforcer2_shotgun2_tactician_mah_rare_inline4",
            t"Character.militech_enforcer2_shotgun2_tactician_mah_rare_inline4"];
        let known: array<TweakDBID> = LFChrome.CeGroups();
        let records: Int32 = 0;
        let groups: Int32 = 0;
        let names: String = "";
        let i: Int32 = 0;
        while i < ArraySize(who) {
            let mine: TweakDBID = TweakDBInterface.GetForeignKeyDefault(who[i] + t".archetypeData");
            if TDBID.IsValid(mine) && NotEquals(mine, ce[i]) {
                let theirs: array<TweakDBID> = TweakDBInterface.GetForeignKeyArray(ce[i] + t".abilityGroups");
                let tab: array<TweakDBID> = TweakDBInterface.GetForeignKeyArray(mine + t".abilityGroups");
                let added: Int32 = 0;
                for g in theirs {
                    if ArrayContains(known, g) && !ArrayContains(tab, g) {
                        ArrayPush(tab, g);
                        added += 1;
                    }
                }
                if added > 0 {
                    TweakDBManager.SetFlat(mine + t".abilityGroups", tab);
                    TweakDBManager.UpdateRecord(mine);
                    records += 1;
                    groups += added;
                    names += " " + TDBID.ToStringDEBUG(mine) + " +" + IntToString(added);
                }
            }
            i += 1;
        }
        // Brigitte: CE's high-health preset (Enemies of NC's write left only the base group)
        let smg: array<TweakDBID> = TweakDBInterface.GetForeignKeyArray(t"Character.Voodoo_Queen.statModifierGroups");
        let health: String = "kept";
        if ArraySize(smg) > 0 && !ArrayContains(smg, t"NPCStatPreset.HighHealth") {
            ArrayPush(smg, t"NPCStatPreset.HighHealth");
            TweakDBManager.SetFlat(t"Character.Voodoo_Queen.statModifierGroups", smg);
            TweakDBManager.UpdateRecord(t"Character.Voodoo_Queen");
            health = "added";
        }
        sys.lfChromeMerged = groups;
        sys.Event("chrome: Cyber Enemies' abilities on Enemies of NC's bosses: " + IntToString(groups) + " ability groups on " + IntToString(records) + " brains"
            + names + "; Brigitte's high health " + health);
    }

    // ---------------------------------------------------------------- 3. what our modules learn
    // (Blindside.reds) an enemy under optical camo is not seen, wherever V's camera points
    public static func Cloaked(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return sys.chromeCamoUnseen && StatusEffectSystem.ObjectHasStatusEffectOfType(npc, gamedataStatusEffectType.Cloaked);
    }

    // (Pursuit.reds) they know where she is: a radar / AWACS owner fighting near her, or AWACS' tag on her
    public static func Tracked(sys: ref<LFBreach>) -> Bool {
        if !sys.chromeRadarChase {
            return false;
        }
        let player: ref<PlayerPuppet> = GetPlayer(sys.GetGameInstance());
        return sys.chromeRadarNear > 0 || (IsDefined(player) && StatusEffectSystem.ObjectHasStatusEffect(player, t"BaseStatusEffect.CEAWACSTag"));
    }

    // a flash step landed (CE's rest effect goes on as it teleports): the snap, and a count
    public static func Landed(npc: ref<NPCPuppet>) -> Void {
        let sys: ref<LFBreach> = GameInstance.GetScriptableSystemsContainer(npc.GetGame()).Get(n"LFBreach") as LFBreach;
        if !IsDefined(sys) {
            return;
        }
        sys.lfChromeSteps += 1;
        if sys.lookFlashStep {
            LFLook.Vanish(sys, npc, false);   // (19:50) Look.reds: it is still where it takes off (the cooldown comes first)
        }
        if sys.teleportView > 0.0 || sys.lookFlashStep {
            // (19:20) never behind her: checked once the teleport has happened (LFFlashFix); (19:50) and it appears there
            let fix: ref<LFFlashFix> = new LFFlashFix();
            fix.npc = npc;
            fix.home = npc.GetWorldPosition();
            GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(fix, 0.15, false);
        }
        if sys.chromeFlashSnap && NPCPuppet.IsInCombat(npc) {
            LFStrike.Snap(sys, npc);
        }
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        if !sys.chromeOn {
            return "";
        }
        return ", chrome given: flash step " + IntToString(sys.lfChromeFlash) + " / radar " + IntToString(sys.lfChromeRadar) + " / AWACS " + IntToString(sys.lfChromeAwacs)
            + " / threat detector " + IntToString(sys.lfChromeThreat) + ", flash steps " + IntToString(sys.lfChromeSteps) + " (landed in her view " + IntToString(sys.lfChromeStepSeen)
            + ", moved into it " + IntToString(sys.lfChromeStepMoved) + ", sent back " + IntToString(sys.lfChromeStepBack) + "; turned to face her "
            + IntToString(sys.lfFaceTurned) + ", our blinks turned " + IntToString(sys.lfFaceTurnedBlink) + "), radar owners fighting near " + IntToString(sys.chromeRadarNear);
    }
}

@wrapMethod(NPCPuppet)
protected cb func OnStatusEffectApplied(evt: ref<ApplyStatusEffectEvent>) -> Bool {
    let result: Bool = wrappedMethod(evt);
    if IsDefined(evt) && IsDefined(evt.staticData) && evt.staticData.GetID() == t"BaseStatusEffect.CE_FlashStepCD" && this.IsAttached() {
        LFChrome.Landed(this);
    }
    return result;
}

// ---------------------------------------------------------------- (12-06 19:20) teleports land where V can see them
// The player: "forbid teleport behind V ... all teleported enemies should be in line of sight even at the edges, but
// not behind". Every teleport - our pursuit blinks and Cyber Enemies' flash step - lands inside her view: at most
// `teleportView` degrees (35) left / right of her camera's forward, within 30 deg up / down of where she looks, with a
// line from her eyes. 0 = anywhere (as before).
public abstract class LFSeen {

    public static func Cam(game: GameInstance, out pos: Vector4, out fwd: Vector4) -> Bool {
        let t: Transform;
        if !GameInstance.GetCameraSystem(game).GetActiveCameraWorldTransform(t) {
            return false;
        }
        pos = Transform.GetPosition(t);
        fwd = Vector4.Normalize(Transform.GetForward(t));
        return SqrtF(fwd.X * fwd.X + fwd.Y * fwd.Y) > 0.01;
    }

    // degrees left / right of her view (-1: no camera)
    public static func Yaw(game: GameInstance, p: Vector4) -> Float {
        let cp: Vector4;
        let f: Vector4;
        if !LFSeen.Cam(game, cp, f) {
            return -1.0;
        }
        let fl: Float = SqrtF(f.X * f.X + f.Y * f.Y);
        let dx: Float = p.X - cp.X;
        let dy: Float = p.Y - cp.Y;
        let dl: Float = SqrtF(dx * dx + dy * dy);
        if dl < 0.01 {
            return 0.0;
        }
        return Rad2Deg(AcosF(ClampF((dx * f.X + dy * f.Y) / (dl * fl), -1.0, 1.0)));
    }

    // a standing enemy at p would be on her screen: inside the side limit, inside +-30 deg of her view's height
    public static func InView(sys: ref<LFBreach>, game: GameInstance, p: Vector4) -> Bool {
        return LFSeen.InViewBy(sys, game, p, sys.teleportView);
    }

    // (12-07 00:30) the same with its own limit: a blink's dash-in starts up to 15 deg wider than where it lands
    // (12-07, 10c) her camera within limit degrees of p (no camera: false)
    public static func Facing(game: GameInstance, p: Vector4, limit: Float) -> Bool {
        let cp: Vector4;
        let f: Vector4;
        if !LFSeen.Cam(game, cp, f) {
            return false;
        }
        let chest: Vector4 = new Vector4(p.X, p.Y, p.Z + 1.2, 1.0);
        let d: Vector4 = Vector4.Normalize(chest - cp);
        let fl: Float = SqrtF(f.X * f.X + f.Y * f.Y);
        let dl: Float = SqrtF(d.X * d.X + d.Y * d.Y);
        if dl < 0.01 || fl < 0.01 {
            return false;
        }
        let yaw: Float = Rad2Deg(AcosF(ClampF((d.X * f.X + d.Y * f.Y) / (dl * fl), -1.0, 1.0)));
        let pitch: Float = AbsF(Rad2Deg(AsinF(ClampF(d.Z, -1.0, 1.0))) - Rad2Deg(AsinF(ClampF(f.Z, -1.0, 1.0))));
        return yaw <= limit && pitch <= 30.0;
    }

    public static func InViewBy(sys: ref<LFBreach>, game: GameInstance, p: Vector4, limit: Float) -> Bool {
        if sys.teleportView <= 0.0 {
            return true;
        }
        let cp: Vector4;
        let f: Vector4;
        if !LFSeen.Cam(game, cp, f) {
            return true;   // (no camera: a scene, a menu - nothing to judge by)
        }
        let chest: Vector4 = new Vector4(p.X, p.Y, p.Z + 1.2, 1.0);
        let d: Vector4 = Vector4.Normalize(chest - cp);
        let fl: Float = SqrtF(f.X * f.X + f.Y * f.Y);
        let dl: Float = SqrtF(d.X * d.X + d.Y * d.Y);
        if dl < 0.01 {
            return false;
        }
        let yaw: Float = Rad2Deg(AcosF(ClampF((d.X * f.X + d.Y * f.Y) / (dl * fl), -1.0, 1.0)));
        let pitch: Float = AbsF(Rad2Deg(AsinF(ClampF(d.Z, -1.0, 1.0))) - Rad2Deg(AsinF(ClampF(f.Z, -1.0, 1.0))));
        return yaw <= limit && pitch <= 30.0;
    }

    // a spot she sees: rotated off her view's forward by 8 deg .. the limit (side: -1 / 1 / 0 either), near..far from
    // her, on the navmesh within 3 m of her height, with a line from her to it
    public static func Spot(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4, side: Int32, near: Float, far: Float, out spot: Vector4) -> Bool {
        let game: GameInstance = npc.GetGame();
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        let cp: Vector4;
        let f: Vector4;
        if !IsDefined(nav) || !LFSeen.Cam(game, cp, f) || far < near {
            return false;
        }
        let fl: Float = SqrtF(f.X * f.X + f.Y * f.Y);
        let fx: Float = f.X / fl;
        let fy: Float = f.Y / fl;
        let lim: Float = sys.teleportView > 0.0 ? MaxF(10.0, sys.teleportView - 3.0) : 40.0;
        let k: Int32 = 0;
        while k < 6 {
            let s: Int32 = side != 0 ? side : (RandF() < 0.5 ? -1 : 1);
            let a: Float = Deg2Rad(RandRangeF(8.0, lim) * Cast<Float>(s));
            let dx: Float = fx * CosF(a) - fy * SinF(a);
            let dy: Float = fx * SinF(a) + fy * CosF(a);
            let r: Float = RandRangeF(near, far);
            let want: Vector4 = new Vector4(vPos.X + dx * r, vPos.Y + dy * r, vPos.Z, 1.0);
            let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 2.5, npc);
            if Equals(found.status, worldNavigationRequestStatus.OK) && AbsF(found.point.Z - vPos.Z) <= 3.0
                && Vector4.Distance(found.point, vPos) >= near * 0.8 && LFSeen.InView(sys, game, found.point) && !LFStrike.Blocked(game, found.point, vPos) {
                spot = found.point;
                return true;
            }
            k += 1;
        }
        return false;
    }
}

// (2026-12-07, the player: enemies "appear near me but looking in another way, or even in the same direction as me, showing
// me back") Cyber Enemies' flash step lands 1 m from V turned 180 deg from wherever the enemy faced (CyberEnemies\tickSystem.reds
// TryFlashStep: its own yaw + 180) - right only when it faced V before; one that was running or strafing lands side-on or
// with its back to her. Our blink's dash-in also ended facing along its run. A landed enemy that faces more than 45 deg away
// from V is turned to her in one frame (a teleport onto its own spot, yaw toward her), and looked at once more 0.25 s later
// (the step's own teleport is an AI command and may come after ours).
public abstract class LFFace {
    public static func Turn(sys: ref<LFBreach>, npc: ref<NPCPuppet>, player: ref<GameObject>, blink: Bool) -> Bool {
        if !IsDefined(npc) || !IsDefined(player) || !npc.IsAttached() || npc.IsDead() {
            return false;
        }
        let p: Vector4 = npc.GetWorldPosition();
        let v: Vector4 = player.GetWorldPosition();
        let to: Vector4 = new Vector4(v.X - p.X, v.Y - p.Y, 0.0, 0.0);
        let f: Vector4 = npc.GetWorldForward();
        let tl: Float = SqrtF(to.X * to.X + to.Y * to.Y);
        let fl: Float = SqrtF(f.X * f.X + f.Y * f.Y);
        if tl < 0.3 || fl < 0.01 {
            return false;
        }
        let off: Float = Rad2Deg(AcosF(ClampF((to.X * f.X + to.Y * f.Y) / (tl * fl), -1.0, 1.0)));
        if off <= 45.0 {
            return false;
        }
        GameInstance.GetTeleportationFacility(npc.GetGame()).Teleport(npc, p, Vector4.ToRotation(to));
        if IsDefined(sys) {
            if blink {
                sys.lfFaceTurnedBlink += 1;
            } else {
                sys.lfFaceTurned += 1;
            }
        }
        return true;
    }

    public static func Later(npc: ref<NPCPuppet>, delay: Float, blink: Bool) -> Void {
        if !IsDefined(npc) {
            return;
        }
        let later: ref<LFFaceLater> = new LFFaceLater();
        later.npc = npc;
        later.blink = blink;
        GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(later, delay, false);
    }
}

public class LFFaceLater extends DelayCallback {
    public let npc: wref<NPCPuppet>;
    public let blink: Bool;

    public func Call() -> Void {
        let npc: ref<NPCPuppet> = this.npc;
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() {
            return;
        }
        let game: GameInstance = npc.GetGame();
        let sys: ref<LFBreach> = GameInstance.GetScriptableSystemsContainer(game).Get(n"LFBreach") as LFBreach;
        LFFace.Turn(sys, npc, GetPlayer(game), this.blink);
    }
}

// Cyber Enemies' flash step lands 1 m PAST V from where the enemy stood - behind her when she faces it. 0.15 s after it
// goes (its rest effect is put on just before the teleport is queued) the enemy is checked: out of her view -> moved to a
// spot she sees, 4-8 m from her; none found -> back where it took off (the step is undone).
public class LFFlashFix extends DelayCallback {
    public let npc: wref<NPCPuppet>;
    public let home: Vector4;

    // (19:50) Look.reds: it appears where it ended up, with a short trail
    public static func Shown(sys: ref<LFBreach>, npc: ref<NPCPuppet>, at: Vector4) -> Void {
        if !sys.lookFlashStep {
            return;
        }
        LFLook.Appear(sys, npc, at, 0);
        LFLook.TrailOn(sys, npc, EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame())) + 0.8);
    }

    public func Call() -> Void {
        let npc: ref<NPCPuppet> = this.npc;
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() {
            return;
        }
        let game: GameInstance = npc.GetGame();
        let sys: ref<LFBreach> = GameInstance.GetScriptableSystemsContainer(game).Get(n"LFBreach") as LFBreach;
        let player: ref<PlayerPuppet> = GetPlayer(game);
        if !IsDefined(sys) || !IsDefined(player) {
            return;
        }
        let p: Vector4 = npc.GetWorldPosition();
        let vPos: Vector4 = player.GetWorldPosition();
        if sys.teleportView <= 0.0 || (LFSeen.InView(sys, game, p) && !LFStrike.Blocked(game, p, vPos)) {
            if sys.teleportView > 0.0 {
                sys.lfChromeStepSeen += 1;
            }
            LFFace.Turn(sys, npc, player, false);
            LFFace.Later(npc, 0.25, false);
            LFFlashFix.Shown(sys, npc, p);
            return;
        }
        let spot: Vector4;
        let where: String;
        if LFSeen.Spot(sys, npc, vPos, 0, 4.0, 8.0, spot) {
            sys.lfChromeStepMoved += 1;
            where = "moved into her view";
        } else {
            if Vector4.Distance(this.home, vPos) < 3.0 {
                return;   // (no take-off spot known: leave it)
            }
            spot = this.home;
            sys.lfChromeStepBack += 1;
            where = "sent back where it took off";
        }
        let face: Vector4 = new Vector4(vPos.X - spot.X, vPos.Y - spot.Y, 0.0, 0.0);
        GameInstance.GetTeleportationFacility(game).Teleport(npc, spot, Vector4.ToRotation(face));
        LFFace.Later(npc, 0.25, false);
        LFFlashFix.Shown(sys, npc, spot);
        if sys.chromeLog && sys.lfChromeLines < 30 {
            sys.lfChromeLines += 1;
            sys.Event("flash step: " + TDBID.ToStringDEBUG(npc.GetRecordID()) + " landed " + IntToString(RoundF(LFSeen.Yaw(game, p))) + " deg off her view, "
                + IntToString(RoundF(Vector4.Distance(p, vPos))) + " m from her - " + where + " (" + IntToString(RoundF(Vector4.Distance(spot, vPos))) + " m)");
        }
    }
}
