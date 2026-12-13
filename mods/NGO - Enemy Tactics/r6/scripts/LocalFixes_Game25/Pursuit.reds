// Pursuit.reds - Phase 4 item 10, first part (2026-12-06 02:22). The player: "mostly I move long distances between covers
// to hide myself, reposition" - and (02:22) "pursuit before 5 + 7". Design: `Analysis - fast moving V (2026-12-06).md`.
//
// P0 (log only) V's track: her position every 0.1 s on the duel's tick (30 samples, 3 s). A RELOCATION starts when her
//    speed on the ground stays above pursuitStartSpeed (3 m/s) for 0.3 s and ends when it stays under 1 m/s for 0.5 s.
//    One `relocation:` event per move of at least pursuitMinLog (6 m): distance, time, peak / mean speed, sprint / burst /
//    her Sandevistan / cloaked, enemy rounds and hits on her on the way, how many fighters saw her (sampled once a
//    second), the error of a landing guess made 1 s before she stopped (a raycast along her heading - the cover she runs
//    to), and the seconds to the first enemy round after she stopped (written then, or after 6 s). Times are game time:
//    while her Sandevistan runs the speeds may read high (a flag says so).
//    Also once a second: charge leaps (the game's `ChargeAttack` cooldown starting on an enemy - in a brawler rush or
//    not; our rush's move order may hold them back), how far unseen enemies' idea of her position is off (3 a 5 s:
//    does Enhanced Detection Memory follow her?), and a HEIGHT probe (plan item 11): V more than 2 m above the nearest
//    fighter for 1 s - navmesh under her? a path to her from it? (every 5 s at most).
// P1 a duel is not dropped as "too far" while she relocates: a duellist that saw her or fired at her in the last 2 s
//    stays in its duel up to pursuitKeepTime (8 s) and pursuitKeepFar (70 m) - her Sandevistan dash ended four duels
//    at one second (01:57:37). The pursuit legs (10b) will hang off this.
// P2 fire at the mover: while she relocates, a gun-holding duellist with a line on her (no wall, or a round at her in
//    the last second) keeps its gun on her - no commit rush, run behind her or strafe leg (our move orders stop its
//    fire); a dodge when she aims at it and the snap dodge on her shot stay. The first one with a line on her in each
//    relocation gets the snap (its first round sooner): elites always, regulars pursuitSnapChance, rookies never;
//    1 s rest for the squad.
// 10b (2026-12-06 02:55, the player: "Build 10b"), led by her VELOCITY - the first play showed a landing guess off by 8 m:
// P8 the tail: a Sandevistan / Kerenzikov owner (other elites by chance) in a duel that she gets away from runs legs at
//    her lead point (Smasher's homing, with a burst of its own time), each followed by a window to fire - our move
//    order stops its fire. At most pursuitTailMax at once. One `tail:` line per pursuit.
// P5 the cut-off: an enemy that does not see her and is on no order runs to a spot in its weapon's range of where she
//    will be in pursuitCutLead s, on its side of it; it stops when it gets a line on her, fires sooner and duels.
//    pursuitCutMax per relocation. One `cut-off:` line each. Both need the duel's 0.1 s tick (duel or rush on).
// P9 the blink (03:10, the player): when she FLEES (keeps running, changes level, pulls away) a Sandevistan / Kerenzikov
//    owner left behind is teleported with the Sandevistan effect beside where she is or where her crosshair points -
//    it looks like it dashed there ahead of her. (03:20) Each chaser runs a CHAIN of blinks back to back - every time she
//    gets away again, after a short gap - 3-4 for a Kerenzikov regular, 5-10 for a Sandevistan regular or a Kerenzikov
//    officer / elite, 20-40 for a Sandevistan officer / elite; 3 chasers at once; 6 s rest after a chain. Each chase
//    gives up at a random time - then no blinks, tails or cut-offs until she stops fleeing 6 s.
// Not built (and why): call-outs through InjectThreat - the game's call returns at once for an enemy that already
// tracks V (`IsThreatInThreatList`), i.e. every fighter; and the squad already shares a seen position.

public abstract class LFPursuit {
    public static func Running(sys: ref<LFBreach>) -> Bool {
        return sys.pvMoving;
    }

    // ---------------------------------------------------------------- P0: the 0.1 s track (LFBreach.DuelTick)
    public static func Track(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        let game: GameInstance = player.GetGame();
        let pos: Vector4 = player.GetWorldPosition();
        if ArraySize(sys.pvPos) < 30 {
            ArrayResize(sys.pvPos, 30);
            ArrayResize(sys.pvT, 30);
        }
        sys.pvHead = (sys.pvHead + 1) % 30;
        sys.pvPos[sys.pvHead] = pos;
        sys.pvT[sys.pvHead] = now;
        let back: Int32 = (sys.pvHead + 27) % 30;   // ~0.3 s ago
        let t0: Float = sys.pvT[back];
        let speed: Float = 0.0;
        let dir: Vector4;
        if t0 > 0.0 && now - t0 > 0.05 && now - t0 < 1.0 {
            let p0: Vector4 = sys.pvPos[back];
            let dx: Float = pos.X - p0.X;
            let dy: Float = pos.Y - p0.Y;
            let flat: Float = SqrtF(dx * dx + dy * dy);
            speed = flat / (now - t0);
            if flat > 0.01 {
                dir = new Vector4(dx / flat, dy / flat, 0.0, 0.0);
            }
        }
        sys.pvSpeed = speed;   // (10b) her velocity for the tail and the cut-off
        sys.pvVel = new Vector4(dir.X * speed, dir.Y * speed, 0.0, 0.0);
        if sys.pvPend && now - sys.pvPendAt > 6.0 {
            LFPursuit.Flush(sys, -1.0);
        }
        if !sys.pvMoving {
            if speed > sys.pursuitStartSpeed {
                if sys.pvFastSince <= 0.0 {
                    sys.pvFastSince = now;
                }
                if now - sys.pvFastSince >= 0.3 {
                    LFPursuit.Begin(sys, sys.pvPos[back], t0, pos, speed);
                }
            } else {
                sys.pvFastSince = 0.0;
            }
            return;
        }
        let sx: Float = pos.X - sys.pvLast.X;
        let sy: Float = pos.Y - sys.pvLast.Y;
        sys.pvPath += SqrtF(sx * sx + sy * sy);
        sys.pvLast = pos;
        sys.pvPeak = MaxF(sys.pvPeak, speed);
        sys.pvFlags = sys.pvFlags | LFPursuit.State(player, game);
        if now >= sys.pvGuessNext && speed > 1.5 {
            LFPursuit.Guess(sys, game, pos, dir, speed, now);
            sys.pvGuessNext = now + 0.3;
        }
        if speed < 1.0 {
            if sys.pvSlowSince <= 0.0 {
                sys.pvSlowSince = now;
            }
            if now - sys.pvSlowSince >= 0.5 {
                LFPursuit.End(sys, pos, sys.pvSlowSince, now);
            }
        } else {
            sys.pvSlowSince = 0.0;
            if now - sys.pvStartT > 20.0 {
                LFPursuit.End(sys, pos, now, now);   // a long run is logged in pieces
            }
        }
    }

    private static func Begin(sys: ref<LFBreach>, from: Vector4, t0: Float, pos: Vector4, speed: Float) -> Void {
        if sys.pvPend {
            LFPursuit.Flush(sys, -2.0);   // she moved again before any round came
        }
        sys.pvMoving = true;
        sys.pvStart = from;
        sys.pvStartT = t0;
        sys.pvLast = pos;
        let dx: Float = pos.X - from.X;
        let dy: Float = pos.Y - from.Y;
        sys.pvPath = SqrtF(dx * dx + dy * dy);
        sys.pvPeak = speed;
        sys.pvFlags = 0;
        sys.pvRounds = 0;
        sys.pvOnTarget = 0;
        sys.pvHits = 0;
        sys.pvSeenMax = -1;
        sys.pvFighters = 0;
        sys.pvSlowSince = 0.0;
        sys.pvGuessNext = 0.0;
        ArrayClear(sys.pvGuess);
        ArrayClear(sys.pvGuessT);
    }

    // 1 sprint, 2 burst (Chrome Stride / Running Man), 4 her Sandevistan, 8 cloaked
    private static func State(player: ref<PlayerPuppet>, game: GameInstance) -> Int32 {
        let f: Int32 = 0;
        let bb: ref<IBlackboard> = player.GetPlayerStateMachineBlackboard();
        if IsDefined(bb) && bb.GetInt(GetAllBlackboardDefs().PlayerStateMachine.Locomotion) == EnumInt(gamePSMLocomotionStates.Sprint) {
            f = f | 1;
            if StatusEffectSystem.ObjectHasStatusEffectWithTag(player, n"DoubleSprint") {
                f = f | 2;
            }
        }
        if GameInstance.GetTimeSystem(game).IsTimeDilationActive(n"sandevistan") {
            f = f | 4;
        }
        if LFPlaystyle.Cloaked(player) {
            f = f | 8;
        }
        return f;
    }

    // the landing guess: the first wall along her heading within 2.5 s of her speed (the cover she runs to), else 1.5 s on
    private static func Guess(sys: ref<LFBreach>, game: GameInstance, pos: Vector4, dir: Vector4, speed: Float, now: Float) -> Void {
        if AbsF(dir.X) + AbsF(dir.Y) < 0.5 {
            return;
        }
        let reach: Float = MinF(speed * 2.5, 25.0);
        let from: Vector4 = new Vector4(pos.X, pos.Y, pos.Z + 0.9, 1.0);
        let to: Vector4 = new Vector4(pos.X + dir.X * reach, pos.Y + dir.Y * reach, pos.Z + 0.9, 1.0);
        let tr: TraceResult;
        let land: Vector4;
        if GameInstance.GetSpatialQueriesSystem(game).SyncRaycastByCollisionGroup(from, to, n"Static", tr, true, false) {
            land = new Vector4(tr.position.X - dir.X * 0.8, tr.position.Y - dir.Y * 0.8, pos.Z, 1.0);
        } else {
            let r: Float = MinF(speed * 1.5, 25.0);
            land = new Vector4(pos.X + dir.X * r, pos.Y + dir.Y * r, pos.Z, 1.0);
        }
        ArrayPush(sys.pvGuess, land);
        ArrayPush(sys.pvGuessT, now);
        if ArraySize(sys.pvGuess) > 40 {
            ArrayErase(sys.pvGuess, 0);
            ArrayErase(sys.pvGuessT, 0);
        }
    }

    private static func End(sys: ref<LFBreach>, stop: Vector4, stopT: Float, now: Float) -> Void {
        sys.pvMoving = false;
        sys.pvFastSince = 0.0;
        sys.pvSlowSince = 0.0;
        sys.pvEndAt = now;
        let dx: Float = stop.X - sys.pvStart.X;
        let dy: Float = stop.Y - sys.pvStart.Y;
        let dist: Float = SqrtF(dx * dx + dy * dy);
        let secs: Float = MaxF(0.1, stopT - sys.pvStartT);
        // (12-07, 10c P7) a long run: the breach waits less at where she landed
        if sys.pursuitArrive && dist >= sys.pursuitArriveMin {
            sys.pvArriveAt = now;
            sys.pvArrivePos = stop;
            sys.pvArriveFrom = sys.pvStartT;
            sys.lfPvArrivals += 1;
        }
        if !sys.pursuitLog || dist < sys.pursuitMinLog {
            return;
        }
        sys.lfPvCount += 1;
        sys.lfPvDist += dist;
        sys.lfPvSecs += secs;
        sys.lfPvRounds += sys.pvRounds;
        sys.lfPvOnTarget += sys.pvOnTarget;
        sys.lfPvHits += sys.pvHits;
        let text: String = "relocation: " + FloatToStringPrec(dist, 1) + " m in " + FloatToStringPrec(secs, 1) + " s (path "
            + FloatToStringPrec(sys.pvPath, 1) + " m, up / down " + FloatToStringPrec(stop.Z - sys.pvStart.Z, 1) + " m), peak "
            + FloatToStringPrec(sys.pvPeak, 1) + " m/s, mean " + FloatToStringPrec(sys.pvPath / secs, 1) + " m/s";
        if (sys.pvFlags & 1) != 0 {
            text += ", sprint";
        }
        if (sys.pvFlags & 2) != 0 {
            text += ", burst";
        }
        if (sys.pvFlags & 4) != 0 {
            text += ", her Sandevistan (game time)";
        }
        if (sys.pvFlags & 8) != 0 {
            text += ", cloaked";
        }
        text += "; enemy rounds at her on the way " + IntToString(sys.pvRounds) + " (on target " + IntToString(sys.pvOnTarget)
            + "), hits " + IntToString(sys.pvHits);
        if sys.pvSeenMax >= 0 {
            text += "; seen by " + IntToString(sys.pvSeenMax) + " of " + IntToString(sys.pvFighters) + " fighters";
        }
        // the guess made about 1 s before she stopped
        let best: Int32 = -1;
        let k: Int32 = 0;
        while k < ArraySize(sys.pvGuessT) {
            if best < 0 || AbsF(sys.pvGuessT[k] - (stopT - 1.0)) < AbsF(sys.pvGuessT[best] - (stopT - 1.0)) {
                best = k;
            }
            k += 1;
        }
        if best >= 0 {
            let gx: Float = sys.pvGuess[best].X - stop.X;
            let gy: Float = sys.pvGuess[best].Y - stop.Y;
            let err: Float = SqrtF(gx * gx + gy * gy);
            sys.lfPvGuessN += 1;
            sys.lfPvGuessSum += err;
            text += "; landing guess " + FloatToStringPrec(stopT - sys.pvGuessT[best], 1) + " s before she stopped: off by " + FloatToStringPrec(err, 1) + " m";
        }
        sys.pvPend = true;
        sys.pvPendText = text;
        sys.pvPendAt = stopT;
    }

    // the pending relocation line: -1 no round within 6 s, -2 she moved again first, else seconds to the first round
    private static func Flush(sys: ref<LFBreach>, reacq: Float) -> Void {
        if !sys.pvPend {
            return;
        }
        sys.pvPend = false;
        let text: String = sys.pvPendText;
        if reacq >= 0.0 {
            sys.lfPvReacq += 1;
            sys.lfPvReacqSum += reacq;
            text += "; first round at her " + FloatToStringPrec(reacq, 1) + " s after she stopped";
        } else if reacq > -1.5 {
            sys.lfPvLost += 1;
            text += "; no round at her within 6 s after she stopped";
        } else {
            text += "; she moved again before any round";
        }
        sys.Event(text);
    }

