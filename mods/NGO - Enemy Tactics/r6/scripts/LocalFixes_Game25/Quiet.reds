// Local Fixes - Game 2.5 compatibility (2026-12-05 23:50)
//
// 1. (2026-12-13) V's focus whoosh mute moved to NGO - personal (LocalFixes_Personal\FireSound.reds): the player's taste.
//
// 2. Enemies that ignore V (the player, 23:40: "some random street gonks ignore me and I can't aggro them"). Log only:
//    2.5 s after V hits a living character, and when her crosshair rests on one in a fight that the squad check does
//    not count as a fighter, one `ignored:` line says what it is - record, faction, attitude to V and its attitude
//    group, its high-level state, whether V is on its threat list, Streets of Night City / crowd / civilian marks.
//    At most one line per character per 8 s, 40 per load.

@addField(NPCPuppet) public let m_lfIgnoredLogAt: Float;   // next time an ignored: line may be written for it
@addField(NPCPuppet) public let m_lfIgnoredCheck: Bool;    // a 2.5 s check is pending

public class LFIgnoredCheck extends DelayCallback {
    public let npc: wref<NPCPuppet>;
    public func Call() -> Void {
        let npc: ref<NPCPuppet> = this.npc;
        if !IsDefined(npc) {
            return;
        }
        npc.m_lfIgnoredCheck = false;
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if IsDefined(sys) {
            LFIgnored.Note(sys, npc, "hit by V 2.5 s ago", LFScore.Now(npc.GetGame()));
        }
    }
}

public abstract class LFIgnored {
    // (Score.reds) V hit it: look again in 2.5 s
    public static func Hit(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Void {
        if !sys.ignoredLog || npc.m_lfIgnoredCheck || npc.IsDead() || sys.lfIgnoredLines >= 40 {
            return;
        }
        npc.m_lfIgnoredCheck = true;
        let cb: ref<LFIgnoredCheck> = new LFIgnoredCheck();
        cb.npc = npc;
        GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(cb, 2.5, false);
    }

    private static func Att(a: EAIAttitude) -> String {
        if Equals(a, EAIAttitude.AIA_Hostile) {
            return "hostile";
        }
        if Equals(a, EAIAttitude.AIA_Friendly) {
            return "friendly";
        }
        return "neutral";
    }

    // a line when it is not a fighter of V's: hostile, in combat, V on its threat list
    public static func Note(sys: ref<LFBreach>, npc: ref<NPCPuppet>, how: String, now: Float) -> Void {
        if !sys.ignoredLog || !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc)
            || now < npc.m_lfIgnoredLogAt || sys.lfIgnoredLines >= 40 {
            return;
        }
        let player: ref<PlayerPuppet> = GetPlayer(npc.GetGame());
        if !IsDefined(player) {
            return;
        }
        let att: EAIAttitude = GameObject.GetAttitudeTowards(npc, player);
        let combat: Bool = NPCPuppet.IsInCombat(npc);
        let threats: Int32 = 0;
        let vOn: Bool = false;
        let tracker: ref<TargetTrackerComponent> = npc.GetTargetTrackerComponent();
        if IsDefined(tracker) {
            let list: array<TrackedLocation> = tracker.GetHostileThreats(false);
            threats = ArraySize(list);
            for t in list {
                let o: ref<GameObject> = t.entity as GameObject;
                if IsDefined(o) && o.IsPlayer() {
                    vOn = true;
                }
            }
        }
        if Equals(att, EAIAttitude.AIA_Hostile) && combat && vOn {
            return;   // a real fighter of hers
        }
        npc.m_lfIgnoredLogAt = now + 8.0;
        sys.lfIgnoredLines += 1;
        let rec: ref<Character_Record> = npc.GetRecord();
        let aff: String = "?";
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            aff = EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        let group: String = "?";
        let groupAtt: String = "?";
        let agent: ref<AttitudeAgent> = npc.GetAttitudeAgent();
        let vAgent: ref<AttitudeAgent> = player.GetAttitudeAgent();
        if IsDefined(agent) {
            group = NameToString(agent.GetAttitudeGroup());
            if IsDefined(vAgent) {
                // (12-06) the whole group's stance toward V's group: hostile here but neutral above = this one was set
                // neutral on its own (Streets of Night City's ambient people, a truce...); neutral here = the group is
                // at peace with V (reputation: They Will Remember, Cyberbane, ...)
                groupAtt = LFIgnored.Att(GameInstance.GetAttitudeSystem(npc.GetGame()).GetAttitudeRelation(agent.GetAttitudeGroup(), vAgent.GetAttitudeGroup()));
            }
        }
        let armed: Bool = IsDefined(ScriptedPuppet.GetWeaponRight(npc));
        let state: String = EnumValueToString("gamedataNPCHighLevelState", Cast<Int64>(EnumInt(npc.GetHighLevelStateFromBlackboard())));
        let marks: String = "";
        if npc.HasTag(n"SONC_NPC") {
            marks += " Streets-of-Night-City";
        }
        if npc.IsCrowd() {
            marks += " crowd";
        }
        if npc.IsCharacterCivilian() {
            marks += " civilian";
        }
        if npc.IsPrevention() {
            marks += " police";
        }
        if !npc.IsAggressive() {
            marks += " not-aggressive";
        }
        if ScriptedPuppet.IsBeingGrappled(npc) {
            marks += " held";
        }
        if StrLen(marks) == 0 {
            marks = " none";
        }
        let d: Float = Vector4.Distance(npc.GetWorldPosition(), player.GetWorldPosition());
        sys.Event("ignored: " + how + ": " + TDBID.ToStringDEBUG(npc.GetRecordID()) + " (" + aff + ") at " + IntToString(RoundF(d))
            + " m - attitude to V " + LFIgnored.Att(att) + ", group " + group + " (the group to V: " + groupAtt + "), gun in hand " + (armed ? "yes" : "no") + ", state " + state + ", in combat " + (combat ? "yes" : "no")
            + ", threats " + IntToString(threats) + " (V among them " + (vOn ? "yes" : "no") + "), marks:" + marks
            + ", V in combat " + (player.IsInCombat() ? "yes" : "no"));
    }
}
