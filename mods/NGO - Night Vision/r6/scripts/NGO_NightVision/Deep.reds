// NGO - Night Vision: the deep scan's data windows (2026-12-13). Details(id) answers one line of key=value; pairs for a
// target the current scan holds (ids from Targets()). Read on demand: Lua asks only for the few windows it shows.
module NGONightVision

public abstract class NGONVDeep {
    private static func Pair(out line: String, key: String, value: String) -> Void {
        if StrLen(value) == 0 {
            return;
        }
        line += key + "=" + NGONVOptics.Clean(value) + ";";
    }

    public static func RankName(npc: ref<ScriptedPuppet>) -> String {
        if npc.IsBoss() {
            return "boss";
        }
        switch npc.GetNPCRarity() {
            case gamedataNPCRarity.MaxTac: return "maxtac";
            case gamedataNPCRarity.Elite: return "elite";
            case gamedataNPCRarity.Officer: return "officer";
            case gamedataNPCRarity.Rare: return "rare";
            case gamedataNPCRarity.Normal: return "normal";
            case gamedataNPCRarity.Weak: return "weak";
            case gamedataNPCRarity.Trash: return "trash";
        }
        return "";
    }

    public static func StateName(npc: ref<ScriptedPuppet>) -> String {
        switch npc.GetHighLevelStateFromBlackboard() {
            case gamedataNPCHighLevelState.Relaxed: return "relaxed";
            case gamedataNPCHighLevelState.Alerted: return "alerted";
            case gamedataNPCHighLevelState.Stealth: return "searching";
            case gamedataNPCHighLevelState.Combat: return "fighting";
            case gamedataNPCHighLevelState.Fear: return "afraid";
            case gamedataNPCHighLevelState.Wounded: return "wounded";
            case gamedataNPCHighLevelState.Unconscious: return "unconscious";
        }
        return "";
    }

    // name first (the window's title), then the rows Lua shows (at most 6), then the rest
    public static func Details(player: ref<PlayerPuppet>, t: ref<NGONVTarget>) -> String {
        if !IsDefined(player) || !IsDefined(t) {
            return "";
        }
        let obj: ref<GameObject> = t.obj;
        if !IsDefined(obj) || !obj.IsAttached() {
            return "";
        }
        let line: String = "";
        let game: GameInstance = player.GetGame();
        NGONVDeep.Pair(line, "name", obj.GetDisplayName());
        let npc: ref<ScriptedPuppet> = obj as ScriptedPuppet;
        if IsDefined(npc) {
            let sid: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
            let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
            let rec: ref<Character_Record> = npc.GetRecord();
            if IsDefined(rec) && IsDefined(rec.Affiliation()) {
                let aff: String = GetLocalizedTextByKey(rec.Affiliation().LocalizedName());
                NGONVDeep.Pair(line, "faction", StrLen(aff) > 0 ? aff : NameToString(rec.Affiliation().EnumName()));
            }
            let hostile: Bool = Equals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Hostile);
            NGONVDeep.Pair(line, "threat", NGONVDeep.RankName(npc) + " lvl " + IntToString(RoundF(stats.GetStatValue(sid, gamedataStatType.PowerLevel)))
                + (hostile ? "" : " (not hostile)"));
            let hp: Float = GameInstance.GetStatPoolsSystem(game).GetStatPoolValue(sid, gamedataStatPoolType.Health, true);
            NGONVDeep.Pair(line, "health", IntToString(RoundF(hp)) + "% armour " + IntToString(RoundF(stats.GetStatValue(sid, gamedataStatType.Armor))));
            let w: ref<WeaponObject> = ScriptedPuppet.GetActiveWeapon(npc);
            if IsDefined(w) {
                NGONVDeep.Pair(line, "weapon", w.GetDisplayName());
            }
            NGONVDeep.Pair(line, "cyberware", NGONVChrome.Read(npc, stats, true));
            let status: String = NGONVDeep.StateName(npc);
            let senses: ref<SenseComponent> = npc.GetSensesComponent();
            if hostile && IsDefined(senses) {
                if senses.IsAgentVisible(player) {
                    status += ", sees V";
                } else {
                    let aware: Int32 = RoundF(ClampF(senses.GetDetection(player.GetEntityID()), 0.0, 100.0));
                    if aware > 0 {
                        status += ", aware " + IntToString(aware) + "%";
                    }
                }
            }
            if npc.IsHackingPlayer() {
                status += ", hacking V";
            }
            NGONVDeep.Pair(line, "status", status);
            let n: ref<NPCPuppet> = npc as NPCPuppet;
            if IsDefined(n) {
                let b: Bounty = n.GetBounty();
                if b.m_moneyAmount > 0 || b.m_wantedStars > 0 {
                    NGONVDeep.Pair(line, "bounty", IntToString(b.m_moneyAmount) + " eddies, " + IntToString(b.m_wantedStars) + " stars");
                }
            }
            NGONVDeep.Pair(line, "dist", FloatToStringPrec(t.dist, 1) + " m");
            NGONVDeep.Pair(line, "id", t.id);
            return line;
        }
        let dev: ref<Device> = obj as Device;
        if IsDefined(dev) {
            let hostile: Bool = Equals(GameObject.GetAttitudeTowards(dev, player), EAIAttitude.AIA_Hostile);
            NGONVDeep.Pair(line, "owner", hostile ? "hostile to V" : "neutral");
            let ps: ref<ScriptableDeviceComponentPS> = dev.GetDevicePS();
            if IsDefined(ps) {
                let aps: array<ref<AccessPointControllerPS>> = ps.GetAccessPoints();
                NGONVDeep.Pair(line, "network", ArraySize(aps) > 0 ? aps[0].GetNetworkName() : "none");
                NGONVDeep.Pair(line, "state", ps.IsBroken() ? "broken" : (ps.IsON() ? "on" : "off"));
            }
            NGONVDeep.Pair(line, "dist", FloatToStringPrec(t.dist, 1) + " m");
            NGONVDeep.Pair(line, "id", t.id);
        }
        return line;
    }
}
