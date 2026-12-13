// Tough-enemy log (2026-12-06 18:40). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: the player, 18:03, "a regular enemy I could not kill even with headshots" - nothing in the logs could say which
// enemy that was or what kept it standing (Cyberbane's Rivals x15 health and a 20 % per-hit cap were near; the small-
// boss rule did not fire). Log only, no change to any enemy.
//
// What: every hit V lands on a living character is counted on it (Score.reds' damage hook). The first time one has
// taken `toughHits` hits (6) or 2 headshots and still stands, one line in tactics_log.txt (at most 30 per load):
//   tough: <record> (<affiliation>, rank <rank>) took N hits from V (H headshots): S % of its health in all, biggest
//   hit T %, now at L % | max health P points, armour A, evasion E, the game's per-hit cap C % | god mode, defeated-
//   invulnerable, Cyberbane's Rival / apex / crew / bounty tags, Streets of Night City, Reinforcements copy, our small boss
// The biggest hit says whether a cap held it (Cyberbane's 20 %: every hit near 20; Enemies of NC's boss cap: 3-5).
// Switch: Settings -> Mods -> NGO - Enemy Tactics -> Debug -> "Log enemies that will not go down" (ConfigureQuiet).

@addField(NPCPuppet) public let m_lfToughHits: Int32;
@addField(NPCPuppet) public let m_lfToughHeads: Int32;
@addField(NPCPuppet) public let m_lfToughSum: Float;    // % of its max health V's hits took, summed
@addField(NPCPuppet) public let m_lfToughTop: Float;    // the biggest single hit, % of its max health
@addField(NPCPuppet) public let m_lfToughDone: Bool;

public abstract class LFTough {
    public static func Hit(sys: ref<LFBreach>, npc: ref<NPCPuppet>, evt: ref<gameDamageReceivedEvent>) -> Void {
        if !sys.toughLog || !IsDefined(npc) || npc.m_lfToughDone || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) {
            return;
        }
        let game: GameInstance = npc.GetGame();
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        let pools: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(game);
        let most: Float = pools.GetStatPoolMaxPointValue(id, gamedataStatPoolType.Health);
        let left: Float = pools.GetStatPoolValue(id, gamedataStatPoolType.Health, true);
        if left <= 0.0 || most <= 0.0 {
            return;   // this hit put it down (or there is nothing to read)
        }
        let pct: Float = 100.0 * evt.totalDamageReceived / most;
        npc.m_lfToughHits += 1;
        if evt.hitEvent.attackData.HasFlag(hitFlag.Headshot) {
            npc.m_lfToughHeads += 1;
        }
        npc.m_lfToughSum += pct;
        npc.m_lfToughTop = MaxF(npc.m_lfToughTop, pct);
        if npc.m_lfToughHits < sys.toughHits && npc.m_lfToughHeads < 2 {
            return;
        }
        if sys.lfToughLines >= 30 {
            return;
        }
        npc.m_lfToughDone = true;
        sys.lfToughLines += 1;
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let rec: ref<Character_Record> = npc.GetRecord();
        let aff: String = "?";
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            aff = EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        let rank: String = EnumValueToString("gamedataNPCRarity", Cast<Int64>(EnumInt(npc.GetNPCRarity())));
        let marks: String = "";
        let gm: ref<GodModeSystem> = GameInstance.GetGodModeSystem(game);
        if IsDefined(gm) && gm.HasGodMode(npc.GetEntityID(), gameGodModeType.Immortal) {
            marks += " IMMORTAL";
        }
        if IsDefined(gm) && gm.HasGodMode(npc.GetEntityID(), gameGodModeType.Invulnerable) {
            marks += " INVULNERABLE";
        }
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.InvulnerableAfterDefeated") {
            marks += " defeated-invulnerable";
        }
        // Cyberbane's people (its own tags on the dynamic entity; read through Codeware, no Cyberbane code named)
        let des: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(des) {
            let eid: EntityID = npc.GetEntityID();
            if des.IsTagged(eid, n"CB_Rival") { marks += " Cyberbane-Rival"; }
            if des.IsTagged(eid, n"CB_Apex") { marks += " Cyberbane-apex"; }
            if des.IsTagged(eid, n"CB_Lair") { marks += " Cyberbane-hideout"; }
            if des.IsTagged(eid, n"CB_Bounty") { marks += " Cyberbane-bounty"; }
            if des.IsTagged(eid, n"CB_Escort") { marks += " Cyberbane-escort"; }
            if des.IsTagged(eid, n"CB_Squad") { marks += " Cyberbane-squad"; }
        }
        if npc.HasTag(n"SONC_NPC") {
            marks += " Streets-of-Night-City";
        }
        if IsDefined(rec) && (rec.TagsContains(n"GRModPuppet") || rec.TagsContains(n"ReinforcementModPuppet")) {
            marks += " Reinforcements-copy";
        }
        if npc.m_lfSmallBoss == 1 {
            marks += " our-small-boss";
        }
        if StrLen(marks) == 0 {
            marks = " none";
        }
        sys.Event("tough: " + TDBID.ToStringDEBUG(npc.GetRecordID()) + " (" + aff + ", rank " + rank + ") took "
            + IntToString(npc.m_lfToughHits) + " hits from V (" + IntToString(npc.m_lfToughHeads) + " headshots): "
            + IntToString(RoundF(npc.m_lfToughSum)) + " % of its health in all, biggest hit " + FloatToStringPrec(npc.m_lfToughTop, 1)
            + " %, now at " + IntToString(RoundF(left)) + " % | max health " + IntToString(RoundF(most)) + " points, armour "
            + IntToString(RoundF(stats.GetStatValue(id, gamedataStatType.Armor))) + ", evasion "
            + IntToString(RoundF(stats.GetStatValue(id, gamedataStatType.Evasion))) + ", the game's per-hit cap "
            + FloatToStringPrec(stats.GetStatValue(id, gamedataStatType.MaxPercentDamageTakenPerHit), 1) + " % | marks:" + marks);
    }
}
