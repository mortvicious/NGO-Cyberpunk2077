// Enemy techniques: four ways to peek, on top of hit and run (2026-12-02). Part of "Local Fixes - Game 2.5 compatibility".
//
// The player asked for the rest of the technique list: "dash across V's aim line between two covers; two enemies
// peeking from both sides at once; a feint (show, duck, come out elsewhere); flash then peek". All four ride on hit and
// run (Strike.reds) - the same strike, its steps decided when it starts:
//   - Feint (feintChance): out to the first spot, shown for feintShow seconds without firing, back behind the wall,
//     a short pause, then out at a DIFFERENT spot (2.5 m or more from the first, if there is one) and the real shot.
//   - Cross to another cover (crossChance): after the shot it does not go back where it came from, but on across
//     her line to a different spot that a wall hides from her - 3 m or more from the old one - so the next peek
//     comes from a new angle (never the same angle twice).
//   - Two at once (pairChance): when a strike starts, a second hidden squadmate 8-25 m from V peeks at the same
//     moment from a spot at least pairAngle degrees apart as seen from V - she cannot face both. The partner may be
//     an ordinary enemy (no implant: it sprints, a little slower, and gets the snappier peek).
//   - Flash first (peekFlashChance, rest peekFlashRest): a squadmate 11-28 m from V that would throw a flash (or a
//     grenade - not smoke) is ordered to throw it at her; the strikers wait behind their wall and go peekFlashLead
//     seconds after it is in the air (or after 4 s without it). Never while the breach grenade is ordered.
// Log: the gait line - "peeks: feints N (at a new spot N), crossed to another cover N (none found N), pairs N, flash
// first: ordered N, thrown N, late N, not thrown N".
// Switches and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Techniques.

public abstract class LFPeek {
    public static func Hooked() -> Bool {
        return true;
    }

    // flag bits of a strike: 1 feint planned, 2 feint done, 4 cross planned, 8 a partner, 16 waits for a flash
    public static func Has(flags: Int32, bit: Int32) -> Bool {
        return (flags / bit) % 2 == 1;
    }

    // holds a gun (not a blade, not empty-handed)
    public static func Ranged(npc: ref<NPCPuppet>) -> Bool {
        let weapon: ref<WeaponObject> = GameObject.GetActiveWeapon(npc);
        return IsDefined(weapon) && !WeaponObject.IsMelee(weapon.GetItemID());
    }

    // on any technique or order of ours
    public static func Taken(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFStrike.Busy(sys, npc) || LFBlind.Busy(sys, npc) || LFFlank.Busy(sys, npc) || LFDiscipline.Busy(sys, npc) || LFWeave.Busy(sys, npc)
            || npc == sys.grenadeThrower || npc == sys.grenadeLate || LFPeek.Holds(sys, npc);
    }

    // the flash thrower while its order is out (left alone by the breach and the other techniques)
    public static func Holds(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return IsDefined(sys.peekFlashCmd) && !sys.peekFlashDone && sys.peekFlashThrower == npc;
    }

    // ---- cross to another cover ----

