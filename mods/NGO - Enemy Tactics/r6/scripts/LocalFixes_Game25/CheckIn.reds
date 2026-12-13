// Enemy tactics: missing check-ins (2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// Out of combat. A guard V takes down quietly is missed after a while, whether or not anyone finds the body: when
// he has been down for checkSeconds (150 s; twice that when the body was hidden in a container), the rest of his
// group goes on alert and looks where he was last standing. V is warned on screen checkWarnAt seconds before
// ("... has not checked in"), so the time is something to play against, not an ambush. Then checkRest seconds
// before another missed check-in can raise the alarm.
//
// Counted: hostile-capable people (not civilians, crowd or police - the game's police ignore bodies anyway) who
// were up and calm or alerted within 45 m of V out of combat, and then went down while V was still out of combat.
// Not counted: anyone who goes down in a fight (the squad knows), a guard whose group has already found the body
// or is already alerted, a guard with nobody left to miss him.
// Who "his group" is: the game's squad of the downed guard; without one, the same faction's guards within 40 m.
//
// How they are alerted:
//   with Much Better AI's stealth stage: its own "a body was reported" entry point (MBAI_CampSearchSystem.ReportBody)
//     - its camp then goes on alert and searches the place the way it does for a body somebody saw. (MBAI drops the
//     game's body stimulus for anyone who cannot see the body, so that road is closed while it is installed.)
//   without it: the game's own body stimulus, sent straight from the body to each of them - the nearest walks
//     over and searches, the game's "body investigate" reaction.
//   a hidden body, and as a backstop in both cases: the game's alerted state plus a remembered threat at the spot
//     where he went down.
// Much Better AI has no check-in logic of its own; Stealth Runner counts a found body against its ghost objective,
// which is what should happen here too.
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Missing check-ins.

@if(ModuleExists("MuchBetterAI.Stealth"))
import MuchBetterAI.Stealth.*

public class LFDownGuard {
    public let body: wref<NPCPuppet>;
    public let id: EntityID;
    public let since: Float;
    public let where: Vector4;
    public let faction: String;
    public let mates: array<EntityID>;
    public let warned: Bool;
}

public abstract class LFCheckIn {
    // true = this file is compiled and loaded
    public static func Hooked() -> Bool {
        return true;
    }

    // true = alerts go through Much Better AI's camp search
    public static func ThroughMbai() -> Bool {
        return LFCheckInMbaiInstalled();
    }

    public static func Reset(sys: ref<LFBreach>) -> Void {
        ArrayClear(sys.checkWatch);
        ArrayClear(sys.checkDown);
    }

    private static func Faction(npc: ref<NPCPuppet>) -> String {
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            return EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        return "";
    }

    private static func IsGuard(npc: ref<NPCPuppet>, player: ref<PlayerPuppet>) -> Bool {
        return npc.IsHumanoid() && !npc.IsCrowd() && !npc.IsCharacterCivilian() && !npc.IsPrevention() && npc.IsAggressive()
            && NotEquals(GameObject.GetAttitudeTowards(npc, player), EAIAttitude.AIA_Friendly);
    }

    private static func IsDown(npc: ref<NPCPuppet>) -> Bool {
        return npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || ScriptedPuppet.IsUnconscious(npc);
    }

    private static func Hidden(body: ref<NPCPuppet>) -> Bool {
        return body.GetPuppetStateBlackboard().GetBool(GetAllBlackboardDefs().PuppetState.IsBodyDisposed);
    }

    private static func Tracked(sys: ref<LFBreach>, id: EntityID) -> Bool {
        for entry in sys.checkDown {
            if entry.id == id {
                return true;
            }
        }
        return false;
    }

    private static func Warn(game: GameInstance, text: String) -> Void {
        let msg: SimpleScreenMessage;
        msg.isShown = true;
        msg.duration = 6.0;
        msg.message = text;
        GameInstance.GetBlackboardSystem(game).Get(GetAllBlackboardDefs().UI_Notifications)
            .SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
    }

