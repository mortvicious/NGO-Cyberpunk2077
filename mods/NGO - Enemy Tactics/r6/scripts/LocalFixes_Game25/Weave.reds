// Enemy techniques: dash and fire in the open (2026-12-02). Part of "Local Fixes - Game 2.5 compatibility".
//
// The player: "if the enemy has no spots, nowhere to run: shoot, dash, shoot, dash, shoot, dash - sometimes two dashes,
// different intervals, sometimes more than one bullet. Not always. It should work a few seconds before the nearest
// spot is reached via dashes."
// When: the rule "no open ground under fire" (Discipline.reds) finds an enemy in V's line, under her fire, with no
// sheltered spot within a short way - then, weaveChance of the time, this instead of standing there.
// What, on the techniques' fast tick (0.1 s): a few seconds (weaveTime, a little random) of
//   fire  - a pause of 0.3-0.9 s (now and then up to 1.4 s) with no order: it shoots on its own, V is in sight;
//   dash  - a sprint of 1.5-3 m across V's line, mostly zig-zag, now and then the same side again, and one time in
//           three a second dash straight after the first - with a short speed burst for implant users (Sandevistan
//           running x3, Kerenzikov x1.6);
// and if a sheltered spot exists further away (up to about 12 m of walking), every dash also gains ground towards it,
// and when the time is up it finishes the way there. With none, it weaves where it is.
// Limits: weaveMax at once, the same enemy again after weaveRest. Not an enemy with another order.
// Log: the gait line - "dash and fire: started N, dashes N, ended at shelter N, ended in the open N".
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Techniques.

public abstract class LFWeave {
    public static func Hooked() -> Bool {
        return true;
    }

    public static func Busy(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        let i: Int32 = 0;
        while i < ArraySize(sys.weaveNpc) {
            if sys.weaveNpc[i] == npc {
                return true;
            }
            i += 1;
        }
        return false;
    }

    // 1 Sandevistan running, 2 Kerenzikov, 0 neither (for the burst on each dash)
    private static func Kind(npc: ref<NPCPuppet>) -> Int32 {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        if stats.GetStatValue(id, gamedataStatType.HasSandevistan) > 0.0 && LFStrike.SandyOn(npc) {
            return 1;
        }
        if stats.GetStatValue(id, gamedataStatType.HasKerenzikov) > 0.0 {
            return 2;
        }
        return 0;
    }

