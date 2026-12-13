// Enemy tactics: who is around V, for the once-a-second squad check (2026-12-01 21:10). Part of "Local Fixes -
// Game 2.5 compatibility".
//
// Why: street fights against Tyger Claws (20:53-20:59) were logged as 0-2 fighting while Crosstalk followed squads
// of 5 and 7 - and the "near but not counted" tally was empty, so the gang members never reached the counting rule
// at all. The new cost line showed it: "0 looked at" in the middle of a fight. The search asked the targeting system
// for everything that can be targeted (cars, devices, ...), and on a crowded street people were crowded out.
// What: three sources, merged without doubles; the counting rule after them is unchanged (hostile to V and in the
// fight - nothing else, so civilians still stay out):
//   1. the search, now for living characters only (CombatAwareness.reds, Collect: the game's own NPC filter);
//   1b. (23:55) a second search for characters hostile to V only (TSF_EnemyNPC): the first stops at 128 on a crowded
//      street (seen twice), the hostile one rarely gets near that;
//   2. V's own list of who is hostile to her (the target tracker the game uses to find who fights V);
//   3. last second's fighters, looked up by id: someone a search misses for a second stays in the squad.
// Each source only adds characters that are attached, alive and within the reach of the look.
// The status line says how many came from each ("looked at N: search N, V's threat list +N, kept +N").

@addField(LFBreach)
public let lookScan: Int32;

@addField(LFBreach)
public let lookThreat: Int32;

@addField(LFBreach)
public let lookKept: Int32;

@addField(LFBreach)
public let lookHostile: Int32;

public abstract class LFSquadLook {
    // (2026-12-03 23:45) Two changes, both for the cost on a crowded street (1.0-1.4 ms, peak 3.1, with 100-128
    // characters looked at; Streets of Night City, Street Life and the crowd mods put many more people there):
    //   - the general character search only reaches "lookNear" (60 m by default) instead of the whole 80 m look.
    //     Fighters farther out are not lost: the hostile search below still goes to the full reach, V's threat list
    //     has everyone shooting at her at any distance, and last second's fighters are kept by id. It also helps the
    //     count: the general search stops at 128 on a crowded street, and a fighter could be among those left out.
    //   - nothing is compared id to id any more. Each pass has a number (m_lookPass, counted up and never reset, so
    //     no two passes of a session share one), and each puppet carries the number of the pass it was added in
    //     (m_lfLookStamp, CombatAwareness.reds). "Already in this pass?" is one comparison instead of a walk through
    //     a list of up to 128 ids.
    public static func Around(sys: ref<LFBreach>, player: ref<PlayerPuppet>, radius: Float) -> array<ref<ScriptedPuppet>> {
        sys.m_lookPass += 1;
        let stamp: Int32 = sys.m_lookPass;
        let near: Float = MinF(radius, MaxF(10.0, sys.lookNear));
        let out: array<ref<ScriptedPuppet>> = LFCombatAwareness.StampedPuppets(player, near, stamp);
        sys.lookScan = ArraySize(out);
        sys.lookThreat = 0;
        sys.lookKept = 0;
        sys.lookHostile = 0;
        let game: GameInstance = player.GetGame();
        let pos: Vector4 = player.GetWorldPosition();
        // the hostile search goes to the full reach, and hands back only what the search above did not
        let hostiles: array<ref<ScriptedPuppet>> = LFCombatAwareness.StampedHostiles(player, radius, stamp);
        for h in hostiles {
            ArrayPush(out, h);
            sys.lookHostile += 1;
        }
        let tracker: ref<TargetTrackerComponent> = player.GetTargetTrackerComponent();
        if IsDefined(tracker) {
            let threats: array<TrackedLocation> = tracker.GetHostileThreats(false);
            for t in threats {
                let e: ref<Entity> = t.entity;
                let sp: ref<ScriptedPuppet> = e as ScriptedPuppet;
                if LFSquadLook.Fits(sp, pos, radius) && sp.m_lfLookStamp != stamp {
                    sp.m_lfLookStamp = stamp;
                    ArrayPush(out, sp);
                    sys.lookThreat += 1;
                }
            }
        }
        for id in sys.alive {
            let sp: ref<ScriptedPuppet> = GameInstance.FindEntityByID(game, id) as ScriptedPuppet;
            if LFSquadLook.Fits(sp, pos, radius) && sp.m_lfLookStamp != stamp {
                sp.m_lfLookStamp = stamp;
                ArrayPush(out, sp);
                sys.lookKept += 1;
            }
        }
        return out;
    }

    // attached first: nothing is asked of an entity that is leaving the world
    private static func Fits(sp: ref<ScriptedPuppet>, pos: Vector4, radius: Float) -> Bool {
        if !IsDefined(sp) || !sp.IsAttached() || sp.IsDead() {
            return false;
        }
        return Vector4.Distance(sp.GetWorldPosition(), pos) <= radius;
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        return " | looked at " + IntToString(sys.looked) + ": search " + IntToString(sys.lookScan) + " within " + IntToString(RoundF(sys.lookNear))
            + " m, hostile search +" + IntToString(sys.lookHostile)
            + ", V's threat list +" + IntToString(sys.lookThreat)
            + ", kept +" + IntToString(sys.lookKept);
    }
}
