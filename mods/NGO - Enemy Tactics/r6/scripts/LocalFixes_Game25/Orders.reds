// Enemy tactics: who is already on one of our orders (2026-12-02 21:50, cross-check). Part of "Local Fixes - Game 2.5
// compatibility".
//
// Every module that hands out an order (breach pool and punish rushes, the breach grenade, behind V, hit and run, the
// sidestep) asks this one check, so two modules never give the same enemy two orders at once: before, a breacher could
// be grabbed by hit and run and sent back "home", or a dive could cancel a flash throw. Micro-strafing is not in it -
// it always gives way by itself.

public abstract class LFOrders {
    // (2026-12-02 22:20, cross-check) how many are on one of our orders now: flank, behind V, hit and run, open ground, dash
    // and fire, the throwers. Micro-strafing is not counted (it gives way to everything).
    public static func Count(sys: ref<LFBreach>) -> Int32 {
        let n: Int32 = ArraySize(sys.flankNpc) + ArraySize(sys.blindNpc) + ArraySize(sys.strikeNpc) + ArraySize(sys.exposeNpc) + ArraySize(sys.weaveNpc)
            + ArraySize(sys.helpNpc) + ArraySize(sys.cutNpc) + ArraySize(sys.upNpc);   // (12-07 10c) movers-up   // (12-06 10b) the pursuit's cut-off runners   // (2026-12-05) duel helpers count; the duellists do not (no cap - the player)
        if IsDefined(sys.grenadeThrower) {
            n += 1;
        }
        if IsDefined(sys.grenadeLate) && sys.grenadeLate != sys.grenadeThrower {
            n += 1;   // (22:45, review) an order the breach stopped waiting for still runs up to 12 s
        }
        if IsDefined(sys.peekFlashThrower) && IsDefined(sys.peekFlashCmd) && !sys.peekFlashDone {
            n += 1;
        }
        return n;
    }

    // true = enough of the squad is on our orders: the rest fight by their own AI (at least 2 may always be out)
    public static func Full(sys: ref<LFBreach>) -> Bool {
        if sys.orderShare >= 0.999 {
            return false;
        }
        let most: Int32 = Max(2, CeilF(sys.orderShare * Cast<Float>(ArraySize(sys.alive))));
        return LFOrders.Count(sys) >= most;
    }

    // (2026-12-03, bosses) a boss with its own fight counts as busy (LFBossRule below): Oda's three loops, camo, heals.
    // Our orders would pull it out of that for seconds - mid-heal or mid-loop. Behind V, hit and run, the sidestep and
    // the breach pool all ask here. What such a boss does is the Boss Fights mod's business.
    public static func Busy(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFOrders.BusyOutsideDuel(sys, npc)
            || LFDuel.In(sys, npc) || LFDuel.Helping(sys, npc)   // (2026-12-05) a duellist's footwork is the duel's
            || LFRush.In(sys, npc);   // (2026-12-05 21:30) a rushing brawler's run is the rush's
    }

    // everything but the duel and the rush: the rush may take a brawler out of a duel (Rush.reds)
    public static func BusyOutsideDuel(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFBossRule.OwnFight(npc) || LFForeign.OwnFight(sys, npc) || LFOrders.OnOne(sys, npc);
    }

    // (2026-12-06 18:40) on one of our orders right now, outside the duel and the rush (no question of who it is)
    public static func OnOne(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFFlank.Busy(sys, npc) || LFBlind.Busy(sys, npc) || LFStrike.Busy(sys, npc) || LFDiscipline.Busy(sys, npc)
            || LFWeave.Busy(sys, npc) || npc == sys.grenadeThrower || npc == sys.grenadeLate || LFPeek.Holds(sys, npc)
            || LFPursuit.Cutting(sys, npc) || LFPursuit.Upping(sys, npc) || LFPursuit.Blinking(npc) || npc.m_lfChainOn;   // (12-06 10b; 03:10 the blink; 16:15 a chain between blinks)
    }

    // (2026-12-06 18:40) any of our orders, the duel and the rush included
    public static func Ours(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFOrders.OnOne(sys, npc) || LFDuel.In(sys, npc) || LFDuel.Helping(sys, npc) || LFRush.In(sys, npc);
    }
}

