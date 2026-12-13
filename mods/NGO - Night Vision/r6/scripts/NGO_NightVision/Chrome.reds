// NGO - Night Vision: implant signatures (chrome scan, deep scan), 2026-12-13.
// Read from the stats the game, Enemies of NC and Cyber Enemies put on enemies (HasSandevistan, HasKerenzikov,
// CanUseMantisBlades, CanUseStrongArms, CanUseProjectileLauncher, CanUseOpticalCamo, HasSubdermalArmor, HasSecondHeart,
// HasChargeJump, CanDash, CanUseRetractableShield, HasBerserk; Cyber Enemies' CE_Has* stats by name when installed).
// "Running now" is what the game shows: an individual time dilation (Sandevistan / Kerenzikov), the Cloaked status
// (optical camo). Whether an enemy's implant is charged is not readable (enemies have no charge pool in script).
module NGONightVision

public abstract class NGONVChrome {
    // a stat by name (another mod's TweakXL stat), -1 when the game does not know it
    public static func Stat(name: CName) -> Int64 {
        let v: Int64 = EnumValueFromName(n"gamedataStatType", name);
        if v < Cast<Int64>(0) || NotEquals(EnumValueToName(n"gamedataStatType", v), name) {
            return Cast<Int64>(-1);
        }
        return v;
    }

    private static func Has(stats: ref<StatsSystem>, sid: StatsObjectID, st: gamedataStatType) -> Bool {
        return stats.GetStatValue(sid, st) > 0.0;
    }

    private static func HasNamed(stats: ref<StatsSystem>, sid: StatsObjectID, name: CName) -> Bool {
        let v: Int64 = NGONVChrome.Stat(name);
        if v < Cast<Int64>(0) {
            return false;
        }
        return stats.GetStatValue(sid, IntEnum<gamedataStatType>(v)) > 0.0;
    }

    // one implant: "SAN2" (code + 0 at rest / 2 running; 1 = charged is not measurable) or its name for the window
    private static func Add(list: String, code: String, word: String, running: Bool, long: Bool) -> String {
        let item: String = long ? word : code + (running ? "2" : "0");
        return StrLen(list) > 0 ? list + "," + item : item;
    }

    // short: "imp=SAN2,MNT0" for Targets(); long: "Sandevistan (running), Mantis blades" for Details(). Empty: no chrome.
    public static func Read(npc: ref<ScriptedPuppet>, stats: ref<StatsSystem>, opt long: Bool) -> String {
        if !IsDefined(npc) || !npc.IsAttached() {
            return "";
        }
        let sid: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        let l: String = "";
        let dilated: Bool = npc.HasIndividualTimeDilation();
        let sandy: Bool = NGONVChrome.Has(stats, sid, gamedataStatType.HasSandevistan);
        if sandy { l = NGONVChrome.Add(l, "SAN", dilated ? "Sandevistan (running)" : "Sandevistan", dilated, long); }
        if NGONVChrome.Has(stats, sid, gamedataStatType.HasKerenzikov) {
            let run: Bool = dilated && !sandy;
            l = NGONVChrome.Add(l, "KRZ", run ? "Kerenzikov (running)" : "Kerenzikov", run, long);
        }
        if NGONVChrome.Has(stats, sid, gamedataStatType.CanUseMantisBlades) { l = NGONVChrome.Add(l, "MNT", "Mantis blades", false, long); }
        if NGONVChrome.Has(stats, sid, gamedataStatType.CanUseStrongArms) { l = NGONVChrome.Add(l, "GOR", "Gorilla arms", false, long); }
        if NGONVChrome.Has(stats, sid, gamedataStatType.CanUseProjectileLauncher) { l = NGONVChrome.Add(l, "PRJ", "Projectile launcher", false, long); }
        if npc.IsNetrunnerPuppet() || NGONVChrome.Has(stats, sid, gamedataStatType.HasCyberdeck) {
            let up: Bool = npc.IsHackingPlayer();
            l = NGONVChrome.Add(l, "NET", up ? "Cyberdeck (uploading)" : "Cyberdeck", up, long);
        }
        if NGONVChrome.Has(stats, sid, gamedataStatType.CanUseOpticalCamo) {
            let camo: Bool = StatusEffectSystem.ObjectHasStatusEffectOfType(npc, gamedataStatusEffectType.Cloaked);
            l = NGONVChrome.Add(l, "OPT", camo ? "Optical camo (on)" : "Optical camo", camo, long);
        }
        if NGONVChrome.Has(stats, sid, gamedataStatType.HasSubdermalArmor) { l = NGONVChrome.Add(l, "SUB", "Subdermal armour", false, long); }
        if NGONVChrome.Has(stats, sid, gamedataStatType.HasSecondHeart) { l = NGONVChrome.Add(l, "HRT", "Second heart", false, long); }
        if NGONVChrome.Has(stats, sid, gamedataStatType.HasChargeJump) { l = NGONVChrome.Add(l, "JMP", "Reinforced tendons", false, long); }
        if NGONVChrome.Has(stats, sid, gamedataStatType.CanUseRetractableShield) { l = NGONVChrome.Add(l, "SHD", "Arm shield", false, long); }
        if NGONVChrome.Has(stats, sid, gamedataStatType.HasBerserk) { l = NGONVChrome.Add(l, "BER", "Berserk", false, long); }
        if NGONVChrome.Has(stats, sid, gamedataStatType.CanDash) { l = NGONVChrome.Add(l, "DSH", "Dash", false, long); }
        if NGONVChrome.HasNamed(stats, sid, n"CE_HasFlashStep") { l = NGONVChrome.Add(l, "FLS", "Flash step", false, long); }
        if NGONVChrome.HasNamed(stats, sid, n"CE_HasRadar") { l = NGONVChrome.Add(l, "RAD", "Radar", false, long); }
        if NGONVChrome.HasNamed(stats, sid, n"CE_HasAWACS") { l = NGONVChrome.Add(l, "AWC", "AWACS link", false, long); }
        if NGONVChrome.HasNamed(stats, sid, n"CE_HasThreatDetector") { l = NGONVChrome.Add(l, "THD", "Threat detector", false, long); }
        if StrLen(l) == 0 {
            return "";
        }
        return long ? l : "imp=" + l;
    }
}