    // Every second while V is out of combat (Breach.reds); the look itself runs every other second.
    public static func Tick(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if !sys.checkOn {
            LFCheckIn.Reset(sys);
            return;
        }
        sys.checkBeat += 1;
        if sys.checkBeat % 2 != 0 {
            return;
        }
        let game: GameInstance = player.GetGame();
        let upNpc: array<ref<NPCPuppet>>;
        let upId: array<EntityID>;
        let around: array<ref<ScriptedPuppet>> = LFCombatAwareness.NearbyWithDead(player, 45.0);
        for sp in around {
            let npc: ref<NPCPuppet> = sp as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && LFCheckIn.IsGuard(npc, player) {
                let id: EntityID = npc.GetEntityID();
                if !LFCheckIn.IsDown(npc) {
                    ArrayPush(upNpc, npc);
                    ArrayPush(upId, id);
                } else if ArrayContains(sys.checkWatch, id) && !LFCheckIn.Tracked(sys, id) && ArraySize(sys.checkDown) < 12 {
                    // he was up at the last look and is down now, with V out of combat: the clock starts
                    let entry: ref<LFDownGuard> = new LFDownGuard();
                    entry.body = npc;
                    entry.id = id;
                    entry.since = now;
                    entry.where = npc.GetWorldPosition();
                    entry.faction = LFCheckIn.Faction(npc);
                    AISquadHelper.GetSquadmatesID(npc, entry.mates);
                    ArrayPush(sys.checkDown, entry);
                }
            }
        }
        sys.checkWatch = upId;
        let i: Int32 = ArraySize(sys.checkDown) - 1;
        while i >= 0 {
            let entry: ref<LFDownGuard> = sys.checkDown[i];
            let body: ref<NPCPuppet> = entry.body;
            let keep: Bool = IsDefined(body) && body.IsAttached();
            let mates: array<ref<NPCPuppet>>;
            if keep {
                // who is left to miss him, and do they know already?
                let k: Int32 = 0;
                while k < ArraySize(upNpc) && keep {
                    let mate: ref<NPCPuppet> = upNpc[k];
                    let his: Bool = ArrayContains(entry.mates, upId[k]);
                    if !his && ArraySize(entry.mates) == 0 {
                        his = NotEquals(entry.faction, "") && Equals(LFCheckIn.Faction(mate), entry.faction)
                            && Vector4.Distance(mate.GetWorldPosition(), entry.where) <= 40.0;
                    }
                    if his {
                        let react: ref<ReactionManagerComponent> = mate.GetStimReactionComponent();
                        if NotEquals(mate.GetHighLevelStateFromBlackboard(), gamedataNPCHighLevelState.Relaxed)
                            || (IsDefined(react) && ArrayContains(react.GetIgnoreList(), entry.id)) {
                            keep = false;   // already alerted, or the body was found: nothing left to add
                        } else {
                            ArrayPush(mates, mate);
                        }
                    }
                    k += 1;
                }
                if ArraySize(mates) == 0 {
                    keep = false;
                }
            }
            if !keep {
                ArrayErase(sys.checkDown, i);
            } else if now >= sys.checkRestUntil {
                let hidden: Bool = LFCheckIn.Hidden(body);
                let limit: Float = sys.checkSeconds;
                if hidden {
                    limit = limit * 2.0;
                }
                let silent: Float = now - entry.since;
                if silent >= limit {
                    LFCheckIn.Raise(sys, game, entry, mates, hidden, silent, now);
                    return;
                }
                if sys.checkWarn && !entry.warned && limit - silent <= sys.checkWarnAt {
                    entry.warned = true;
                    LFCheckIn.Warn(game, "A guard has not checked in. His group comes looking in " + IntToString(RoundF(limit - silent)) + " s.");
                }
            }
            i -= 1;
        }
    }

    private static func Raise(sys: ref<LFBreach>, game: GameInstance, entry: ref<LFDownGuard>, mates: array<ref<NPCPuppet>>, hidden: Bool, silent: Float, now: Float) -> Void {
        let body: ref<NPCPuppet> = entry.body;
        let viaMbai: Bool = false;
        if !hidden {
            viaMbai = LFCheckInReportToMbai(mates[0], body);
            if !viaMbai {
                // the game's own body stimulus, straight from the body to each of them (no line of sight asked)
                let caster: ref<StimBroadcasterComponent> = body.GetStimBroadcasterComponent();
                if IsDefined(caster) {
                    let data: stimInvestigateData;
                    for mate in mates {
                        caster.SendDrirectStimuliToTarget(body, gamedataStimType.DeadBody, mate, data, RandRangeF(0.0, 1.0), true);
                    }
                }
            }
        }
        if hidden || viaMbai {
            for mate in mates {
                if mate.IsAttached() {
                    NPCPuppet.ChangeHighLevelState(mate, gamedataNPCHighLevelState.Alerted);
                    TargetTrackingExtension.InjectThreat(mate, entry.where, 30.0);
                }
            }
        }
        sys.checkRestUntil = now + sys.checkRest;
        if sys.checkWarn {
            LFCheckIn.Warn(game, "Check-in missed. The group is alerted.");
        }
        let how: String = "the game's body alert";
        if hidden {
            how = "body hidden: alerted, looking at his last post";
        } else if viaMbai {
            how = "handed to Much Better AI's camp search";
        }
        sys.Event("check-in missed: a guard silent for " + IntToString(RoundF(silent)) + " s - " + IntToString(ArraySize(mates)) + " of his group alerted (" + how + ")");
        // one alarm covers everyone who is down right now
        ArrayClear(sys.checkDown);
    }
}

// ---------------------------------------------------------------- Much Better AI's stealth stage installed
@if(ModuleExists("MuchBetterAI.Stealth"))
public static func LFCheckInMbaiInstalled() -> Bool {
    return true;
}

// true = Much Better AI took the report (its camp search is on and its body handling is switched on)
@if(ModuleExists("MuchBetterAI.Stealth"))
public static func LFCheckInReportToMbai(observer: ref<NPCPuppet>, body: ref<NPCPuppet>) -> Bool {
    if !MBAI_CampEnabled() {
        return false;
    }
    let camp: ref<MBAI_CampSearchSystem> = MBAI_CampSearchSystem.Get(observer.GetGame());
    if !IsDefined(camp) {
        return false;
    }
    camp.ReportBody(observer, body);
    return true;
}

// ---------------------------------------------------------------- not installed
@if(!ModuleExists("MuchBetterAI.Stealth"))
public static func LFCheckInMbaiInstalled() -> Bool {
    return false;
}

@if(!ModuleExists("MuchBetterAI.Stealth"))
public static func LFCheckInReportToMbai(observer: ref<NPCPuppet>, body: ref<NPCPuppet>) -> Bool {
    return false;
}
