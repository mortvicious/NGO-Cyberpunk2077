// MBAI bridge, script half (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// Faster "threat hops" - the sudden sidestep an enemy makes when V aims at it (Much Better AI's Footwork
// evasion). MBAI times hops per enemy rank (trash 14 s, normal 8, rare 6, officer 4.5, elite 3, MaxTac 2, times
// its "dodge interval" setting, whose menu minimum is 0.5) and starts that as the cooldown
// "OutOfLineOfSightDodge" through AIActionHelper.StartCooldown(npc, name, seconds). This wrap scales that one
// cooldown by the Enemy Tactics setting "hop timing" (LFBreach.hopScale; HopScale() when the system is not there).
// Since 2026-12-01 21:30 also MBAI's strafe timing, which replaces the game's and Combat Revolution's for every
// human enemy fighting V (so StrafeTuning's strafe sliders mostly did nothing in fights): "Strafing",
// "StrafingHit", "StrafingEvade" and its own "MBAICombatStrafeCadence", by LFBreach.strafeScale. And MBAI makes an
// aggressive enemy hop half as often and strafe 1.5x slower; our faction temperaments make whole gangs aggressive, so
// for those the factor is taken back out (house rule: harder only). Reckless enemies never hop in MBAI: unchanged.
// MBAI's melee "leave the line of fire" dodge shares the name OutOfLineOfSightDodge and is scaled with the hops.
// (MBAI's class can't be wrapped directly: @wrapMethod does not reach classes of another mod's module.)
// The CET half (MBAIBridge\init.lua) widens the trigger cone and reports HopScale() from here.
// House rule: harder only - keep HopScale() at or below 1.0.
// (2026-12-05 22:00, duel mode in the main profile) An enemy in one of our duels (Duel.reds) moves on our dodges only:
// Much Better AI's hop and strafe timers start at least duelMbaiHold (6 s) for it, so its own hops do not land in the
// middle of our runs and our "fire before the next dodge" rule holds. 0 in the menu = Much Better AI keeps its own.

public abstract class LFMBAIBridge {
    // Share of MBAI's own hop timing when the Enemy Tactics system is not there: 1.0 = unchanged, 0.3 = 3x as often.
    public static func HopScale() -> Float {
        return 0.3;
    }

    // the factor for one cooldown start; 1.0 = not ours to change
    public static func Scale(npc: ref<NPCPuppet>, name: CName) -> Float {
        let hop: Bool = Equals(name, n"OutOfLineOfSightDodge");
        let strafe: Bool = Equals(name, n"Strafing") || Equals(name, n"StrafingHit") || Equals(name, n"StrafingEvade")
            || Equals(name, n"MBAICombatStrafeCadence");
        if !hop && !strafe {
            return 1.0;
        }
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        let k: Float = hop ? LFMBAIBridge.HopScale() : 0.6;
        if IsDefined(sys) {
            k = hop ? sys.hopScale : sys.strafeScale;
        }
        if LFTemperament.Raw(npc) == 1 {
            k *= hop ? 0.5 : 0.6667;   // MBAI: aggressive x2.0 hop, x1.5 strafe
        }
        return ClampF(k, 0.1, 1.0);
    }

    // the cooldown to start: scaled as above, and held for an enemy in one of our duels
    public static func Duration(npc: ref<NPCPuppet>, name: CName, duration: Float) -> Float {
        let k: Float = LFMBAIBridge.Scale(npc, name);
        if k >= 1.0 && !Equals(name, n"OutOfLineOfSightDodge") && !Equals(name, n"Strafing") && !Equals(name, n"StrafingHit")
            && !Equals(name, n"StrafingEvade") && !Equals(name, n"MBAICombatStrafeCadence") {
            return duration;
        }
        let d: Float = duration * k;
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if IsDefined(sys) && sys.duelOn && LFDuel.In(sys, npc) {
            // (2026-12-05 23:00) a duellist: Much Better AI's hop is held (the duel's dodges replace it), but strafes -
            // they move with the gun up and fire - come sooner (before 23:00 both were held, so it stood between dodges)
            if Equals(name, n"OutOfLineOfSightDodge") {
                if sys.duelMbaiHold > 0.0 && d < sys.duelMbaiHold {
                    sys.lfDuelMbaiHeld += 1;
                    return sys.duelMbaiHold;
                }
            } else if sys.duelStrafeScale < 0.999 && (Equals(name, n"Strafing") || Equals(name, n"StrafingHit") || Equals(name, n"StrafingEvade")
                || Equals(name, n"MBAICombatStrafeCadence")) {
                sys.lfDuelStrafeSped += 1;
                return d * sys.duelStrafeScale;
            }
        }
        return d;
    }

    // true = this file is compiled and loaded (read by the CET half for its report)
    public static func HopHooked() -> Bool {
        return true;
    }

    // true = Much Better AI's flanks, suppressors and protector moves are no longer switched off by its
    // Immersive Shooting AI check (the patched r6\scripts\MuchBetterAI\Core\Compatibility.reds is in; MbaiGate.reds)
    public static func FlanksUnblocked() -> Bool {
        return !LFMbaiStepsAsideForIsai();
    }
}

@wrapMethod(AIActionHelper)
public final static func StartCooldown(self: ref<GameObject>, cooldownName: CName, duration: Float) -> Int32 {
    let npc: ref<NPCPuppet> = self as NPCPuppet;
    if duration > 0.0 && IsDefined(npc) && npc.IsAttached() {
        return wrappedMethod(self, cooldownName, LFMBAIBridge.Duration(npc, cooldownName, duration));
    }
    return wrappedMethod(self, cooldownName, duration);
}
