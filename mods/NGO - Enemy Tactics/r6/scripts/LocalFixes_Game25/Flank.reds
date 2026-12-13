// Enemy tactics: different doors (2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// A breach used to release its enemies together and let each find its own way - which is the same shortest way
// for all of them, so they arrived through one door, in a line. With this module every second breacher is first
// sent around: to a spot flankRadius metres from V, off to one side of the line the first breacher comes in on
// (flankAngle degrees, left and right in turn), and gets the breach marker only when it is there - or after
// flankSeconds at the latest. The first group pins V's attention; the others come in from her side a few seconds
// later.
//
// "Another way in" is whatever the game's own navigation says leads to that spot: the spot is put on walkable
// ground, a route to it is asked for, and it is only used when the route is no longer than flankMaxPath metres
// and at most 2.5 times the straight distance (a spot behind a wall with no second door would send someone
// around the whole block - that one simply goes in with the first group). A spot whose line to V runs through a
// place the squad has just learnt to avoid (KillZone.reds) is not used either.
// The order is the game's "move there" AI command, the same one Relentless Live Dismemberment uses in fights on
// this mod list; Much Better AI leaves an enemy alone while it carries an outside command, so its own flanking
// does not pull the other way. The game gives scripts no say over climbing or rooftops: this is ground routes only.
// Never sent around: officers, and the first enemy released (with Enemies of NC that is a Sandevistan user: the
// fastest one goes straight in). Until 2026-12-01 no Sandevistan user was sent around at all - which, in squads
// where nearly everyone has one, meant nobody ever was.
// Log: the breach line says how many were sent around.
// Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Different doors.

public abstract class LFFlank {
    // true = this file is compiled and loaded
    public static func Hooked() -> Bool {
        return true;
    }

