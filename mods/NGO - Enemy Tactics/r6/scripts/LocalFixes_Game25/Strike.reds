// Enemy techniques: hit and run from cover (2026-12-02). Part of "Local Fixes - Game 2.5 compatibility".
//
// The player: "he knows I'm there, but not in the line of sight - he dashes out hoping to catch me with fast bullets,
// then dashes away even before I realise or react". The first of a set of techniques that are more than a random
// dodge.
// Who: an enemy of the counted squad (fighting V, not maimed, not on another order) with its Sandevistan running, or
// with a Kerenzikov (switch), 8-25 m from V, that cannot see her right now: a wall stands between its chest and hers.
// What, in three steps on a fast tick (every 0.1 s while one runs):
//   1. out  - a spot 2.5-6 m to the side of where it stands, on its floor, reachable in a few metres, with a clear
//             line to V (the edge of its cover, usually): it dashes there - its own time sped up (Sandevistan:
//             strikeSpeed, x2 while V's time is slowed; Kerenzikov: a x1.8 burst), with the implant's trail;
//   2. shoot - it stays there strikeHold seconds (V's time) and fires on its own - still sped up, so fast bullets;
//   3. back - it dashes back to where it came from, out of her line, the same way.
// One at a time in the squad, one start every strikeGap seconds, the same enemy again after strikeRest. No spot with
// a line to V (or no short way to it): no strike - counted. A step that takes too long is cut short: back home.
// Log: the gait line - "hit and run: started N (Sandevistan N, Kerenzikov N), out N, back N, cut short N, no spot N".
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Techniques.

public class LFStrikeTick extends DelayCallback {
    public let sys: wref<LFBreach>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.StrikeTick(this.gen);
        }
    }
}

public abstract class LFStrike {
    public static func Hooked() -> Bool {
        return true;
    }

    // a wall between the two chests
    public static func Blocked(game: GameInstance, a: Vector4, b: Vector4) -> Bool {
        let tr: TraceResult;
        let from: Vector4 = new Vector4(a.X, a.Y, a.Z + 1.4, 1.0);
        let to: Vector4 = new Vector4(b.X, b.Y, b.Z + 1.2, 1.0);
        return GameInstance.GetSpatialQueriesSystem(game).SyncRaycastByCollisionGroup(from, to, n"Static", tr, true, false);
    }

    // 1 Sandevistan running, 2 Kerenzikov (with the switch), 0 neither (3 = an ordinary partner, Peek.reds)
    public static func Kind(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Int32 {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        if stats.GetStatValue(id, gamedataStatType.HasSandevistan) > 0.0 && LFStrike.SandyOn(npc) {
            return 1;
        }
        if sys.strikeKeren && stats.GetStatValue(id, gamedataStatType.HasKerenzikov) > 0.0 {
            return 2;
        }
        return 0;
    }

    public static func Busy(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        let i: Int32 = 0;
        while i < ArraySize(sys.strikeNpc) {
            if sys.strikeNpc[i] == npc {
                return true;
            }
            i += 1;
        }
        return false;
    }

    // a spot beside the enemy with a clear line to V, reachable in a few metres (avoidOn: 2.5 m or more from avoid -
    // the second spot of a feint, Peek.reds)
    public static func Peek(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4, avoidOn: Bool, avoid: Vector4, out spot: Vector4) -> Bool {
        let game: GameInstance = npc.GetGame();
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        if !IsDefined(nav) {
            return false;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let stand: NavigationFindPointResult = nav.FindPointInSphereForCharacter(from, 1.5, npc);
        if Equals(stand.status, worldNavigationRequestStatus.OK) {
            from = stand.point;
        }
        let dx: Float = vPos.X - from.X;
        let dy: Float = vPos.Y - from.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        if len < 1.0 {
            return false;
        }
        dx = dx / len;
        dy = dy / len;
        // to the sides first, a little forward or back next; near before far
        let angles: array<Float> = [ 90.0, -90.0, 60.0, -60.0, 120.0, -120.0, 35.0, -35.0 ];
        let radii: array<Float> = [ 2.5, 4.0, 6.0 ];   // (6 m since 2026-12-02 17:45: 34 "no spot" against 2 strikes at 2.5 / 4)
        for r in radii {
            for a in angles {
                let rad: Float = Deg2Rad(a);
                let want: Vector4 = new Vector4(from.X + (dx * CosF(rad) - dy * SinF(rad)) * r, from.Y + (dx * SinF(rad) + dy * CosF(rad)) * r, from.Z, 1.0);
                let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.2, npc);
                if Equals(found.status, worldNavigationRequestStatus.OK) {
                    let p: Vector4 = found.point;
                    if AbsF(p.Z - from.Z) < 1.2 && Vector4.Distance(p, vPos) >= 5.0 && !(avoidOn && Vector4.Distance(p, avoid) < 2.5) && !LFStrike.Blocked(game, p, vPos) {
                        let path: ref<NavigationPath> = nav.CalculatePathForCharacter(from, p, 1.0, npc);
                        if IsDefined(path) && ArraySize(path.path) >= 1 && Vector4.Distance(path.path[ArraySize(path.path) - 1], p) <= 1.5 {
                            let walk: Float = path.CalculateLength() + Vector4.Distance(from, path.path[0]);
                            if walk <= 9.0 {
                                spot = p;
                                return true;
                            }
                        }
                    }
                }
            }
        }
        return false;
    }

    private static func Move(npc: ref<NPCPuppet>, to: Vector4) -> ref<AIMoveToCommand> {
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) {
            return null;
        }
        let world: WorldPosition;
        WorldPosition.SetVector4(world, to);
        let cmd: ref<AIMoveToCommand> = new AIMoveToCommand();
        AIPositionSpec.SetWorldPosition(cmd.movementTarget, world);
        cmd.ignoreNavigation = false;
        cmd.ignoreInCombat = false;
        cmd.removeAfterCombat = true;
        cmd.alwaysUseStealth = false;
        cmd.movementType = moveMovementType.Sprint;
        cmd.useStart = false;
        cmd.useStop = true;
        cmd.desiredDistanceFromTarget = 0.6;
        cmd.finishWhenDestinationReached = true;
        if !controller.SendCommand(cmd) {
            return null;
        }
        return cmd;
    }