    // a round at V (Score.reds)
    public static func Round(sys: ref<LFBreach>, npc: ref<NPCPuppet>, onTarget: Bool, now: Float) -> Void {
        if IsDefined(npc) {
            if npc.m_lfTailActive {
                npc.m_lfTailRounds += 1;
                sys.lfPvTailRounds += 1;
                if onTarget {
                    npc.m_lfTailOn += 1;
                    sys.lfPvTailOn += 1;
                }
            }
            if npc.m_lfBlinkAt > 0.0 && !npc.m_lfBlinkCounted && now - npc.m_lfBlinkAt <= 3.0 {
                npc.m_lfBlinkCounted = true;   // (P9) its first round after a blink
                sys.lfPvBlinkFired += 1;
                sys.lfPvBlinkFiredSum += now - npc.m_lfBlinkAt;
                if npc.m_lfChainOn {
                    npc.m_lfChainFired += 1;   // (12-06 16:15) the chase line: blinks followed by a round
                }
            }
            if npc.m_lfCutEnd > 0.0 && !npc.m_lfCutCounted && now - npc.m_lfCutEnd <= 3.0 {
                npc.m_lfCutCounted = true;
                sys.lfPvCutFired += 1;
            }
        }
        if sys.pvMoving {
            sys.pvRounds += 1;
            if onTarget {
                sys.pvOnTarget += 1;
            }
        } else if sys.pvPend {
            LFPursuit.Flush(sys, MaxF(0.0, now - sys.pvPendAt));
        }
    }

