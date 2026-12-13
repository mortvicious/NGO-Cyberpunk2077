// Enemy tactics: behind V while she is not looking (2026-12-02, next round item A). Part of "Local Fixes - Game 2.5
// compatibility".
//
// The player: "some enemies - Sandevistan, Kerenzikov and dash users - should try to reach V's back, fast, while V
// does not see them". Not tied to a breach: its own trigger, rest and limits.
// Who: an enemy of the counted squad (hostile, fighting, not maimed, not on another order) that
//   - has its Sandevistan RUNNING (the game's "Sandevistan online" effect) - the run is sped up like the game's own
//     Sandevistan moves: the enemy's own time runs blindSandySpeed times faster (x2 while V's time is slowed, as the
//     game does), with the Sandevistan trail; or
//   - has a Kerenzikov (Combat Revolution gives it to most ordinary enemies: at most one of them at a time, and only
//     with the switch on) - a short reflex burst (x1.6 for 0.7 s) at the start; or
//   - can dash (melee and shotgun archetypes; only from 12 m or closer) - a plain sprint.
// When: V's camera is not on it - off the screen by more than blindAngle degrees from the view's centre, or hidden
// behind a wall - and it stands 6-30 m from her. The spot: 6 m behind where V's camera faces (a little left or right),
// on walkable ground on her floor, reachable by the game's own route (not much longer than the straight way), off the
// screen as well, not through a kill zone. The order is the same "move there" command the flank module uses, at a
// sprint, with a time limit for the way; on arrival it is told exactly where V is, and its own combat takes over.
// Limits: one start every blindGap seconds, at most blindMax running at once, the same enemy again after blindRest.
// Cyber Enemies' Flash Step (a teleport next to V) is held off for an enemy while it runs (its own rest effect).
// Much Better AI leaves an enemy alone while it carries an outside order.
// Log: the gait line - "behind V: started N (Sandevistan N, Kerenzikov N, dash N), arrived N, cut short N".
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Behind V.

public abstract class LFBlind {
    public static func Hooked() -> Bool {
        return true;
    }

    // the camera's position and its flat forward; false when there is no camera
    private static func Camera(game: GameInstance, out pos: Vector4, out fwd: Vector4) -> Bool {
        let t: Transform;
        if !GameInstance.GetCameraSystem(game).GetActiveCameraWorldTransform(t) {
            return false;
        }
        pos = Transform.GetPosition(t);
        let f: Vector4 = Transform.GetForward(t);
        let len: Float = SqrtF(f.X * f.X + f.Y * f.Y);
        if len < 0.01 {
            return false;
        }
        fwd = new Vector4(f.X / len, f.Y / len, 0.0, 0.0);
        return true;
    }

    // degrees between the camera's flat forward and the flat direction from the camera to p
    private static func OffAngle(camPos: Vector4, fwd: Vector4, p: Vector4) -> Float {
        let dx: Float = p.X - camPos.X;
        let dy: Float = p.Y - camPos.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        if len < 0.01 {
            return 0.0;
        }
        return Rad2Deg(AcosF(ClampF((dx * fwd.X + dy * fwd.Y) / len, -1.0, 1.0)));
    }

    // V does not see this enemy: well off the screen, or behind a wall
    private static func Unseen(sys: ref<LFBreach>, game: GameInstance, npc: ref<NPCPuppet>, camPos: Vector4, fwd: Vector4) -> Bool {
        if LFChrome.Cloaked(sys, npc) {
            return true;   // (12-06 19:00, Chrome.reds) under optical camo: not seen wherever she looks
        }
        let p: Vector4 = npc.GetWorldPosition();
        if LFBlind.OffAngle(camPos, fwd, p) > sys.blindAngle && !GameInstance.GetCameraSystem(game).IsInCameraFrustum(npc, 2.0, 0.75) {
            return true;
        }
        let tr: TraceResult;
        let chest: Vector4 = new Vector4(p.X, p.Y, p.Z + 1.2, 1.0);
        return GameInstance.GetSpatialQueriesSystem(game).SyncRaycastByCollisionGroup(camPos, chest, n"Static", tr, true, false);
    }

    // 1 Sandevistan running, 2 Kerenzikov, 3 dash, 0 none of them
    private static func Kind(npc: ref<NPCPuppet>) -> Int32 {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        if stats.GetStatValue(id, gamedataStatType.HasSandevistan) > 0.0 && LFStrike.SandyOn(npc) {
            return 1;
        }
        if stats.GetStatValue(id, gamedataStatType.HasKerenzikov) > 0.0 {
            return 2;
        }
        if stats.GetStatValue(id, gamedataStatType.CanDash) > 0.0 {
            return 3;
        }
        return 0;
    }

