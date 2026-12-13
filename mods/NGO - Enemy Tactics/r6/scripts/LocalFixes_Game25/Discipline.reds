// Enemy techniques: no open ground under fire (2026-12-02). Part of "Local Fixes - Game 2.5 compatibility".
//
// The player: "don't stand in open space without purpose, you'll get killed" - enemies should at least try not to
// waste health; "run openly only when I'm not shooting for some time". (Valorant's discipline: everything with a
// purpose.)
// The rule: while V is shooting (her magazine went down within exposeQuiet seconds), an enemy of the counted squad
// that she could shoot right now - on her screen, nothing in the way from her camera to its chest, within exposeAim
// degrees of where she aims (2026-12-02 22:20: before, every enemy in her line was pulled off the shots it had) - and that is not
// in cover or at a shooting spot, and has no purpose out there, gets out of her line: after exposeGrace seconds it
// sprints to the nearest spot within a few metres where a wall breaks her line to it (on its floor, a short way).
// From there the game's own cover choice takes over again. When V has not fired for exposeQuiet seconds, nobody is
// held back: open ground is fine again.
// A purpose (never moved): a breacher or a rusher (the push marker), on a flank, a run behind V or a hit and run,
// the grenade thrower, reckless enemies, melee enemies within 12 m, the maimed.
// Limits: exposeMax at once, the same enemy again after exposeRest.
// Log: the gait line - "out of her line: ordered N, reached N, no cover near N; exposed under fire N enemy-seconds".
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Techniques.

public abstract class LFDiscipline {
    public static func Hooked() -> Bool {
        return true;
    }

    // V fired since the last look: her magazine went down (same weapon)
    private static func Watch(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        let weapon: ref<WeaponObject> = GameObject.GetActiveWeapon(player);
        if !IsDefined(weapon) {
            sys.lfVAmmo = -1;
            return;
        }
        let ammo: Int32 = Cast<Int32>(WeaponObject.GetMagazineAmmoCount(weapon));
        let wid: EntityID = weapon.GetEntityID();
        if Equals(wid, sys.lfVWeapon) && sys.lfVAmmo >= 0 && ammo < sys.lfVAmmo {
            sys.lfVShotAt = now;
            sys.lfVMagShots += 1;   // (the shot check: seen by the magazine; Peek.reds counts the trigger)
        }
        sys.lfVWeapon = wid;
        sys.lfVAmmo = ammo;
    }

    public static func Hot(sys: ref<LFBreach>, now: Float) -> Bool {
        return sys.lfVShotAt > 0.0 && now - sys.lfVShotAt < sys.exposeQuiet;
    }

    // within `most` degrees (flat) of where V's camera points
    private static func Aimed(camPos: Vector4, aim: Vector4, npc: ref<NPCPuppet>, most: Float) -> Bool {
        let al: Float = SqrtF(aim.X * aim.X + aim.Y * aim.Y);
        let p: Vector4 = npc.GetWorldPosition();
        let dx: Float = p.X - camPos.X;
        let dy: Float = p.Y - camPos.Y;
        let dl: Float = SqrtF(dx * dx + dy * dy);
        if al < 0.01 || dl < 0.5 {
            return true;
        }
        return Rad2Deg(AcosF(ClampF((dx * aim.X + dy * aim.Y) / (dl * al), -1.0, 1.0))) <= most;
    }

    // V could shoot it right now: on her screen, nothing in the way from her camera to its chest
    private static func InHerLine(game: GameInstance, npc: ref<NPCPuppet>, camPos: Vector4) -> Bool {
        if !GameInstance.GetCameraSystem(game).IsInCameraFrustum(npc, 2.0, 0.75) {
            return false;
        }
        let p: Vector4 = npc.GetWorldPosition();
        let tr: TraceResult;
        let chest: Vector4 = new Vector4(p.X, p.Y, p.Z + 1.2, 1.0);
        return !GameInstance.GetSpatialQueriesSystem(game).SyncRaycastByCollisionGroup(camPos, chest, n"Static", tr, true, false);
    }

