// Enemy tactics: melee enemies sprint to close (2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: gangers with blades and bats came at V at a jog, in a line, and were shot one by one. The game's melee
// ATTACK moves are sprints already - but an enemy only gets one when it holds an "approach" ticket, and a squad
// has few of those. Everyone else closes with the positioning moves, which are a walk in the game
// (MeleeMoveToCombatArea / CombatContact / SupportArea) and a run where Much Better AI drives the approach
// (its "continuous melee approach", from more than 6 m away down to 4-5 m).
//
// What: an enemy holding a melee weapon that is more than meleeFrom metres (6) from V and moving towards her
// sprints, whichever of those moves it is on. Left alone: everything inside that distance (so attacks start as
// the game and the mods set them up), the melee ring and the circling strafes, moves that keep out of V's sight,
// enemies that cannot sprint right now (crippled, bleeding, EMP - the game takes the ability away), the maimed
// (Wounded.reds), and every enemy that is not moving on V.
// MBAIBridge\init.lua also raises the number of melee enemies that may close at the same time
// (Tickets.MeleeApproach: 3 with Combat Revolution, now 5).
//
// How: inside the wrap of AIActionMovePolicy.Add that GaitMix.reds already has - the one place every AI move gets
// its movement settings. A move is recognised by what it is (towards the combat target, no ring, no circling, not
// avoiding her sight), not by a list of record names: Much Better AI swaps records before this code sees them.
// Counted in EnemyTactics\tactics_log.txt ("melee sprints N").
// Switch and distance: Settings -> Mods -> NGO - Enemy Tactics -> Gait mix.

public abstract class LFMeleeRush {
    // true = this file is compiled and loaded (read by MBAIBridge\init.lua for its report)
    public static func Hooked() -> Bool {
        return true;
    }

    // A move towards the combat target: not the melee ring, not a circling strafe, not one that avoids her sight.
    public static func Approach(record: wref<MovementPolicy_Record>) -> Bool {
        let target: wref<AIActionTarget_Record> = record.Target();
        if !IsDefined(target) || target.GetID() != t"AIActionTarget.CombatTarget" {
            return false;
        }
        if IsDefined(record.Ring()) {
            return false;
        }
        let circling: CName = record.CirclingDirection();
        if Equals(circling, n"Left") || Equals(circling, n"Right") {
            return false;
        }
        return NotEquals(record.KeepLineOfSight(), n"Avoid");
    }

    public static func HoldsMelee(npc: ref<NPCPuppet>) -> Bool {
        let weapon: ref<WeaponObject> = GameObject.GetActiveWeapon(npc);
        return IsDefined(weapon) && WeaponObject.IsMelee(weapon.GetItemID());
    }

    // Called for a melee enemy starting an approach move on V. True = it sprints now.
    public static func Apply(npc: ref<NPCPuppet>, target: wref<GameObject>, policy: ref<MovePolicies>) -> Bool {
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if !IsDefined(sys) {
            return false;
        }
        sys.Defaults();
        if !sys.meleeOn {
            return false;
        }
        if Vector4.Distance(npc.GetWorldPosition(), target.GetWorldPosition()) <= sys.meleeFrom {
            return false;
        }
        if LFWounded.State(sys, npc) == 1 {
            return false;
        }
        // (a move that is a sprint already - the game's attack moves, and all of a street ganger's simple ones -
        // is left as it is, but still gets the curve below)
        if NotEquals(policy.GetMovementType(), moveMovementType.Sprint) {
            if GameInstance.GetStatsSystem(npc.GetGame()).GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.CanSprint) <= 0.0 {
                return false;
            }
            policy.SetMovementType(moveMovementType.Sprint);
            sys.CountMeleeRush();
        }
        // (Evade.reds) and from a distance not down the straight line
        LFEvade.Bend(sys, npc, target, policy);
        return true;
    }
}