    private static func Running(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        let i: Int32 = 0;
        while i < ArraySize(sys.blindNpc) {
            if sys.blindNpc[i] == npc {
                return true;
            }
            i += 1;
        }
        return false;
    }

    public static func Busy(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFBlind.Running(sys, npc);
    }

    // a spot behind V (where her camera faces away from), reachable, on her floor, off the screen
    private static func Spot(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4, camPos: Vector4, fwd: Vector4, now: Float, out spot: Vector4, out route: Float) -> Bool {
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(npc.GetGame());
        if !IsDefined(nav) {
            return false;
        }
        let a: Float = Deg2Rad(RandRangeF(-25.0, 25.0));
        let bx: Float = -(fwd.X * CosF(a) - fwd.Y * SinF(a));
        let by: Float = -(fwd.X * SinF(a) + fwd.Y * CosF(a));
        let want: Vector4 = new Vector4(vPos.X + bx * 6.0, vPos.Y + by * 6.0, vPos.Z, 1.0);
        let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 2.5, npc);
        if NotEquals(found.status, worldNavigationRequestStatus.OK) {
            sys.lfBlindWhy[0] += 1;
            return false;
        }
        let p: Vector4 = found.point;
        let fromV: Float = Vector4.Distance(p, vPos);
        if AbsF(p.Z - vPos.Z) > 1.5 || fromV < 3.5 || fromV > 9.0 || LFBlind.OffAngle(camPos, fwd, p) < sys.blindAngle + 20.0 {
            sys.lfBlindWhy[0] += 1;
            return false;
        }
        if LFKillZone.Blocks(sys, p, vPos, now) {
            sys.lfBlindWhy[1] += 1;
            return false;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let stand: NavigationFindPointResult = nav.FindPointInSphereForCharacter(from, 1.5, npc);
        if Equals(stand.status, worldNavigationRequestStatus.OK) {
            from = stand.point;
        }
        let straight: Float = Vector4.Distance(from, p);
        let path: ref<NavigationPath> = nav.CalculatePathForCharacter(from, p, 1.5, npc);
        // (a straight route is one point: the far end - see Flank.reds)
        if !IsDefined(path) || ArraySize(path.path) < 1 || Vector4.Distance(path.path[ArraySize(path.path) - 1], p) > 2.5 {
            sys.lfBlindWhy[2] += 1;
            return false;
        }
        let walk: Float = path.CalculateLength() + Vector4.Distance(from, path.path[0]);
        if walk > 40.0 || walk > straight * 2.5 + 4.0 {
            sys.lfBlindWhy[2] += 1;
            return false;
        }
        spot = p;
        route = walk;
        return true;
    }

    // the speed of the run: the enemy's own time, faster (Sandevistan, Kerenzikov burst)
    private static func Boost(sys: ref<LFBreach>, npc: ref<NPCPuppet>, kind: Int32) -> Void {
        if LFCe.Sandy(npc) {
            return;   // (2026-12-05) Combat Evolved's Sandevistan holds the one time-dilation slot (Strike.reds, CeHooks.reds)
        }
        if kind == 1 {
            let slowed: Bool = GameInstance.GetTimeSystem(npc.GetGame()).IsTimeDilationActive();
            let mult: Float = slowed ? 2.0 : sys.blindSandySpeed;
            npc.SetIndividualTimeDilation(n"LF_Blindside", mult, 1.2 * mult);
        } else if kind == 2 {
            npc.SetIndividualTimeDilation(n"LF_Blindside", 1.6, 0.7 * 1.6);
        }
    }

