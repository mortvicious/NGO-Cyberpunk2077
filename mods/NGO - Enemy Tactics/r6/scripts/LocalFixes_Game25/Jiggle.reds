// Enemy techniques: micro-strafing (2026-12-02). Part of "Local Fixes - Game 2.5 compatibility".
//
// The player: "on top of current movement styles, almost constant micro-strafing, like Valorant players do - if they
// stand still it's on purpose to hold; if they are waiting for me or holding longer, they micro-strafe right-left
// with a random length of distance."
// Who: an enemy of the counted squad that has stood still for jiggleIdle seconds in the open (not in cover, not at
// a shooting spot), 5-45 m from V, with a wall between it and V (2026-12-02 21:05: the player - "they should shoot as
// fast as they see me": an enemy with a line on V shoots instead; a bout ends the moment the line opens), with no other order (flank, run behind V, hit and run, out of her line, dash and
// fire, grenade), not maimed, not a melee enemy within 8 m. At most jiggleMax at a time.
// What, on the techniques' 0.1 s tick: a short run of jiggleMinStep-jiggleMaxStep metres across V's line, mostly to
// the other side than the last one (now and then the same side twice), then a pause of jigglePauseMin-
// jigglePauseMax seconds - it fires on its own in the pauses - for 5-9 s; then a rest of 3 s before it may start
// again. Ends at once when the enemy moves off on its own, takes cover, or another technique or order takes it.
// Log: the gait line - "micro-strafing: started N, steps N".
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Techniques.
//
// OFF BY DEFAULT since 2026-12-05 (both profiles). The player: enemies that "stood still or scouted around a bit"
// were slow to start shooting; "don't give them dumb commands" while they cannot see V, leave room for other orders,
// fewer orders. The Combat Evolved fight of 2026-12-05 17:3x: 57 bouts, 249 move orders, only 3 ended because V came
// into view. The code stays behind its switch.

public abstract class LFJiggle {
    public static func Hooked() -> Bool {
        return true;
    }

    public static func Busy(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        let i: Int32 = 0;
        while i < ArraySize(sys.jigNpc) {
            if sys.jigNpc[i] == npc {
                return true;
            }
            i += 1;
        }
        return false;
    }

    // taken by something with a purpose
    private static func Taken(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFFlank.Busy(sys, npc) || LFBlind.Busy(sys, npc) || LFStrike.Busy(sys, npc) || LFDiscipline.Busy(sys, npc)
            || LFWeave.Busy(sys, npc) || npc == sys.grenadeThrower || LFPeek.Holds(sys, npc) || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush");
    }

