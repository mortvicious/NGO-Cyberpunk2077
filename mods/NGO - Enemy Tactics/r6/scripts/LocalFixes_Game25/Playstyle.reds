// Enemy tactics: reading V's playstyle (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// Once a second the squad reads how V is fighting and takes a posture. A posture only changes this package's own
// numbers - the breach (hold time, rest, how many, from how far) and the gait mix (walk and sprint shares):
//   cloaked         V carries an optical camo (the game's camo tag, which the modded camos share, and the perk
//                   cloaks): nobody is sent - no breach, no commit - until it is off. Nobody rushes what they
//                   cannot see.
//   time slowed     V's Sandevistan is running: nobody is sent while it lasts.
//   netrunner       V started two quickhack uploads within 20 s: get to the hacker - 60 % of the hold time, 30 %
//                   less rest, half as many again sprint.
//   marksman        V holds a sniper or precision rifle: close the distance - 60 % of the hold time, enemies up to
//                   20 m further out may be sent, half as many walk, half as many again sprint.
//   close-quarters  V holds a shotgun or a melee weapon: do not run onto it - 40 % more hold time, one fewer
//                   sent, half as many again walk, half as many sprint.
//   standard        anything else.
// The first that applies, top to bottom. A change of posture is written to the log.
// Switches (the module, and one per posture): Settings -> Mods -> NGO - Enemy Tactics -> Playstyle.

public struct LFPosture {
    public let name: String;
    public let hold: Float;     // x hold time before a breach
    public let cool: Float;     // x rest between breaches
    public let extra: Int32;    // + enemies sent
    public let reach: Float;    // + metres from which enemies may be sent
    public let walk: Float;     // x the share of moves that stay a walk
    public let sprint: Float;   // x the share that sprints
    public let allow: Bool;     // false: nobody is sent at all
}

public abstract class LFPlaystyle {
    public static func Hooked() -> Bool {
        return true;
    }

    public static func Standard() -> LFPosture {
        let p: LFPosture;
        p.name = "standard";
        p.hold = 1.0;
        p.cool = 1.0;
        p.extra = 0;
        p.reach = 0.0;
        p.walk = 1.0;
        p.sprint = 1.0;
        p.allow = true;
        return p;
    }

    public static func Cloaked(player: ref<PlayerPuppet>) -> Bool {   // (public since 2026-12-05 21:45: the rush and the duel ask too)
        return StatusEffectSystem.ObjectHasStatusEffectWithTag(player, n"CamoActiveOnPlayer")
            || StatusEffectSystem.ObjectHasStatusEffectWithTag(player, n"PerfectCloak")
            || StatusEffectSystem.ObjectHasStatusEffectWithTag(player, n"OpticalCamoSlideCoolPerk")
            || StatusEffectSystem.ObjectHasStatusEffectWithTag(player, n"OpticalCamoGrapple");
    }

    public static func Read(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> LFPosture {
        let p: LFPosture = LFPlaystyle.Standard();
        // uploads older than 20 s are forgotten
        let i: Int32 = ArraySize(sys.hacksAt) - 1;
        while i >= 0 {
            if now - sys.hacksAt[i] > 20.0 || now < sys.hacksAt[i] {
                ArrayErase(sys.hacksAt, i);
            }
            i -= 1;
        }
        if !sys.styleOn {
            return p;
        }
        let game: GameInstance = player.GetGame();
        if sys.styleCloak && LFPlaystyle.Cloaked(player) {
            p.name = "cloaked";
            p.allow = false;
            return p;
        }
        if sys.styleSlow && GameInstance.GetTimeSystem(game).IsTimeDilationActive(n"sandevistan") {
            p.name = "time slowed";
            p.allow = false;
            return p;
        }
        if sys.styleHacker && ArraySize(sys.hacksAt) >= 2 {
            p.name = "netrunner";
            p.hold = 0.6;
            p.cool = 0.7;
            p.sprint = 1.5;
            return p;
        }
        let weapon: ref<WeaponObject> = GameObject.GetActiveWeapon(player);
        if IsDefined(weapon) {
            let kind: gamedataItemType = RPGManager.GetItemType(weapon.GetItemID());
            if sys.styleSniper && (Equals(kind, gamedataItemType.Wea_SniperRifle) || Equals(kind, gamedataItemType.Wea_PrecisionRifle)) {
                p.name = "marksman";
                p.hold = 0.6;
                p.reach = 20.0;
                p.walk = 0.5;
                p.sprint = 1.5;
                return p;
            }
            if sys.styleClose && (Equals(kind, gamedataItemType.Wea_Shotgun) || Equals(kind, gamedataItemType.Wea_ShotgunDual) || WeaponObject.IsMelee(weapon.GetItemID())) {
                p.name = "close-quarters";
                p.hold = 1.4;
                p.extra = -1;
                p.walk = 1.5;
                p.sprint = 0.5;
                return p;
            }
        }
        return p;
    }
}
