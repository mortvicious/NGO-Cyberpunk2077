// Local Fixes - Game 2.5 compatibility (2026-12-06 00:10)
//
// Freeze guard: the Deadeye loop. The freeze of 2026-12-05 23:24 (three dumps read; notes in the session folder,
// freeze_2326.md): the game's status-effect tick (job thread, PlayerAimUpdate group) stayed in ONE frame for two minutes,
// applying the vanilla Deadeye pair on V over and over - DeadeyeSE, DeadeyeJustEndedSE, DeadeyeSE ... - a new effect id
// each time (about 2,000 whole packages a second), until the game's watchdog closed it. No mod's script runs the loop.
// The pair is built so it can feed itself: DeadeyeJustEndedSE inherits DeadeyeSE's package, and that package holds an
// inverted ApplyStatusEffectEffector that REMOVES DeadeyeJustEndedSE when it starts and APPLIES it when it ends; the
// perk's own effector applies DeadeyeSE while stamina >= 85 and DeadeyeJustEndedSE is absent. What made it run away that
// once (a second copy of DeadeyeSE, a dash crossing the stamina line) is not proven.
// Every apply and remove of the cycle goes through the four script methods below. For the two Deadeye records only, at
// most 8 of these calls per frame on V go through; the rest of that frame's are skipped (the next frame starts afresh,
// so Deadeye itself works as before), and status_flood.log gets a line. Switch: Enemy Tactics -> Advanced - Orders, other mods, stability.

@addField(PlayerPuppet) public let m_lfDeadeyeAt: Float;     // sim time of the frame being counted
@addField(PlayerPuppet) public let m_lfDeadeyeN: Int32;      // Deadeye effector calls in that frame
@addField(PlayerPuppet) public let m_lfDeadeyeBlocked: Int32; // calls skipped since the load
@addField(PlayerPuppet) public let m_lfDeadeyeFree: Bool;    // true = the guard is switched off (set by LFBreach.ConfigureQuiet)

// (2026-12-07 17:30) Every character, every status effect. Four freezes on 12-07 (01:20, 02:09, 15:08, 16:45), all at the
// start of the Oda fight in Play It Safe; the game's watchdog dump of 16:45 has the effect tick's thread ([U]/EffectorSystem/
// Tick) pushing into a queue under a lock, the same picture as the Deadeye loop - but status_flood.log saw nothing on V, so
// the loop is on someone else (Oda, his holograms, a parade guard: not known). Here: at most 200 of these calls per frame on
// any one character (V included), whatever the record; the rest of that frame's are skipped, and status_flood.log names the
// character, the record and the call once per character per load. No ordinary frame comes near 200 on one character (a
// fresh enemy's whole ability list is a few dozen). Same switch as the Deadeye guard.
@addField(GameObject) public let m_lfFxAt: Float;       // sim time of the frame being counted on this character
@addField(GameObject) public let m_lfFxN: Int32;        // status-effect effector calls on it in that frame
@addField(GameObject) public let m_lfFxBlocked: Int32;  // skipped since it spawned
@addField(GameObject) public let m_lfFxSaid: Bool;      // its line is written

public abstract class LFFxLoop {
    public static func PerFrame() -> Int32 {
        return 200;
    }

