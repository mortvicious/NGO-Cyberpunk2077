// Enemy tactics: officers that matter (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// While a squad's officer is alive the squad is better led: it breaches sooner (officerCooldown on the hold
// time and on the rest between breaches) and with one more (officerExtra). When the officer goes down nobody
// calls a breach for officerShock seconds, and for leaderless seconds after that the squad rests longer
// (leaderlessCooldown) and sends one fewer. So the officer is worth picking off first.
//
// Who is an officer - the same people the other mods treat as one:
//   - the game's Officer rank (gamedataNPCRarity.Officer): what Much Better AI's tier ladder and its sight and
//     dodge tables key on, what Enemies of NC's "...officer" characters are (the ones it gives a Sandevistan and
//     Kerenzikov), and what Cyberbane counts as an officer kill; a Boss leads too;
//   - Cyberbane's own leaders in the flesh: a Rival's body and the members of an apex squad (its dynamic-entity
//     tags CB_Rival and CB_Apex);
//   - with elitesLead on, the Elite rank as well.
// Officers are the last to be sent into a breach (officersBack): Enemies of NC's officers carry a Sandevistan,
// and the breach sends Sandevistan users first - without this the squad would spend its officer on the door.
// Fits with Cyberbane's morale: its shock for a dead officer or boss makes some of the squad break and run
// (when its morale is running - it stands down while Much Better AI is installed); whoever is in the game's fear
// state is never sent here, and the ones who stay are the slower, leaderless squad described above.
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Officers.

public abstract class LFOfficers {
    public static func Hooked() -> Bool {
        return true;
    }

    public static func IsLeader(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        if !sys.officersOn {
            return false;
        }
        let rank: gamedataNPCRarity = npc.GetNPCRarity();
        if Equals(rank, gamedataNPCRarity.Officer) || Equals(rank, gamedataNPCRarity.Boss) {
            return true;
        }
        if sys.elitesLead && Equals(rank, gamedataNPCRarity.Elite) {
            return true;
        }
        let tags: ref<DynamicEntitySystem> = GameInstance.GetDynamicEntitySystem();
        if IsDefined(tags) {
            let id: EntityID = npc.GetEntityID();
            return tags.IsTagged(id, n"CB_Rival") || tags.IsTagged(id, n"CB_Apex");
        }
        return false;
    }

    // once a second: is one of them alive, and did the one we knew just go down
    public static func Note(sys: ref<LFBreach>, game: GameInstance, leaderHere: Bool, now: Float) -> Void {
        if !sys.officersOn {
            sys.leaderAlive = false;
            sys.leaderKnown = false;
            sys.leaderLostAt = 0.0;
            return;
        }
        if leaderHere {
            sys.leaderAlive = true;
            sys.leaderKnown = true;
            sys.leaderLostAt = 0.0;
            return;
        }
        sys.leaderAlive = false;
        if sys.leaderKnown {
            sys.leaderKnown = false;
            // down, or only out of the fight (ran, out of range)? only a fallen officer stalls the squad
            let body: ref<ScriptedPuppet> = GameInstance.FindEntityByID(game, sys.leaderId) as ScriptedPuppet;
            if IsDefined(body) && body.IsAttached() && (body.IsDead() || ScriptedPuppet.IsDefeated(body) || ScriptedPuppet.IsUnconscious(body) || LFWounded.Maimed(sys, body)) {
                sys.leaderLostAt = now;
                sys.Event("officer down: no breach for " + IntToString(RoundF(sys.officerShock)) + " s, the squad is slower for "
                    + IntToString(RoundF(sys.leaderless)) + " s");
            }
        }
        if sys.leaderLostAt > 0.0 && now - sys.leaderLostAt > sys.leaderless {
            sys.leaderLostAt = 0.0;
        }
    }

    public static func InShock(sys: ref<LFBreach>, now: Float) -> Bool {
        return sys.officersOn && sys.leaderLostAt > 0.0 && now - sys.leaderLostAt < sys.officerShock;
    }

    // x on the hold time (when below 1) and on the rest between breaches
    public static func Pace(sys: ref<LFBreach>, now: Float) -> Float {
        if !sys.officersOn {
            return 1.0;
        }
        if sys.leaderAlive {
            return sys.officerCooldown;
        }
        if sys.leaderLostAt > 0.0 {
            return sys.leaderlessCooldown;
        }
        return 1.0;
    }

    public static func Extra(sys: ref<LFBreach>, now: Float) -> Int32 {
        if !sys.officersOn {
            return 0;
        }
        if sys.leaderAlive {
            return sys.officerExtra;
        }
        if sys.leaderLostAt > 0.0 {
            return -1;
        }
        return 0;
    }

    public static func Word(sys: ref<LFBreach>, now: Float) -> String {
        if !sys.officersOn {
            return "officers off";
        }
        if sys.leaderAlive {
            return "officer alive";
        }
        if sys.leaderLostAt > 0.0 {
            return "leaderless";
        }
        return "no officer";
    }
}