    // from where it stands (the peek spot), on across her line: a spot a wall hides from V, 3 m or more from the old one
    public static func Cover(npc: ref<NPCPuppet>, old: Vector4, vPos: Vector4, out spot: Vector4) -> Bool {
        let game: GameInstance = npc.GetGame();
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        if !IsDefined(nav) {
            return false;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let ux: Float = from.X - old.X;
        let uy: Float = from.Y - old.Y;
        let len: Float = SqrtF(ux * ux + uy * uy);
        if len < 0.5 {
            // (did not get far: across her line, either way)
            ux = -(vPos.Y - from.Y);
            uy = vPos.X - from.X;
            len = SqrtF(ux * ux + uy * uy);
            if len < 0.5 {
                return false;
            }
        }
        ux = ux / len;
        uy = uy / len;
        let angles: array<Float> = [ 0.0, 35.0, -35.0, 70.0, -70.0 ];
        let radii: array<Float> = [ 2.5, 4.0, 6.0 ];
        for r in radii {
            for a in angles {
                let rad: Float = Deg2Rad(a);
                let want: Vector4 = new Vector4(from.X + (ux * CosF(rad) - uy * SinF(rad)) * r, from.Y + (ux * SinF(rad) + uy * CosF(rad)) * r, from.Z, 1.0);
                let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.2, npc);
                if Equals(found.status, worldNavigationRequestStatus.OK) {
                    let p: Vector4 = found.point;
                    if AbsF(p.Z - from.Z) < 1.2 && Vector4.Distance(p, old) >= 3.0 && Vector4.Distance(p, vPos) >= 5.0 && LFStrike.Blocked(game, p, vPos) {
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

    // ---- two at once ----

    // a second hidden squadmate that can peek from another side at the same moment
    public static func Partner(sys: ref<LFBreach>, player: ref<PlayerPuppet>, first: ref<NPCPuppet>, firstSpot: Vector4, wait: Bool, now: Float) -> Void {
        if !sys.pairOn || RandF() >= sys.pairChance || LFOrders.Full(sys) {
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let ax: Float = firstSpot.X - vPos.X;
        let ay: Float = firstSpot.Y - vPos.Y;
        let alen: Float = SqrtF(ax * ax + ay * ay);
        if alen < 1.0 {
            return;
        }
        let limit: Float = CosF(Deg2Rad(sys.pairAngle));
        let tries: Int32 = 0;
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if tries < 3 && IsDefined(npc) && npc != first && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && now >= npc.m_lfStrikeNext
                && !LFPeek.Taken(sys, npc) && !LFJiggle.Busy(sys, npc) && LFWounded.State(sys, npc) == 0 && LFPeek.Ranged(npc) && !LFBossRule.OwnFight(npc) && !LFForeign.OwnFight(sys, npc) {
                let home: Vector4 = npc.GetWorldPosition();
                let d: Float = Vector4.Distance(home, vPos);
                if d >= 8.0 && d <= 25.0 && LFStrike.Blocked(game, home, vPos) {
                    tries += 1;
                    let spot: Vector4;
                    if LFStrike.Peek(sys, npc, vPos, false, home, spot) {
                        let bx: Float = spot.X - vPos.X;
                        let by: Float = spot.Y - vPos.Y;
                        let blen: Float = SqrtF(bx * bx + by * by);
                        if blen >= 1.0 && (ax * bx + ay * by) / (alen * blen) <= limit {
                            let kind: Int32 = LFStrike.Kind(sys, npc);
                            if kind == 0 {
                                kind = 3;   // an ordinary enemy: no implant
                            }
                            let flags: Int32 = 8;
                            if sys.crossOn && RandF() < sys.crossChance {
                                flags += 4;
                            }
                            if LFStrike.Begin(sys, npc, kind, home, spot, flags, wait, now) {
                                npc.m_lfStrikeNext = now + sys.strikeRest;
                                sys.lfPeekPairs += 1;
                                return;
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- flash first ----

    // Maybe order a flash (or a grenade) at V before the strike. True = ordered: the strikers wait for it.
    public static func FlashFirst(sys: ref<LFBreach>, player: ref<PlayerPuppet>, striker: ref<NPCPuppet>, now: Float) -> Bool {
        if !sys.peekFlashOn || now < sys.lfPeekFlashNext || LFGrenade.Pending(sys) || (IsDefined(sys.peekFlashCmd) && !sys.peekFlashDone) {
            return false;
        }
        if RandF() >= sys.peekFlashChance {
            return false;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let best: ref<NPCPuppet>;
        let bestScore: Float = 0.0;
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc != striker && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && !LFPeek.Taken(sys, npc)
                && LFWounded.State(sys, npc) == 0 && LFGrenade.Kind(npc) != 2 {
                let score: Float = LFGrenade.Score(sys, npc, Vector4.Distance(npc.GetWorldPosition(), vPos));
                if score > bestScore {
                    bestScore = score;
                    best = npc;
                }
            }
        }
        if !IsDefined(best) {
            return false;
        }
        let controller: ref<AIHumanComponent> = best.GetAIControllerComponent();
        if !IsDefined(controller) {
            return false;
        }
        let nobody: array<CName>;
        let cmd: ref<AIThrowGrenadeForcedCommand> = new AIThrowGrenadeForcedCommand();
        cmd.targetOverridePuppetRef = CreateEntityReference("#player", nobody);
        cmd.duration = 4.5;   // (never 0; just past the 4 s wait - 2026-12-02 21:05, was 8)
        cmd.once = true;
        cmd.immediately = true;
        if !controller.SendCommand(cmd) {
            return false;
        }
        sys.peekFlashCmd = cmd;
        sys.peekFlashThrower = best;
        sys.peekFlashSince = now;
        sys.peekFlashAt = 0.0;
        sys.peekFlashDone = false;
        sys.lfPeekFlashNext = now + sys.peekFlashRest;
        sys.lfPeekFlashOrdered += 1;
        sys.Event("peek: " + LFGrenade.Word(LFGrenade.Kind(best)) + " ordered first, the hit and run waits for it (the thrower stands "
            + IntToString(RoundF(Vector4.Distance(best.GetWorldPosition(), vPos))) + " m away)");
        return true;
    }

    // the grenade event reached a thrower (Grenade.reds' wrap)
    public static func Thrown(npc: ref<NPCPuppet>) -> Void {
        let sys: ref<LFBreach> = LFBreach.Get(npc.GetGame());
        if !IsDefined(sys) || !IsDefined(sys.peekFlashCmd) || sys.peekFlashThrower != npc || sys.peekFlashAt > 0.0 {
            return;
        }
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame()));
        sys.peekFlashAt = now;
        if sys.peekFlashDone {
            sys.lfPeekFlashLate += 1;
        } else {
            sys.lfPeekFlashThrown += 1;
        }
    }

    // The strikers' fast tick while they wait. True = go now.
    public static func FlashGo(sys: ref<LFBreach>, now: Float) -> Bool {
        if !IsDefined(sys.peekFlashCmd) || sys.peekFlashDone {
            return true;
        }
        if sys.peekFlashAt > 0.0 {
            if now - sys.peekFlashAt >= sys.peekFlashLead {
                sys.peekFlashDone = true;
                return true;
            }
            return false;
        }
        let thrower: ref<NPCPuppet> = sys.peekFlashThrower;
        let lost: Bool = !IsDefined(thrower) || !thrower.IsAttached() || thrower.IsDead() || ScriptedPuppet.IsDefeated(thrower);
        if !lost {
            let controller: ref<AIHumanComponent> = thrower.GetAIControllerComponent();
            let state: AICommandState = AICommandState.Failure;
            if IsDefined(controller) {
                state = controller.GetCommandState(sys.peekFlashCmd);
            }
            if Equals(state, AICommandState.Success) {
                LFPeek.Thrown(thrower);
                return false;
            }
            lost = Equals(state, AICommandState.Cancelled) || Equals(state, AICommandState.Interrupted) || Equals(state, AICommandState.Failure);
        }
        if lost || now - sys.peekFlashSince >= 4.0 {
            // they go without it; the order is taken back so the thrower fights again at once
            if !lost {
                let ctl: ref<AIHumanComponent> = thrower.GetAIControllerComponent();
                if IsDefined(ctl) {
                    let st: AICommandState = ctl.GetCommandState(sys.peekFlashCmd);
                    if Equals(st, AICommandState.Enqueued) {
                        ctl.CancelCommand(sys.peekFlashCmd);
                    } else if Equals(st, AICommandState.Executing) {
                        ctl.StopExecutingCommand(sys.peekFlashCmd, false);
                    }
                }
                LFGrenade.Refused(thrower, now);   // (2026-12-03) not picked again at once
            }
            sys.lfPeekFlashMissed += 1;
            sys.peekFlashDone = true;
            return true;
        }
        return false;
    }

    // (2026-12-02 21:50, cross-check) once a second: only a waiting striker used to end the order - if every striker
    // left first, the thrower stayed held (out of breaches, rushes, grenades) for the rest of the fight
    public static func Expire(sys: ref<LFBreach>, now: Float) -> Void {
        if !IsDefined(sys.peekFlashCmd) || sys.peekFlashDone || now - sys.peekFlashSince <= 5.0 {
            return;
        }
        let thrower: ref<NPCPuppet> = sys.peekFlashThrower;
        if IsDefined(thrower) && thrower.IsAttached() && sys.peekFlashAt <= 0.0 {
            let ctl: ref<AIHumanComponent> = thrower.GetAIControllerComponent();
            if IsDefined(ctl) {
                let st: AICommandState = ctl.GetCommandState(sys.peekFlashCmd);
                if Equals(st, AICommandState.Enqueued) {
                    ctl.CancelCommand(sys.peekFlashCmd);
                } else if Equals(st, AICommandState.Executing) {
                    ctl.StopExecutingCommand(sys.peekFlashCmd, false);
                }
            }
            LFGrenade.Refused(thrower, now);
            sys.lfPeekFlashMissed += 1;
        }
        sys.peekFlashDone = true;
    }

    public static func Recall(sys: ref<LFBreach>) -> Void {
        sys.peekFlashCmd = null;
        sys.peekFlashThrower = null;
        sys.peekFlashAt = 0.0;
        sys.peekFlashDone = false;
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        return ", peeks: feints " + IntToString(sys.lfPeekFeints) + " (at a new spot " + IntToString(sys.lfPeekFeintNew) + "), crossed to another cover "
            + IntToString(sys.lfPeekCrossed) + " (none found " + IntToString(sys.lfPeekCrossNone) + "), pairs " + IntToString(sys.lfPeekPairs)
            + ", flash first: ordered " + IntToString(sys.lfPeekFlashOrdered) + ", thrown " + IntToString(sys.lfPeekFlashThrown) + ", late "
            + IntToString(sys.lfPeekFlashLate) + ", not thrown " + IntToString(sys.lfPeekFlashMissed);
    }
}

// ---- the shot check (2026-12-02, the player: "add shot check") ----
// V's trigger, from the player's own shooting state - alongside the magazine count of Discipline.reds, so the status
// line can show which of the two saw her shots, and "no open ground under fire" gets both.
@wrapMethod(ShootEvents)
protected final func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
    wrappedMethod(stateContext, scriptInterface);
    let player: ref<PlayerPuppet> = scriptInterface.executionOwner as PlayerPuppet;
    if IsDefined(player) && player.IsAttached() {
        let sys: ref<LFBreach> = LFBreach.Get(player.GetGame());
        if IsDefined(sys) {
            let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(player.GetGame()));
            sys.lfVTriggerShots += 1;
            sys.lfVTriggerAt = now;
            sys.lfVShotAt = now;
        }
    }
}