    // (2026-12-05, Duel.reds) a duellist goes for V's back when her camera leaves it - implants or not (the player: "a good
    // motivator to check sight"). An enemy without Sandevistan / Kerenzikov runs at a plain sprint (counted as "dash").
    public static func FromDuel(sys: ref<LFBreach>, player: ref<PlayerPuppet>, npc: ref<NPCPuppet>, now: Float) -> Bool {
        if ArraySize(sys.lfBlindWhy) < 3 {
            ArrayResize(sys.lfBlindWhy, 3);
        }
        if ArraySize(sys.lfBlindStarted) < 3 {
            ArrayResize(sys.lfBlindStarted, 3);
        }
        if now < npc.m_lfBlindNext || LFBlind.Running(sys, npc) || ArraySize(sys.blindNpc) >= sys.blindMax || LFOrders.Full(sys) {
            return false;
        }
        let game: GameInstance = player.GetGame();
        let camPos: Vector4;
        let fwd: Vector4;
        if !LFBlind.Camera(game, camPos, fwd) || !LFBlind.Unseen(sys, game, npc, camPos, fwd) {
            return false;
        }
        npc.m_lfBlindNext = now + 3.0;
        let kind: Int32 = LFBlind.Kind(npc);
        if kind == 0 {
            kind = 3;
        }
        let spot: Vector4;
        let route: Float = 0.0;
        return LFBlind.Spot(sys, npc, player.GetWorldPosition(), camPos, fwd, now, spot, route) && LFBlind.Start(sys, npc, kind, spot, route, now);
    }

