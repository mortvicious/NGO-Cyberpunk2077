// Wounded enemies and their rescuers (2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// The game lets an enemy live for a moment after a limb is shot off; Relentless Live Dismemberment (Cazanu) keeps
// such enemies alive for a long time - crawling, propped up and shooting, kneeling, fighting one-armed - and has a
// comrade walk over and drag them into cover. To the tactics modules these all looked like ordinary fighters:
// the nearest "fighter" is sent first on a breach, so a crawler next to V took a place and nothing moved; a
// rescuer was told to rush; a squad of two men and two crawlers counted as four and did not fall back.
//
// With this file (switch: Settings -> Mods -> NGO - Enemy Tactics -> Breach -> "Leave the maimed and rescuers out"):
//   maimed    (a limb gone, still alive): not counted as a fighter, never sent on a breach or a punish push, keeps
//             walking pace in the gait mix. The moment it happens counts as "one went down here" for the kill-zone
//             memory, and a maimed officer counts as "officer down" - the later bleeding-out is not counted again.
//   rescuing  (walking to a maimed comrade, dragging one, or getting back up afterwards): still a fighter, but
//             not sent anywhere - Relentless is moving that enemy.
// The status line of tactics_log.txt says how many of each there are.
//
// Works without Relentless too (the game's own limb markers are read); the two questions that only Relentless
// can answer are compiled in only when its scripts (module CazanuLimbSurvival) are installed. Nothing of
// Relentless is changed, wrapped or written to: its own public questions are asked, nothing more.

public abstract class LFWounded {
    // true = this file is compiled and loaded (read by MBAIBridge\init.lua for its report)
    public static func Hooked() -> Bool {
        return true;
    }

    // true = Relentless Live Dismemberment's scripts are installed
    public static func Relentless() -> Bool {
        return LFRelentlessInstalled();
    }

    // a limb gone and still alive (the game's own markers; they stay on for as long as the enemy lives)
    public static func LimbGone(npc: ref<GameObject>) -> Bool {
        return StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.DismemberedLegLeft")
            || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.DismemberedLegRight")
            || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.DismemberedArmLeft")
            || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.DismemberedArmRight")
            || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.DismemberedHandLeft")
            || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.DismemberedHandRight");
    }

    // 0 fit, 1 maimed, 2 rescuing a comrade. Always 0 while the switch is off.
    public static func State(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Int32 {
        if !sys.woundedOn || !IsDefined(npc) || !npc.IsAttached() {
            return 0;
        }
        if LFRelentlessSurvivor(npc) || LFWounded.LimbGone(npc) {
            return 1;
        }
        if LFRelentlessRescuing(npc) {
            return 2;
        }
        return 0;
    }

    // for the bodies the kill-zone memory and the officers module look up by id
    public static func Maimed(sys: ref<LFBreach>, body: ref<ScriptedPuppet>) -> Bool {
        return LFWounded.State(sys, body as NPCPuppet) == 1;
    }
}

// ---------------------------------------------------------------- Relentless Live Dismemberment installed
@if(ModuleExists("CazanuLimbSurvival"))
public static func LFRelentlessInstalled() -> Bool {
    return true;
}

// Relentless has taken this enemy on: a limb is gone (or going) and it is kept alive
@if(ModuleExists("CazanuLimbSurvival"))
public static func LFRelentlessSurvivor(npc: ref<NPCPuppet>) -> Bool {
    return npc.CLS_IsTrackedSurvivor();
}

// Relentless is using this enemy to drag a comrade away (on the way there, dragging, or getting back up)
@if(ModuleExists("CazanuLimbSurvival"))
public static func LFRelentlessRescuing(npc: ref<NPCPuppet>) -> Bool {
    return npc.CLS_RescueClaimed() || npc.CLS_RescueHelperRecoveryActive();
}

// ---------------------------------------------------------------- not installed
@if(!ModuleExists("CazanuLimbSurvival"))
public static func LFRelentlessInstalled() -> Bool {
    return false;
}

@if(!ModuleExists("CazanuLimbSurvival"))
public static func LFRelentlessSurvivor(npc: ref<NPCPuppet>) -> Bool {
    return false;
}

@if(!ModuleExists("CazanuLimbSurvival"))
public static func LFRelentlessRescuing(npc: ref<NPCPuppet>) -> Bool {
    return false;
}