    // a hit on V (Score.reds)
    public static func HitV(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Void {
        if IsDefined(npc) && npc.m_lfTailActive {
            npc.m_lfTailHits += 1;
            sys.lfPvTailHits += 1;
        }
        if IsDefined(npc) && npc.m_lfBlinkAt > 0.0 && EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame())) - npc.m_lfBlinkAt <= 5.0 {
            sys.lfPvBlinkHits += 1;
            if npc.m_lfChainOn {
                npc.m_lfChainHits += 1;
            }
        }
        if sys.pvMoving {
            sys.pvHits += 1;
        }
    }

    // ---------------------------------------------------------------- P0: once a second (LFBreach.Evaluate)
    public static func Try(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if !sys.pursuitLog && !sys.pursuitCut && !sys.pursuitBlink && !sys.pursuitUp {
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let seen: Int32 = 0;
        let fighters: Int32 = 0;
        let nearest: ref<NPCPuppet>;
        let nearestD: Float = 10000.0;
        let nearestUp: Float = 0.0;   // (02:45) V's height over the nearest, taken when it is picked
        let gapCheck: Bool = now >= sys.pvGapNext;
        let gapTaken: Int32 = 0;
        let cand: array<wref<NPCPuppet>>;   // (P9) who may blink
        let candD: array<Float>;
        sys.pvBlinkRecent = 0;
        if !sys.pursuitBlink {
            sys.pvGaveUp = false;   // (12-06 16:15, review) the give-up belongs to the blink's chase only
            sys.pvChaseAt = 0.0;
        }
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                fighters += 1;
                let senses: ref<SenseComponent> = npc.GetSensesComponent();
                let sees: Bool = IsDefined(senses) && senses.IsAgentVisible(player);
                if sees {
                    seen += 1;
                }
                // a charge leap starts the game's ChargeAttack cooldown (6 s)
                let cd: Bool = GameObject.IsCooldownActive(npc, n"ChargeAttack");
                if cd && !npc.m_lfChargeCd {
                    sys.lfPvCharge += 1;
                    if LFRush.In(sys, npc) {
                        sys.lfPvChargeRush += 1;
                    }
                }
                npc.m_lfChargeCd = cd;
                let np: Vector4 = npc.GetWorldPosition();
                let d: Float = Vector4.Distance(np, vPos);
                if d < nearestD {
                    nearestD = d;
                    nearest = npc;
                    nearestUp = vPos.Z - np.Z;
                }
                if sys.pursuitBlink {
                    LFPursuit.BlinkWatch(sys, npc, np, now);
                    if sys.pvMoving && LFPursuit.BlinkCan(sys, npc, np, vPos, d, now) {
                        ArrayPush(cand, npc);
                        ArrayPush(candD, d);
                    }
                }
                if gapCheck && !sees && gapTaken < 3 {
                    let loc: TrackedLocation;
                    if TargetTrackingExtension.GetTrackedLocation(npc, player, loc) {
                        // An empty track comes back far off (inf): count only real distances
                        let gap: Float = Vector4.Distance(loc.location.position, vPos);
                        if gap >= 0.0 && gap < 1000.0 {
                            sys.lfPvGapN += 1;
                            sys.lfPvGapSum += gap;
                            gapTaken += 1;
                        }
                    }
                }
            }
        }
        if seen > 0 {
            sys.pvSeenAt = now;
        }
        if gapCheck {
            sys.pvGapNext = now + 5.0;
        }
        if sys.pvMoving {
            sys.pvSeenMax = Max(sys.pvSeenMax, seen);
            sys.pvFighters = Max(sys.pvFighters, fighters);
        }
        // (plan item 11) V high above them: can they get there? (02:45: the first play logged 13 of 22 probes with V level
        // or below - the gate now uses the height taken in the loop, and the line prints both readings)
        let high: Bool = false;
        if IsDefined(nearest) {
            high = nearestUp > 2.0;
        }
        if high && sys.pursuitLog {
            if sys.pvHighSince <= 0.0 {
                sys.pvHighSince = now;
            } else if now - sys.pvHighSince >= 1.0 && now >= sys.pvHighNext {
                LFPursuit.Height(sys, game, nearest, vPos, nearestD, nearestUp);
                sys.pvHighNext = now + 5.0;
            }
        } else {
            sys.pvHighSince = 0.0;
        }
        // (10b, P5) the cut-off: someone saw her this second, she is 0.6 s into a move and not cloaked
        if sys.pursuitCut && !sys.pvGaveUp && sys.pvMoving && seen > 0 && now - sys.pvStartT >= 0.6 && sys.pvSpeed >= sys.pursuitStartSpeed && !LFPlaystyle.Cloaked(player) {
            LFPursuit.CutOff(sys, player, vPos, now);
        }
        // (12-07, 10c P6) the far ones move up while she runs
        if sys.pursuitUp && !sys.pvGaveUp && sys.pvMoving && now - sys.pvSeenAt <= 1.5 && now - sys.pvStartT >= 0.3 && !LFPlaystyle.Cloaked(player) {
            LFPursuit.MoveUp(sys, player, vPos, now);
        }
        // (P9) the blink when she flees; the chase's random give-up
        if sys.pursuitBlink {
            LFPursuit.Blink(sys, player, vPos, nearestD, nearestUp, cand, candD, now);
        }
    }

    private static func Height(sys: ref<LFBreach>, game: GameInstance, npc: ref<NPCPuppet>, vPos: Vector4, d: Float, up: Float) -> Void {
        if up <= 2.0 {
            return;
        }
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        if !IsDefined(nav) {
            return;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let mesh: Bool = nav.IsPointOnNavmesh(npc, vPos, 0.5);
        let path: ref<NavigationPath> = nav.CalculatePathForCharacter(from, vPos, 0.5, npc);
        let n: Int32 = IsDefined(path) ? ArraySize(path.path) : 0;
        sys.lfPvHigh += 1;
        if mesh {
            sys.lfPvHighMesh += 1;
        }
        let text: String = "height: V " + FloatToStringPrec(up, 1) + " m above the nearest fighter (now " + FloatToStringPrec(vPos.Z - from.Z, 1) + " m; " + FloatToStringPrec(d, 0)
            + " m away); navmesh under her " + (mesh ? "yes" : "no") + "; a path to her from it ";
        if n > 0 {
            sys.lfPvHighPath += 1;
            let len: Float = Vector4.Distance(from, path.path[0]);
            let k: Int32 = 1;
            while k < n {
                len += Vector4.Distance(path.path[k - 1], path.path[k]);
                k += 1;
            }
            text += "yes (" + FloatToStringPrec(len, 0) + " m)";
        } else {
            text += "no";
        }
        sys.Event(text);
    }

    // ---------------------------------------------------------------- P1: keep the duel while she relocates (Duel.reds Fast)
    public static func Keeps(sys: ref<LFBreach>, npc: ref<NPCPuppet>, d: Float, now: Float, seenAt: Float) -> Bool {
        if !sys.pursuitKeep || d > sys.pursuitKeepFar {
            return false;
        }
        if npc.m_lfKeepSince > 0.0 {
            return now - npc.m_lfKeepSince <= sys.pursuitKeepTime;
        }
        if (sys.pvMoving || (sys.pvEndAt > 0.0 && now - sys.pvEndAt <= 2.0)) && now - seenAt <= 2.0 {
            npc.m_lfKeepSince = now;
            sys.lfPvKept += 1;
            return true;
        }
        return false;
    }

    // ---------------------------------------------------------------- P2: fire at the mover (Duel.reds Fast)
    public static func FirstLine(sys: ref<LFBreach>, npc: ref<NPCPuppet>, tier: Int32, now: Float) -> Void {
        if npc.m_lfPvSnapAt >= sys.pvStartT {
            return;   // one roll per relocation
        }
        npc.m_lfPvSnapAt = now;
        if now < sys.pvSnapNext {
            return;
        }
        let chance: Float = tier >= 2 ? 1.0 : (tier == 1 ? sys.pursuitSnapChance : 0.0);
        if RandF() < chance {
            LFStrike.Snap(sys, npc);
            sys.pvSnapNext = now + 1.0;
            sys.lfPvSnaps += 1;
        }
    }

    public static func Held(sys: ref<LFBreach>, npc: ref<NPCPuppet>, now: Float) -> Void {
        if npc.m_lfPvHeldAt < sys.pvStartT {
            npc.m_lfPvHeldAt = now;
            sys.lfPvHeld += 1;
        }
    }

    // ================================================================ 10b (2026-12-06 02:55): P8 tail and P5 cut-off
    // the first play (02:37) said: she moves ~10 m/s and nearly never stops; a landing guess was off 8.4 m; unseen enemies
    // know where she is within 2 m. So both lead her by her VELOCITY (the last 0.3 s of her track), not a guessed cover.

    private static func Has(npc: ref<NPCPuppet>, stat: gamedataStatType) -> Bool {
        return GameInstance.GetStatsSystem(npc.GetGame()).GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), stat) > 0.0;
    }

    // her speed away from a point (m/s, along the line from it to her)
    private static func Away(sys: ref<LFBreach>, from: Vector4, vPos: Vector4, d: Float) -> Float {
        if d < 0.1 {
            return 0.0;
        }
        return (sys.pvVel.X * (vPos.X - from.X) + sys.pvVel.Y * (vPos.Y - from.Y)) / d;
    }

    private static func Who(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> String {
        let tiers: array<String> = [ "rookie", "regular", "elite" ];
        let s: String = LFDuel.Faction(npc) + " " + tiers[Max(0, Min(2, LFDuel.Tier(npc)))];
        if LFPursuit.Has(npc, gamedataStatType.HasSandevistan) {
            s += " + Sandevistan";
        } else if LFPursuit.Has(npc, gamedataStatType.HasKerenzikov) {
            s += " + Kerenzikov";
        }
        let styles: array<String> = [ "melee", "shotgun / SMG", "rifle / pistol", "sniper" ];   // (16:30) its weapon
        return s + ", " + styles[Max(0, Min(3, LFDuel.Style(npc)))];
    }

    // how many duellists are tailing her now
    private static func Tails(sys: ref<LFBreach>) -> Int32 {
        let n: Int32 = 0;
        for t in sys.duelNpc {
            if IsDefined(t) && t.m_lfTailActive {
                n += 1;
            }
        }
        return n;
    }

    // her lead point: where she will be in pursuitTailLead seconds, on the navmesh, not on a roof above it, no kill zone
    private static func Lead(sys: ref<LFBreach>, npc: ref<NPCPuppet>, pos: Vector4, vPos: Vector4, now: Float, out spot: Vector4) -> Bool {
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(npc.GetGame());
        if !IsDefined(nav) {
            return false;
        }
        let want: Vector4 = new Vector4(vPos.X + sys.pvVel.X * sys.pursuitTailLead, vPos.Y + sys.pvVel.Y * sys.pursuitTailLead, vPos.Z, 1.0);
        let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 2.0, npc);
        if !Equals(found.status, worldNavigationRequestStatus.OK) || AbsF(found.point.Z - pos.Z) > 3.0 {
            // (12-06 16:15) the play of 15:28-16:02: "no lead point" 27-110 per load against 2 tails - she runs over
            // roofs and walkways. Fall back to the same point on its own level: it runs along under her.
            want.Z = pos.Z;
            found = nav.FindPointInSphereForCharacter(want, 3.0, npc);
            if !Equals(found.status, worldNavigationRequestStatus.OK) || AbsF(found.point.Z - pos.Z) > 3.0 {
                return false;
            }
        }
        if LFKillZone.Blocks(sys, pos, found.point, now) {
            return false;
        }
        spot = found.point;
        return true;
    }

    // ---------------------------------------------------------------- P8: the tail (Duel.reds Fast, holding branch)
    // A duellist she is getting away from (moving away from it at 2 m/s+, or out of its line while she runs) and that
    // saw her or fired at her in the last 1.5 s runs a LEG at her lead point with a burst of its own time (Sandevistan
    // owners x duelSandySpeed with the effect - x2 while her own Sandevistan runs, the game's rule -, Kerenzikov x1.6,
    // elites the duel's burst), then stops for a WINDOW to fire (our move order stops its fire) with its first round
    // sooner. Legs: Sandevistan owners 4 per relocation of hers, others 2. Who: Sandevistan and Kerenzikov owners always,
    // other elites pursuitTailChance (once per relocation), regulars and rookies never; guns only (not snipers, not melee -
    // their charge leap needs no order of ours). At most pursuitTailMax at once; 6 s rest after a pursuit.
    // true = a leg started.
    public static func Tail(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, player: ref<PlayerPuppet>, pos: Vector4, vPos: Vector4, d: Float, line: Bool, now: Float) -> Bool {
        if npc.m_lfTailRel != sys.pvStartT {
            npc.m_lfTailRel = sys.pvStartT;   // a new relocation of hers: legs and the roll afresh
            npc.m_lfTailLegs = 0;
            npc.m_lfTailOk = 0;
        }
        if sys.pvGaveUp {
            return false;   // (P9) the chase was given up
        }
        let style: Int32 = sys.duelStyle[i];
        if style == 0 || style == 3 || now < npc.m_lfTailTry || (!npc.m_lfTailActive && now < npc.m_lfTailNext) {
            return false;
        }
        if line && d <= LFDuel.BandHigh(style) * 0.8 {
            return false;   // in its range with a line on her: it fires (P2)
        }
        if now - sys.duelSeenAt[i] > 1.5 || LFPlaystyle.Cloaked(player) {
            return false;   // no leg without a sighting (the player: no purposeless orders while she is unseen)
        }
        if LFPursuit.Away(sys, pos, vPos, d) < 2.0 && (line || sys.pvSpeed < sys.pursuitStartSpeed) {
            return false;
        }
        let sandy: Bool = LFPursuit.Has(npc, gamedataStatType.HasSandevistan);
        if npc.m_lfTailLegs >= (sandy ? 4 : 2) {
            return false;
        }
        if npc.m_lfTailOk == 0 {
            let ok: Bool = sandy || LFPursuit.Has(npc, gamedataStatType.HasKerenzikov) || (sys.duelTier[i] >= 2 && RandF() < sys.pursuitTailChance);
            npc.m_lfTailOk = ok ? 1 : 2;
        }
        if npc.m_lfTailOk != 1 {
            return false;
        }
        npc.m_lfTailTry = now + 0.3;   // the checks below cost a little: not every tick
        if LFDuel.HealthShare(npc) < 0.4 || LFCe.Nerve(npc) < 0.35 || LFCe.Busy(npc) {
            return false;
        }
        if !npc.m_lfTailActive && LFPursuit.Tails(sys) >= sys.pursuitTailMax {
            sys.lfPvTailCap += 1;
            return false;
        }
        let near: Float = style == 1 ? 6.0 : 12.0;
        let spot: Vector4;
        if !LFPursuit.Lead(sys, npc, pos, vPos, now, spot) {
            sys.lfPvTailNoSpot += 1;
            return false;
        }
        if Vector4.Distance(pos, spot) <= near + 1.0 {
            return false;   // her lead point is in its range already
        }
        LFDuel.EndLeg(sys, i, npc);
        LFDuel.Stop(npc, sys.duelCmd[i]);
        sys.duelCmd[i] = LFDuel.Move(npc, spot, near);
        if !IsDefined(sys.duelCmd[i]) {
            sys.lfPvTailNoSpot += 1;
            return false;
        }
        LFDuel.CommitBurst(sys, npc, sys.duelTier[i], sys.pursuitTailLeg);
        sys.duelFrom[i] = spot;
        sys.duelStep[i] = 6;
        sys.duelStepUntil[i] = now + sys.pursuitTailLeg;
        npc.m_lfTailRetarget = now + 0.3;
        npc.m_lfTailLegs += 1;
        sys.lfPvTailLegs += 1;
        if !npc.m_lfTailActive {
            npc.m_lfTailActive = true;
            npc.m_lfTailStart = now;
            npc.m_lfTailD0 = d;
            npc.m_lfTailFrom = pos;
            npc.m_lfTailVFrom = vPos;
            npc.m_lfTailRounds = 0;
            npc.m_lfTailOn = 0;
            npc.m_lfTailHits = 0;
            sys.lfPvTails += 1;
        }
        return true;
    }

    // a leg runs (duel step 6): it ends when the order ends, its time is up, it is in its range with a line on her, her aim
    // has settled on it (the dodge decides next), or she cloaks; then the window to fire. Every 0.3 s the lead point is
    // looked at again and the order re-aimed if it moved 2.5 m+.
    public static func TailStep(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, player: ref<PlayerPuppet>, pos: Vector4, vPos: Vector4, d: Float, line: Bool, settled: Bool, now: Float) -> Void {
        let near: Float = sys.duelStyle[i] == 1 ? 6.0 : 12.0;
        if !LFDuel.Running(npc, sys.duelCmd[i]) || now >= sys.duelStepUntil[i] || settled || LFPlaystyle.Cloaked(player) || (line && d <= near + 1.0) {
            LFDuel.Stop(npc, sys.duelCmd[i]);
            sys.duelCmd[i] = null;
            LFDuel.Unburst(npc);
            let win: Float = sys.pursuitTailWindow * (sys.duelTier[i] >= 2 ? 0.75 : 1.0);
            sys.duelStep[i] = 0;
            sys.duelStepUntil[i] = now + win;
            sys.duelRestUntil[i] = MaxF(sys.duelRestUntil[i], now + win);
            if line {
                LFStrike.Snap(sys, npc);
                sys.lfPvTailLine += 1;
            }
            return;
        }
        if now >= npc.m_lfTailRetarget {
            npc.m_lfTailRetarget = now + 0.3;
            let spot: Vector4;
            if LFPursuit.Lead(sys, npc, pos, vPos, now, spot) && Vector4.Distance(spot, sys.duelFrom[i]) > 2.5 {
                LFDuel.Stop(npc, sys.duelCmd[i]);
                sys.duelCmd[i] = LFDuel.Move(npc, spot, near);
                sys.duelFrom[i] = spot;
                sys.lfPvTailRetarget += 1;
            }
        }
    }

    // after a window (duel holding branch): is the pursuit over? 0 she stopped, 1 legs used, 2 she cloaked, 3 lost sight
    public static func TailCheck(sys: ref<LFBreach>, npc: ref<NPCPuppet>, player: ref<PlayerPuppet>, seenAt: Float, now: Float) -> Void {
        let why: Int32 = -1;
        if !sys.pvMoving {
            why = 0;
        } else if npc.m_lfTailLegs >= (LFPursuit.Has(npc, gamedataStatType.HasSandevistan) ? 4 : 2) {
            why = 1;
        } else if LFPlaystyle.Cloaked(player) {
            why = 2;
        } else if now - seenAt > 1.5 {
            why = 3;
        }
        if why >= 0 {
            LFPursuit.TailEnd(sys, npc, why, now);
        }
    }

    // one `tail:` line per pursuit; 4 = its duel ended (Duel.reds Drop / Close)
    public static func TailEnd(sys: ref<LFBreach>, npc: ref<NPCPuppet>, why: Int32, now: Float) -> Void {
        if !IsDefined(npc) || !npc.m_lfTailActive {
            return;
        }
        npc.m_lfTailActive = false;
        npc.m_lfTailNext = now + 6.0;
        if ArraySize(sys.lfPvTailEnd) < 5 {
            ArrayResize(sys.lfPvTailEnd, 5);
        }
        sys.lfPvTailEnd[Max(0, Min(4, why))] += 1;
        if !npc.IsAttached() {
            return;
        }
        let player: ref<PlayerPuppet> = GetPlayer(npc.GetGame());
        if !IsDefined(player) {
            return;
        }
        let vPos: Vector4 = player.GetWorldPosition();
        let dNow: Float = Vector4.Distance(npc.GetWorldPosition(), vPos);
        sys.lfPvTailGain += npc.m_lfTailD0 - dNow;
        sys.lfPvTailGainN += 1;
        if !sys.pursuitLog {
            return;
        }
        let ends: array<String> = [ "she stopped", "legs used", "she cloaked", "lost sight of her", "its duel ended" ];
        sys.Event("tail: " + LFPursuit.Who(sys, npc) + ", legs " + IntToString(npc.m_lfTailLegs) + " in " + FloatToStringPrec(MaxF(0.0, now - npc.m_lfTailStart), 1)
            + " s; from " + IntToString(RoundF(npc.m_lfTailD0)) + " m to " + IntToString(RoundF(dNow)) + " m of her (she moved "
            + IntToString(RoundF(Vector4.Distance(npc.m_lfTailVFrom, vPos))) + " m, it " + IntToString(RoundF(Vector4.Distance(npc.m_lfTailFrom, npc.GetWorldPosition())))
            + " m); its rounds at her " + IntToString(npc.m_lfTailRounds) + " (on target " + IntToString(npc.m_lfTailOn) + "), hits " + IntToString(npc.m_lfTailHits)
            + "; ended: " + ends[Max(0, Min(4, why))]);
    }

    // ---------------------------------------------------------------- P5: the cut-off (once a second, from Try)
    // While she relocates (0.6 s in, someone saw her this second, not cloaked): up to pursuitCutMax enemies per relocation
    // that do NOT see her (those fire - P2) and are on no order of ours run to a spot in their weapon's range of where she
    // will be in pursuitCutLead seconds (by her velocity, at most 20 m on), on their side of it - so she runs into their
    // line instead of out of it. Picked: Sandevistan owners, then Kerenzikov, then elites, then regulars (no rookies), guns
    // only, within pursuitCutRange of that point; the run 4-20 m, same floor, no kill zone, a line from the spot to her or
    // to that point. A sprint with a burst (as the commit rush), time limit run / 6 + 1 s (at most 4). It stops when it
    // gets a line on her (after 0.5 s), arrives, or its time is up; with a line it fires sooner and starts a duel.
    private static func CutOff(sys: ref<LFBreach>, player: ref<PlayerPuppet>, vPos: Vector4, now: Float) -> Void {
        if sys.pvCutRel != sys.pvStartT {
            sys.pvCutRel = sys.pvStartT;
            sys.pvCutN = 0;
            sys.pvCutNoted = false;
        }
        if sys.pvCutN >= sys.pursuitCutMax || LFOrders.Full(sys) {
            return;
        }
        let game: GameInstance = player.GetGame();
        let sp: Float = MaxF(0.1, sys.pvSpeed);
        let ahead: Float = MinF(sys.pvSpeed * sys.pursuitCutLead, 20.0);
        let p: Vector4 = new Vector4(vPos.X + sys.pvVel.X / sp * ahead, vPos.Y + sys.pvVel.Y / sp * ahead, vPos.Z, 1.0);
        let cand: array<wref<NPCPuppet>>;
        let score: array<Float>;
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && !npc.IsMechanical() && !npc.IsDrone()
                && LFWounded.State(sys, npc) == 0 && !LFOrders.Busy(sys, npc) {
                let style: Int32 = LFDuel.Style(npc);
                let tier: Int32 = LFDuel.Tier(npc);
                let dp: Float = Vector4.Distance(npc.GetWorldPosition(), p);
                let senses: ref<SenseComponent> = npc.GetSensesComponent();
                if (style == 1 || style == 2) && tier >= 1 && dp <= sys.pursuitCutRange && !(IsDefined(senses) && senses.IsAgentVisible(player))
                    && LFDuel.HealthShare(npc) >= 0.4 {
                    let rank: Float = LFPursuit.Has(npc, gamedataStatType.HasSandevistan) ? 3.0 : (LFPursuit.Has(npc, gamedataStatType.HasKerenzikov) ? 2.0 : (tier >= 2 ? 1.0 : 0.0));
                    ArrayPush(cand, npc);
                    ArrayPush(score, rank * 1000.0 - dp);
                }
            }
        }
        // the best three by rank, nearest first within a rank: the first with a spot goes
        let tries: Int32 = 0;
        while tries < 3 && ArraySize(cand) > 0 {
            let best: Int32 = 0;
            let k: Int32 = 1;
            while k < ArraySize(cand) {
                if score[k] > score[best] {
                    best = k;
                }
                k += 1;
            }
            let npc: ref<NPCPuppet> = cand[best];
            ArrayErase(cand, best);
            ArrayErase(score, best);
            tries += 1;
            let spot: Vector4;
            let run: Float;
            if IsDefined(npc) && LFPursuit.CutSpot(sys, npc, p, vPos, now, spot, run) {
                let cmd: ref<AIMoveToCommand> = LFDuel.Move(npc, spot, 0.8);
                if IsDefined(cmd) {
                    let secs: Float = MinF(4.0, run / 6.0 + 1.0);
                    LFDuel.CommitBurst(sys, npc, LFDuel.Tier(npc), secs);
                    ArrayPush(sys.cutNpc, npc);
                    ArrayPush(sys.cutCmd, cmd);
                    ArrayPush(sys.cutUntil, now + secs);
                    ArrayPush(sys.cutStart, now);
                    ArrayPush(sys.cutSpot, spot);
                    ArrayPush(sys.cutFrom, npc.GetWorldPosition());
                    sys.pvCutN += 1;
                    sys.lfPvCutSent += 1;
                    return;
                }
            }
        }
        if !sys.pvCutNoted {
            sys.pvCutNoted = true;   // counted once per relocation
            if tries == 0 {
                sys.lfPvCutNone += 1;
            } else {
                sys.lfPvCutNoSpot += 1;
            }
        }
    }

    // the cut-off spot: in its weapon's range of the point she runs to, on its own side of it
    private static func CutSpot(sys: ref<LFBreach>, npc: ref<NPCPuppet>, p: Vector4, vPos: Vector4, now: Float, out spot: Vector4, out run: Float) -> Bool {
        let game: GameInstance = npc.GetGame();
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        if !IsDefined(nav) {
            return false;
        }
        let np: Vector4 = npc.GetWorldPosition();
        let dx: Float = np.X - p.X;
        let dy: Float = np.Y - p.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        let band: Float = LFDuel.Style(npc) == 1 ? 7.0 : 12.0;
        if len <= band + 2.0 {
            return false;   // near her path already: its own AI has her
        }
        let want: Vector4 = new Vector4(p.X + dx / len * band, p.Y + dy / len * band, np.Z, 1.0);
        let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 2.0, npc);
        if !Equals(found.status, worldNavigationRequestStatus.OK) || AbsF(found.point.Z - np.Z) > 1.5 {
            return false;
        }
        run = Vector4.Distance(np, found.point);
        if run < 4.0 || run > 20.0 || LFKillZone.Blocks(sys, np, found.point, now) {
            return false;
        }
        if LFStrike.Blocked(game, found.point, p) && LFStrike.Blocked(game, found.point, vPos) {
            return false;
        }
        spot = found.point;
        return true;
    }

    public static func Cutting(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        for c in sys.cutNpc {
            if c == npc {
                return true;
            }
        }
        return false;
    }

    // the 0.1 s tick (LFBreach.DuelTick): 0 arrived, 1 time up, 2 a line on her on the way, 3 down, 4 she cloaked
    public static func Cuts(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if ArraySize(sys.cutNpc) == 0 {
            return;
        }
        if !sys.pursuitCut {
            LFPursuit.Recall(sys);
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let i: Int32 = ArraySize(sys.cutNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.cutNpc[i];
            let why: Int32 = -1;
            if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || LFWounded.State(sys, npc) != 0 {
                why = 3;
            } else {
                let pos: Vector4 = npc.GetWorldPosition();
                if !LFDuel.Running(npc, sys.cutCmd[i]) || Vector4.Distance(pos, sys.cutSpot[i]) <= 1.2 {
                    why = 0;
                } else if now >= sys.cutUntil[i] {
                    why = 1;
                } else if LFPlaystyle.Cloaked(player) {
                    why = 4;
                } else if now - sys.cutStart[i] >= 0.5 && !LFStrike.Blocked(game, pos, vPos) {
                    why = 2;
                }
            }
            if why >= 0 {
                LFPursuit.CutEnd(sys, i, why, player, now);
            }
            i -= 1;
        }
    }

    private static func CutEnd(sys: ref<LFBreach>, i: Int32, why: Int32, player: ref<PlayerPuppet>, now: Float) -> Void {
        let npc: ref<NPCPuppet> = sys.cutNpc[i];
        let cmd: ref<AIMoveToCommand> = sys.cutCmd[i];
        let spot: Vector4 = sys.cutSpot[i];
        let from: Vector4 = sys.cutFrom[i];
        let start: Float = sys.cutStart[i];
        ArrayErase(sys.cutNpc, i);
        ArrayErase(sys.cutCmd, i);
        ArrayErase(sys.cutUntil, i);
        ArrayErase(sys.cutStart, i);
        ArrayErase(sys.cutSpot, i);
        ArrayErase(sys.cutFrom, i);
        if why == 0 {
            sys.lfPvCutArrived += 1;
        } else if why == 1 {
            sys.lfPvCutTime += 1;
        } else if why == 2 {
            sys.lfPvCutWay += 1;
        } else if why == 3 {
            sys.lfPvCutDown += 1;
        } else {
            sys.lfPvCutCloak += 1;
        }
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() {
            return;
        }
        LFDuel.Stop(npc, cmd);
        if npc.HasIndividualTimeDilation(n"LF_Duel") {
            LFStrike.GiveBack(npc);
        }
        let vPos: Vector4 = player.GetWorldPosition();
        let pos: Vector4 = npc.GetWorldPosition();
        let line: Bool = why == 2 || !LFStrike.Blocked(player.GetGame(), pos, vPos);
        let duel: Bool = false;
        if line && why != 3 {
            sys.lfPvCutLine += 1;
            LFStrike.Snap(sys, npc);
            duel = LFDuel.Start(sys, npc, 4, now);
            if duel {
                sys.lfPvCutDuel += 1;
            }
        }
        npc.m_lfCutEnd = now;
        npc.m_lfCutCounted = false;
        if !sys.pursuitLog {
            return;
        }
        let ends: array<String> = [ "arrived", "time up", "a line on her on the way", "down", "she cloaked" ];
        sys.Event("cut-off: " + LFPursuit.Who(sys, npc) + ", ran " + FloatToStringPrec(Vector4.Distance(from, pos), 1) + " of " + FloatToStringPrec(Vector4.Distance(from, spot), 1)
            + " m in " + FloatToStringPrec(MaxF(0.0, now - start), 1) + " s, ended: " + ends[Max(0, Min(4, why))] + "; a line on her " + (line ? "yes" : "no")
            + (duel ? " (a duel)" : "") + ", her distance " + IntToString(RoundF(Vector4.Distance(pos, vPos))) + " m");
    }

    // (12-06 16:15, review) the end of a fight, or tracking switched off: her track and the chase forgotten - a fight that
    // ended while she ran left pvMoving / pvStartT / pvGaveUp behind, and the next fight's first second read "she flees"
    public static func Forget(sys: ref<LFBreach>) -> Void {
        if !sys.pvMoving && sys.pvChaseAt <= 0.0 && !sys.pvGaveUp && ArraySize(sys.pvT) == 0 {
            return;
        }
        ArrayClear(sys.pvPos);
        ArrayClear(sys.pvT);
        sys.pvMoving = false;
        sys.pvFastSince = 0.0;
        sys.pvSlowSince = 0.0;
        sys.pvPend = false;
        sys.pvSpeed = 0.0;
        sys.pvVel = new Vector4(0.0, 0.0, 0.0, 0.0);
        sys.pvNear0Rel = 0.0;
        sys.pvSeenAt = 0.0;
        sys.pvBlinkNoted = 0.0;
        sys.pvChaseAt = 0.0;
        sys.pvChaseLast = 0.0;
        sys.pvChaseRunT = 0.0;
        sys.pvGaveUp = false;
        sys.pvArriveAt = 0.0;   // (12-07, 10c)
    }

    // end of fight / load / switched off
    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(sys.cutNpc) {
            let npc: ref<NPCPuppet> = sys.cutNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                LFDuel.Stop(npc, sys.cutCmd[i]);
                if npc.HasIndividualTimeDilation(n"LF_Duel") {
                    LFStrike.GiveBack(npc);
                }
            }
            i += 1;
        }
        ArrayClear(sys.cutNpc);
        ArrayClear(sys.cutCmd);
        ArrayClear(sys.cutUntil);
        ArrayClear(sys.cutStart);
        ArrayClear(sys.cutSpot);
        ArrayClear(sys.cutFrom);
        LFPursuit.RecallUps(sys);   // (12-07, 10c)
    }

    private static func Line2(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfPvTailEnd) < 5 {
            ArrayResize(sys.lfPvTailEnd, 5);
        }
        return ", tails " + IntToString(sys.lfPvTails) + " (legs " + IntToString(sys.lfPvTailLegs) + ", re-aimed " + IntToString(sys.lfPvTailRetarget)
            + ", a line at a leg's end " + IntToString(sys.lfPvTailLine) + ", their rounds at her " + IntToString(sys.lfPvTailRounds) + " (on target "
            + IntToString(sys.lfPvTailOn) + "), hits " + IntToString(sys.lfPvTailHits) + ", closed on her by " + FloatToStringPrec(sys.lfPvTailGain / Cast<Float>(Max(1, sys.lfPvTailGainN)), 1)
            + " m on average, no lead point " + IntToString(sys.lfPvTailNoSpot) + ", held by the cap " + IntToString(sys.lfPvTailCap) + "; ended: she stopped "
            + IntToString(sys.lfPvTailEnd[0]) + ", legs used " + IntToString(sys.lfPvTailEnd[1]) + ", cloaked " + IntToString(sys.lfPvTailEnd[2]) + ", lost sight "
            + IntToString(sys.lfPvTailEnd[3]) + ", duel ended " + IntToString(sys.lfPvTailEnd[4]) + "), cut-offs " + IntToString(sys.lfPvCutSent) + " (arrived "
            + IntToString(sys.lfPvCutArrived) + ", a line on the way " + IntToString(sys.lfPvCutWay) + ", time up " + IntToString(sys.lfPvCutTime) + ", down "
            + IntToString(sys.lfPvCutDown) + ", she cloaked " + IntToString(sys.lfPvCutCloak) + ", a line at the end " + IntToString(sys.lfPvCutLine) + ", into a duel "
            + IntToString(sys.lfPvCutDuel) + ", fired within 3 s " + IntToString(sys.lfPvCutFired) + "; moves with nobody to send " + IntToString(sys.lfPvCutNone)
            + ", no spot " + IntToString(sys.lfPvCutNoSpot) + ")";
    }

    // ================================================================ P9 the blink (2026-12-06 03:10, the player)
    // "re-spawn enemies with Kerenzikov and Sandevistan to my floor level ... with the Sandevistan effect, so it looks like
    // the enemy fast dashed here"; then: "give to Kerenzikov too, reduce cooldown, 3 at a time max, detect my active
    // fleeing ... teleport near my raycast target, left and right, a bit farther / closer, so it will appear that the
    // enemy predicts where I'm going". The same enemy is moved (the game's TeleportationFacility - its own Cerberus
    // command teleports in a fight), not respawned: health, gun, implants and what it knows stay.
    //
    // She FLEES when a relocation has run pursuitBlinkFlee (2.5 s) and: she changed level (2 m+ up or down since it
    // started), she is 3 m+ above the nearest fighter, the nearest fighter is 5 m+ farther than when it started, tails
    // are on her and she still runs, or she has simply kept running twice that long. Someone saw her in the last 2 s; not
    // cloaked. Then, at most once a second, up to 2 owners (pursuitBlinkMax 3 within 4 s): a Sandevistan owner (Kerenzikov
    // too by the switch), not a sniper, at least pursuitBlinkFar (12 m) from her or 3 m+ below her, within 90 m, not in
    // cover, a vehicle or a breach / flank / other order of ours (a duellist may - its move ends), also in front of her
    // eyes (03:10: it takes off and lands with the Sandevistan's effects), 6 s rest each. Farthest first. Where: her crosshair - a ray
    // from her camera (60 m, walls); a hit 6 m+ away is the aim point, else 2 s of her speed ahead (8-20 m) along her
    // view. The spot: pursuitBlinkSide (4 m) to the left of it, the next to the right, +- pursuitBlinkSpread along her view,
    // on the navmesh within 2.5 m of that height (roofs without one get nobody), 5-45 m from her. It takes off and arrives
    // with the Sandevistan effect (Go below), facing her, its first round sooner, in a duel. One `blink:` line each; 3 s later: did it move or
    // fire (a teleported enemy that stands frozen is counted).

    private static func Fleeing(sys: ref<LFBreach>, vPos: Vector4, nearestD: Float, nearestUp: Float, now: Float) -> Int32 {
        if !sys.pvMoving {
            return 0;
        }
        if sys.pvNear0Rel != sys.pvStartT {
            sys.pvNear0Rel = sys.pvStartT;
            sys.pvNear0 = nearestD;
        }
        let ran: Float = now - sys.pvStartT;
        if ran < sys.pursuitBlinkFlee {
            return 0;
        }
        if AbsF(vPos.Z - sys.pvStart.Z) >= 2.0 {
            return 2;   // changed level
        }
        if nearestUp >= 3.0 {
            return 3;   // above them
        }
        if nearestD - sys.pvNear0 >= 5.0 {
            return 1;   // pulling away from them
        }
        if LFPursuit.Tails(sys) > 0 {
            return 4;   // tails on her and she still runs
        }
        if ran >= sys.pursuitBlinkFlee * 2.0 {
            return 5;   // she does not stop
        }
        return 0;
    }

    // once a second per fighter (Try): the 3 s look after a blink, and the count of recent blinkers
    private static func BlinkWatch(sys: ref<LFBreach>, npc: ref<NPCPuppet>, np: Vector4, now: Float) -> Void {
        if npc.m_lfBlinkAt <= 0.0 && !npc.m_lfChainOn {
            return;
        }
        if npc.m_lfChainOn {
            sys.pvBlinkRecent += 1;   // (03:20) a chain running
        }
        if !npc.m_lfBlinkChecked && now - npc.m_lfBlinkAt >= 3.0 {
            npc.m_lfBlinkChecked = true;
            if Vector4.Distance(np, npc.m_lfBlinkPos) > 0.7 {
                sys.lfPvBlinkMoved += 1;
            } else if LFCe.LastShot(npc) <= npc.m_lfBlinkAt {
                sys.lfPvBlinkFrozen += 1;
            }
        }
    }

    private static func BlinkCan(sys: ref<LFBreach>, npc: ref<NPCPuppet>, np: Vector4, vPos: Vector4, d: Float, now: Float) -> Bool {
        if npc.m_lfChainOn || now < npc.m_lfBlinkNext || d > 90.0 || (d < sys.pursuitBlinkFar && vPos.Z - np.Z < 3.0) {
            return false;
        }
        if !LFPursuit.Has(npc, gamedataStatType.HasSandevistan) && !(sys.pursuitBlinkKeren && LFPursuit.Has(npc, gamedataStatType.HasKerenzikov)) {
            return false;
        }
        if npc.IsMechanical() || npc.IsDrone() || ScriptedPuppet.IsDefeated(npc) || LFWounded.State(sys, npc) != 0 || LFDuel.Style(npc) == 3
            || LFDuel.HealthShare(npc) < 0.3 || AICoverHelper.IsCurrentlyInCover(npc) || VehicleComponent.IsMountedToVehicle(npc.GetGame(), npc) {
            return false;
        }
        return !LFRush.In(sys, npc) && !LFDuel.Helping(sys, npc) && !LFOrders.BusyOutsideDuel(sys, npc);
    }

    // her crosshair: a ray from her camera; a hit 6 m+ away, else her speed x 2 s (8-20 m) ahead along her view
    private static func AimPoint(sys: ref<LFBreach>, player: ref<PlayerPuppet>, vPos: Vector4, out target: Vector4, out fwd: Vector4, out ahead: Float) -> Bool {
        let game: GameInstance = player.GetGame();
        let t: Transform;
        if !GameInstance.GetCameraSystem(game).GetActiveCameraWorldTransform(t) {
            return false;
        }
        let cam: Vector4 = Transform.GetPosition(t);
        let f: Vector4 = Transform.GetForward(t);
        let flen: Float = SqrtF(f.X * f.X + f.Y * f.Y);
        if flen < 0.05 {
            return false;   // looking straight up or down
        }
        fwd = new Vector4(f.X / flen, f.Y / flen, 0.0, 0.0);
        let to: Vector4 = new Vector4(cam.X + f.X * 60.0, cam.Y + f.Y * 60.0, cam.Z + f.Z * 60.0, 1.0);
        let tr: TraceResult;
        if GameInstance.GetSpatialQueriesSystem(game).SyncRaycastByCollisionGroup(cam, to, n"Static", tr, true, false) {
            let hx: Float = tr.position.X - vPos.X;
            let hy: Float = tr.position.Y - vPos.Y;
            ahead = SqrtF(hx * hx + hy * hy);
            if ahead >= 6.0 {
                target = new Vector4(tr.position.X - fwd.X, tr.position.Y - fwd.Y, tr.position.Z, 1.0);   // 1 m short of the wall
                return true;
            }
        }
        ahead = ClampF(sys.pvSpeed * 2.0, 8.0, 20.0);
        target = new Vector4(vPos.X + fwd.X * ahead, vPos.Y + fwd.Y * ahead, vPos.Z, 1.0);
        return true;
    }

    // (12-06 16:15, review + the play of 15:28-16:02: 1-2 of ~50 blinks fired within 3 s; some went from 18 m to 24 m of
    // her) a landing is a place to FIGHT from: on her level (within 3 m of her height - not a balcony above the wall she
    // aims at), with a line on her, 6 m+ from her and inside its weapon's reach (Reach), and nearer to her than it is now
    // unless she is above it. 4 tries.
    private static func BlinkSpot(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4, target: Vector4, fwd: Vector4, side: Int32, scale: Float, out spot: Vector4, out off: Float) -> Bool {
        let game: GameInstance = npc.GetGame();
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        if !IsDefined(nav) {
            return false;
        }
        let np: Vector4 = npc.GetWorldPosition();
        let dNow: Float = Vector4.Distance(np, vPos);
        let level: Bool = vPos.Z - np.Z >= 3.0;
        let most: Float = MinF(25.0, LFPursuit.Reach(sys, npc));
        let sc: Float = LFDuel.Style(npc) == 0 ? scale * 0.5 : scale;   // (16:30) a blade lands close beside her line
        let k: Int32 = 0;
        while k < 4 {
            let along: Float = RandRangeF(-sys.pursuitBlinkSpread, sys.pursuitBlinkSpread);
            off = sys.pursuitBlinkSide * sc * RandRangeF(0.8, 1.3) * Cast<Float>(side);
            let want: Vector4 = new Vector4(target.X - fwd.Y * off + fwd.X * along, target.Y + fwd.X * off + fwd.Y * along, target.Z, 1.0);
            if k >= 2 {
                want.Z = vPos.Z;   // the last two tries on her own level
            }
            let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 2.5, npc);
            if Equals(found.status, worldNavigationRequestStatus.OK) && AbsF(found.point.Z - vPos.Z) <= 3.0 {
                let dv: Float = Vector4.Distance(found.point, vPos);
                if dv >= 6.0 && dv <= most && (level || dv <= dNow - 4.0) && !LFStrike.Blocked(game, found.point, vPos) && LFSeen.InView(sys, game, found.point) {
                    spot = found.point;
                    return true;
                }
            }
            k += 1;
        }
        // (16:40) the play of 16:36-16:37: she ran over roofs 8-12 m up with no navmesh - 78 "no spot" against 12 blinks,
        // the chasers stood below retrying. Fallback: the ground below her, beside her line, 8-14 m out, with a line up
        // at her - it lands where it can shoot her on the roof.
        if level {
            let j: Int32 = 0;
            while j < 3 {
                let out: Float = (8.0 + 3.0 * Cast<Float>(j)) * Cast<Float>(side);
                let along: Float = RandRangeF(-sys.pursuitBlinkSpread, sys.pursuitBlinkSpread);
                let want: Vector4 = new Vector4(vPos.X - fwd.Y * out + fwd.X * along, vPos.Y + fwd.X * out + fwd.Y * along, np.Z, 1.0);
                let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 3.0, npc);
                if Equals(found.status, worldNavigationRequestStatus.OK) && found.point.Z <= vPos.Z - 2.0 {
                    let dv: Float = Vector4.Distance(found.point, vPos);
                    if dv <= most && dv <= dNow - 2.0 && !LFStrike.Blocked(game, found.point, vPos) && LFSeen.InView(sys, game, found.point) {
                        spot = found.point;
                        off = out;
                        sys.lfPvBlinkBelow += 1;
                        return true;
                    }
                }
                j += 1;
            }
        }
        // (19:20, the player: "forbid teleport behind V ... in line of sight even at the edges") beside her line of travel
        // is often off her screen: last tries straight from her view, on her side of the chain
        if sys.teleportView > 0.0 && LFSeen.Spot(sys, npc, vPos, side, 6.0, MaxF(8.0, level ? most : MinF(most, dNow - 4.0)), spot) {
            off = 0.0;
            sys.lfPvBlinkView += 1;
            return true;
        }
        return false;
    }

    // how far its weapon works: its duel band's top x1.3, at least pursuitBlinkFar (SMG / shotgun 12 m, rifle / pistol 23 m)
    private static func Reach(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Float {
        return MaxF(sys.pursuitBlinkFar, LFDuel.BandHigh(LFDuel.Style(npc)) * 1.3);
    }

    // (03:10, the player: "stop pursuing at some point randomly so it won't be forever") a CHASE runs from the first time
    // she flees until she has not fled for 6 s; it gives up after pursuitBlinkGiveUp x 0.5-1.5 seconds (drawn per chase) -
    // then no blinks, tails or cut-offs until that chase is over. (03:20) Each chaser also stops at a random point of its
    // own: its chain's blink count is drawn by rank and implant (Chain below).
    private static func Chase(sys: ref<LFBreach>, why: Int32, now: Float) -> Bool {
        if why != 0 {
            sys.pvChaseLast = now;
            sys.pvChaseRunT += 1.0;   // (03:20) the give-up counts only the seconds she flees (this runs once a second)
            if sys.pvChaseAt <= 0.0 {
                sys.pvChaseAt = now;
                sys.pvChaseRunT = 1.0;
                sys.pvChaseBlinks = 0;
                sys.pvChaseLimit = sys.pursuitBlinkGiveUp * RandRangeF(0.5, 1.5);
                sys.lfPvChases += 1;
            }
        } else if sys.pvChaseAt > 0.0 && now - sys.pvChaseLast > 6.0 && LFPursuit.Chains(sys) == 0 {
            sys.pvChaseAt = 0.0;   // the chase is over: next time afresh
            sys.pvGaveUp = false;
        }
        // (12-06 19:00, Chrome.reds) a radar / AWACS owner fighting near her, or AWACS' tag on her: they know where she is
        if sys.pvChaseAt > 0.0 && !sys.pvGaveUp && sys.pvChaseRunT > sys.pvChaseLimit && !LFChrome.Tracked(sys) {
            sys.pvGaveUp = true;
            sys.lfPvGaveUp += 1;
            if sys.pursuitLog {
                sys.Event("pursuit: they give up the chase after " + FloatToStringPrec(sys.pvChaseRunT, 0) + " s of her fleeing (" + FloatToStringPrec(now - sys.pvChaseAt, 0) + " s in all) and " + IntToString(sys.pvChaseBlinks)
                    + " blinks (drawn: " + FloatToStringPrec(sys.pvChaseLimit, 0) + " s)");
            }
        }
        return !sys.pvGaveUp;
    }

    public static func GaveUp(sys: ref<LFBreach>) -> Bool {
        return sys.pvGaveUp;
    }

    // chasers now (chains running) - counted by the once-a-second look (BlinkWatch)
    private static func Chains(sys: ref<LFBreach>) -> Int32 {
        return sys.pvBlinkRecent;
    }

    // where the next blink goes: beside her crosshair's point (pursuitBlinkAim of them) or beside her own position
    // (16:30) the play of 16:22-16:24: she ran 15-17 m/s on average and chains landed 6-9 m beside where she WAS - she
    // was past them before they fired, and chains ended 40-95 m behind her. `lead` = where she will be in
    // pursuitBlinkLead seconds (her velocity); the landing is measured from there.
    private static func Target(sys: ref<LFBreach>, player: ref<PlayerPuppet>, vPos: Vector4, out target: Vector4, out fwd: Vector4, out ahead: Float, out scale: Float, out lead: Vector4) -> Bool {
        lead = new Vector4(vPos.X + sys.pvVel.X * sys.pursuitBlinkLead, vPos.Y + sys.pvVel.Y * sys.pursuitBlinkLead, vPos.Z, 1.0);
        if !LFPursuit.AimPoint(sys, player, vPos, target, fwd, ahead) {
            return false;
        }
        scale = 1.0;
        // (03:10, the player: "can use just V's exact position, not only raycast") wider, beside her line of travel
        if RandF() >= sys.pursuitBlinkAim {
            let dir: Vector4 = fwd;
            if sys.pvSpeed > 1.0 {
                dir = new Vector4(sys.pvVel.X / sys.pvSpeed, sys.pvVel.Y / sys.pvSpeed, 0.0, 0.0);
            }
            let on: Float = RandRangeF(-1.0, 3.0);
            target = new Vector4(lead.X + dir.X * on, lead.Y + dir.Y * on, vPos.Z, 1.0);
            fwd = dir;
            ahead = -1.0;
            scale = 1.75;
        }
        return true;
    }

    // (03:20, the player: "at least 3-4 blinks one after another without real cooldown ... some officers / elites could go
    // for me up to 20-40 blinks without cooldown, real chasing") 2 a Sandevistan on an officer / elite / boss / MaxTac,
    // 1 a Sandevistan on anyone else or a Kerenzikov on an officer / elite, 0 the rest (a Kerenzikov on a regular)
    private static func ChainClass(npc: ref<NPCPuppet>) -> Int32 {
        let r: gamedataNPCRarity = npc.GetNPCRarity();
        let high: Bool = Equals(r, gamedataNPCRarity.Officer) || Equals(r, gamedataNPCRarity.Elite) || Equals(r, gamedataNPCRarity.Boss) || Equals(r, gamedataNPCRarity.MaxTac);
        let sandy: Bool = LFPursuit.Has(npc, gamedataStatType.HasSandevistan);
        if sandy && high {
            return 2;
        }
        if sandy || high {
            return 1;
        }
        return 0;
    }

    // a chaser's chain: its blink count drawn - class 0 pursuitChainLow - 1 to pursuitChainLow (3-4), class 1 half to all of
    // pursuitChainMid (5-10), class 2 half to all of pursuitChainHigh (20-40); its time 1.5 s a blink + 3 s
    private static func ChainStart(sys: ref<LFBreach>, npc: ref<NPCPuppet>, now: Float) -> Void {
        let c: Int32 = LFPursuit.ChainClass(npc);
        let n: Int32;
        if c == 2 {
            n = RandRange(Max(1, sys.pursuitChainHigh / 2), sys.pursuitChainHigh + 1);
        } else if c == 1 {
            n = RandRange(Max(1, sys.pursuitChainMid / 2), sys.pursuitChainMid + 1);
        } else {
            n = RandRange(Max(1, sys.pursuitChainLow - 1), sys.pursuitChainLow + 1);
        }
        npc.m_lfChainOn = true;
        npc.m_lfChainClass = c;
        npc.m_lfChainN = 0;
        npc.m_lfChainMax = Max(1, n);
        npc.m_lfChainStart = now;
        npc.m_lfChainUntil = now + Cast<Float>(npc.m_lfChainMax) * 1.5 + 3.0;
        npc.m_lfChainSide = RandF() < 0.5 ? -1 : 1;
        npc.m_lfChainPauseAt = 0.0;
        npc.m_lfChainFired = 0;
        npc.m_lfChainHits = 0;
        sys.pvBlinkRecent += 1;
    }

    private static func Blink(sys: ref<LFBreach>, player: ref<PlayerPuppet>, vPos: Vector4, nearestD: Float, nearestUp: Float, cand: array<wref<NPCPuppet>>, candD: array<Float>, now: Float) -> Void {
        let why: Int32 = LFPursuit.Fleeing(sys, vPos, nearestD, nearestUp, now);
        if VehicleComponent.IsMountedToVehicle(player.GetGame(), player) || (why == 5 && (sys.pvFlags & 4) != 0) {
            why = 0;   // (16:15, review) a car is not a flight on foot; under her Sandevistan sim-time speeds read x-fold
        }
        if !LFPursuit.Chase(sys, why, now) {
            return;
        }
        if why == 0 || now < sys.pvBlinkNext || now - sys.pvSeenAt > 2.0 || LFPlaystyle.Cloaked(player) || player.IsDead() {
            return;
        }
        let room: Int32 = Min(2, sys.pursuitBlinkMax - sys.pvBlinkRecent);
        if room <= 0 {
            return;
        }
        if ArraySize(cand) == 0 {
            if sys.pvBlinkNoted != sys.pvStartT {
                sys.pvBlinkNoted = sys.pvStartT;   // counted once per relocation
                sys.lfPvBlinkNone += 1;
            }
            return;
        }
        let target: Vector4;
        let fwd: Vector4;
        let ahead: Float;
        let scale: Float;
        let lead: Vector4;
        if !LFPursuit.Target(sys, player, vPos, target, fwd, ahead, scale, lead) {
            return;
        }
        let side: Int32 = RandF() < 0.5 ? -1 : 1;
        let sent: Int32 = 0;
        while sent < room && ArraySize(cand) > 0 {
            let best: Int32 = 0;
            let k: Int32 = 1;
            while k < ArraySize(cand) {
                if candD[k] > candD[best] {
                    best = k;
                }
                k += 1;
            }
            let npc: ref<NPCPuppet> = cand[best];
            ArrayErase(cand, best);
            ArrayErase(candD, best);
            let spot: Vector4;
            let off: Float;
            if IsDefined(npc) && npc.IsAttached() && LFPursuit.BlinkSpot(sys, npc, lead, target, fwd, side, scale, spot, off) && LFPursuit.Worth(player, npc, spot, vPos) {
                LFPursuit.ChainStart(sys, npc, now);
                npc.m_lfChainSide = -side;
                LFPursuit.Go(sys, npc, spot, vPos, off, ahead, why, now);
                side = -side;
                sent += 1;
            } else {
                sys.lfPvBlinkNoSpot += 1;
            }
        }
        if sent > 0 {
            sys.pvBlinkNext = now + 1.0;
        }
    }

    // a chaser between blinks (LFBlinkStep phase 3, after its gap): she got away again - out of its weapon's reach, above
    // it or out of its line - so the next blink at once; close with a line - it fights and looks again after the gap
    private static func Chain(sys: ref<LFBreach>, npc: ref<NPCPuppet>, now: Float) -> Void {
        if !npc.m_lfChainOn {
            return;
        }
        let game: GameInstance = npc.GetGame();
        let player: ref<PlayerPuppet> = GetPlayer(game);
        if !IsDefined(player) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || LFWounded.State(sys, npc) != 0 {
            LFPursuit.ChainEnd(sys, npc, 3, now);
            return;
        }
        if LFPursuit.Blinking(npc) {
            LFPursuit.Again(sys, npc, 0.2);
            return;
        }
        // 0 blinks used, 1 its time, 2 she cloaked, 3 down, 4 the squad gave up, 5 she stayed to fight, 6 hurt, 7 nobody sees her,
        // 8 (16:15, review) not free any more: the fight is over, it fights someone else / is held, sits in a vehicle, rushes,
        // or she is 90 m+ away
        let why: Int32 = -1;
        let vPos: Vector4 = player.GetWorldPosition();
        let pos: Vector4 = npc.GetWorldPosition();
        let d: Float = Vector4.Distance(pos, vPos);
        // (12-07 00:40) 90 m ended every chain of 00:12-00:26 (at 74-128 m: she outruns a blink cycle); now 160 m
        if !player.IsInCombat() || player.IsDead() || LFForeign.OwnFight(sys, npc) || VehicleComponent.IsMountedToVehicle(game, npc) || d > 160.0 {
            why = 8;
        } else if sys.pvGaveUp || !sys.pursuitBlink {
            why = 4;
        } else if npc.m_lfChainN >= npc.m_lfChainMax {
            why = 0;
        } else if LFPlaystyle.Cloaked(player) {
            why = 2;
        } else if LFDuel.HealthShare(npc) < 0.3 {
            why = 6;
        }
        if why >= 0 {
            LFPursuit.ChainEnd(sys, npc, why, now);
            return;
        }
        // (03:20, the player: "blinks should pause if I stopped and decided to fight them, preserve blinks to chase me a bit
        // more if I'd run away again") she stopped: the chain PAUSES - it fights, its blinks left are kept, its time does not
        // run; she runs again: the chain goes on. Paused longer than pursuitChainHold, it ends.
        if (!sys.pvMoving && now - sys.pvEndAt > 1.5) || VehicleComponent.IsMountedToVehicle(game, player) {
            if npc.m_lfChainPauseAt <= 0.0 {
                npc.m_lfChainPauseAt = now;
                sys.lfPvChainPaused += 1;
            }
            if now - npc.m_lfChainPauseAt > sys.pursuitChainHold {
                LFPursuit.ChainEnd(sys, npc, 5, now);
            } else {
                LFPursuit.Again(sys, npc, 0.5);
            }
            return;
        }
        if npc.m_lfChainPauseAt > 0.0 {
            npc.m_lfChainUntil += now - npc.m_lfChainPauseAt;
            npc.m_lfChainPauseAt = 0.0;
            sys.lfPvChainResumed += 1;
        }
        if now > npc.m_lfChainUntil {
            why = 1;
        } else if now - sys.pvSeenAt > 3.0 {
            why = 7;
        }
        if why >= 0 {
            LFPursuit.ChainEnd(sys, npc, why, now);
            return;
        }
        // (16:15) the play of 15:28-16:02: landings are 6-25 m from her and the old test ("9 m+ away") sent it on 0.4 s
        // after every landing - 1-2 of ~50 blinks fired. Now: after a landing it has pursuitChainFire seconds (long chains
        // x0.75) to fire while it has a line on her - it blinks on at its first round's end or the window's; then only
        // when she is out of its weapon's reach, 3 m+ above it, or out of its line with no round for 1 s.
        if LFRush.In(sys, npc) {
            LFPursuit.Again(sys, npc, 0.3);   // (16:30) a blade's rush at her is its fight: the chain waits, it does not end
            return;
        }
        let blocked: Bool = LFStrike.Blocked(game, pos, vPos);
        let fired: Bool = LFCe.LastShot(npc) > npc.m_lfBlinkAt;
        let win: Float = sys.pursuitChainFire;   // (16:40) the same for every chain - first rounds came 0.4-1.2 s after a landing
        if !fired && !blocked && now - npc.m_lfBlinkAt < win {
            LFPursuit.Again(sys, npc, 0.15);
            return;
        }
        // (16:40) "she is 3 m+ above it" alone no longer counts: from the street with a line it shoots up at her
        let away: Bool = d > LFPursuit.Reach(sys, npc) || (blocked && now - MaxF(LFCe.LastShot(npc), npc.m_lfBlinkAt) > 1.0);
        if away {
            let target: Vector4;
            let fwd: Vector4;
            let ahead: Float;
            let scale: Float;
            let spot: Vector4;
            let off: Float;
            let lead: Vector4;
            if LFPursuit.Target(sys, player, vPos, target, fwd, ahead, scale, lead) && LFPursuit.BlinkSpot(sys, npc, lead, target, fwd, npc.m_lfChainSide, scale, spot, off) && LFPursuit.Worth(player, npc, spot, vPos) {
                npc.m_lfChainSide = -npc.m_lfChainSide;
                LFPursuit.Go(sys, npc, spot, vPos, off, ahead, 0, now);
                return;
            }
            sys.lfPvBlinkNoSpot += 1;
            LFPursuit.Again(sys, npc, 0.6);   // (16:40) no spot: it fights where it is meanwhile
            return;
        }
        LFPursuit.Again(sys, npc, LFPursuit.Gap(sys, npc));
    }

    // (12-07 00:40) the play of 00:23-00:26: two blinks fired the instant V died and landed 50 m from her - one from 26 m.
    // A blink needs her alive and must land at least 3 m nearer her than the chaser stands.
    private static func Worth(player: ref<PlayerPuppet>, npc: ref<NPCPuppet>, spot: Vector4, vPos: Vector4) -> Bool {
        if player.IsDead() || ScriptedPuppet.IsDefeated(player) {
            return false;
        }
        return Vector4.Distance(spot, vPos) <= Vector4.Distance(npc.GetWorldPosition(), vPos) - 3.0;
    }

    private static func Gap(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Float {
        return sys.pursuitChainGap * (npc.m_lfChainClass == 2 ? 0.75 : 1.0);
    }

    private static func Again(sys: ref<LFBreach>, npc: ref<NPCPuppet>, delay: Float) -> Void {
        let step: ref<LFBlinkStep> = new LFBlinkStep();
        step.sys = sys;
        step.npc = npc;
        step.phase = 3;
        GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(step, delay, true);
    }

    // one `chase:` line per chaser's chain
    private static func ChainEnd(sys: ref<LFBreach>, npc: ref<NPCPuppet>, why: Int32, now: Float) -> Void {
        if !npc.m_lfChainOn {
            return;
        }
        npc.m_lfChainOn = false;
        npc.m_lfBlinkNext = now + sys.pursuitBlinkRest;
        sys.lfPvChains += 1;
        sys.lfPvChainBlinks += npc.m_lfChainN;
        if ArraySize(sys.lfPvChainEnd) < 9 {
            ArrayResize(sys.lfPvChainEnd, 9);
        }
        sys.lfPvChainEnd[Max(0, Min(8, why))] += 1;
        if !sys.pursuitLog || !npc.IsAttached() {
            return;
        }
        let ends: array<String> = [ "blinks used", "its time", "she cloaked", "down", "the squad gave up", "she stayed to fight", "hurt", "nobody saw her", "not free any more" ];
        let classes: array<String> = [ "short", "middle", "long" ];
        let player: ref<PlayerPuppet> = GetPlayer(npc.GetGame());
        let dEnd: String = IsDefined(player) ? ", at " + IntToString(RoundF(Vector4.Distance(npc.GetWorldPosition(), player.GetWorldPosition()))) + " m of her" : "";
        sys.Event("chase: " + LFPursuit.Who(sys, npc) + " (" + classes[Max(0, Min(2, npc.m_lfChainClass))] + " chain), blinks " + IntToString(npc.m_lfChainN)
            + " of " + IntToString(npc.m_lfChainMax) + " drawn, " + FloatToStringPrec(MaxF(0.0, now - npc.m_lfChainStart), 1) + " s, fired after "
            + IntToString(npc.m_lfChainFired) + " of them, hits " + IntToString(npc.m_lfChainHits) + "; ended: " + ends[Max(0, Min(8, why))] + dEnd);
    }

    // (03:10, the player: "we need both entering and exiting sandy effect with blink between, so if they disappear while
    // I'm looking it will have effect and animation") three steps, timed in world time (her own Sandevistan slows them):
    //   take-off - the Sandevistan start-up and trail effects, x3 own time, a real dash of ~3.5 m toward where it goes;
    //   0.3 s later the blink - the teleport, facing her, the start-up and trail effects again, x3 own time as it lands;
    //   0.4 s later - the trail ends, its own time back, its first round sooner, its duel goes on (or starts).
    // While it blinks it is on our order (LFOrders) and its duel holds still (step 7).
    private static func Go(sys: ref<LFBreach>, npc: ref<NPCPuppet>, spot: Vector4, vPos: Vector4, off: Float, ahead: Float, why: Int32, now: Float) -> Void {
        let from: Vector4 = npc.GetWorldPosition();
        let i: Int32 = LFDuel.Index(sys, npc);
        if i >= 0 {
            LFDuel.EndLeg(sys, i, npc);
            LFDuel.Stop(npc, sys.duelCmd[i]);
            sys.duelCmd[i] = null;
            sys.duelStep[i] = 7;
            sys.duelStepUntil[i] = now + sys.lookVanishTime + sys.lookAppearTime + 3.0;   // (19:50) the whole look
        }
        if npc.HasIndividualTimeDilation(n"LF_Duel") {
            LFStrike.GiveBack(npc);
        }
        npc.m_lfBlinkBusy = true;
        npc.m_lfBlinkAt = now;
        npc.m_lfBlinkPos = spot;
        npc.m_lfBlinkChecked = false;
        npc.m_lfBlinkCounted = false;
        npc.m_lfChainN += 1;
        sys.pvChaseBlinks += 1;
        LFLook.Vanish(sys, npc, true);   // (19:50) Look.reds: glitch out, cloak shimmer, flash
        LFPursuit.Fx(npc, sys.lookVanishTime + 0.2);
        // the take-off: a dash toward where it is going
        let dx: Float = spot.X - from.X;
        let dy: Float = spot.Y - from.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(npc.GetGame());
        if len > 1.0 && IsDefined(nav) {
            let want: Vector4 = new Vector4(from.X + dx / len * 3.5, from.Y + dy / len * 3.5, from.Z, 1.0);
            let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.5, npc);
            if Equals(found.status, worldNavigationRequestStatus.OK) && AbsF(found.point.Z - from.Z) <= 1.5 {
                npc.m_lfBlinkCmd = LFDuel.Move(npc, found.point, 0.3);
            }
        }
        let step: ref<LFBlinkStep> = new LFBlinkStep();
        step.sys = sys;
        step.npc = npc;
        step.phase = 1;
        step.spot = spot;
        GameInstance.GetDelaySystem(npc.GetGame()).DelayCallback(step, sys.lookVanishTime, true);
        sys.lfPvBlinks += 1;
        if ArraySize(sys.lfPvFleeWhy) < 6 {
            ArrayResize(sys.lfPvFleeWhy, 6);
        }
        if why <= 0 {
            return;   // (03:20) a chain's later blink: the `chase:` line sums them up
        }
        sys.lfPvFleeWhy[why] += 1;
        if !sys.pursuitLog {
            return;
        }
        let whys: array<String> = [ "?", "pulling away", "changed level", "above them", "ran on with tails on her", "kept running" ];
        sys.Event("blink: " + LFPursuit.Who(sys, npc) + ", from " + IntToString(RoundF(Vector4.Distance(from, vPos))) + " m of her ("
            + FloatToStringPrec(vPos.Z - from.Z, 1) + " m below her) to " + IntToString(RoundF(Vector4.Distance(spot, vPos))) + " m, "
            + (off == 0.0 ? "straight from her view" : FloatToStringPrec(AbsF(off), 1) + " m " + (off > 0.0 ? "left" : "right") + " of " + (ahead < 0.0 ? "her" : "her aim point " + IntToString(RoundF(ahead)) + " m ahead"))
            + ", " + IntToString(RoundF(LFSeen.Yaw(npc.GetGame(), spot))) + " deg off her view"
            + "; she fled: " + whys[Max(0, Min(5, why))]);
    }

    // x3 own time for its take-off (not over Combat Evolved's Sandevistan); (19:50) the effects are Look.reds' now
    private static func Fx(npc: ref<NPCPuppet>, seconds: Float) -> Void {
        if !LFCe.Sandy(npc) {
            npc.SetIndividualTimeDilation(n"LF_Duel", 3.0, seconds * 3.0);
        }
    }

    // the blink's later steps (LFBlinkStep)
    public static func Step(sys: ref<LFBreach>, npc: ref<NPCPuppet>, phase: Int32, spot: Vector4, opt entry: Vector4) -> Void {
        if !IsDefined(npc) {
            return;
        }
        let alive: Bool = npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc);
        let game: GameInstance = npc.GetGame();
        let now: Float = EngineTime.ToFloat(GameInstance.GetSimTime(game));
        if phase == 3 {
            if IsDefined(sys) {
                LFPursuit.Chain(sys, npc, now);   // (03:20) between blinks of a chain
            }
            return;
        }
        if phase == 1 && alive {
            LFDuel.Stop(npc, npc.m_lfBlinkCmd);
            npc.m_lfBlinkCmd = null;
            let player: ref<PlayerPuppet> = GetPlayer(game);
            let face: Vector4 = npc.GetWorldForward();
            if IsDefined(player) {
                let vp: Vector4 = player.GetWorldPosition();
                face = new Vector4(vp.X - spot.X, vp.Y - spot.Y, 0.0, 0.0);
            }
            // (19:20) she may have turned since the spot was chosen: it must still be in her view
            if IsDefined(sys) && IsDefined(player) && !LFSeen.InView(sys, game, spot) {
                let again: Vector4;
                if LFSeen.Spot(sys, npc, player.GetWorldPosition(), 0, 6.0, MaxF(8.0, MinF(25.0, LFPursuit.Reach(sys, npc))), again) {
                    spot = again;
                    face = new Vector4(player.GetWorldPosition().X - spot.X, player.GetWorldPosition().Y - spot.Y, 0.0, 0.0);
                    sys.lfPvBlinkTurned += 1;
                } else {
                    sys.lfPvBlinkDropped += 1;
                    LFPursuit.Step(sys, npc, 2, spot);   // nowhere she would see it: it stays where it is (the landing's clean-up runs)
                    return;
                }
            }
            // (19:50, the player: "coming from some side ... with its trail so user 100% see it"; "path trails ... from the
            // bottom, up, to the roof") Look.reds: its entry point beside the spot, the way it came drawn, then phase 6
            let entry: Vector4 = spot;
            npc.m_lfLookDashed = IsDefined(sys) && sys.lookDashIn && LFLook.Entry(sys, npc, spot, npc.m_lfChainSide, entry);
            npc.m_lfLookKind = 0;
            let wait: Float = 0.0;
            if IsDefined(sys) && sys.lookPath {
                npc.m_lfLookKind = LFLook.Path(sys, npc, npc.GetWorldPosition(), entry, spot, 0.35);
                wait = npc.m_lfLookKind > 0 ? 0.35 : 0.0;
            }
            let go: ref<LFBlinkStep> = new LFBlinkStep();
            go.sys = sys;
            go.npc = npc;
            go.phase = 6;
            go.spot = spot;
            go.entry = entry;
            GameInstance.GetDelaySystem(game).DelayCallback(go, MaxF(0.01, wait), true);
            return;
        }
        if phase == 6 && alive {
            // (19:50) the teleport: to its entry point and a sprint in with its trail, else straight onto the spot
            let player: ref<PlayerPuppet> = GetPlayer(game);
            let to: Vector4 = npc.m_lfLookDashed ? entry : spot;
            let face: Vector4 = new Vector4(spot.X - entry.X, spot.Y - entry.Y, 0.0, 0.0);
            if !npc.m_lfLookDashed && IsDefined(player) {
                face = new Vector4(player.GetWorldPosition().X - spot.X, player.GetWorldPosition().Y - spot.Y, 0.0, 0.0);
            }
            GameInstance.GetTeleportationFacility(game).Teleport(npc, to, Vector4.ToRotation(face));
            if npc.m_lfLookDashed && IsDefined(sys) {
                LFLook.Emerge(sys, npc, entry, npc.m_lfLookKind);
                npc.m_lfBlinkCmd = LFDuel.Move(npc, spot, 0.8);
                let limit: Float = Vector4.Distance(entry, spot) / (6.0 * sys.lookDashSpeed) + 0.5;
                if npc.HasIndividualTimeDilation(n"LF_Duel") {
                    LFStrike.GiveBack(npc);
                }
                if !LFCe.Sandy(npc) {
                    npc.SetIndividualTimeDilation(n"LF_Duel", sys.lookDashSpeed, (limit + 0.2) * sys.lookDashSpeed);
                }
                LFLook.TrailOn(sys, npc, now + limit + 0.3);
                npc.m_lfLookUntil = now + limit;
                sys.lfLookDashed += 1;
                LFPursuit.Step(sys, npc, 4, spot);
                return;
            }
            if IsDefined(sys) {
                sys.lfLookStraight += 1;
                LFLook.TrailOn(sys, npc, now + 0.6);
            }
            LFPursuit.Step(sys, npc, 5, spot);
            return;
        }
        if phase == 4 && alive {
            // (19:50) the dash in: until it is on its spot or its time is up
            if Vector4.Distance2D(npc.GetWorldPosition(), spot) > 1.5 && now < npc.m_lfLookUntil {
                let tick: ref<LFBlinkStep> = new LFBlinkStep();
                tick.sys = sys;
                tick.npc = npc;
                tick.phase = 4;
                tick.spot = spot;
                GameInstance.GetDelaySystem(game).DelayCallback(tick, 0.1, true);
                return;
            }
            LFPursuit.Step(sys, npc, 5, spot);
            return;
        }
        if phase == 5 && alive {
            // (19:50) it appears: short of its spot by more than 3 m (blocked on the way), it is put on it
            LFDuel.Stop(npc, npc.m_lfBlinkCmd);
            npc.m_lfBlinkCmd = null;
            let here: Vector4 = npc.GetWorldPosition();
            let player: ref<PlayerPuppet> = GetPlayer(game);
            if Vector4.Distance2D(here, spot) > 3.0 || AbsF(here.Z - spot.Z) > 2.0 {
                let face: Vector4 = npc.GetWorldForward();
                if IsDefined(player) {
                    face = new Vector4(player.GetWorldPosition().X - spot.X, player.GetWorldPosition().Y - spot.Y, 0.0, 0.0);
                }
                GameInstance.GetTeleportationFacility(game).Teleport(npc, spot, Vector4.ToRotation(face));
                here = spot;
            } else {
                LFFace.Turn(sys, npc, player, true);   // (2026-12-07) the dash in ended facing along its run: turned to her
            }
            if npc.m_lfLookDashed && npc.HasIndividualTimeDilation(n"LF_Duel") {
                LFStrike.GiveBack(npc);
            }
            if IsDefined(sys) {
                LFLook.Appear(sys, npc, here, npc.m_lfLookKind);
            }
            npc.m_lfBlinkAt = now;   // its rounds count from the landing
            let next: ref<LFBlinkStep> = new LFBlinkStep();
            next.sys = sys;
            next.npc = npc;
            next.phase = 2;
            next.spot = spot;
            GameInstance.GetDelaySystem(game).DelayCallback(next, IsDefined(sys) ? sys.lookAppearTime : 0.4, true);
            return;
        }
        // phase 2, or it went down / away on the way: the trail ends, its own time back
        LFDuel.Stop(npc, npc.m_lfBlinkCmd);
        npc.m_lfBlinkCmd = null;
        npc.m_lfBlinkBusy = false;
        if !npc.IsAttached() {
            return;
        }
        GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"fx_sandevistan_loop");
        GameObjectEffectHelper.BreakEffectLoopEvent(npc, n"fx_sandevistan_center");   // (16:15, review) a loop in the game's data too
        LFLook.Shimmer(npc, false);   // (19:50) also when it was dropped or went down on the way
        if npc.HasIndividualTimeDilation(n"LF_Duel") {
            LFStrike.GiveBack(npc);
        }
        if !IsDefined(sys) {
            return;
        }
        if !alive {
            LFPursuit.ChainEnd(sys, npc, 3, now);
            return;
        }
        LFStrike.Snap(sys, npc);
        if npc.m_lfChainOn {
            LFPursuit.Again(sys, npc, LFPursuit.Gap(sys, npc));   // (03:20) the chain looks again after its gap
        }
        let i: Int32 = LFDuel.Index(sys, npc);
        if i >= 0 {
            sys.duelStep[i] = 0;
            sys.duelStepUntil[i] = now + 0.2;
            sys.duelSeenAt[i] = now;
            sys.duelRestUntil[i] = MaxF(sys.duelRestUntil[i], now + 1.2);   // it fires before it dodges
            npc.m_lfKeepSince = 0.0;
        } else {
            LFDuel.Start(sys, npc, 5, now);
        }
    }

    // on one of our orders while it blinks (LFOrders); 2 s at most, should a step never come (a load)
    // ================================================================ 10c (2026-12-07): P6 move up, P7 the arrival push
    // P6: while she relocates and someone saw her in the last 1.5 s, up to pursuitUpMax enemies per relocation that are
    // far behind (pursuitUpFar, 25 m+), have no line on her, hold a gun that is not a sniper's and are on no order make ONE
    // bound of 6..pursuitUpLen m toward where she will land (the newest landing guess, else 1.5 s of her velocity) - to a
    // navmesh point that keeps a wall between it and her if one is within 3 m of the line, else plain. A sprint, time limit
    // run / 5 + 1 s (at most 4). It stops when she stops (no running into her new aim), when her camera comes within
    // pursuitUpView of it with a line, when it arrives or its time is up. A line on her at the end: its first round sooner.
    // At most 2 queried per second (3 nav points + 3 rays each).
    private static func MoveUp(sys: ref<LFBreach>, player: ref<PlayerPuppet>, vPos: Vector4, now: Float) -> Void {
        if sys.pvUpRel != sys.pvStartT {
            sys.pvUpRel = sys.pvStartT;
            sys.pvUpN = 0;
            sys.pvUpNoted = false;
        }
        if sys.pvUpN >= sys.pursuitUpMax || LFOrders.Full(sys) {
            return;
        }
        let game: GameInstance = player.GetGame();
        let land: Vector4;
        let g: Int32 = ArraySize(sys.pvGuess);
        if g > 0 && now - sys.pvGuessT[g - 1] < 1.0 {
            land = sys.pvGuess[g - 1];
        } else {
            land = new Vector4(vPos.X + sys.pvVel.X * 1.5, vPos.Y + sys.pvVel.Y * 1.5, vPos.Z, 1.0);
        }
        let cand: array<wref<NPCPuppet>>;
        let score: array<Float>;
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && !npc.IsMechanical() && !npc.IsDrone()
                && LFWounded.State(sys, npc) == 0 && !LFOrders.Busy(sys, npc) {
                let style: Int32 = LFDuel.Style(npc);
                let np: Vector4 = npc.GetWorldPosition();
                let d: Float = Vector4.Distance(np, vPos);
                if (style == 1 || style == 2) && d >= sys.pursuitUpFar && d <= 90.0 && LFDuel.HealthShare(npc) >= 0.4
                    && LFStrike.Blocked(game, np, vPos) {
                    let tier: Int32 = LFDuel.Tier(npc);
                    ArrayPush(cand, npc);
                    ArrayPush(score, Cast<Float>(tier) * 1000.0 + d);   // chrome and rank first, the farthest behind first
                }
            }
        }
        if ArraySize(cand) == 0 {
            if !sys.pvUpNoted {
                sys.pvUpNoted = true;
                sys.lfPvUpNone += 1;
            }
            return;
        }
        let tries: Int32 = 0;
        let sent: Int32 = 0;
        while tries < 2 && ArraySize(cand) > 0 && sys.pvUpN < sys.pursuitUpMax {
            let best: Int32 = 0;
            let k: Int32 = 1;
            while k < ArraySize(cand) {
                if score[k] > score[best] {
                    best = k;
                }
                k += 1;
            }
            let npc: ref<NPCPuppet> = cand[best];
            ArrayErase(cand, best);
            ArrayErase(score, best);
            tries += 1;
            let spot: Vector4;
            let run: Float;
            let covered: Bool;
            if IsDefined(npc) && LFPursuit.UpSpot(sys, npc, land, vPos, now, spot, run, covered) {
                let cmd: ref<AIMoveToCommand> = LFDuel.Move(npc, spot, 0.8);
                if IsDefined(cmd) {
                    ArrayPush(sys.upNpc, npc);
                    ArrayPush(sys.upCmd, cmd);
                    ArrayPush(sys.upUntil, now + MinF(4.0, run / 5.0 + 1.0));
                    ArrayPush(sys.upStart, now);
                    ArrayPush(sys.upSpot, spot);
                    ArrayPush(sys.upFrom, npc.GetWorldPosition());
                    ArrayPush(sys.upCover, covered);
                    sys.pvUpN += 1;
                    sys.lfPvUpSent += 1;
                    if covered {
                        sys.lfPvUpCover += 1;
                    }
                    sent += 1;
                }
            }
        }
        if sent == 0 && !sys.pvUpNoted {
            sys.pvUpNoted = true;
            sys.lfPvUpNoSpot += 1;
        }
    }

    // one bound toward the landing: straight on, 3 m left, 3 m right - the first point behind a wall from her wins
    private static func UpSpot(sys: ref<LFBreach>, npc: ref<NPCPuppet>, land: Vector4, vPos: Vector4, now: Float, out spot: Vector4, out run: Float, out covered: Bool) -> Bool {
        let game: GameInstance = npc.GetGame();
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        if !IsDefined(nav) {
            return false;
        }
        let np: Vector4 = npc.GetWorldPosition();
        let dx: Float = land.X - np.X;
        let dy: Float = land.Y - np.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        let step: Float = MinF(sys.pursuitUpLen, len - 4.0);
        if step < 6.0 {
            return false;   // near where she lands already: its own AI has her
        }
        let ux: Float = dx / len;
        let uy: Float = dy / len;
        let offs: array<Float> = [ 0.0, 3.0, -3.0 ];
        let plain: Bool = false;
        let plainSpot: Vector4;
        let plainRun: Float;
        for off in offs {
            let want: Vector4 = new Vector4(np.X + ux * step - uy * off, np.Y + uy * step + ux * off, np.Z, 1.0);
            let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 2.0, npc);
            if Equals(found.status, worldNavigationRequestStatus.OK) && AbsF(found.point.Z - np.Z) <= 1.5 {
                let r: Float = Vector4.Distance(np, found.point);
                if r >= 5.0 && r <= sys.pursuitUpLen + 3.0 && !LFKillZone.Blocks(sys, np, found.point, now) {
                    if LFStrike.Blocked(game, found.point, vPos) {
                        spot = found.point;
                        run = r;
                        covered = true;
                        return true;
                    }
                    if !plain {
                        plain = true;
                        plainSpot = found.point;
                        plainRun = r;
                    }
                }
            }
        }
        if !plain {
            return false;
        }
        spot = plainSpot;
        run = plainRun;
        covered = false;
        return true;
    }

    public static func Upping(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        for c in sys.upNpc {
            if c == npc {
                return true;
            }
        }
        return false;
    }

    // the 0.1 s tick (LFBreach.DuelTick): 0 arrived, 1 time up, 2 she stopped, 3 under her aim, 4 down
    public static func Ups(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if ArraySize(sys.upNpc) == 0 {
            return;
        }
        if !sys.pursuitUp {
            LFPursuit.RecallUps(sys);
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let i: Int32 = ArraySize(sys.upNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.upNpc[i];
            let why: Int32 = -1;
            if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || LFWounded.State(sys, npc) != 0 {
                why = 4;
            } else {
                let pos: Vector4 = npc.GetWorldPosition();
                if !LFDuel.Running(npc, sys.upCmd[i]) || Vector4.Distance(pos, sys.upSpot[i]) <= 1.2 {
                    why = 0;
                } else if !sys.pvMoving {
                    why = 2;
                } else if now >= sys.upUntil[i] {
                    why = 1;
                } else if LFSeen.Facing(game, pos, sys.pursuitUpView) && !LFStrike.Blocked(game, pos, vPos) {
                    why = 3;
                }
            }
            if why >= 0 {
                LFPursuit.UpEnd(sys, i, why, player, now);
            }
            i -= 1;
        }
    }

    private static func UpEnd(sys: ref<LFBreach>, i: Int32, why: Int32, player: ref<PlayerPuppet>, now: Float) -> Void {
        let npc: ref<NPCPuppet> = sys.upNpc[i];
        let cmd: ref<AIMoveToCommand> = sys.upCmd[i];
        let spot: Vector4 = sys.upSpot[i];
        let from: Vector4 = sys.upFrom[i];
        let start: Float = sys.upStart[i];
        let covered: Bool = sys.upCover[i];
        ArrayErase(sys.upNpc, i);
        ArrayErase(sys.upCmd, i);
        ArrayErase(sys.upUntil, i);
        ArrayErase(sys.upStart, i);
        ArrayErase(sys.upSpot, i);
        ArrayErase(sys.upFrom, i);
        ArrayErase(sys.upCover, i);
        if ArraySize(sys.lfPvUpEnd) < 5 {
            ArrayResize(sys.lfPvUpEnd, 5);
        }
        sys.lfPvUpEnd[Max(0, Min(4, why))] += 1;
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() {
            return;
        }
        LFDuel.Stop(npc, cmd);
        let vPos: Vector4 = player.GetWorldPosition();
        let pos: Vector4 = npc.GetWorldPosition();
        let line: Bool = why != 4 && !LFStrike.Blocked(player.GetGame(), pos, vPos);
        if line {
            sys.lfPvUpLine += 1;
            LFStrike.Snap(sys, npc);
        }
        if !sys.pursuitLog {
            return;
        }
        let ends: array<String> = [ "arrived", "time up", "she stopped", "under her aim", "down" ];
        sys.Event("move-up: " + LFPursuit.Who(sys, npc) + ", ran " + FloatToStringPrec(Vector4.Distance(from, pos), 1) + " of " + FloatToStringPrec(Vector4.Distance(from, spot), 1)
            + " m in " + FloatToStringPrec(MaxF(0.0, now - start), 1) + " s to a spot " + (covered ? "behind a wall" : "in the open") + ", ended: " + ends[Max(0, Min(4, why))]
            + "; a line on her " + (line ? "yes" : "no") + ", her distance " + IntToString(RoundF(Vector4.Distance(pos, vPos))) + " m");
    }

    public static func RecallUps(sys: ref<LFBreach>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(sys.upNpc) {
            let npc: ref<NPCPuppet> = sys.upNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                LFDuel.Stop(npc, sys.upCmd[i]);
            }
            i += 1;
        }
        ArrayClear(sys.upNpc);
        ArrayClear(sys.upCmd);
        ArrayClear(sys.upUntil);
        ArrayClear(sys.upStart);
        ArrayClear(sys.upSpot);
        ArrayClear(sys.upFrom);
        ArrayClear(sys.upCover);
    }

    // P7: the factor on the breach's hold at her new spot (Breach.reds) - by doctrine and the squad's temperaments
    public static func Arrival(sys: ref<LFBreach>, doctrine: String, bold: Int32, careful: Int32, fighters: Int32) -> Float {
        if careful > bold || Equals(doctrine, "netrunner crew") {
            return sys.pursuitArriveCautious;
        }
        if Equals(doctrine, "drilled") || Equals(doctrine, "loud") || Equals(doctrine, "ex-military") || bold * 2 >= Max(1, fighters) {
            return sys.pursuitArriveFast;
        }
        return sys.pursuitArriveStreet;
    }

    private static func Line4(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfPvUpEnd) < 5 {
            ArrayResize(sys.lfPvUpEnd, 5);
        }
        return ", moves up " + IntToString(sys.lfPvUpSent) + " (behind a wall " + IntToString(sys.lfPvUpCover) + "; ended: arrived " + IntToString(sys.lfPvUpEnd[0])
            + ", time up " + IntToString(sys.lfPvUpEnd[1]) + ", she stopped " + IntToString(sys.lfPvUpEnd[2]) + ", under her aim " + IntToString(sys.lfPvUpEnd[3])
            + ", down " + IntToString(sys.lfPvUpEnd[4]) + "; a line at the end " + IntToString(sys.lfPvUpLine) + "; moves with nobody behind " + IntToString(sys.lfPvUpNone)
            + ", no spot " + IntToString(sys.lfPvUpNoSpot) + "), landings after a long run " + IntToString(sys.lfPvArrivals) + " (pushed by a breach "
            + IntToString(sys.lfPvArrivePush) + ", " + FloatToStringPrec(sys.lfPvArriveSecs / Cast<Float>(Max(1, sys.lfPvArrivePush)), 1) + " s after she landed)";
    }

    public static func Blinking(npc: ref<NPCPuppet>) -> Bool {
        return npc.m_lfBlinkBusy && EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame())) - npc.m_lfBlinkAt < 6.0;   // (19:50) vanish + path + dash + appear
    }

    private static func Line3(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfPvFleeWhy) < 6 {
            ArrayResize(sys.lfPvFleeWhy, 6);
        }
        if ArraySize(sys.lfPvChainEnd) < 9 {
            ArrayResize(sys.lfPvChainEnd, 9);
        }
        return ", blinks " + IntToString(sys.lfPvBlinks) + " (she fled: pulling away " + IntToString(sys.lfPvFleeWhy[1]) + ", changed level "
            + IntToString(sys.lfPvFleeWhy[2]) + ", above them " + IntToString(sys.lfPvFleeWhy[3]) + ", ran on with tails " + IntToString(sys.lfPvFleeWhy[4])
            + ", kept running " + IntToString(sys.lfPvFleeWhy[5]) + "; fired within 3 s " + IntToString(sys.lfPvBlinkFired) + " (first round after "
            + FloatToStringPrec(sys.lfPvBlinkFiredSum / Cast<Float>(Max(1, sys.lfPvBlinkFired)), 1) + " s), hits on her within 5 s " + IntToString(sys.lfPvBlinkHits)
            + ", moved on within 3 s " + IntToString(sys.lfPvBlinkMoved) + ", stood frozen " + IntToString(sys.lfPvBlinkFrozen) + "; fleeing with nobody to send "
            + IntToString(sys.lfPvBlinkNone) + ", no spot " + IntToString(sys.lfPvBlinkNoSpot) + ", landed below her roof " + IntToString(sys.lfPvBlinkBelow) + ", in her view: straight from her view " + IntToString(sys.lfPvBlinkView) + ", re-aimed as she turned " + IntToString(sys.lfPvBlinkTurned) + ", dropped (nowhere in view) " + IntToString(sys.lfPvBlinkDropped) + "; chases " + IntToString(sys.lfPvChases) + ", given up "
            + IntToString(sys.lfPvGaveUp) + "; chasers " + IntToString(sys.lfPvChains) + " (" + FloatToStringPrec(Cast<Float>(sys.lfPvChainBlinks) / Cast<Float>(Max(1, sys.lfPvChains)), 1)
            + " blinks each; ended: blinks used " + IntToString(sys.lfPvChainEnd[0]) + ", its time " + IntToString(sys.lfPvChainEnd[1]) + ", cloaked "
            + IntToString(sys.lfPvChainEnd[2]) + ", down " + IntToString(sys.lfPvChainEnd[3]) + ", squad gave up " + IntToString(sys.lfPvChainEnd[4])
            + ", she stayed to fight " + IntToString(sys.lfPvChainEnd[5]) + ", hurt " + IntToString(sys.lfPvChainEnd[6]) + ", unseen " + IntToString(sys.lfPvChainEnd[7]) + ", not free " + IntToString(sys.lfPvChainEnd[8]) + "; paused while she fought " + IntToString(sys.lfPvChainPaused)
            + ", went on when she ran again " + IntToString(sys.lfPvChainResumed) + "))";
    }

    // ---------------------------------------------------------------- the gait line
    public static func Line(sys: ref<LFBreach>) -> String {
        let n: Float = Cast<Float>(Max(1, sys.lfPvCount));
        let s: String = ", pursuit: relocations " + IntToString(sys.lfPvCount) + " (mean " + FloatToStringPrec(sys.lfPvDist / n, 1) + " m in "
            + FloatToStringPrec(sys.lfPvSecs / n, 1) + " s), enemy rounds at her on the way " + IntToString(sys.lfPvRounds) + " (on target "
            + IntToString(sys.lfPvOnTarget) + "), hits " + IntToString(sys.lfPvHits) + ", first round after she stopped "
            + FloatToStringPrec(sys.lfPvReacqSum / Cast<Float>(Max(1, sys.lfPvReacq)), 1) + " s (" + IntToString(sys.lfPvReacq) + "), none within 6 s "
            + IntToString(sys.lfPvLost) + ", landing guess off by " + FloatToStringPrec(sys.lfPvGuessSum / Cast<Float>(Max(1, sys.lfPvGuessN)), 1)
            + " m (" + IntToString(sys.lfPvGuessN) + "), duels kept through her move " + IntToString(sys.lfPvKept) + ", held to fire at the mover "
            + IntToString(sys.lfPvHeld) + ", snaps for the first with a line " + IntToString(sys.lfPvSnaps) + ", charge leaps "
            + IntToString(sys.lfPvCharge) + " (in a brawler rush " + IntToString(sys.lfPvChargeRush) + "), V high above them "
            + IntToString(sys.lfPvHigh) + " (navmesh under her " + IntToString(sys.lfPvHighMesh) + ", a path " + IntToString(sys.lfPvHighPath)
            + "), unseen enemies' idea of her position off by " + FloatToStringPrec(sys.lfPvGapSum / Cast<Float>(Max(1, sys.lfPvGapN)), 1)
            + " m (" + IntToString(sys.lfPvGapN) + ")" + LFPursuit.Line2(sys) + LFPursuit.Line3(sys) + LFPursuit.Line4(sys);
        return s;
    }
}