    // Once a second in a fight: maybe start one run.
    public static func Try(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if ArraySize(sys.lfBlindWhy) < 3 {
            ArrayResize(sys.lfBlindWhy, 3);
        }
        if ArraySize(sys.lfBlindStarted) < 3 {
            ArrayResize(sys.lfBlindStarted, 3);
        }
        if !sys.blindOn || now < sys.lfBlindNextAny || ArraySize(sys.blindNpc) >= sys.blindMax || LFOrders.Full(sys) {
            return;
        }
        // (22:45, review) a squad that fell back holds and makes V come to it: nobody runs behind her
        if sys.fallbackOn && sys.fellBack && ArraySize(sys.alive) <= sys.fallbackLeft {
            return;
        }
        let game: GameInstance = player.GetGame();
        let camPos: Vector4;
        let fwd: Vector4;
        if !LFBlind.Camera(game, camPos, fwd) {
            return;
        }
        let vPos: Vector4 = player.GetWorldPosition();
        let kerenRunning: Int32 = 0;
        let k: Int32 = 0;
        while k < ArraySize(sys.blindKind) {
            if sys.blindKind[k] == 2 {
                kerenRunning += 1;
            }
            k += 1;
        }
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && now >= npc.m_lfBlindNext
                && !LFBlind.Running(sys, npc) && !LFOrders.Busy(sys, npc) && !StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush") && LFWounded.State(sys, npc) == 0 {
                let kind: Int32 = LFBlind.Kind(npc);
                let d: Float = Vector4.Distance(npc.GetWorldPosition(), vPos);
                let ok: Bool = kind == 1 || (kind == 2 && sys.blindKeren && kerenRunning == 0) || (kind == 3 && sys.blindDash && d <= 12.0);
                // (2026-12-02 22:20) one with a clear shot at her back shoots instead of running: a wall must be between
                if ok && d >= 6.0 && d <= 30.0 && LFBlind.Unseen(sys, game, npc, camPos, fwd) && LFStrike.Blocked(game, npc.GetWorldPosition(), vPos) {
                    let spot: Vector4;
                    let route: Float = 0.0;
                    // a failed spot rests this enemy a little, so the next one gets its turn
                    npc.m_lfBlindNext = now + 3.0;
                    if LFBlind.Spot(sys, npc, vPos, camPos, fwd, now, spot, route) && LFBlind.Start(sys, npc, kind, spot, route, now) {
                        return;
                    }
                }
            }
        }
    }

    private static func Start(sys: ref<LFBreach>, npc: ref<NPCPuppet>, kind: Int32, spot: Vector4, route: Float, now: Float) -> Bool {
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) {
            return false;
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
        cmd.useStart = true;
        cmd.useStop = true;
        cmd.desiredDistanceFromTarget = 1.0;
        cmd.finishWhenDestinationReached = true;
        if !controller.SendCommand(cmd) {
            return false;
        }
        ArrayPush(sys.blindNpc, npc);
        ArrayPush(sys.blindCmd, cmd);
        ArrayPush(sys.blindKind, kind);
        // time for the way: 5 m a second and 1.5 s to get going (faster under a Sandevistan), 8 s at most
        ArrayPush(sys.blindUntil, now + MinF(route / 5.0 + 1.5, 8.0));
        npc.m_lfBlindNext = now + sys.blindRest;
        sys.lfBlindNextAny = now + sys.blindGap;
        sys.lfBlindStarted[kind - 1] += 1;
        LFBlind.Boost(sys, npc, kind);
        if kind == 1 {
            GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_right");
            // Cyber Enemies' Flash Step would teleport the same enemy meanwhile: hold it off with its own rest
            if IsDefined(TweakDBInterface.GetStatusEffectRecord(t"BaseStatusEffect.CE_FlashStepCD")) {
                StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.CE_FlashStepCD");
            }
        } else if kind == 2 {
            GameObjectEffectHelper.StartEffectEvent(npc, n"kerenzikov_center");
        }
        return true;
    }

    private static func EndRun(npc: ref<NPCPuppet>) -> Void {
        if npc.HasIndividualTimeDilation(n"LF_Blindside") {
            LFStrike.GiveBack(npc);   // (its own Sandevistan speed back, Strike.reds)
        }
    }

    // Once a second: keep a Sandevistan run fast (the enemy's own moves clear its time dilation), end the finished ones.
    public static func Tick(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        let i: Int32 = ArraySize(sys.blindNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.blindNpc[i];
            let done: Bool = true;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                let state: AICommandState = AICommandState.Failure;
                if IsDefined(controller) {
                    state = controller.GetCommandState(sys.blindCmd[i]);
                }
                let moving: Bool = Equals(state, AICommandState.Enqueued) || Equals(state, AICommandState.Executing);
                if moving && now < sys.blindUntil[i] {
                    done = false;
                    if sys.blindKind[i] == 1 && !npc.HasIndividualTimeDilation(n"LF_Blindside") && (!LFCe.On() || LFStrike.SandyOn(npc)) {
                        LFBlind.Boost(sys, npc, 1);
                    }
                } else {
                    let arrived: Bool = Equals(state, AICommandState.Success);
                    if arrived {
                        sys.lfBlindArrived += 1;
                    } else {
                        sys.lfBlindShort += 1;
                    }
                    if Equals(state, AICommandState.Enqueued) {
                        controller.CancelCommand(sys.blindCmd[i]);
                    } else if Equals(state, AICommandState.Executing) {
                        controller.StopExecutingCommand(sys.blindCmd[i], true);
                    }
                    LFBlind.EndRun(npc);
                    // there: it knows exactly where V is, and its own combat takes over (the game's shoot order has no
                    // caller anywhere and failed to compile - 2026-12-02)
                    if arrived && IsDefined(player) && player.IsAttached() {
                        TargetTrackingExtension.InjectThreat(npc, player);
                    }
                }
            }
            if done {
                ArrayErase(sys.blindNpc, i);
                ArrayErase(sys.blindCmd, i);
                ArrayErase(sys.blindKind, i);
                ArrayErase(sys.blindUntil, i);
            }
            i -= 1;
        }
    }

    // the fight is over, or the squad falls back
    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = ArraySize(sys.blindNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.blindNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                if IsDefined(controller) {
                    let state: AICommandState = controller.GetCommandState(sys.blindCmd[i]);
                    if Equals(state, AICommandState.Enqueued) {
                        controller.CancelCommand(sys.blindCmd[i]);
                    } else if Equals(state, AICommandState.Executing) {
                        controller.StopExecutingCommand(sys.blindCmd[i], false);
                    }
                }
                LFBlind.EndRun(npc);
            }
            i -= 1;
        }
        ArrayClear(sys.blindNpc);
        ArrayClear(sys.blindCmd);
        ArrayClear(sys.blindKind);
        ArrayClear(sys.blindUntil);
    }

    // for the gait line
    public static func Line(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfBlindWhy) < 3 {
            ArrayResize(sys.lfBlindWhy, 3);
        }
        if ArraySize(sys.lfBlindStarted) < 3 {
            ArrayResize(sys.lfBlindStarted, 3);
        }
        return ", behind V: started " + IntToString(sys.lfBlindStarted[0] + sys.lfBlindStarted[1] + sys.lfBlindStarted[2]) + " (Sandevistan "
            + IntToString(sys.lfBlindStarted[0]) + ", Kerenzikov " + IntToString(sys.lfBlindStarted[1]) + ", dash " + IntToString(sys.lfBlindStarted[2])
            + "), arrived " + IntToString(sys.lfBlindArrived) + ", cut short " + IntToString(sys.lfBlindShort) + "; no run because: no spot behind her "
            + IntToString(sys.lfBlindWhy[0]) + ", kill zone " + IntToString(sys.lfBlindWhy[1]) + ", no route " + IntToString(sys.lfBlindWhy[2]);
    }
}

@addField(NPCPuppet)
public let m_lfBlindNext: Float;

