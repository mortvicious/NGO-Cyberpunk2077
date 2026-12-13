// The fight scorecard (2026-12-05 22:00, the player: "I am not sure which mod is better now ... there are differences I
// can't name"). Part of "Local Fixes - Game 2.5 compatibility". Log only - it changes nothing in a fight.
//
// One line per fight, written into tactics_log.txt as an event ("scorecard: ..."), the same in both Vortex profiles,
// so the two can be compared by numbers: how long, how many fought at once, how fast the first enemy round came, how
// many enemy rounds were aimed at V and how many of them the game's hit roll let through, hits and damage V took, her
// lowest health, her hits and the enemies she put down.
//
//  * Enemy rounds at V: TargetShootComponent.HandleBeingShot (6-parameter form) - the game's "time between hits" roll
//    for every round an enemy fires at a V it sees (Combat Evolved's blind fire goes through it too). "On target" is
//    the roll's answer; a round on target can still hit cover. The same wrap stamps the shooter's last shot at V
//    (m_lfShotAt) - the duel's "fire before the next dodge" uses it where Combat Evolved's own stamp is not there.
//  * Hits: ScriptedPuppet.OnDamageReceived (V is a ScriptedPuppet too): on V from an enemy; on an enemy from V, and an
//    enemy V's hit left dead or defeated counts once as "put down".
//  * A fight: from the first second V is in combat (or the first enemy round) to 10 s out of combat; V's death ends it
//    at once.
// (22:20, first session) "Put down by V" read 0 while the kill-zone log saw 4 Animals fall: an enemy is not yet dead
// when its damage event runs. Now an enemy V hit in this fight counts when its death or defeat event comes. And V's
// health at 0 ends the card only if she is dead a second later (Second Heart revives her: the fight goes on).

@addField(NPCPuppet) public let m_lfShotAt: Float;     // sim time of its last round at V (0 never)
@addField(NPCPuppet) public let m_lfScoreDown: Bool;   // counted as put down by V
@addField(NPCPuppet) public let m_lfScoreHitAt: Float;   // (22:20) V's last hit on it

public abstract class LFScore {
    public static func Now(game: GameInstance) -> Float {
        return EngineTime.ToFloat(GameInstance.GetSimTime(game));
    }

    public static func Begin(sys: ref<LFBreach>, now: Float) -> Void {
        sys.scOn = true;
        sys.scStart = now;
        sys.scOffSince = 0.0;
        sys.scPeak = 0;
        sys.scLast = 0;
        sys.scRounds = 0;
        sys.scOnTarget = 0;
        sys.scFirstShot = 0.0;
        sys.scHitsOnV = 0;
        sys.scDmgPct = 0.0;
        sys.scLowPct = 100.0;
        sys.scVHits = 0;
        sys.scDowned = 0;
        sys.scFaction = "";
        sys.scZeroAt = 0.0;
        sys.scRevives = 0;
        sys.scOrders = LFScore.Orders(sys);
    }

    // rushes and duels started so far this session
    public static func Orders(sys: ref<LFBreach>) -> Int32 {
        let n: Int32 = sys.lfRushStarted;
        for k in sys.lfDuelStarted {
            n += k;
        }
        return n;
    }

    // every second of the squad check while V is in combat
    public static func Tick(sys: ref<LFBreach>, player: ref<PlayerPuppet>, fighters: Int32, faction: String, now: Float) -> Void {
        if LFScore.Zero(sys, player, now) {
            return;
        }
        if !sys.scOn {
            LFScore.Begin(sys, now);
        }
        sys.scOffSince = 0.0;
        sys.scLast = fighters;
        if fighters > sys.scPeak {
            sys.scPeak = fighters;
        }
        if fighters > 0 && NotEquals(faction, "nobody") {
            sys.scFaction = faction;
        }
    }

    // every second of the squad check while V is out of combat: the fight ends after 10 s of it
    public static func Off(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if !sys.scOn || LFScore.Zero(sys, player, now) {
            return;
        }
        if sys.scOffSince <= 0.0 {
            sys.scOffSince = now;
            return;
        }
        // (22:30) 10 s, not 3: V slipping out of sight for a moment (camo, a corner) dropped the game's combat state and
        // split one 6-minute fight into 11 cards
        if now - sys.scOffSince >= 10.0 {
            LFScore.End(sys, sys.scOffSince, false);
        }
    }

