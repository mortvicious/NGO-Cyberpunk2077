// Sandevistan Protocol - the 20 perks of the tree and where they stand (2026-12-09).
// Same numbers as the design doc and Sandevistan Protocol - design\tree_mockup.template.html (x, y here = the mockup's
// 1080p position x 2, i.e. the game's 4K ink units). The list ORDER is the save format (SPSystem.m_levels): append only.
module SandevistanProtocol

public class SPPerkDef {
    public let id: CName;
    public let branch: Int32;        // 0 Flicker, 1 Descent, 2 Dead Angle, 3 between branches
    public let tier: Int32;          // 1-3, 4 = edge
    public let kind: Int32;          // 0 milestone, 1 perk, 2 master
    public let x: Float;
    public let y: Float;
    public let levels: Int32;
    public let icon: CName;          // atlas part in sp_perk_icons.inkatlas
    public let darkIcon: CName;      // n"" when it has no dark form
    public let name: String;
    public let what: String;
    public let price: String;
    public let dark: String;
    public let needs: array<CName>;

    public static func Make(id: CName, branch: Int32, tier: Int32, kind: Int32, x: Float, levels: Int32, icon: CName,
                            name: String, what: String, price: String) -> ref<SPPerkDef> {
        let p = new SPPerkDef();
        p.id = id;
        p.branch = branch;
        p.tier = tier;
        p.kind = kind;
        p.x = x * 2.0;
        p.y = SPTree.RowY(tier);
        p.levels = levels;
        p.icon = icon;
        p.name = name;
        p.what = what;
        p.price = price;
        return p;
    }

    public final func Needs(a: CName) -> ref<SPPerkDef> {
        ArrayPush(this.needs, a);
        return this;
    }

    public final func Dark(icon: CName, text: String) -> ref<SPPerkDef> {
        this.darkIcon = icon;
        this.dark = text;
        return this;
    }

    // Insight a level
    public final func Cost() -> Int32 {
        return this.kind == 2 ? 3 : 1;
    }
}

public abstract class SPTree {
    public static func RowY(tier: Int32) -> Float {
        switch tier {
            case 1: return 1660.0;
            case 2: return 1250.0;
            case 3: return 840.0;
        }
        return 430.0;
    }

    public static func TierReflexes(tier: Int32) -> Int32 {
        switch tier {
            case 1: return 4;
            case 2: return 9;
            case 3: return 15;
        }
        return 20;
    }

    // the deepest Fluctuation Point V must have touched for a tier
    public static func TierPoint(tier: Int32) -> Int32 {
        return tier - 1;
    }

    public static func TierLabel(tier: Int32) -> String {
        return tier >= 4 ? "EDGE" : "TIER " + IntToString(tier);
    }

    public static func TierNeed(tier: Int32) -> String {
        let s = "REFLEXES " + IntToString(SPTree.TierReflexes(tier));
        if SPTree.TierPoint(tier) > 0 {
            s += " · POINT " + SPDepth.Roman(SPTree.TierPoint(tier));
        }
        return s;
    }

    public static func BranchName(b: Int32) -> String {
        switch b {
            case 0: return "FLICKER // MOVEMENT";
            case 1: return "DESCENT // DEPTH AND THE BODY";
            case 2: return "DEAD ANGLE // GUNS";
        }
        return "BETWEEN BRANCHES";
    }