// (2026-12-03) Another mod's fight - two cases, each with its own switch in the menu ("Memory and orders"):
//
//  * Another mod's squad. Streets of Night City spawns gang, corpo and NCPD squads of its own, tags every one of
//    them (n"SONC_NPC") and runs its own squad engine on them: squad moves, hold position, forced shots, grenades,
//    vehicle and mech squads. Our orders and its orders would take the same enemy in turns, each with its own time
//    limit, and neither would finish. Its squads keep everything that is not an order - the gait mix, temperaments,
//    the sidestep's own rest, the HUD - and fight V with its tactics. Read by tag only, so this file compiles with
//    or without that mod installed (no module of theirs is named anywhere).
//  * V is holding it. The human-shield mods (Shoot with Human Shields, Body Shield) put a living enemy in the
//    game's grapple state machine in front of V. It is still hostile and still in combat, so it is a fighter for
//    us, but it can do nothing - an order to it is thrown away, and the mods' own hold (and Enemies of NC's
//    break-free check, which decides whether it struggles out) should be the only thing moving it. No switch:
//    this is not a choice, an order there is simply lost.
//  * Another mod's fight. A faction fight - its turf wars, Cyberbane's rivals, the gang-vs-gang reinforcements,
//    NCPD against gangers - leaves enemies in combat AND hostile to V while they are shooting at each other, which
//    is exactly the rule that makes a fighter for us (Breach.reds). An order would pull such an enemy out of a fight
//    it is already in, across the street, to breach V's cover. An enemy that has V in its threat list is fighting V;
//    one that tracks nothing yet (the first moment of a fight) is treated as before, so nothing is lost at the start.
//
// Counted, not silent: the gait line says how many orders each case held back (Line below).
// (2026-12-13) A boss's decoy belongs to the boss's fight: Cyber Enemies' Oda holograms (Character.CE_OdaHologram,
// rank Weak, Sandevistan) took 27 of 45 duels, all 22 blinks, flash steps and ~290 effects in the 12-13 Oda fight, and
// they deal no damage. Any character record with "hologram" in its name counts (also the game's kgb boss hologram).
// Judged once per puppet (m_lfDecoy: 0 not yet, 1 no, 2 yes); the record name is read only that once.
@addField(ScriptedPuppet)
public let m_lfDecoy: Int32;

public abstract class LFDecoy {
    public static func Is(npc: ref<ScriptedPuppet>) -> Bool {
        if !IsDefined(npc) {
            return false;
        }
        if npc.m_lfDecoy == 0 {
            npc.m_lfDecoy = StrContains(StrLower(TDBID.ToStringDEBUG(npc.GetRecordID())), "hologram") ? 2 : 1;
        }
        return npc.m_lfDecoy == 2;
    }
}

public abstract class LFForeign {
    public static func OwnFight(sys: ref<LFBreach>, npc: ref<ScriptedPuppet>) -> Bool {
        if !IsDefined(npc) {
            return false;
        }
        if ScriptedPuppet.IsBeingGrappled(npc) {
            sys.lfOtherHeld += 1;
            return true;
        }
        // (2026-12-05) Combat Evolved has it on one of its own orders (only with the Combat Evolved patch, CeHooks.reds):
        // it steps aside for ours, ours step aside for its - no switch, two moves at once finish neither
        if LFCe.Busy(npc) {
            sys.lfCeHeld += 1;
            return true;
        }
        // (12-06 18:40) off by default now (the player: "all enemies on the streets processed"): its people take our orders.
        // Its own loop (SONC_EnhancedAIController, every 3 s per enemy in combat: cover, flank, melee run, grenade) may still
        // send one of them a move of its own over ours - this compiler cannot wrap another mod's methods (the class resolves,
        // its methods do not), so it cannot be told to wait. Our orders are short and keep their time limits.
        if sys.foreignOn && npc.HasTag(n"SONC_NPC") {
            sys.lfOtherMod += 1;
            return true;
        }
        if sys.fightsVOn && !LFForeign.FightsV(npc) {
            sys.lfOtherFight += 1;
            return true;
        }
        return false;
    }

    // is V the one it is fighting? (the tracker the game itself uses to pick a target; no player object needed)
    public static func FightsV(npc: ref<ScriptedPuppet>) -> Bool {
        let tracker: ref<TargetTrackerComponent> = npc.GetTargetTrackerComponent();
        if !IsDefined(tracker) {
            return true;
        }
        let threats: array<TrackedLocation> = tracker.GetHostileThreats(false);
        if ArraySize(threats) == 0 {
            return true;
        }
        for t in threats {
            let o: ref<GameObject> = t.entity as GameObject;
            if IsDefined(o) && o.IsPlayer() {
                return true;
            }
        }
        return false;
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        return ", orders held back: another mod's squad " + IntToString(sys.lfOtherMod) + ", fighting someone else " + IntToString(sys.lfOtherFight)
            + ", held by V " + IntToString(sys.lfOtherHeld) + (LFCe.On() ? ", Combat Evolved's order " + IntToString(sys.lfCeHeld) : "");
    }
}

// (2026-12-03, first Oda test) Who is a boss for Enemy Tactics: rank Boss AND a fight written for it - its own
// archetype (oda, sasquatch, adamsmasher, kurt_krauser, exo, chimera, boris_ribakov, ...). Ordinary enemies, and the
// many Enemies of NC promotes to rank Boss (gang leaders, quest officers such as Play It Safe's Arasaka ninja: the
// test of 00:27 logged it as a "boss fight"), keep the "humanoid" archetype and the ordinary AI - they stay in every
// module, as officers. Before this, rank alone kept them out of breaches, grenades, peeks, micro-strafing and
// temperaments. (Officers.reds still counts rank Boss as a leader; the HUD still shows the rank.)
public abstract class LFBossRule {
    public static func OwnFight(npc: ref<ScriptedPuppet>) -> Bool {
        if LFDecoy.Is(npc) {
            return true;
        }
        if !IsDefined(npc) || !npc.IsBoss() {
            return false;
        }
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if !IsDefined(rec) {
            return true;
        }
        let a: CName = rec.ArchetypeName();
        return IsNameValid(a) && NotEquals(a, n"humanoid");
    }
}
