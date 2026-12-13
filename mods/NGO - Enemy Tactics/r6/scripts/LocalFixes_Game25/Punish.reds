// Enemy tactics: punishing V's commitments (2026-11-30). Part of "Local Fixes - Game 2.5 compatibility".
//
// The moment V starts a reload, uses a healing item or healing cyberware, or starts uploading a quickhack, the
// nearest bold enemies (punishPushers of them, within punishRange, reckless / aggressive / balanced by
// temperament, never an officer that stays back) get the breach marker for punishSeconds: they can sprint, count
// as reckless, and rush her the moment she is out of their sight - which is where she usually is when she
// reloads or heals. Then punishCooldown seconds of rest, so it is a risk and not a rule.
// Much Better AI uses the same moments for a grenade or a cloak; this adds the rush.
// How it knows: the game's own reload state (ReloadEvents.OnEnter), the status effect every healing item and
// healing cyberware applies (tag UsedHealingItemOrCyberwareStatusEffect, the one Much Better AI reads), and the
// start of a quickhack upload by V (ScriptableDeviceAction.StartUpload).
// Switches and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Punish pushes.

public abstract class LFPunish {
    public static func Hooked() -> Bool {
        return true;
    }

    // kind: reload, heal or hack
    public static func Trigger(game: GameInstance, kind: CName) -> Void {
        let sys: ref<LFBreach> = LFBreach.Get(game);
        if !IsDefined(sys) {
            return;
        }
        sys.Defaults();
        if sys.inCombat {
            sys.lfVBusyAt = EngineTime.ToFloat(GameInstance.GetSimTime(game));   // (Duel.reds: lunges, dodges toward her)
        }
        if Equals(kind, n"hack") && sys.inCombat {
            // (Playstyle.reds reads these: two uploads in 20 s and the squad treats V as a netrunner)
            ArrayPush(sys.hacksAt, EngineTime.ToFloat(GameInstance.GetSimTime(game)));
        }
        if !sys.punishOn || !sys.inCombat {
            return;
        }
        if (Equals(kind, n"reload") && !sys.punishReload) || (Equals(kind, n"heal") && !sys.punishHeal) || (Equals(kind, n"hack") && !sys.punishHack) {
            return;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if now < sys.punishNext {
            return;
        }
        let sent: Int32 = 0;
        while sent < sys.punishPushers && ArraySize(sys.nearNpc) > 0 {
            let best: Int32 = 0;
            let i: Int32 = 1;
            while i < ArraySize(sys.nearNpc) {
                if sys.nearDist[i] < sys.nearDist[best] {
                    best = i;
                }
                i += 1;
            }
            let npc: ref<NPCPuppet> = sys.nearNpc[best];
            ArrayErase(sys.nearNpc, best);
            ArrayErase(sys.nearDist, best);
            // (the list is up to a second old: an enemy on it may have left the world since)
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush") {
                StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush");
                ArrayPush(sys.marked, npc);
                ArrayPush(sys.markedUntil, now + sys.punishSeconds);
                sent += 1;
            }
        }
        if sent > 0 {
            sys.punishNext = now + sys.punishCooldown;
            sys.Event("punish: V " + LFPunish.Word(kind) + " - " + IntToString(sent) + " rushed");
        }
    }

    private static func Word(kind: CName) -> String {
        if Equals(kind, n"reload") {
            return "reloaded";
        }
        if Equals(kind, n"heal") {
            return "healed";
        }
        return "started a quickhack";
    }

    // a punish mark is shorter than the marker's own length: taken off when its time is up
    public static func Expire(sys: ref<LFBreach>, now: Float) -> Void {
        let i: Int32 = ArraySize(sys.marked) - 1;
        while i >= 0 {
            if now >= sys.markedUntil[i] {
                let npc: ref<NPCPuppet> = sys.marked[i];
                if IsDefined(npc) && npc.IsAttached() {
                    StatusEffectHelper.RemoveStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush");
                }
                ArrayErase(sys.marked, i);
                ArrayErase(sys.markedUntil, i);
            }
            i -= 1;
        }
    }

    // a breach takes this enemy over: its mark now runs the breach's full length
    public static func Forget(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Void {
        let i: Int32 = ArraySize(sys.marked) - 1;
        while i >= 0 {
            if sys.marked[i] == npc {
                ArrayErase(sys.marked, i);
                ArrayErase(sys.markedUntil, i);
            }
            i -= 1;
        }
    }
}

@wrapMethod(ReloadEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    let player: ref<PlayerPuppet> = scriptInterface.executionOwner as PlayerPuppet;
    if IsDefined(player) && player.IsAttached() {
        LFPunish.Trigger(player.GetGame(), n"reload");
    }
}

@wrapMethod(PlayerPuppet)
protected cb func OnStatusEffectApplied(evt: ref<ApplyStatusEffectEvent>) -> Bool {
    let result: Bool = wrappedMethod(evt);
    if this.IsAttached() && IsDefined(evt) && IsDefined(evt.staticData) && evt.staticData.GameplayTagsContains(n"UsedHealingItemOrCyberwareStatusEffect") {
        LFPunish.Trigger(this.GetGame(), n"heal");
    }
    return result;
}

@wrapMethod(ScriptableDeviceAction)
private func StartUpload(gameInstance: GameInstance) -> Void {
    wrappedMethod(gameInstance);
    let who: wref<GameObject> = this.GetExecutor();
    if this.IsQuickHack() && IsDefined(who) && who.IsPlayer() {
        LFPunish.Trigger(gameInstance, n"hack");
    }
}