    public static func Defs() -> array<ref<SPPerkDef>> {
        let d: array<ref<SPPerkDef>>;
        // Flicker - movement
        ArrayPush(d, SPPerkDef.Make(n"afterstep", 0, 1, 0, 430.0, 2, n"Afterstep", "Afterstep",
            "Inside the Sandevistan a dash carries 25 % farther. Level 2: 50 % farther and held longer, so it carries on into the next move.", "Level 2: half the Overdrive a dash"));
        ArrayPush(d, SPPerkDef.Make(n"slipstream", 0, 1, 1, 305.0, 1, n"Slipstream", "Slipstream",
            "Inside the Sandevistan, moving fast across your view makes shots miss - up to 40 % at a full sideways run.", "Passive, grows with your real speed").Needs(n"afterstep"));
        ArrayPush(d, SPPerkDef.Make(n"closing", 0, 2, 0, 430.0, 2, n"Closing_Distance", "Closing Distance",
            "Quick melee lunges up to 12 m to the enemy under the crosshair. Level 2: 20 m.", "Overdrive +8 · outside the Sandevistan +16").Needs(n"afterstep"));
        ArrayPush(d, SPPerkDef.Make(n"slide", 0, 2, 1, 305.0, 1, n"Slide_Burst", "Slide Burst",
            "A slide started inside the Sandevistan holds the implant steady for 1 s: no stutter, no aim sway, the slide carries on.", "Overdrive +6").Needs(n"closing"));
        ArrayPush(d, SPPerkDef.Make(n"shadow", 0, 3, 0, 430.0, 2, n"Shadow_Step", "Shadow Step",
            "Tag 2 enemies (level 2: 3), blink behind each: finisher, point-blank shot or knockdown.", "Overdrive +15 a target").Needs(n"closing")
            .Dark(n"Shadow_Step_dark", "No limit to the tags past a Fluctuation Point."));
        ArrayPush(d, SPPerkDef.Make(n"hundred", 0, 4, 2, 430.0, 1, n"Hundred_Steps", "Hundred Steps",
            "Strike every enemy in view within 25 m in near-frozen time. A come-down follows.", "Only past a point · once per game day").Needs(n"shadow"));
        // Descent - depth and the body
        ArrayPush(d, SPPerkDef.Make(n"breath", 1, 1, 0, 800.0, 3, n"Breath_Control", "Breath Control",
            "Overdrive rises 10 / 20 / 30 % slower.", "Passive"));
        ArrayPush(d, SPPerkDef.Make(n"steady", 1, 1, 1, 675.0, 1, n"Steady_Hands", "Steady Hands",
            "No tremor from Phase I and II; half the aim sway from depth.", "Passive").Needs(n"breath"));
        ArrayPush(d, SPPerkDef.Make(n"letgo", 1, 2, 0, 800.0, 1, n"Let_Go", "Let Go",
            "Pass Fluctuation Point I - the first overclock beyond the implant's speed. Without it the Sandevistan lets go of V there.", "Deeper points need Distortion").Needs(n"breath"));
        ArrayPush(d, SPPerkDef.Make(n"grit", 1, 2, 1, 925.0, 1, n"Grit", "Grit",
            "Phase effects one degree milder; come-downs 30 % shorter; 30 % fewer stutters.", "Passive").Needs(n"letgo"));
        ArrayPush(d, SPPerkDef.Make(n"flow", 1, 3, 0, 800.0, 2, n"Flow_State", "Flow State",
            "Kills less than 1.5 s apart chain: each link lowers Overdrive and holds the implant steady for 2 s. A broken chain spikes it. Level 2: 2 s window.", "Chain window 1.5 / 2 s").Needs(n"letgo")
            .Dark(n"Flow_State_dark", "The chain never breaks - each link adds Distortion."));
        ArrayPush(d, SPPerkDef.Make(n"second", 1, 3, 1, 675.0, 1, n"Second_Breath", "Second Breath",
            "Once a fight a come-down is skipped: 2 s more at depth.", "Once per fight").Needs(n"flow"));
        ArrayPush(d, SPPerkDef.Make(n"zero", 1, 4, 2, 800.0, 1, n"Zero", "Zero",
            "The world almost stops for 2 real seconds. Then V is pushed to the next point.", "Only past a point · once per game day").Needs(n"flow"));
        // Dead Angle - guns
        ArrayPush(d, SPPerkDef.Make(n"preaim", 2, 1, 0, 1170.0, 2, n"Pre_aim", "Pre-aim",
            "Starting the Sandevistan snaps the aim to the nearest head within 10 deg. Level 2: every kill snaps to the next.", "Overdrive +4 a snap"));
        ArrayPush(d, SPPerkDef.Make(n"anglelock", 2, 2, 0, 1170.0, 2, n"Angle_Lock", "Angle Lock",
            "Lock a target and blink through 3 angles (level 2: 4) - side, high, behind, low - camera on its head. She aims and fires.", "Overdrive +10 an angle").Needs(n"preaim"));
        ArrayPush(d, SPPerkDef.Make(n"danger", 2, 2, 1, 1295.0, 1, n"Danger_Sense", "Danger Sense",
            "Enemies about to shoot V glint first.", "Inside the Sandevistan").Needs(n"anglelock"));
        ArrayPush(d, SPPerkDef.Make(n"crossfire", 2, 3, 0, 1170.0, 1, n"Crossfire_Step", "Crossfire Step",
            "A kill in Angle Lock carries the lock to the next enemy, up to 3.", "Overdrive +12 a jump").Needs(n"anglelock")
            .Dark(n"Crossfire_Step_dark", "The lock jumps to enemies she cannot see."));
        ArrayPush(d, SPPerkDef.Make(n"thousand", 2, 4, 2, 1170.0, 1, n"Thousand_Angles", "Thousand Angles",
            "Every enemy in view locked; angles cycled across all of them. She pulls the trigger.", "Only past a point · once per 6 game hours").Needs(n"crossfire"));
        // between branches
        ArrayPush(d, SPPerkDef.Make(n"momentum", 3, 2, 1, 615.0, 1, n"Momentum_Tap", "Momentum Tap",
            "Overdrive falls while V moves fast inside the Sandevistan; standing still raises it twice as fast.", "Flicker - Descent").Needs(n"closing").Needs(n"letgo"));
        ArrayPush(d, SPPerkDef.Make(n"rhythm", 3, 3, 1, 985.0, 1, n"Killing_Rhythm", "Killing Rhythm",
            "Each headshot inside the Sandevistan: Overdrive -5. Three in a row: the next Angle Lock is free.", "Descent - Dead Angle").Needs(n"flow").Needs(n"crossfire"));
        return d;
    }

    // wires: pairs of ids, all straight lines like the game's
    public static func Wires() -> array<CName> {
        return [n"afterstep", n"slipstream", n"afterstep", n"closing", n"closing", n"slide", n"closing", n"shadow", n"shadow", n"hundred",
                n"breath", n"steady", n"breath", n"letgo", n"letgo", n"grit", n"letgo", n"flow", n"flow", n"second", n"flow", n"zero",
                n"preaim", n"anglelock", n"anglelock", n"danger", n"anglelock", n"crossfire", n"crossfire", n"thousand",
                n"closing", n"momentum", n"momentum", n"letgo", n"flow", n"rhythm", n"rhythm", n"crossfire"];
    }
}