    // Once a second in a fight: who has stood still long enough, and maybe start some.
    public static func Try(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                let v: Vector4 = npc.GetVelocity();
                if v.X * v.X + v.Y * v.Y > 0.25 {
                    npc.m_lfStillSince = 0.0;
                } else if npc.m_lfStillSince <= 0.0 {
                    npc.m_lfStillSince = now;
                }
                if sys.jiggleOn && ArraySize(sys.jigNpc) < sys.jiggleMax && npc.m_lfStillSince > 0.0 && now - npc.m_lfStillSince >= sys.jiggleIdle
                    && now >= npc.m_lfJigNext && !LFJiggle.Busy(sys, npc) && !LFJiggle.Taken(sys, npc) && !ScriptedPuppet.IsDefeated(npc)
                    && !AICoverHelper.IsCurrentlyInCover(npc) && !AICoverHelper.IsCurrentlyInShootingSpot(npc) && LFWounded.State(sys, npc) == 0
                    && LFCoverLog.Kind(npc) != 3 && !LFReload.IsReloading(npc) && !StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_ReloadNow")
                    && !npc.IsNetrunnerPuppet() && !LFBossRule.OwnFight(npc) && !LFForeign.OwnFight(sys, npc) {   // (2026-12-02 21:50: not one heading to a cover, reloading, hacking, a boss)
                    let d: Float = Vector4.Distance(npc.GetWorldPosition(), vPos);
                    if d >= 5.0 && d <= 45.0 && !(LFMeleeRush.HoldsMelee(npc) && d <= 8.0) && LFStrike.Blocked(game, npc.GetWorldPosition(), vPos) {
                        ArrayPush(sys.jigNpc, npc);
                        ArrayPush(sys.jigCmd, null);
                        ArrayPush(sys.jigNextHop, now + RandRangeF(0.0, 0.4));
                        ArrayPush(sys.jigEnd, now + RandRangeF(5.0, 9.0));
                        ArrayPush(sys.jigSide, RandF() < 0.5 ? -1 : 1);
                        ArrayPush(sys.jigSent, 0.0);
                        sys.lfJigStarted += 1;
                        sys.ScheduleStrike();   // (the techniques share one fast tick)
                    }
                }
            }
        }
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

    private static func Hop(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4, side: Int32) -> ref<AIMoveToCommand> {
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(npc.GetGame());
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(nav) || !IsDefined(controller) {
            return null;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let dx: Float = vPos.X - from.X;
        let dy: Float = vPos.Y - from.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        if len < 1.0 {
            return null;
        }
        let step: Float = RandRangeF(sys.jiggleMinStep, sys.jiggleMaxStep) * Cast<Float>(side);
        let want: Vector4 = new Vector4(from.X - dy / len * step, from.Y + dx / len * step, from.Z, 1.0);
        let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 0.5, npc);
        if NotEquals(found.status, worldNavigationRequestStatus.OK) || AbsF(found.point.Z - from.Z) > 0.6 || Vector4.Distance(found.point, from) < 0.4 {
            return null;
        }
        let world: WorldPosition;
        WorldPosition.SetVector4(world, found.point);
        let cmd: ref<AIMoveToCommand> = new AIMoveToCommand();
        AIPositionSpec.SetWorldPosition(cmd.movementTarget, world);
        cmd.ignoreNavigation = false;
        cmd.ignoreInCombat = false;
        cmd.removeAfterCombat = true;
        cmd.alwaysUseStealth = false;
        cmd.movementType = moveMovementType.Run;
        cmd.useStart = false;
        cmd.useStop = false;
        cmd.desiredDistanceFromTarget = 0.3;
        cmd.finishWhenDestinationReached = true;
        if !controller.SendCommand(cmd) {
            return null;
        }
        return cmd;
    }

    // the techniques' fast tick. True = keep ticking.
    public static func Fast(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Bool {
        let i: Int32 = ArraySize(sys.jigNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.jigNpc[i];
            let done: Bool = false;
            if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || !IsDefined(player) || !player.IsAttached()
                || !sys.jiggleOn || LFJiggle.Taken(sys, npc) || AICoverHelper.IsCurrentlyInCover(npc) || now >= sys.jigEnd[i]
                // (22:40, review) started reloading or heading to a cover during the bout: let it
                || LFReload.IsReloading(npc) || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_ReloadNow")
                || LFCoverLog.Kind(npc) == 3 {
                done = true;
            } else if !LFStrike.Blocked(npc.GetGame(), npc.GetWorldPosition(), player.GetWorldPosition()) {
                done = true;   // V is in view: shoot, do not dance
                sys.lfJigSeen += 1;
            } else {
                let state: AICommandState = AICommandState.Failure;
                let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                if IsDefined(controller) && IsDefined(sys.jigCmd[i]) {
                    state = controller.GetCommandState(sys.jigCmd[i]);
                }
                let hopping: Bool = Equals(state, AICommandState.Enqueued) || Equals(state, AICommandState.Executing);
                if !hopping {
                    // between steps: moving off on its own means it has somewhere to go - let it
                    let v: Vector4 = npc.GetVelocity();
                    // (2026-12-02 21:50: measured from when the hop was sent - the old test against the NEXT hop's time never held)
                    // (22:40, review) and only when it keeps moving for 4 ticks (0.4 s): the end of our own step is not its own move
                    if v.X * v.X + v.Y * v.Y > 4.0 {
                        npc.m_lfJigFast += 1;
                    } else {
                        npc.m_lfJigFast = 0;
                    }
                    if IsDefined(sys.jigCmd[i]) && now - sys.jigSent[i] > 0.8 && npc.m_lfJigFast >= 4 {
                        done = true;
                    } else if now >= sys.jigNextHop[i] {
                        if RandF() < 0.8 {
                            sys.jigSide[i] = -sys.jigSide[i];
                        }
                        sys.jigCmd[i] = LFJiggle.Hop(sys, npc, player.GetWorldPosition(), sys.jigSide[i]);
                        if IsDefined(sys.jigCmd[i]) {
                            sys.lfJigHops += 1;
                            sys.jigSent[i] = now;
                            npc.m_lfJigFast = 0;
                        } else {
                            sys.jigSide[i] = -sys.jigSide[i];   // no room that side: the other next time
                        }
                        // the step itself takes about half a second; then a pause - it fires on its own meanwhile
                        sys.jigNextHop[i] = now + 0.5 + RandRangeF(sys.jigglePauseMin, sys.jigglePauseMax);
                    }
                } else if now - sys.jigNextHop[i] > 0.4 {
                    LFJiggle.Stop(npc, sys.jigCmd[i]);   // a step that has not finished by its pause is cut
                }
            }
            if done {
                if IsDefined(npc) && npc.IsAttached() {
                    LFJiggle.Stop(npc, sys.jigCmd[i]);
                    npc.m_lfJigNext = now + 3.0;
                    npc.m_lfStillSince = 0.0;
                }
                ArrayErase(sys.jigNpc, i);
                ArrayErase(sys.jigCmd, i);
                ArrayErase(sys.jigNextHop, i);
                ArrayErase(sys.jigEnd, i);
                ArrayErase(sys.jigSide, i);
                ArrayErase(sys.jigSent, i);
            }
            i -= 1;
        }
        return ArraySize(sys.jigNpc) > 0;
    }

    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(sys.jigNpc) {
            let npc: ref<NPCPuppet> = sys.jigNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                LFJiggle.Stop(npc, sys.jigCmd[i]);
            }
            i += 1;
        }
        ArrayClear(sys.jigNpc);
        ArrayClear(sys.jigCmd);
        ArrayClear(sys.jigNextHop);
        ArrayClear(sys.jigEnd);
        ArrayClear(sys.jigSide);
        ArrayClear(sys.jigSent);
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        return ", micro-strafing: started " + IntToString(sys.lfJigStarted) + ", steps " + IntToString(sys.lfJigHops) + ", ended as V came into view " + IntToString(sys.lfJigSeen);
    }
}

// (the cover diagnostic, 2026-12-02 - the player: "write it for future"; built 18:10) 0 open, 1 in cover,
// 2 at a shooting spot, 3 heading to a cover (one is picked, not reached)
public abstract class LFCoverLog {
    public static func Kind(npc: ref<NPCPuppet>) -> Int32 {
        if AICoverHelper.IsCurrentlyInCover(npc) || AICoverHelper.GetCurrentCoverId(npc) != 0ul {
            return 1;
        }
        if AICoverHelper.IsCurrentlyInShootingSpot(npc) {
            return 2;
        }
        let ctx: ScriptExecutionContext;
        if AIHumanComponent.GetScriptContext(npc, ctx) && ScriptExecutionContext.GetArgumentUint64(ctx, n"DesiredCoverID") != 0ul {
            return 3;
        }
        return 0;
    }
}

@addField(NPCPuppet)
public let m_lfStillSince: Float;

@addField(NPCPuppet)
public let m_lfJigNext: Float;

@addField(NPCPuppet)
public let m_lfJigFast: Int32;
