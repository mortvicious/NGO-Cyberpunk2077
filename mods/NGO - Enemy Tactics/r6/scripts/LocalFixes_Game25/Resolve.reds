// Enemy tactics: commit or fall back (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// Commit: when V's health is at or under commitHealth percent, the squad comes now - a breach starts whatever
// the rest between breaches, the hold time, who has her in sight, the squad's size or its doctrine say, with one
// more enemy than usual (one is enough to send). Then commitCooldown seconds before it can happen again.
// Still not sent: netrunners, marksmen, bosses, anyone in the game's fear state, anyone behind a kill zone.
//
// Fall back: when a squad that was at least fallbackFrom strong in this fight is down to fallbackLeft or fewer,
// the ones left stop coming. They are never sent in a breach or a punish push, a mark they carry is taken off,
// and they carry BaseStatusEffect.LF_Wary (the same marker kill-zone memory uses), which holds the game's
// catch-up and Enemies of NC's push out of cover: V has to go and get them. Reckless enemies are left out - they
// keep fighting as they are. If more enemies join the fight the squad is above the number again and carries on.
// Much Better AI's own positioning is not held by the marker: an enemy may still shift for a firing line.
//
// Not here: running away. Cyberbane does that (its morale), and it stands down while Much Better AI is installed.
// Switches and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Commit or fall back.

public abstract class LFResolve {
    public static func Hooked() -> Bool {
        return true;
    }

    public static func Commit(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Bool {
        if !sys.commitOn || now < sys.commitNext {
            return false;
        }
        let health: Float = GameInstance.GetStatPoolsSystem(player.GetGame()).GetStatPoolValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatPoolType.Health, true);
        return health > 0.0 && health <= sys.commitHealth;
    }

    // true = the squad is holding this second (the caller then sends nobody)
    public static func FallBack(sys: ref<LFBreach>, squad: array<ref<NPCPuppet>>, now: Float) -> Bool {
        let left: Int32 = ArraySize(squad);
        if !sys.fallbackOn || left == 0 || left > sys.fallbackLeft || sys.peak < sys.fallbackFrom {
            return false;   // (fellBack stays set: one log line per fight)
        }
        for npc in squad {
            if LFTemperament.Of(npc) != 0 {
                StatusEffectHelper.RemoveStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush");
                StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.LF_Wary");
            }
        }
        if !sys.fellBack {
            sys.fellBack = true;
            sys.Event("fall back: " + IntToString(left) + " left of " + IntToString(sys.peak) + " - they hold and make V come to them");
        }
        return true;
    }
}