    // Called by Discipline.reds for an exposed enemy with no shelter near. target: a farther shelter, if hasTarget.
    public static func Start(sys: ref<LFBreach>, npc: ref<NPCPuppet>, hasTarget: Bool, target: Vector4, now: Float) -> Bool {
        if !sys.weaveOn || ArraySize(sys.weaveNpc) >= sys.weaveMax || now < npc.m_lfWeaveNext || RandF() >= sys.weaveChance {
            return false;
        }
        ArrayPush(sys.weaveNpc, npc);
        ArrayPush(sys.weaveCmd, null);
        ArrayPush(sys.weaveStep, 1);
        ArrayPush(sys.weaveStepUntil, now + RandRangeF(0.2, 0.6));   // it fires first
        ArrayPush(sys.weaveEnd, now + sys.weaveTime * RandRangeF(0.8, 1.25));
        ArrayPush(sys.weaveTarget, target);
        ArrayPush(sys.weaveHasTarget, hasTarget);
        ArrayPush(sys.weaveSide, RandF() < 0.5 ? -1 : 1);
        ArrayPush(sys.weaveDouble, 0);
        npc.m_lfWeaveNext = now + sys.weaveRest;
        sys.lfWeaveStarted += 1;
        let player: ref<PlayerPuppet> = GetPlayer(npc.GetGame());
        if IsDefined(player) && player.IsAttached() {
            TargetTrackingExtension.InjectThreat(npc, player);
        }
        sys.ScheduleStrike();   // (the techniques share one fast tick)
        return true;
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
        cmd.useStop = false;
        cmd.desiredDistanceFromTarget = 0.5;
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

    // a dash point: 1.5-3 m across V's line (side), plus ground towards the target if there is one
    private static func DashPoint(npc: ref<NPCPuppet>, vPos: Vector4, side: Int32, hasTarget: Bool, target: Vector4, out p: Vector4) -> Bool {
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(npc.GetGame());
        if !IsDefined(nav) {
            return false;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let dx: Float = vPos.X - from.X;
        let dy: Float = vPos.Y - from.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        if len < 1.0 {
            return false;
        }
        dx = dx / len;
        dy = dy / len;
        let across: Float = RandRangeF(1.5, 3.0) * Cast<Float>(side);
        let want: Vector4 = new Vector4(from.X - dy * across, from.Y + dx * across, from.Z, 1.0);
        if hasTarget {
            let tx: Float = target.X - from.X;
            let ty: Float = target.Y - from.Y;
            let tl: Float = SqrtF(tx * tx + ty * ty);
            if tl > 0.5 {
                let gain: Float = MinF(tl, RandRangeF(1.0, 2.5));
                want.X += tx / tl * gain;
                want.Y += ty / tl * gain;
            }
        }
        let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.0, npc);
        if NotEquals(found.status, worldNavigationRequestStatus.OK) || AbsF(found.point.Z - from.Z) > 1.0 || Vector4.Distance(found.point, from) < 0.8 {
            return false;
        }
        p = found.point;
        return true;
    }

    private static func Burst(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Void {
        if LFStrike.SandyOn(npc) {
            return;   // (its Sandevistan is faster already; ours would end it - 2026-12-02 21:50; Combat Evolved's too, 2026-12-05)
        }
        let kind: Int32 = LFWeave.Kind(npc);
        if kind == 1 {
            npc.SetIndividualTimeDilation(n"LF_Weave", 3.0, 0.5 * 3.0);
            GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_right");
        } else if kind == 2 {
            npc.SetIndividualTimeDilation(n"LF_Weave", 1.6, 0.5 * 1.6);
        }
    }

    // the techniques' fast tick. True = keep ticking.
    public static func Fast(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Bool {
        let i: Int32 = ArraySize(sys.weaveNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.weaveNpc[i];
            let done: Bool = false;
            if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || !IsDefined(player) || !player.IsAttached() {
                done = true;
            } else {
                let vPos: Vector4 = player.GetWorldPosition();
                let atTarget: Bool = sys.weaveHasTarget[i] && Vector4.Distance(npc.GetWorldPosition(), sys.weaveTarget[i]) <= 1.5;
                if sys.weaveStep[i] == 3 {
                    // the last way to the shelter: kept on the list (so no other order lands on it) and cut after 4 s
                    let st3: AICommandState = AICommandState.Failure;
                    let ctl3: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                    if IsDefined(ctl3) && IsDefined(sys.weaveCmd[i]) {
                        st3 = ctl3.GetCommandState(sys.weaveCmd[i]);
                    }
                    if atTarget || now >= sys.weaveStepUntil[i] || !(Equals(st3, AICommandState.Enqueued) || Equals(st3, AICommandState.Executing)) {
                        LFWeave.Stop(npc, sys.weaveCmd[i]);
                        done = true;
                    }
                } else if now >= sys.weaveEnd[i] || atTarget {
                    // time is up: finish the way to the shelter (if any), end
                    LFWeave.Stop(npc, sys.weaveCmd[i]);
                    if sys.weaveHasTarget[i] {
                        sys.lfWeaveCover += 1;
                        if !atTarget {
                            sys.weaveCmd[i] = LFWeave.Move(npc, sys.weaveTarget[i]);
                            sys.weaveStep[i] = 3;
                            sys.weaveStepUntil[i] = now + 4.0;
                        }
                        done = !atTarget ? !IsDefined(sys.weaveCmd[i]) : true;
                    } else {
                        sys.lfWeaveOpen += 1;
                        done = true;
                    }
                } else if sys.weaveStep[i] == 1 {
                    // firing: when the pause is over, dash
                    if now >= sys.weaveStepUntil[i] {
                        let p: Vector4;
                        if LFWeave.DashPoint(npc, vPos, sys.weaveSide[i], sys.weaveHasTarget[i], sys.weaveTarget[i], p) {
                            sys.weaveCmd[i] = LFWeave.Move(npc, p);
                            LFWeave.Burst(sys, npc);
                            sys.lfWeaveDashes += 1;
                        }
                        sys.weaveStep[i] = 2;
                        sys.weaveStepUntil[i] = now + 1.2;
                        // mostly zig-zag, now and then the same side again
                        if RandF() < 0.75 {
                            sys.weaveSide[i] = -sys.weaveSide[i];
                        }
                    }
                } else {
                    // dashing: when there (or 1.2 s gone), maybe a second dash, else fire
                    let state: AICommandState = AICommandState.Failure;
                    let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                    if IsDefined(controller) && IsDefined(sys.weaveCmd[i]) {
                        state = controller.GetCommandState(sys.weaveCmd[i]);
                    }
                    let moving: Bool = Equals(state, AICommandState.Enqueued) || Equals(state, AICommandState.Executing);
                    if !moving || now >= sys.weaveStepUntil[i] {
                        LFWeave.Stop(npc, sys.weaveCmd[i]);
                        sys.weaveCmd[i] = null;
                        if sys.weaveDouble[i] == 0 && RandF() < 0.33 {
                            sys.weaveDouble[i] = 1;
                            sys.weaveStepUntil[i] = now;           // a second dash straight away
                            sys.weaveStep[i] = 1;
                        } else {
                            sys.weaveDouble[i] = 0;
                            sys.weaveStep[i] = 1;
                            LFStrike.Snap(sys, npc);   // (snappier peeks) the first round after a dash comes sooner
                            // one bullet or a burst: the pause varies
                            sys.weaveStepUntil[i] = now + (RandF() < 0.2 ? RandRangeF(0.9, 1.4) : RandRangeF(0.3, 0.9));
                        }
                    }
                }
            }
            if done {
                if IsDefined(npc) && npc.IsAttached() && npc.HasIndividualTimeDilation(n"LF_Weave") {
                    LFStrike.GiveBack(npc);
                }
                ArrayErase(sys.weaveNpc, i);
                ArrayErase(sys.weaveCmd, i);
                ArrayErase(sys.weaveStep, i);
                ArrayErase(sys.weaveStepUntil, i);
                ArrayErase(sys.weaveEnd, i);
                ArrayErase(sys.weaveTarget, i);
                ArrayErase(sys.weaveHasTarget, i);
                ArrayErase(sys.weaveSide, i);
                ArrayErase(sys.weaveDouble, i);
            }
            i -= 1;
        }
        return ArraySize(sys.weaveNpc) > 0;
    }

    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(sys.weaveNpc) {
            let npc: ref<NPCPuppet> = sys.weaveNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                LFWeave.Stop(npc, sys.weaveCmd[i]);
                if npc.HasIndividualTimeDilation(n"LF_Weave") {
                    LFStrike.GiveBack(npc);   // (2026-12-05: was a bare unset - left a running Sandevistan at x1)
                }
            }
            i += 1;
        }
        ArrayClear(sys.weaveNpc);
        ArrayClear(sys.weaveCmd);
        ArrayClear(sys.weaveStep);
        ArrayClear(sys.weaveStepUntil);
        ArrayClear(sys.weaveEnd);
        ArrayClear(sys.weaveTarget);
        ArrayClear(sys.weaveHasTarget);
        ArrayClear(sys.weaveSide);
        ArrayClear(sys.weaveDouble);
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        return ", dash and fire: started " + IntToString(sys.lfWeaveStarted) + ", dashes " + IntToString(sys.lfWeaveDashes) + ", ended at shelter "
            + IntToString(sys.lfWeaveCover) + ", ended in the open " + IntToString(sys.lfWeaveOpen);
    }
}

@addField(NPCPuppet)
public let m_lfWeaveNext: Float;