    // true = let the call through
    public static func Pass(owner: ref<GameObject>, rec: TweakDBID, what: String) -> Bool {
        if !IsDefined(owner) {
            return true;
        }
        let game: GameInstance = owner.GetGame();
        let player: ref<PlayerPuppet> = GetPlayer(game) as PlayerPuppet;
        if IsDefined(player) && player.m_lfDeadeyeFree {
            return true;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if now != owner.m_lfFxAt {
            owner.m_lfFxAt = now;
            owner.m_lfFxN = 0;
        }
        owner.m_lfFxN += 1;
        if owner.m_lfFxN <= LFFxLoop.PerFrame() {
            return true;
        }
        owner.m_lfFxBlocked += 1;
        if !owner.m_lfFxSaid {
            owner.m_lfFxSaid = true;
            let puppet: ref<ScriptedPuppet> = owner as ScriptedPuppet;
            let who: String = NameToString(owner.GetClassName());
            if owner.IsPlayer() {
                who = "V";
            } else {
                if IsDefined(puppet) {
                    who = TDBID.ToStringDEBUG(puppet.GetRecordID());
                }
            }
            LFFloodWrite("effect loop stopped at sim time " + FloatToStringPrec(now, 2) + ": more than " + IntToString(LFFxLoop.PerFrame())
                + " status-effect applies / removes on " + who + " in one frame (" + what + " of " + TDBID.ToStringDEBUG(rec)
                + " skipped; the rest of that frame's calls on it are skipped too)");
        }
        return false;
    }
}

public abstract class LFDeadeye {
    public static func PerFrame() -> Int32 {
        return 8;
    }

    public static func Watched(rec: TweakDBID) -> Bool {
        return rec == t"BaseStatusEffect.DeadeyeSE" || rec == t"BaseStatusEffect.DeadeyeJustEndedSE";
    }

    // true = let the call through
    public static func Pass(game: GameInstance, rec: TweakDBID, what: String) -> Bool {
        if !LFDeadeye.Watched(rec) {
            return true;
        }
        let player: ref<PlayerPuppet> = GetPlayer(game) as PlayerPuppet;
        if !IsDefined(player) || player.m_lfDeadeyeFree {
            return true;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if now != player.m_lfDeadeyeAt {
            player.m_lfDeadeyeAt = now;
            player.m_lfDeadeyeN = 0;
        }
        player.m_lfDeadeyeN += 1;
        if player.m_lfDeadeyeN <= LFDeadeye.PerFrame() {
            return true;
        }
        player.m_lfDeadeyeBlocked += 1;
        if player.m_lfDeadeyeN == LFDeadeye.PerFrame() + 1 {
            LFFloodWrite("Deadeye loop stopped at sim time " + FloatToStringPrec(now, 2) + ": more than " + IntToString(LFDeadeye.PerFrame())
                + " Deadeye applies / removes on V in one frame (" + what + " of " + TDBID.ToStringDEBUG(rec) + " skipped, "
                + IntToString(player.m_lfDeadeyeBlocked) + " skipped since the load)");
        }
        return false;
    }
}

@wrapMethod(ApplyStatusEffectEffector)
protected func ActionOn(owner: ref<GameObject>) -> Void {
    if IsDefined(owner) && owner.IsPlayer() && !LFDeadeye.Pass(owner.GetGame(), this.m_record, "on") {
        return;
    }
    if !LFFxLoop.Pass(owner, this.m_record, "on") {
        return;
    }
    wrappedMethod(owner);
}

@wrapMethod(ApplyStatusEffectEffector)
protected func RepeatedAction(owner: ref<GameObject>) -> Void {
    if IsDefined(owner) && owner.IsPlayer() && !LFDeadeye.Pass(owner.GetGame(), this.m_record, "repeat") {
        return;
    }
    if !LFFxLoop.Pass(owner, this.m_record, "repeat") {
        return;
    }
    wrappedMethod(owner);
}

@wrapMethod(ApplyStatusEffectEffector)
protected func ActionOff(owner: ref<GameObject>) -> Void {
    if IsDefined(owner) && owner.IsPlayer() && !LFDeadeye.Pass(owner.GetGame(), this.m_record, "off") {
        return;
    }
    if !LFFxLoop.Pass(owner, this.m_record, "off") {
        return;
    }
    wrappedMethod(owner);
}

@wrapMethod(ApplyStatusEffectEffector)
protected func Uninitialize(game: GameInstance) -> Void {
    if LFDeadeye.Watched(this.m_record) {
        let player: ref<GameObject> = GetPlayer(game);
        if IsDefined(player) && this.m_targetEntityID == player.GetEntityID() && !LFDeadeye.Pass(game, this.m_record, "end") {
            return;
        }
    }
    wrappedMethod(game);
}