    private static func Purpose(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4) -> Bool {
        // (2026-12-03) a boss is never pulled out of its own fight (Orders.reds, Busy)
        if LFBossRule.OwnFight(npc) || LFForeign.OwnFight(sys, npc) || StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush") || LFTemperament.Raw(npc) == 0 {
            return true;
        }
        if LFFlank.Busy(sys, npc) || LFBlind.Busy(sys, npc) || LFStrike.Busy(sys, npc) || npc == sys.grenadeThrower || npc == sys.grenadeLate || LFDiscipline.Busy(sys, npc)
            || LFWeave.Busy(sys, npc) || LFPeek.Holds(sys, npc) || LFDuel.In(sys, npc) || LFDuel.Helping(sys, npc) {
            return true;
        }
        if LFWounded.State(sys, npc) != 0 {
            return true;
        }
        if LFMeleeRush.HoldsMelee(npc) && Vector4.Distance(npc.GetWorldPosition(), vPos) <= 12.0 {
            return true;
        }
        return false;
    }

    public static func Busy(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        let i: Int32 = 0;
        while i < ArraySize(sys.exposeNpc) {
            if sys.exposeNpc[i] == npc {
                return true;
            }
            i += 1;
        }
        return false;
    }

    // the nearest spot within a few metres where a wall breaks V's line to it
    private static func Shelter(npc: ref<NPCPuppet>, camPos: Vector4, vPos: Vector4, far: Bool, out spot: Vector4) -> Bool {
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
        let dx: Float = from.X - vPos.X;
        let dy: Float = from.Y - vPos.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        if len < 1.0 {
            return false;
        }
        dx = dx / len;
        dy = dy / len;
        // sideways out of her line first, then back and away; near before far
        let angles: array<Float> = [ 90.0, -90.0, 135.0, -135.0, 45.0, -45.0, 0.0 ];
        let radii: array<Float> = far ? [ 6.5, 9.0 ] : [ 2.5, 4.5 ];   // (far: for dash and fire, Weave.reds)
        for r in radii {
            for a in angles {
                let rad: Float = Deg2Rad(a);
                let want: Vector4 = new Vector4(from.X + (dx * CosF(rad) - dy * SinF(rad)) * r, from.Y + (dx * SinF(rad) + dy * CosF(rad)) * r, from.Z, 1.0);
                let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.2, npc);
                if Equals(found.status, worldNavigationRequestStatus.OK) {
                    let p: Vector4 = found.point;
                    let tr: TraceResult;
                    let chest: Vector4 = new Vector4(p.X, p.Y, p.Z + 1.2, 1.0);
                    if AbsF(p.Z - from.Z) < 1.2 && GameInstance.GetSpatialQueriesSystem(game).SyncRaycastByCollisionGroup(camPos, chest, n"Static", tr, true, false) {
                        let path: ref<NavigationPath> = nav.CalculatePathForCharacter(from, p, 1.0, npc);
                        if IsDefined(path) && ArraySize(path.path) >= 1 && Vector4.Distance(path.path[ArraySize(path.path) - 1], p) <= 1.5 {
                            let walk: Float = path.CalculateLength() + Vector4.Distance(from, path.path[0]);
                            if walk <= (far ? 13.0 : 8.0) {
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

    // Once a second in a fight.
    public static func Tick(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        LFDiscipline.Watch(sys, player, now);
        LFDiscipline.Settle(sys, now);
        let hot: Bool = LFDiscipline.Hot(sys, now);
        if hot {
            sys.lfVHotSeconds += 1;   // (the shot check: seconds V counted as shooting)
        }
        if !sys.exposeOn {
            return;
        }
        let game: GameInstance = player.GetGame();
        let t: Transform;
        if !GameInstance.GetCameraSystem(game).GetActiveCameraWorldTransform(t) {
            return;
        }
        let camPos: Vector4 = Transform.GetPosition(t);
        let aimDir: Vector4 = Transform.GetForward(t);
        let vPos: Vector4 = player.GetWorldPosition();
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) {
                let exposed: Bool = hot && !AICoverHelper.IsCurrentlyInCover(npc) && !AICoverHelper.IsCurrentlyInShootingSpot(npc)
                    && LFDiscipline.InHerLine(game, npc, camPos) && LFDiscipline.Aimed(camPos, aimDir, npc, sys.exposeAim) && !LFDiscipline.Purpose(sys, npc, vPos);
                if !exposed {
                    npc.m_lfExposedSince = 0.0;
                } else {
                    sys.lfExposedSeconds += 1;
                    if npc.m_lfExposedSince <= 0.0 {
                        npc.m_lfExposedSince = now;
                    }
                    if now - npc.m_lfExposedSince >= sys.exposeGrace && now >= npc.m_lfExposeNext && ArraySize(sys.exposeNpc) < sys.exposeMax && !LFOrders.Full(sys) {
                        npc.m_lfExposeNext = now + sys.exposeRest;
                        let spot: Vector4;
                        if !LFDiscipline.Shelter(npc, camPos, vPos, false, spot) {
                            sys.lfExposeNone += 1;
                            // (Weave.reds) nowhere near to go: dash and fire - towards a farther shelter if there is one
                            let far: Vector4;
                            let hasFar: Bool = LFDiscipline.Shelter(npc, camPos, vPos, true, far);
                            LFWeave.Start(sys, npc, hasFar, far, now);
                        } else {
                            LFDiscipline.Order(sys, npc, spot, now);
                        }
                    }
                }
            }
        }
    }

    private static func Order(sys: ref<LFBreach>, npc: ref<NPCPuppet>, spot: Vector4, now: Float) -> Void {
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) {
            return;
        }
        let world: WorldPosition;
        WorldPosition.SetVector4(world, spot);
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
            return;
        }
        ArrayPush(sys.exposeNpc, npc);
        ArrayPush(sys.exposeCmd, cmd);
        ArrayPush(sys.exposeUntil, now + 3.0);
        sys.lfExposeOrdered += 1;
    }

    // the moves that are done (arrived, failed, or out of time) let go
    private static func Settle(sys: ref<LFBreach>, now: Float) -> Void {
        let i: Int32 = ArraySize(sys.exposeNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.exposeNpc[i];
            let done: Bool = true;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                let state: AICommandState = AICommandState.Failure;
                if IsDefined(controller) {
                    state = controller.GetCommandState(sys.exposeCmd[i]);
                }
                let moving: Bool = Equals(state, AICommandState.Enqueued) || Equals(state, AICommandState.Executing);
                if moving && now < sys.exposeUntil[i] {
                    done = false;
                } else {
                    if Equals(state, AICommandState.Success) {
                        sys.lfExposeReached += 1;
                    }
                    if Equals(state, AICommandState.Enqueued) {
                        controller.CancelCommand(sys.exposeCmd[i]);
                    } else if Equals(state, AICommandState.Executing) {
                        controller.StopExecutingCommand(sys.exposeCmd[i], true);
                    }
                }
            }
            if done {
                ArrayErase(sys.exposeNpc, i);
                ArrayErase(sys.exposeCmd, i);
                ArrayErase(sys.exposeUntil, i);
            }
            i -= 1;
        }
    }

    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(sys.exposeNpc) {
            let npc: ref<NPCPuppet> = sys.exposeNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                if IsDefined(controller) {
                    let state: AICommandState = controller.GetCommandState(sys.exposeCmd[i]);
                    if Equals(state, AICommandState.Enqueued) {
                        controller.CancelCommand(sys.exposeCmd[i]);
                    } else if Equals(state, AICommandState.Executing) {
                        controller.StopExecutingCommand(sys.exposeCmd[i], false);
                    }
                }
            }
            i += 1;
        }
        ArrayClear(sys.exposeNpc);
        ArrayClear(sys.exposeCmd);
        ArrayClear(sys.exposeUntil);
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        return ", out of her line: ordered " + IntToString(sys.lfExposeOrdered) + ", reached " + IntToString(sys.lfExposeReached) + ", no cover near "
            + IntToString(sys.lfExposeNone) + "; exposed under fire " + IntToString(sys.lfExposedSeconds) + " enemy-seconds";
    }
}

@addField(NPCPuppet)
public let m_lfExposedSince: Float;

@addField(NPCPuppet)
public let m_lfExposeNext: Float;
