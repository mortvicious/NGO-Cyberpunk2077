// Enemy tactics: Sandevistan users avoid bullets too (2026-12-01 21:40). Part of "Local Fixes - Game 2.5
// compatibility".
//
// Why: the player wants "avoiding" - the enemy stays where it is and the shot misses although the crosshair is on it -
// to work for owners of a Kerenzikov and of a Sandevistan, "especially Sandevistan", and a little less often than
// before. In the game only Kerenzikov users can: when a shot is about to hit an enemy, the game asks
// AIHumanComponent.TryBulletDodgeOpportunity(); for an enemy with the Kerenzikov ability that plays the in-place
// dodge and the shot is taken out of the hits (filterNPCDodgeOpportunity.script). Nobody else ever says yes - no mod
// on this list changes that (Combat Revolution and Enemies of NC only work with the Kerenzikov version).
// What: when the game says no, an enemy that owns a Sandevistan (and no Kerenzikov - those keep the game's own) says
// yes - but only while its Sandevistan is running (the player, 21:45: "without enabled Sandy it shouldn't work"):
// the shot misses, the enemy stays put. At most once per avoidActiveRest per enemy. Not against a shooter closer than
// 3 m or behind it, not while it is down.
// The game's Kerenzikov version keeps its own rest (StrafeTuning: "Kerenzikov stand-still dodge rest", 0.6 s).
// There is no dodge animation for it (the Kerenzikov one needs the Kerenzikov ability); a Sandevistan that is running
// shows its own effect. Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Evasive approach.
// Counted on the gait line: "Sandevistan avoids N".
// (2026-12-04, the player: "wasn't that much in-place avoiding too much?") Every such avoid - the game's Kerenzikov one
// too - now passes one gate first: at most once per avoidActiveRest per enemy (1.5 s; was 0.5 for the Sandevistan,
// 0.6 for the Kerenzikov in Strafe Tuning), and each shot it could avoid is avoided with avoidChance (50 %); a failed
// roll lets the next 0.3 s of shots through, so a burst is not rolled for bullet by bullet. A Kerenzikov bullet dodge
// is always a miss, whichever move it plays (aiComponent.script: the shot is taken out as it is said yes to), so the
// gate holds back its moving version as well - the dives, dashes and strafes of Evade.reds, Much Better AI and Strafe
// Tuning are not bullet dodges and are untouched. Counted: "Kerenzikov avoids N, avoids held back N".

@wrapMethod(AIHumanComponent)
public func TryBulletDodgeOpportunity() -> Bool {
    let npc: ref<NPCPuppet> = this.GetEntity() as NPCPuppet;
    if LFSandyAvoid.Held(npc) {
        return false;
    }
    if wrappedMethod() {
        LFSandyAvoid.Done(npc);
        return true;
    }
    return LFSandyAvoid.Try(npc);
}

public abstract class LFSandyAvoid {
    // the gate in front of every in-place avoid: only for an enemy that could avoid at all (a Kerenzikov, or a
    // Sandevistan that is running), so the count says what it held back
    public static func Held(npc: ref<NPCPuppet>) -> Bool {
        // (2026-12-07) a boss with its own fight (Oda, Smasher...) keeps the game's avoids untouched: the gate was made for
        // ordinary enemies, and thinning a boss's own bullet dodges would make him easier (the player: never easier)
        if !IsDefined(npc) || !npc.IsAttached() || LFBossRule.OwnFight(npc) {
            return false;
        }
        let game: GameInstance = npc.GetGame();
        let sys: ref<LFBreach> = LFBreach.Get(game);
        if !IsDefined(sys) {
            return false;
        }
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        let keren: Bool = stats.GetStatValue(id, gamedataStatType.HasKerenzikov) > 0.0;
        if !keren && !(sys.avoidSandy && stats.GetStatValue(id, gamedataStatType.HasSandevistan) > 0.0
                && LFStrike.SandyOn(npc)) {
            return false;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if now < npc.m_lfAvoidNext {
            sys.lfAvoidHeld += 1;
            return true;
        }
        if sys.avoidChance < 1.0 && RandF() >= sys.avoidChance {
            npc.m_lfAvoidNext = now + 0.3;
            sys.lfAvoidHeld += 1;
            return true;
        }
        return false;
    }

    // the game's own (Kerenzikov) avoid went through: its rest starts
    public static func Done(npc: ref<NPCPuppet>) -> Void {
        if !IsDefined(npc) {
            return;
        }
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if IsDefined(sys) {
            npc.m_lfAvoidNext = EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame())) + sys.avoidActiveRest;
            sys.lfKerenAvoids += 1;
        }
    }

    public static func Try(npc: ref<NPCPuppet>) -> Bool {
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || ScriptedPuppet.IsUnconscious(npc) {
            return false;
        }
        let game: GameInstance = npc.GetGame();
        let sys: ref<LFBreach> = LFBreach.Get(game);
        if !IsDefined(sys) || !sys.avoidSandy {
            return false;
        }
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(game);
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        if stats.GetStatValue(id, gamedataStatType.HasSandevistan) <= 0.0 || stats.GetStatValue(id, gamedataStatType.HasKerenzikov) > 0.0 {
            return false;
        }
        if !LFStrike.SandyOn(npc) {   // (2026-12-05: Combat Evolved's Sandevistan counts too, CeHooks.reds)
            return false;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        let player: ref<PlayerPuppet> = GetPlayer(game);
        if !IsDefined(player) || !player.IsAttached() {
            return false;
        }
        // V more than 3 m away and in front of it (the game's own bullet dodge asks the same)
        let from: Vector4 = npc.GetWorldPosition();
        let to: Vector4 = player.GetWorldPosition();
        let dx: Float = to.X - from.X;
        let dy: Float = to.Y - from.Y;
        if dx * dx + dy * dy < 9.0 {
            return false;
        }
        let fwd: Vector4 = npc.GetWorldForward();
        if fwd.X * dx + fwd.Y * dy <= 0.0 {
            return false;
        }
        npc.m_lfAvoidNext = now + sys.avoidActiveRest;
        sys.lfAvoids += 1;
        return true;
    }

    // for the gait line
    public static func Line(sys: ref<LFBreach>) -> String {
        return ", Sandevistan avoids " + IntToString(sys.lfAvoids) + ", Kerenzikov avoids " + IntToString(sys.lfKerenAvoids)
            + ", avoids held back " + IntToString(sys.lfAvoidHeld);
    }
}

@addField(NPCPuppet)
public let m_lfAvoidNext: Float;

@addField(LFBreach)
public let lfAvoids: Int32;

