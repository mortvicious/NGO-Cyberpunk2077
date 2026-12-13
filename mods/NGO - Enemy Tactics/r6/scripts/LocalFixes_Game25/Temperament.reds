// Enemy temperaments (2026-11-30; faction layer rewritten 2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// Every enemy has one temperament: reckless, aggressive, balanced, defensive or cautious. It is a stat the enemy
// gets from an ability in its character record, and the game's AI conditions, Enemies of NC and Much Better AI all
// read it (who rushes, who keeps to cover, how close they fight). Combat Revolution made "balanced" and
// "defensive" hand out the reckless stat; MBAIBridge\init.lua puts those two back, so every enemy is again the
// type the game gave it. This file adds a faction layer on top, for the lore:
//   an enemy the game left "balanced" (its default) or gave no type takes its faction's type from ForFaction()
//   below - chromed-up gangers push, ex-military and corporate squads hold and cover each other, netrunner
//   crews hang back. Enemies the game deliberately made reckless, aggressive, defensive or cautious keep that.
//
// How the type is changed (since 2026-12-01): one of three status effects of r6\tweaks\LocalFixes\breach.yaml
// (LF_TemperAggressive / LF_TemperDefensive / LF_TemperCautious) is put on the enemy, once. Each carries the
// faction's flag (+1) and takes the balanced flag back out (-1); it has no duration and is not saved, so the
// game's own status-effect bookkeeping carries it and takes it off when the enemy is gone - the same road the
// breach marker has used in every session without trouble. Nothing of what the game itself put on the enemy is
// removed or replaced.
// (The first version took the game's balanced package off through the package system. It was blamed for the
// crash of 01:20 and the freeze of 01:42 on 2026-12-01 and switched off. The crash turned out to be another mod
// - NightCorp's Eye of Ra scanner, see r6\scripts\NightCorp\EyeOfRaScanner.reds in this package; the freeze was
// never explained. This version does not touch the package system at all.)
// Tuning: ForFaction(). Switch: Settings -> Mods -> NGO - Enemy Tactics -> Faction temperaments (the restore in the
// bridge stays either way; an enemy already settled keeps its type until it is gone).

public abstract class LFTemperament {
    // true = this file is compiled and loaded (read by MBAIBridge\init.lua for its report)
    public static func Hooked() -> Bool {
        return true;
    }

    // 0 reckless, 1 aggressive, 2 balanced, 3 defensive, 4 cautious; -1 = the enemy has none
    public static func Raw(npc: ref<NPCPuppet>) -> Int32 {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        if stats.GetStatValue(id, gamedataStatType.IsReckless) > 0.0 { return 0; }
        if stats.GetStatValue(id, gamedataStatType.IsAggressive) > 0.0 { return 1; }
        if stats.GetStatValue(id, gamedataStatType.IsBalanced) > 0.0 { return 2; }
        if stats.GetStatValue(id, gamedataStatType.IsDefensive) > 0.0 { return 3; }
        if stats.GetStatValue(id, gamedataStatType.IsCautious) > 0.0 { return 4; }
        return -1;
    }

    // the same, with "none" read as balanced
    public static func Of(npc: ref<NPCPuppet>) -> Int32 {
        let t: Int32 = LFTemperament.Raw(npc);
        if t < 0 {
            return 2;
        }
        return t;
    }

    // the status effect that makes an enemy this type; none for reckless and balanced (no faction is given those)
    private static func EffectOf(t: Int32) -> TweakDBID {
        switch t {
            case 1: return t"BaseStatusEffect.LF_TemperAggressive";
            case 3: return t"BaseStatusEffect.LF_TemperDefensive";
            case 4: return t"BaseStatusEffect.LF_TemperCautious";
            default: return TDBID.None();
        }
    }

    private static func FactionOf(npc: ref<NPCPuppet>) -> String {
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            return EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        return "";
    }

    // The type a faction's ordinary members take. 2 (balanced) = leave them as they are.
    public static func ForFaction(affiliation: String, rarity: gamedataNPCRarity) -> Int32 {
        if Equals(rarity, gamedataNPCRarity.MaxTac) { return 1; }
        // chrome, combat drugs and raiders: they come at you
        if Equals(affiliation, "Maelstrom") || Equals(affiliation, "Animals") || Equals(affiliation, "Wraiths") || Equals(affiliation, "TygerClaws") {
            return 1;
        }
        // drilled squads: hold ground, use cover, cover each other
        if Equals(affiliation, "SixthStreet") || Equals(affiliation, "Militech") || Equals(affiliation, "Arasaka") || Equals(affiliation, "Biotechnica")
            || Equals(affiliation, "NCPD") || Equals(affiliation, "TraumaTeam") || Equals(affiliation, "TheMox") {
            return 3;
        }
        // netrunner crews and tech specialists: keep their distance
        if Equals(affiliation, "VoodooBoys") || Equals(affiliation, "NetWatch") || Equals(affiliation, "KangTao") {
            return 4;
        }
        // Valentinos, Scavengers, Barghest, Aldecaldos and everyone else stay balanced
        return 2;
    }

    // Once per enemy (Breach.reds calls it for every fighter of the squad while the switch is on).
    // Returns true when its type was changed.
    public static func Settle(npc: ref<NPCPuppet>) -> Bool {
        if npc.m_lfTemperDone {
            return false;
        }
        npc.m_lfTemperDone = true;
        // only what the game left at its default: an enemy it made reckless, aggressive, defensive or cautious keeps that
        let now: Int32 = LFTemperament.Raw(npc);
        if now != 2 && now != -1 {
            return false;
        }
        // bosses with a fight of their own fight the way it was written (Orders.reds, LFBossRule)
        if LFBossRule.OwnFight(npc) {
            return false;
        }
        let want: Int32 = LFTemperament.ForFaction(LFTemperament.FactionOf(npc), npc.GetNPCRarity());
        let effect: TweakDBID = LFTemperament.EffectOf(want);
        if !TDBID.IsValid(effect) || !IsDefined(TweakDBInterface.GetStatusEffectRecord(effect)) {
            return false;   // balanced faction, or breach.yaml is not loaded: nothing is changed
        }
        StatusEffectHelper.ApplyStatusEffect(npc, effect);
        return true;
    }
}

@addField(NPCPuppet)
public let m_lfTemperDone: Bool;
