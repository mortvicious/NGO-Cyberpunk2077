// Enemy tactics: faction breach doctrine (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// Each faction breaches its own way. The squad's doctrine is that of the faction most of its fighters belong to:
//   loud            Maelstrom, Animals, Wraiths: they do not wait - two thirds of the hold time, 30 % less rest
//                   between breaches, one more through the door
//   street          Tyger Claws: a little quicker than standard (85 % of the hold time)
//   drilled         Arasaka, Militech, Kang Tao, Barghest, NCPD, Trauma Team: patient and in numbers - they wait
//                   half as long again before going in on their own, come at once when V is blinded, send one
//                   more, and only from a squad of three
//   ex-military     6th Street: 20 % more patient, otherwise standard
//   netrunner crew  Voodoo Boys, NetWatch: slow to come on their own (they would rather hack) - 60 % more hold
//                   time and half as long again between two; at once when V is blinded
//   opportunists    Scavengers: only when three or more of them are in the fight
// (Second play session, 2026-11-30: fights of 1 to 5 enemies never met the first numbers - squads of four and
// five, and no breach at all on a held corner for the netrunner crews - so no breach ever started.)
//   standard        everyone else (Valentinos, the Mox, Aldecaldos, mixed crowds)
// The numbers multiply the breach settings of the Enemy Tactics menu. Switch: Enemy Tactics -> Faction doctrine.
// To change a doctrine: For() below (then dev_tools\deploy_reds_checked.py and a game restart).

public struct LFDoctrine {
    public let name: String;
    public let hold: Float;         // x hold time before a breach on a held corner
    public let cool: Float;         // x rest between breaches
    public let extra: Int32;        // + breachers
    public let onHold: Bool;        // breaches on a held corner (false: only when V is blinded)
    public let minFighters: Int32;  // squad size it takes (0: the menu's)
}

public abstract class LFDoctrines {
    public static func Hooked() -> Bool {
        return true;
    }

    public static func Standard() -> LFDoctrine {
        let d: LFDoctrine;
        d.name = "standard";
        d.hold = 1.0;
        d.cool = 1.0;
        d.extra = 0;
        d.onHold = true;
        d.minFighters = 0;
        return d;
    }

    public static func For(faction: String) -> LFDoctrine {
        let d: LFDoctrine = LFDoctrines.Standard();
        if Equals(faction, "Maelstrom") || Equals(faction, "Animals") || Equals(faction, "Wraiths") {
            d.name = "loud";
            d.hold = 0.65;
            d.cool = 0.7;
            d.extra = 1;
        } else if Equals(faction, "TygerClaws") {
            d.name = "street";
            d.hold = 0.85;
        } else if Equals(faction, "Arasaka") || Equals(faction, "Militech") || Equals(faction, "KangTao") || Equals(faction, "Barghest")
            || Equals(faction, "NCPD") || Equals(faction, "TraumaTeam") {
            d.name = "drilled";
            d.hold = 1.5;
            d.extra = 1;
            d.minFighters = 3;
        } else if Equals(faction, "SixthStreet") {
            d.name = "ex-military";
            d.hold = 1.2;
        } else if Equals(faction, "VoodooBoys") || Equals(faction, "NetWatch") {
            d.name = "netrunner crew";
            d.hold = 1.6;
            d.cool = 1.5;
        } else if Equals(faction, "Scavengers") {
            d.name = "opportunists";
            d.minFighters = 3;
        }
        return d;
    }

    // one fighter's faction, added to the count
    public static func Tally(npc: ref<NPCPuppet>, out factions: array<String>, out counts: array<Int32>) -> Void {
        let faction: String = "";
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            faction = EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        let at: Int32 = ArrayFindFirst(factions, faction);
        if at < 0 {
            ArrayPush(factions, faction);
            ArrayPush(counts, 1);
        } else {
            counts[at] += 1;
        }
    }

    // the faction with the most fighters, for the log: "VoodooBoys x3"
    public static func Main(factions: array<String>, counts: array<Int32>) -> String {
        if ArraySize(factions) == 0 {
            return "nobody";
        }
        let best: Int32 = 0;
        let i: Int32 = 1;
        while i < ArraySize(factions) {
            if counts[i] > counts[best] {
                best = i;
            }
            i += 1;
        }
        let name: String = factions[best];
        if Equals(name, "") {
            name = "no faction";
        }
        return name + " x" + IntToString(counts[best]);
    }

    // the doctrine of the faction with the most fighters (standard when the module is off)
    public static func Pick(sys: ref<LFBreach>, factions: array<String>, counts: array<Int32>) -> LFDoctrine {
        if !sys.doctrineOn || ArraySize(factions) == 0 {
            return LFDoctrines.Standard();
        }
        let best: Int32 = 0;
        let i: Int32 = 1;
        while i < ArraySize(factions) {
            if counts[i] > counts[best] {
                best = i;
            }
            i += 1;
        }
        return LFDoctrines.For(factions[best]);
    }
}