@addField(NPCPuppet)
public let m_lfKeepSince: Float;    // (12-06 02:22, item 10 P1) its duel kept past the far limit while V relocates, since

@addField(NPCPuppet)
public let m_lfPvSnapAt: Float;     // ... (P2) its first-line roll in the current relocation

@addField(NPCPuppet)
public let m_lfPvHeldAt: Float;     // ... (P2) counted as held to fire in the current relocation

@addField(NPCPuppet)
public let m_lfChargeCd: Bool;      // ... (P0) the game's ChargeAttack cooldown was running at the last look

@addField(NPCPuppet)
public let m_lfTailRel: Float;      // (12-06 02:55, 10b P8) the relocation of hers its legs count in
@addField(NPCPuppet)
public let m_lfTailLegs: Int32;
@addField(NPCPuppet)
public let m_lfTailOk: Int32;       // ... 0 not decided, 1 tails, 2 does not (this relocation)
@addField(NPCPuppet)
public let m_lfTailActive: Bool;
@addField(NPCPuppet)
public let m_lfTailNext: Float;     // ... rest after a pursuit
@addField(NPCPuppet)
public let m_lfTailTry: Float;
@addField(NPCPuppet)
public let m_lfTailRetarget: Float;
@addField(NPCPuppet)
public let m_lfTailStart: Float;
@addField(NPCPuppet)
public let m_lfTailD0: Float;
@addField(NPCPuppet)
public let m_lfTailFrom: Vector4;
@addField(NPCPuppet)
public let m_lfTailVFrom: Vector4;
@addField(NPCPuppet)
public let m_lfTailRounds: Int32;
@addField(NPCPuppet)
public let m_lfTailOn: Int32;
@addField(NPCPuppet)
public let m_lfTailHits: Int32;
@addField(NPCPuppet)
public let m_lfCutEnd: Float;       // (10b P5) when its cut-off ended
@addField(NPCPuppet)
public let m_lfCutCounted: Bool;
@addField(NPCPuppet)
public let m_lfBlinkAt: Float;      // (12-06 03:10, P9) when it was blinked to her
@addField(NPCPuppet)
public let m_lfBlinkPos: Vector4;
@addField(NPCPuppet)
public let m_lfBlinkChecked: Bool;
@addField(NPCPuppet)
public let m_lfBlinkCounted: Bool;
@addField(NPCPuppet)
public let m_lfBlinkNext: Float;    // ... its rest
@addField(NPCPuppet)
public let m_lfBlinkBusy: Bool;     // ... between take-off and landing
@addField(NPCPuppet)
public let m_lfBlinkCmd: ref<AIMoveToCommand>;   // ... its take-off dash