    // V's health reached 0 a second ago: dead -> the card ends (true); revived -> counted, the fight goes on
    private static func Zero(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Bool {
        if !sys.scOn || sys.scZeroAt <= 0.0 || now - sys.scZeroAt < 1.0 {
            return false;
        }
        let at: Float = sys.scZeroAt;
        sys.scZeroAt = 0.0;
        if IsDefined(player) && player.IsDead() {
            LFScore.End(sys, at, true);
            return true;
        }
        sys.scRevives += 1;
        return false;
    }

    public static func End(sys: ref<LFBreach>, now: Float, died: Bool) -> Void {
        if !sys.scOn {
            return;
        }
        sys.scOn = false;
        if died {
            // (23:20) V's death: the duels still on get their log line now (the load that follows cleared them unlogged)
            LFDuel.Close(sys, now);
            LFDuel.Recall(sys);
        }
        // a moment of combat with nobody seen and nothing fired is not a fight
        if sys.scPeak == 0 && sys.scRounds == 0 && sys.scHitsOnV == 0 && sys.scVHits == 0 && !died {
            return;
        }
        sys.scFights += 1;
        let secs: Float = MaxF(0.0, now - sys.scStart);
        let line: String = "scorecard: " + (LFCe.On() ? "Combat Evolved" : "main") + " profile, "
            + (died ? "V DIED" : "over") + " after " + IntToString(RoundF(secs)) + " s"
            + "; enemies: " + (StrLen(sys.scFaction) > 0 ? sys.scFaction : "?") + ", most at once " + IntToString(sys.scPeak)
            + ", fighting at the end " + IntToString(died ? sys.scLast : 0) + ", put down by V " + IntToString(sys.scDowned)
            + "; first enemy round " + (sys.scFirstShot > 0.0 ? FloatToStringPrec(MaxF(0.0, sys.scFirstShot - sys.scStart), 1) + " s in" : "never")
            + ", rounds at V " + IntToString(sys.scRounds) + " (on target " + IntToString(sys.scOnTarget)
            + (sys.scRounds > 0 ? ", " + IntToString(RoundF(100.0 * Cast<Float>(sys.scOnTarget) / Cast<Float>(sys.scRounds))) + " %" : "") + ")"
            + ", per minute " + (secs >= 5.0 ? IntToString(RoundF(60.0 * Cast<Float>(sys.scRounds) / secs)) : "-")
            + "; V hit " + IntToString(sys.scHitsOnV) + " times, damage " + IntToString(RoundF(sys.scDmgPct)) + " % of her health"
            + ", lowest " + IntToString(RoundF(sys.scLowPct)) + " %" + (sys.scRevives > 0 ? ", revived " + IntToString(sys.scRevives) : "")
            + "; V's hits " + IntToString(sys.scVHits)
            + (sys.scDowned > 0 ? " (" + FloatToStringPrec(Cast<Float>(sys.scVHits) / Cast<Float>(sys.scDowned), 1) + " per enemy down)" : "")
            + "; our rush / duel orders " + IntToString(LFScore.Orders(sys) - sys.scOrders)
            + "; fight " + IntToString(sys.scFights);
        sys.Event(line);
    }

    // an enemy round at V (wrap below)
    public static func Round(target: ref<GameObject>, owner: ref<GameObject>, onTarget: Bool) -> Void {
        let npc: ref<NPCPuppet> = owner as NPCPuppet;
        if !IsDefined(npc) || !IsDefined(target) || !target.IsPlayer() {
            return;
        }
        let game: GameInstance = target.GetGame();
        let now: Float = LFScore.Now(game);
        npc.m_lfShotAt = now;
        let sys: ref<LFBreach> = LFBreach.Get(game);
        if !IsDefined(sys) {
            return;
        }
        LFDuel.Round(sys, npc, onTarget, now);   // (23:00) the per-duel log; (12-06) commit rushes and pins fired
        LFPursuit.Round(sys, npc, onTarget, now);     // (12-06 02:22) rounds during her relocation, the first after it
        if !sys.scOn {
            LFScore.Begin(sys, now);
        }
        sys.scRounds += 1;
        if onTarget {
            sys.scOnTarget += 1;
        }
        if sys.scFirstShot <= 0.0 {
            sys.scFirstShot = now;
        }
    }

    // damage on V, or on an enemy from V (wrap below; after the game has applied it)
    public static func Damage(victim: ref<ScriptedPuppet>, evt: ref<gameDamageReceivedEvent>) -> Void {
        if !IsDefined(victim) || !IsDefined(evt) || !IsDefined(evt.hitEvent) || !IsDefined(evt.hitEvent.attackData) {
            return;
        }
        let from: ref<GameObject> = evt.hitEvent.attackData.GetInstigator();
        if !IsDefined(from) {
            return;
        }
        let game: GameInstance = victim.GetGame();
        if victim.IsPlayer() {
            let attacker: ref<NPCPuppet> = from as NPCPuppet;
            if !IsDefined(attacker) || evt.totalDamageReceived <= 0.0 {
                return;
            }
            let sys: ref<LFBreach> = LFBreach.Get(game);
            if !IsDefined(sys) {
                return;
            }
            let now: Float = LFScore.Now(game);
            let pools: ref<StatPoolsSystem> = GameInstance.GetStatPoolsSystem(game);
            let id: StatsObjectID = Cast<StatsObjectID>(victim.GetEntityID());
            let left: Float = pools.GetStatPoolValue(id, gamedataStatPoolType.Health, true);
            if !sys.scOn {
                if victim.IsDead() || left <= 0.0 {
                    return;   // (22:30) hits on a V already dead opened empty "V DIED" cards (3 at one death)
                }
                LFScore.Begin(sys, now);
            }
            let most: Float = pools.GetStatPoolMaxPointValue(id, gamedataStatPoolType.Health);
            sys.scHitsOnV += 1;
            LFDuel.HitV(sys, attacker);   // (23:00) the per-duel log
            LFPursuit.HitV(sys, attacker);          // (12-06 02:22) hits during her relocation
            if most > 0.0 {
                sys.scDmgPct += 100.0 * evt.totalDamageReceived / most;
            }
            if left < sys.scLowPct {
                sys.scLowPct = MaxF(0.0, left);
            }
            if victim.IsDead() {
                LFScore.End(sys, now, true);
            } else if left <= 0.0 && sys.scZeroAt <= 0.0 {
                sys.scZeroAt = now;   // dead or revived: Zero() decides a second later
            }
            return;
        }
        if !from.IsPlayer() {
            return;
        }
        let npc: ref<NPCPuppet> = victim as NPCPuppet;
        if !IsDefined(npc) {
            return;
        }
        let sys2: ref<LFBreach> = LFBreach.Get(game);
        if IsDefined(sys2) {
            LFDuel.HitBy(sys2, npc, LFScore.Now(game));   // (23:00) a hit on a duellist: its snap dodge, the per-duel log
            LFIgnored.Hit(sys2, npc);   // (23:50) does it fight her 2.5 s later? (Quiet.reds, log only)
            LFTough.Hit(sys2, npc, evt);   // (12-06 18:40) one that will not go down (Tough.reds, log only)
        }
        if !IsDefined(sys2) || !sys2.scOn {
            return;   // hits outside a fight (a takedown in stealth, shooting a passer-by) are not scored
        }
        sys2.scVHits += 1;
        npc.m_lfScoreHitAt = LFScore.Now(game);
        if !npc.m_lfScoreDown && (npc.IsDead() || ScriptedPuppet.IsDefeated(npc)) {
            npc.m_lfScoreDown = true;
            sys2.scDowned += 1;
        }
    }

    // (22:20) an enemy's death or defeat: counted when V hit it in this fight
    public static func Down(victim: ref<ScriptedPuppet>) -> Void {
        let npc: ref<NPCPuppet> = victim as NPCPuppet;
        if !IsDefined(npc) || npc.m_lfScoreDown || npc.m_lfScoreHitAt <= 0.0 {
            return;
        }
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if !IsDefined(sys) || !sys.scOn || npc.m_lfScoreHitAt < sys.scStart {
            return;
        }
        npc.m_lfScoreDown = true;
        sys.scDowned += 1;
    }
}

@wrapMethod(ScriptedPuppet)
protected cb func OnDeath(evt: ref<gameDeathEvent>) -> Bool {
    let r: Bool = wrappedMethod(evt);
    LFScore.Down(this);
    return r;
}

@wrapMethod(ScriptedPuppet)
protected cb func OnDefeated(evt: ref<DefeatedEvent>) -> Bool {
    let r: Bool = wrappedMethod(evt);
    LFScore.Down(this);
    return r;
}

@wrapMethod(TargetShootComponent)
public func HandleBeingShot(weaponOwner: wref<GameObject>, weapon: wref<WeaponObject>, shootAtPoint: Vector4, maxSpread: Float, coefficientMultiplier: Float, out miss: Bool) -> Vector4 {
    let result: Vector4 = wrappedMethod(weaponOwner, weapon, shootAtPoint, maxSpread, coefficientMultiplier, miss);
    if this.IsTimeBetweenHitsEnabled() {
        LFScore.Round(this.GetEntity() as GameObject, weaponOwner, !miss);
    }
    return result;
}

@wrapMethod(ScriptedPuppet)
protected cb func OnDamageReceived(evt: ref<gameDamageReceivedEvent>) -> Bool {
    let r: Bool = wrappedMethod(evt);
    LFScore.Damage(this, evt);
    return r;
}
