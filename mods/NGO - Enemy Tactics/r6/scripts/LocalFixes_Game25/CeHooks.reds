// Hooks for the Combat Evolved patch (2026-12-05). Part of "Local Fixes - Game 2.5 compatibility".
//
// Everything that knows Combat Evolved lives in its own Vortex mod, "Local Fixes - Combat Evolved patch" (module
// LocalFixesCE, source folder of that name next to this package). This package only asks two questions, here:
//
//  * LFCe.Busy(npc)  - Combat Evolved has this enemy on one of its own orders (or it flees). Asked by
//    LFForeign.OwnFight (Orders.reds), which every order-giving module asks, so ours wait for its orders to end.
//  * LFCe.Sandy(npc) - Combat Evolved's enemy Sandevistan is running on it (its own time-dilation reason, no game
//    status effect). Our bursts skip it and LFStrike.GiveBack never clears it (Strike.reds): an enemy has ONE slot.
//
// Without the patch (the main profile) both answer "no" and the package behaves exactly as before.

@if(ModuleExists("LocalFixesCE"))
import LocalFixesCE.*

@if(ModuleExists("LocalFixesCE"))
public abstract class LFCe {
    public static func On() -> Bool {
        return CeLinkOn();
    }
    public static func Busy(npc: ref<ScriptedPuppet>) -> Bool {
        return CeLinkBusy(npc);
    }
    public static func Sandy(npc: ref<NPCPuppet>) -> Bool {
        return CeLinkSandy(npc);
    }
    // (2026-12-05, Duel.reds) 0..1: how well its nerve holds (composure, morale wound, suppression); its boldness
    public static func Nerve(npc: ref<ScriptedPuppet>) -> Float {
        return CeLinkNerve(npc);
    }
    public static func Bold(npc: ref<ScriptedPuppet>) -> Float {
        return CeLinkBold(npc);
    }
    // (2026-12-05 19:10, Duel.reds) sim time of its last shot at V (Combat Evolved stamps it per shot); -1 unknown
    // (22:00) or our own stamp (Score.reds, every enemy round at V), whichever is later
    public static func LastShot(npc: ref<ScriptedPuppet>) -> Float {
        let ours: Float = LFCe.OwnShot(npc);
        return MaxF(CeLinkLastShot(npc), ours);
    }
    public static func OwnShot(npc: ref<ScriptedPuppet>) -> Float {
        let n: ref<NPCPuppet> = npc as NPCPuppet;
        return IsDefined(n) && n.m_lfShotAt > 0.0 ? n.m_lfShotAt : -1.0;
    }
}

@if(!ModuleExists("LocalFixesCE"))
public abstract class LFCe {
    public static func On() -> Bool {
        return false;
    }
    public static func Busy(npc: ref<ScriptedPuppet>) -> Bool {
        return false;
    }
    public static func Sandy(npc: ref<NPCPuppet>) -> Bool {
        return false;
    }
    // (22:00, duel mode in the main profile) without Combat Evolved: from the enemy's temperament and health (LFNerve)
    public static func Nerve(npc: ref<ScriptedPuppet>) -> Float {
        return LFNerve.Nerve(npc);
    }
    public static func Bold(npc: ref<ScriptedPuppet>) -> Float {
        return LFNerve.Bold(npc);
    }
    // (22:00) without Combat Evolved: our own stamp (Score.reds, every enemy round at V); -1 never
    public static func LastShot(npc: ref<ScriptedPuppet>) -> Float {
        return LFCe.OwnShot(npc);
    }
    public static func OwnShot(npc: ref<ScriptedPuppet>) -> Float {
        let n: ref<NPCPuppet> = npc as NPCPuppet;
        return IsDefined(n) && n.m_lfShotAt > 0.0 ? n.m_lfShotAt : -1.0;
    }
}

// (2026-12-05 22:00) Nerve and boldness where Combat Evolved does not keep them (the main profile): the temperament the
// game, the mods and Temperament.reds gave the enemy (reckless ... cautious), and for the nerve its health - a badly hurt
// enemy backs off (the duel's Forward: nerve < 0.35 steps back). Same scale as Combat Evolved's: 0..1.
public abstract class LFNerve {
    public static func Bold(npc: ref<ScriptedPuppet>) -> Float {
        let n: ref<NPCPuppet> = npc as NPCPuppet;
        if !IsDefined(n) {
            return 0.5;
        }
        switch LFTemperament.Of(n) {
            case 0: return 0.9;
            case 1: return 0.7;
            case 3: return 0.35;
            case 4: return 0.2;
            default: return 0.5;
        }
    }
    public static func Nerve(npc: ref<ScriptedPuppet>) -> Float {
        let n: ref<NPCPuppet> = npc as NPCPuppet;
        if !IsDefined(n) {
            return 0.7;
        }
        let health: Float = GameInstance.GetStatPoolsSystem(n.GetGame()).GetStatPoolValue(Cast<StatsObjectID>(n.GetEntityID()), gamedataStatPoolType.Health, true) / 100.0;
        return ClampF(0.45 + 0.5 * LFNerve.Bold(npc) - 0.5 * (1.0 - ClampF(health, 0.0, 1.0)), 0.0, 1.0);
    }
}