// (03:10) the blink's next step, in world time
public class LFBlinkStep extends DelayCallback {
    public let sys: wref<LFBreach>;
    public let npc: wref<NPCPuppet>;
    public let phase: Int32;
    public let spot: Vector4;
    public let entry: Vector4;   // (19:50) where it comes in from (phase 6)

    public func Call() -> Void {
        LFPursuit.Step(this.sys, this.npc, this.phase, this.spot, this.entry);
    }
}
@addField(NPCPuppet)
public let m_lfChainOn: Bool;       // (12-06 03:20, P9) a chain of blinks runs
@addField(NPCPuppet)
public let m_lfChainClass: Int32;   // ... 0 short, 1 middle, 2 long
@addField(NPCPuppet)
public let m_lfChainN: Int32;
@addField(NPCPuppet)
public let m_lfChainMax: Int32;
@addField(NPCPuppet)
public let m_lfChainStart: Float;
@addField(NPCPuppet)
public let m_lfChainUntil: Float;
@addField(NPCPuppet)
public let m_lfChainSide: Int32;
@addField(NPCPuppet)
public let m_lfChainPauseAt: Float; // (03:20) paused since: she stopped to fight
@addField(NPCPuppet)
public let m_lfChainFired: Int32;   // (16:15) blinks of this chain followed by a round
@addField(NPCPuppet)
public let m_lfChainHits: Int32;    // ... its hits on her