    // Where this breacher should come from, or false. side: +1 / -1; lead: where the first breacher stands.
    // why (when false): 1 the first breacher stands on V, 2 no walkable ground at the side spot, 3 the spot is where
    // this enemy already is, 4 the spot's line to V crosses a kill zone, 5 the game gives no route, 6 the route is
    // too long. (Two sessions on 2026-12-01 released 52 enemies and sent 0 around without the log saying why.)
    private static func Spot(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4, lead: Vector4, side: Float, now: Float, out spot: Vector4, out why: Int32, out route: Float) -> Bool {
        let dx: Float = lead.X - vPos.X;
        let dy: Float = lead.Y - vPos.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        if len < 1.0 {
            why = 1;
            return false;
        }
        let angle: Float = Deg2Rad(sys.flankAngle) * side;
        let cs: Float = CosF(angle);
        let sn: Float = SinF(angle);
        let want: Vector4 = vPos;
        want.X += (dx * cs - dy * sn) / len * sys.flankRadius;
        want.Y += (dx * sn + dy * cs) / len * sys.flankRadius;
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(npc.GetGame());
        if !IsDefined(nav) {
            why = 5;
            return false;
        }
        let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 3.0, npc);
        if NotEquals(found.status, worldNavigationRequestStatus.OK) {
            why = 2;
            return false;
        }
        // (the route is asked from walkable ground under the enemy, not from the enemy's own position: a start
        // that is a hand's breadth off the walkable ground gets no route at all)
        let from: Vector4 = npc.GetWorldPosition();
        let stand: NavigationFindPointResult = nav.FindPointInSphereForCharacter(from, 1.5, npc);
        if Equals(stand.status, worldNavigationRequestStatus.OK) {
            from = stand.point;
        }
        let straight: Float = Vector4.Distance(from, found.point);
        if straight < 3.0 {
            why = 3;
            return false;
        }
        if LFKillZone.Blocks(sys, found.point, vPos, now) {
            why = 4;
            return false;
        }
        let path: ref<NavigationPath> = nav.CalculatePathForCharacter(from, found.point, 1.5, npc);
        // A route that goes straight there is ONE point (the far end; the start is not in the list) - which this
        // check took for "no route" until 2026-12-01 16:24, so only routes with a corner in them were ever used:
        // one enemy sent around in four sessions. (The game's own check asks for more than zero points, and Much
        // Better AI adds the stretch from the start to the first point when it measures a route.)
        if !IsDefined(path) || ArraySize(path.path) < 1 {
            why = 5;
            return false;
        }
        let last: Vector4 = path.path[ArraySize(path.path) - 1];
        if Vector4.Distance(last, found.point) > 2.5 {
            why = 5;   // the route stops short of the spot: it cannot be reached
            return false;
        }
        let walk: Float = path.CalculateLength() + Vector4.Distance(from, path.path[0]);
        if walk > sys.flankMaxPath || walk > straight * 2.5 + 4.0 {
            why = 6;
            return false;
        }
        spot = found.point;
        route = walk;
        return true;
    }

    // Called by the breach for every second enemy it releases. True = sent around (the marker comes later).
    public static func Send(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4, lead: Vector4, side: Float, now: Float) -> Bool {
        if !sys.flankOn || !IsDefined(npc) || !npc.IsAttached() {
            return false;
        }
        if ArraySize(sys.flankNpc) >= 6 {
            sys.CountFlankWhy(8);
            return false;
        }
        let spot: Vector4;
        let why: Int32 = 0;
        let route: Float = 0.0;
        if !LFFlank.Spot(sys, npc, vPos, lead, side, now, spot, why, route) && !LFFlank.Spot(sys, npc, vPos, lead, -side, now, spot, why, route) {
            sys.CountFlankWhy(why);   // (the reason the second side gave)
            return false;
        }
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) {
            sys.CountFlankWhy(7);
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
            sys.CountFlankWhy(7);
            return false;
        }
        ArrayPush(sys.flankNpc, npc);
        ArrayPush(sys.flankCmd, cmd);
        // Time for the way it actually is: 5 m a second and 2 s to get going, at least flankSeconds, at most 15 s.
        // (A flat 7 s until 2026-12-01 20:06: on the street 4 of 6 sent around ran out of time on the way.)
        ArrayPush(sys.flankUntil, now + MaxF(sys.flankSeconds, MinF(route / 5.0 + 2.0, 15.0)));
        return true;
    }

    // Once a second: whoever has arrived (or run out of time) gets the breach marker and goes in.
    public static func Tick(sys: ref<LFBreach>, now: Float) -> Void {
        let i: Int32 = ArraySize(sys.flankNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.flankNpc[i];
            let done: Bool = true;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                let state: AICommandState = AICommandState.Failure;
                if IsDefined(controller) {
                    state = controller.GetCommandState(sys.flankCmd[i]);
                }
                let moving: Bool = Equals(state, AICommandState.Enqueued) || Equals(state, AICommandState.Executing);
                if moving && now < sys.flankUntil[i] {
                    done = false;
                } else {
                    sys.CountFlank(Equals(state, AICommandState.Success));
                    if Equals(state, AICommandState.Enqueued) {
                        controller.CancelCommand(sys.flankCmd[i]);
                    } else if Equals(state, AICommandState.Executing) {
                        controller.StopExecutingCommand(sys.flankCmd[i], true);
                    }
                    if !ScriptedPuppet.IsDefeated(npc) && LFWounded.State(sys, npc) == 0 {
                        StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush");
                    }
                }
            }
            if done {
                ArrayErase(sys.flankNpc, i);
                ArrayErase(sys.flankCmd, i);
                ArrayErase(sys.flankUntil, i);
            }
            i -= 1;
        }
    }

    // The fight is over, or the squad falls back: nobody keeps running around.
    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = ArraySize(sys.flankNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.flankNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                if IsDefined(controller) {
                    let state: AICommandState = controller.GetCommandState(sys.flankCmd[i]);
                    if Equals(state, AICommandState.Enqueued) {
                        controller.CancelCommand(sys.flankCmd[i]);
                    } else if Equals(state, AICommandState.Executing) {
                        controller.StopExecutingCommand(sys.flankCmd[i], false);
                    }
                }
            }
            i -= 1;
        }
        ArrayClear(sys.flankNpc);
        ArrayClear(sys.flankCmd);
        ArrayClear(sys.flankUntil);
    }

    public static func Busy(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        for busy in sys.flankNpc {
            if busy == npc {
                return true;
            }
        }
        return false;
    }
}