    private static func Stop(npc: ref<NPCPuppet>, cmd: ref<AIMoveToCommand>) -> Void {
        if !IsDefined(cmd) {
            return;
        }
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) {
            return;
        }
        let state: AICommandState = controller.GetCommandState(cmd);
        if Equals(state, AICommandState.Enqueued) {
            controller.CancelCommand(cmd);
        } else if Equals(state, AICommandState.Executing) {
            controller.StopExecutingCommand(cmd, true);
        }
    }

    // a Sandevistan is running on it: the game's (its status effect) or Combat Evolved's (its own time-dilation reason,
    // no status effect - CeHooks.reds, 2026-12-05)
    public static func SandyOn(npc: ref<NPCPuppet>) -> Bool {
        return StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.SandevistanBuff") || LFCe.Sandy(npc);
    }

    // the implant's speed: a Sandevistan for the whole strike, a Kerenzikov burst on each dash
    private static func Boost(sys: ref<LFBreach>, npc: ref<NPCPuppet>, kind: Int32, dash: Bool) -> Void {
        if LFCe.Sandy(npc) {
            return;   // (2026-12-05) Combat Evolved's Sandevistan holds the enemy's one time-dilation slot: it runs on that
        }
        if kind == 1 {
            let mult: Float = GameInstance.GetTimeSystem(npc.GetGame()).IsTimeDilationActive() ? 2.0 : sys.strikeSpeed;
            npc.SetIndividualTimeDilation(n"LF_Strike", mult, 1.0 * mult);
        } else if kind == 2 && dash {
            npc.SetIndividualTimeDilation(n"LF_Strike", 1.8, 0.6 * 1.8);
        }
    }

    // snappier peeks (2026-12-02): as a technique enemy arrives to fire, its own time runs faster for a moment - the
    // arm comes round and the first round goes sooner (a Sandevistan strike is fast already)
    public static func Snap(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Void {
        if !sys.snapOn || npc.HasIndividualTimeDilation(n"LF_Strike") || LFStrike.SandyOn(npc) {
            return;   // (a running Sandevistan is faster already, and the snap would end it)
        }
        npc.SetIndividualTimeDilation(n"LF_Snap", sys.snapSpeed, sys.snapTime * sys.snapSpeed);
    }

    private static func Unboost(npc: ref<NPCPuppet>) -> Void {
        if npc.HasIndividualTimeDilation(n"LF_Strike") {
            LFStrike.GiveBack(npc);
        }
    }

    // (2026-12-02 21:50, cross-check) an enemy has one time-dilation slot. Ours replaced the game's Sandevistan speed and
    // clearing ours left it at x1 for the rest of its Sandevistan (the game sets that speed once per action and does
    // not set it again). Clear ours, then put the game's back for what is left of the Sandevistan.
    public static func GiveBack(npc: ref<NPCPuppet>) -> Void {
        if LFCe.Sandy(npc) {
            return;   // (2026-12-05) the slot is Combat Evolved's Sandevistan now: never clear it
        }
        npc.UnsetIndividualTimeDilation();
        if !StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.SandevistanBuff") {
            return;
        }
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) {
            return;
        }
        let bb: ref<IBlackboard> = controller.GetActionBlackboard();
        if !IsDefined(bb) {
            return;
        }
        let speed: Float = bb.GetFloat(GetAllBlackboardDefs().AIAction.ownerTimeDilation);
        if speed <= 1.0 {
            return;
        }
        // (22:40, review) an enemy's Sandevistan buff is endless (remaining < 0): use the game's own 600 s for that case
        // (AISubActionApplyTimeDilation.SetTimeDilation); the action's reset clears it when the Sandevistan ends.
        let left: Float = 2.0;
        let buff: ref<StatusEffect> = StatusEffectHelper.GetStatusEffectByID(npc, t"BaseStatusEffect.SandevistanBuff");
        if IsDefined(buff) {
            left = buff.GetRemainingDuration();
        }
        if left < 0.0 {
            npc.SetIndividualTimeDilation(n"LF_SandyBack", speed, 600.0);
        } else {
            if left > 0.1 {
                npc.SetIndividualTimeDilation(n"LF_SandyBack", speed, left * speed);
            }
        }
    }

    // Once a second in a fight: maybe start one strike.
    public static func Try(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if ArraySize(sys.lfStrikeStarted) < 2 {
            ArrayResize(sys.lfStrikeStarted, 2);
        }
        if !sys.strikeOn || now < sys.lfStrikeNextAny || ArraySize(sys.strikeNpc) >= 1 || LFOrders.Full(sys) {
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && now >= npc.m_lfStrikeNext
                && !LFOrders.Busy(sys, npc) && !StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush")
                && LFWounded.State(sys, npc) == 0 {
                let kind: Int32 = LFStrike.Kind(sys, npc);
                let home: Vector4 = npc.GetWorldPosition();
                let d: Float = Vector4.Distance(home, vPos);
                if kind > 0 && d >= 8.0 && d <= 25.0 && LFStrike.Blocked(game, home, vPos) {
                    npc.m_lfStrikeNext = now + 3.0;   // (no spot: the next one gets its turn)
                    let spot: Vector4;
                    if !LFStrike.Peek(sys, npc, vPos, false, home, spot) {
                        sys.lfStrikeNoSpot += 1;
                    } else {
                        // (Peek.reds) how this peek goes: a feint first, on to another cover after, a flash first, a partner
                        let flags: Int32 = 0;
                        if sys.feintOn && RandF() < sys.feintChance {
                            flags += 1;
                        }
                        if sys.crossOn && RandF() < sys.crossChance {
                            flags += 4;
                        }
                        let wait: Bool = LFPeek.FlashFirst(sys, player, npc, now);
                        if LFStrike.Begin(sys, npc, kind, home, spot, flags, wait, now) {
                            npc.m_lfStrikeNext = now + sys.strikeRest;
                            sys.lfStrikeNextAny = now + sys.strikeGap;
                            sys.lfStrikeStarted[kind - 1] += 1;
                            LFPeek.Partner(sys, player, npc, spot, wait, now);
                            sys.ScheduleStrike();
                            return;
                        }
                    }
                }
            }
        }
    }

    // its dash starts: the implant's speed and look
    private static func Launch(sys: ref<LFBreach>, npc: ref<NPCPuppet>, kind: Int32) -> Void {
        LFStrike.Boost(sys, npc, kind, true);
        if kind == 1 || kind == 2 {
            GameObjectEffectHelper.StartEffectEvent(npc, kind == 1 ? n"fx_sandevistan_right" : n"kerenzikov_center");
        }
        if kind == 1 && IsDefined(TweakDBInterface.GetStatusEffectRecord(t"BaseStatusEffect.CE_FlashStepCD")) {
            StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.CE_FlashStepCD");
        }
    }

    private static func OutTime(kind: Int32) -> Float {
        return kind == 3 ? 3.0 : 2.0;   // (an ordinary partner runs, no implant)
    }

    // a strike is registered: out at once, or (wait) behind its wall until the flash is out. False = no order taken.
    public static func Begin(sys: ref<LFBreach>, npc: ref<NPCPuppet>, kind: Int32, home: Vector4, spot: Vector4, flags: Int32, wait: Bool, now: Float) -> Bool {
        let cmd: ref<AIMoveToCommand>;
        let phase: Int32 = 1;
        let until: Float = now + LFStrike.OutTime(kind);
        if wait {
            phase = 0;
            until = now + 4.5;
            flags += 16;
        } else {
            cmd = LFStrike.Move(npc, spot);
            if !IsDefined(cmd) {
                return false;
            }
        }
        ArrayPush(sys.strikeNpc, npc);
        ArrayPush(sys.strikeCmd, cmd);
        ArrayPush(sys.strikePhase, phase);
        ArrayPush(sys.strikeUntil, until);
        ArrayPush(sys.strikeHome, home);
        ArrayPush(sys.strikeKind, kind);
        ArrayPush(sys.strikeSpot, spot);
        ArrayPush(sys.strikeFlags, flags);
        if !wait {
            LFStrike.Launch(sys, npc, kind);
        }
        return true;
    }

    // Every 0.1 s while a strike runs: out -> shoot -> back. True = keep ticking.
    public static func Fast(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Bool {
        let i: Int32 = ArraySize(sys.strikeNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.strikeNpc[i];
            let done: Bool = false;
            if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) {
                done = true;
            } else {
                let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                let state: AICommandState = AICommandState.Failure;
                if IsDefined(controller) && IsDefined(sys.strikeCmd[i]) {
                    state = controller.GetCommandState(sys.strikeCmd[i]);
                }
                let moving: Bool = Equals(state, AICommandState.Enqueued) || Equals(state, AICommandState.Executing);
                let kind: Int32 = sys.strikeKind[i];
                let flags: Int32 = sys.strikeFlags[i];
                if sys.strikePhase[i] == 0 {
                    // (Peek.reds) behind its wall until the flash is out
                    if LFPeek.FlashGo(sys, now) || now >= sys.strikeUntil[i] {
                        sys.strikeCmd[i] = LFStrike.Move(npc, sys.strikeSpot[i]);
                        if IsDefined(sys.strikeCmd[i]) {
                            sys.strikePhase[i] = 1;
                            sys.strikeUntil[i] = now + LFStrike.OutTime(kind);
                            LFStrike.Launch(sys, npc, kind);
                        } else {
                            done = true;
                        }
                    }
                } else if sys.strikePhase[i] == 1 {
                    if Equals(state, AICommandState.Success) && LFPeek.Has(flags, 1) && !LFPeek.Has(flags, 2) {
                        // (Peek.reds) a feint: shown, no shot, back behind the wall
                        sys.lfPeekFeints += 1;
                        sys.strikePhase[i] = 4;
                        sys.strikeUntil[i] = now + sys.feintShow;
                    } else if Equals(state, AICommandState.Success) {
                        // out there: shoot
                        sys.lfStrikeOut += 1;
                        sys.strikePhase[i] = 2;
                        // (2026-12-02 22:20) without a running Sandevistan it takes longer to bring the gun round and fire
                        sys.strikeUntil[i] = now + (sys.strikeKind[i] == 1 ? sys.strikeHold : MaxF(sys.strikeHold, sys.strikeHoldOther));
                        if IsDefined(player) && player.IsAttached() {
                            TargetTrackingExtension.InjectThreat(npc, player);
                        }
                        LFStrike.Snap(sys, npc);
                    } else if !moving || now >= sys.strikeUntil[i] {
                        // did not get out in time: back
                        LFStrike.Stop(npc, sys.strikeCmd[i]);
                        sys.lfStrikeShort += 1;
                        sys.strikePhase[i] = 3;
                        sys.strikeCmd[i] = LFStrike.Move(npc, sys.strikeHome[i]);
                        sys.strikeUntil[i] = now + 2.5;
                        LFStrike.Boost(sys, npc, kind, true);
                    }
                } else if sys.strikePhase[i] == 2 {
                    if now >= sys.strikeUntil[i] {
                        // back behind its cover before she reacts - or (Peek.reds) on across her line to another one
                        if LFPeek.Has(flags, 4) && IsDefined(player) && player.IsAttached() {
                            let other: Vector4;
                            if LFPeek.Cover(npc, sys.strikeHome[i], player.GetWorldPosition(), other) {
                                sys.strikeHome[i] = other;
                                sys.lfPeekCrossed += 1;
                            } else {
                                sys.lfPeekCrossNone += 1;
                            }
                        }
                        sys.strikePhase[i] = 3;
                        sys.strikeCmd[i] = LFStrike.Move(npc, sys.strikeHome[i]);
                        sys.strikeUntil[i] = now + 2.5;
                        LFStrike.Boost(sys, npc, kind, true);
                        if kind == 1 || kind == 2 {
                            GameObjectEffectHelper.StartEffectEvent(npc, kind == 1 ? n"fx_sandevistan_left" : n"kerenzikov_center");
                        }
                    }
                } else if sys.strikePhase[i] == 4 {
                    // (Peek.reds) the feint has been seen: back behind the wall
                    if now >= sys.strikeUntil[i] {
                        sys.strikePhase[i] = 5;
                        sys.strikeCmd[i] = LFStrike.Move(npc, sys.strikeHome[i]);
                        sys.strikeUntil[i] = now + 2.5;
                        LFStrike.Boost(sys, npc, kind, true);
                    }
                } else if sys.strikePhase[i] == 5 {
                    if Equals(state, AICommandState.Success) || !moving || now >= sys.strikeUntil[i] {
                        LFStrike.Stop(npc, sys.strikeCmd[i]);
                        sys.strikePhase[i] = 6;
                        sys.strikeUntil[i] = now + RandRangeF(0.25, 0.6);
                    }
                } else if sys.strikePhase[i] == 6 {
                    // a short pause behind the wall, then out somewhere else - for real this time
                    if now >= sys.strikeUntil[i] && IsDefined(player) && player.IsAttached() {
                        let second: Vector4;
                        if LFStrike.Peek(sys, npc, player.GetWorldPosition(), true, sys.strikeSpot[i], second) {
                            sys.strikeSpot[i] = second;
                            sys.lfPeekFeintNew += 1;
                        }
                        sys.strikeFlags[i] = flags + 2;
                        sys.strikeCmd[i] = LFStrike.Move(npc, sys.strikeSpot[i]);
                        if IsDefined(sys.strikeCmd[i]) {
                            sys.strikePhase[i] = 1;
                            sys.strikeUntil[i] = now + LFStrike.OutTime(kind);
                            LFStrike.Launch(sys, npc, kind);
                        } else {
                            done = true;
                        }
                    } else if !IsDefined(player) || !player.IsAttached() {
                        done = true;
                    }
                } else {
                    if Equals(state, AICommandState.Success) || !moving || now >= sys.strikeUntil[i] {
                        if Equals(state, AICommandState.Success) {
                            sys.lfStrikeBack += 1;
                        }
                        LFStrike.Stop(npc, sys.strikeCmd[i]);
                        done = true;
                    }
                }
                // a Sandevistan strike stays fast throughout (the enemy's own moves clear its time dilation)
                // (2026-12-05) with the Combat Evolved patch only while a Sandevistan still runs: not past the end of its own
                if !done && kind == 1 && sys.strikePhase[i] != 0 && !npc.HasIndividualTimeDilation(n"LF_Strike") && (!LFCe.On() || LFStrike.SandyOn(npc)) {
                    LFStrike.Boost(sys, npc, 1, false);
                }
                if done {
                    LFStrike.Unboost(npc);
                }
            }
            if done {
                ArrayErase(sys.strikeNpc, i);
                ArrayErase(sys.strikeCmd, i);
                ArrayErase(sys.strikePhase, i);
                ArrayErase(sys.strikeUntil, i);
                ArrayErase(sys.strikeHome, i);
                ArrayErase(sys.strikeKind, i);
                ArrayErase(sys.strikeSpot, i);
                ArrayErase(sys.strikeFlags, i);
            }
            i -= 1;
        }
        return ArraySize(sys.strikeNpc) > 0;
    }

    // the fight is over, or the squad falls back
    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(sys.strikeNpc) {
            let npc: ref<NPCPuppet> = sys.strikeNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                LFStrike.Stop(npc, sys.strikeCmd[i]);
                LFStrike.Unboost(npc);
            }
            i += 1;
        }
        ArrayClear(sys.strikeNpc);
        ArrayClear(sys.strikeCmd);
        ArrayClear(sys.strikePhase);
        ArrayClear(sys.strikeUntil);
        ArrayClear(sys.strikeHome);
        ArrayClear(sys.strikeKind);
        ArrayClear(sys.strikeSpot);
        ArrayClear(sys.strikeFlags);
        LFPeek.Recall(sys);
    }

    // for the gait line
    public static func Line(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfStrikeStarted) < 2 {
            ArrayResize(sys.lfStrikeStarted, 2);
        }
        return ", hit and run: started " + IntToString(sys.lfStrikeStarted[0] + sys.lfStrikeStarted[1]) + " (Sandevistan " + IntToString(sys.lfStrikeStarted[0])
            + ", Kerenzikov " + IntToString(sys.lfStrikeStarted[1]) + "), out " + IntToString(sys.lfStrikeOut) + ", back " + IntToString(sys.lfStrikeBack)
            + ", cut short " + IntToString(sys.lfStrikeShort) + ", no spot " + IntToString(sys.lfStrikeNoSpot) + LFPeek.Line(sys);
    }
}

@addField(NPCPuppet)
public let m_lfStrikeNext: Float;
