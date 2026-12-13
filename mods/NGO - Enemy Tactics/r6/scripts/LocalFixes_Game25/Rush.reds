// Enemy tactics: brawler rush (2026-12-05). Part of "Local Fixes - Game 2.5 compatibility".
//
// The player, after an Animals gig in both profiles: "Enemies that have nothing to move are slow and not deadly, easy
// to avoid" - and the idea: "what if we make melee enemies use maximum speed to rush if no long ranged weapon".
// A review of the logs agreed: a brawler with no Sandevistan got almost nothing from any mod (no ticket to approach,
// walk-speed positioning moves, our own duel held it in place waiting for a shot it does not have).
//
// Who: an enemy of the counted squad with no gun in its hands - a blade, a bat, its fists (an Animal with nothing
// drawn counts too: they fight bare-handed) - rushFrom (4 m) to rushReach (30 m) from V, able to sprint, not maimed, not on another
// order of ours (a duel hands it over), not a boss with its own fight, not another mod's squad or fight.
// At most rushShare (half) of the squad's brawlers at once, at least one.
// What, on the duel's 0.1 s tick:
//   * a sprint at V herself (the order follows her, no start or stop animation) until it is rushRelease (2.5 m) from
//     her - there it lets go and its own attack fires (the game's and Combat Revolution's melee attack moves start at
//     2-4 m). Time limit 1.5 s + 1 s per 4 m, at most 10 s.
//   * zig-zag while her crosshair is on it: legs of ~3 m toward her and 1.5-2.5 m across her aim, mostly alternating;
//     straight at her again when she looks away. Never into a kill zone.
//   * Animals: their own time x rushJuice (1.25) for the rush and the first second after it (nothing when another
//     speed already holds the one slot - a Sandevistan, a Kerenzikov, another order).
// Then rushRest (3 s) before the same enemy rushes again.
// (2026-12-05 21:45, first session) Only at a V it sees with its own eyes, never while she is cloaked, and it gives up
// when it has not seen her for 1.5 s or she cloaks: the order follows V herself, so without this a rusher knew where
// an invisible V was (the main-profile Animals fight: 25 rushes, most while V was cloaked and nobody saw her). An
// unarmed Animal counts as a brawler only when it carries no gun at all.
// Log: the gait line - "brawler rush: ...". Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Brawler rush.

public abstract class LFRush {
    public static func Hooked() -> Bool {
        return true;
    }

    private static func Index(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Int32 {
        let i: Int32 = 0;
        while i < ArraySize(sys.rushNpc) {
            if sys.rushNpc[i] == npc {
                return i;
            }
            i += 1;
        }
        return -1;
    }

    public static func In(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFRush.Index(sys, npc) >= 0;
    }

    private static func Faction(npc: ref<NPCPuppet>) -> String {
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            return EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        return "";
    }

    // a gun in its hands now
    public static func HoldsGun(npc: ref<NPCPuppet>) -> Bool {
        let w: ref<WeaponObject> = GameObject.GetActiveWeapon(npc);
        if !IsDefined(w) {
            w = ScriptedPuppet.GetWeaponRight(npc);
        }
        return IsDefined(w) && !WeaponObject.IsMelee(w.GetItemID());
    }

    // a gun anywhere in its inventory (an Animal that has not drawn its shotgun yet)
    private static func CarriesGun(npc: ref<NPCPuppet>) -> Bool {
        let items: array<wref<gameItemData>>;
        if !GameInstance.GetTransactionSystem(npc.GetGame()).GetItemList(npc, items) {
            return false;
        }
        for it in items {
            if IsDefined(it) && RPGManager.IsItemWeapon(it.GetID()) && WeaponObject.IsRanged(it.GetID()) {
                return true;
            }
        }
        return false;
    }

    // no gun in its hands: a melee weapon, or an Animal with nothing drawn and no gun on it
    public static func Brawler(npc: ref<NPCPuppet>) -> Bool {
        if LFMeleeRush.HoldsMelee(npc) {
            return true;
        }
        if IsDefined(GameObject.GetActiveWeapon(npc)) || IsDefined(ScriptedPuppet.GetWeaponRight(npc)) {
            return false;
        }
        return Equals(LFRush.Faction(npc), "Animals") && !LFRush.CarriesGun(npc);
    }

    // its own eyes on V (the game's sense check)
    private static func Sees(npc: ref<NPCPuppet>, player: ref<PlayerPuppet>) -> Bool {
        let senses: ref<SenseComponent> = npc.GetSensesComponent();
        return IsDefined(senses) && senses.IsAgentVisible(player);
    }

    private static func Cam(game: GameInstance, out pos: Vector4, out fwd: Vector4) -> Bool {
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

    private static func OffAngle(camPos: Vector4, fwd: Vector4, p: Vector4) -> Float {
        let dx: Float = p.X - camPos.X;
        let dy: Float = p.Y - camPos.Y;
        let len: Float = SqrtF(dx * dx + dy * dy);
        if len < 0.01 {
            return 0.0;
        }
        return Rad2Deg(AcosF(ClampF((dx * fwd.X + dy * fwd.Y) / len, -1.0, 1.0)));
    }

    // ---------------------------------------------------------------- orders
    private static func Send(npc: ref<NPCPuppet>, cmd: ref<AIMoveToCommand>, near: Float) -> ref<AIMoveToCommand> {
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) {
            return null;
        }
        cmd.ignoreNavigation = false;
        cmd.ignoreInCombat = false;
        cmd.removeAfterCombat = true;
        cmd.alwaysUseStealth = false;
        cmd.movementType = moveMovementType.Sprint;
        cmd.useStart = false;
        cmd.useStop = false;
        cmd.desiredDistanceFromTarget = near;
        cmd.finishWhenDestinationReached = true;
        if !controller.SendCommand(cmd) {
            return null;
        }
        return cmd;
    }

    // straight at her: the order follows V herself
    private static func Follow(npc: ref<NPCPuppet>, player: ref<PlayerPuppet>, near: Float) -> ref<AIMoveToCommand> {
        let cmd: ref<AIMoveToCommand> = new AIMoveToCommand();
        AIPositionSpec.SetEntity(cmd.movementTarget, player);
        return LFRush.Send(npc, cmd, near);
    }

    private static func Leg(npc: ref<NPCPuppet>, to: Vector4) -> ref<AIMoveToCommand> {
        let world: WorldPosition;
        WorldPosition.SetVector4(world, to);
        let cmd: ref<AIMoveToCommand> = new AIMoveToCommand();
        AIPositionSpec.SetWorldPosition(cmd.movementTarget, world);
        return LFRush.Send(npc, cmd, 0.5);
    }

    private static func Stop(npc: ref<NPCPuppet>, cmd: ref<AIMoveToCommand>) -> Void {
        if !IsDefined(cmd) || !IsDefined(npc) {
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

    private static func Running(npc: ref<NPCPuppet>, cmd: ref<AIMoveToCommand>) -> Bool {
        if !IsDefined(cmd) {
            return false;
        }
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) {
            return false;
        }
        let state: AICommandState = controller.GetCommandState(cmd);
        return Equals(state, AICommandState.Enqueued) || Equals(state, AICommandState.Executing);
    }

    // ---------------------------------------------------------------- start (once a second, from the squad look)
    public static func Try(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if !sys.rushOn || LFPlaystyle.Cloaked(player) {
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let free: array<ref<NPCPuppet>>;
        let total: Int32 = 0;
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && LFRush.Brawler(npc) {
                total += 1;
                if !LFRush.In(sys, npc) && now >= npc.m_lfRushNext {
                    ArrayPush(free, npc);
                }
            }
        }
        let most: Int32 = Max(1, CeilF(sys.rushShare * Cast<Float>(total)));
        for npc in free {
            if ArraySize(sys.rushNpc) >= most {
                sys.lfRushCapped += 1;
                return;
            }
            LFRush.Start(sys, player, npc, vPos, now);
        }
    }

    private static func Start(sys: ref<LFBreach>, player: ref<PlayerPuppet>, npc: ref<NPCPuppet>, vPos: Vector4, now: Float) -> Bool {
        let d: Float = Vector4.Distance(npc.GetWorldPosition(), vPos);
        if d < sys.rushFrom || d > sys.rushReach {
            return false;
        }
        if npc.IsMechanical() || npc.IsDrone() || LFWounded.State(sys, npc) != 0 || LFDuel.Helping(sys, npc) || LFOrders.BusyOutsideDuel(sys, npc) {
            return false;
        }
        if GameInstance.GetStatsSystem(npc.GetGame()).GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.CanSprint) <= 0.0 {
            return false;
        }
        if !LFRush.Sees(npc, player) {
            return false;   // (21:45) only at a V it sees
        }
        // a duel hands its brawler over (its footwork stops here)
        let fromDuel: Bool = LFDuel.In(sys, npc);
        if fromDuel {
            LFDuel.Release(sys, npc);
        }
        let cmd: ref<AIMoveToCommand> = LFRush.Follow(npc, player, MaxF(sys.rushRelease - 0.3, 1.0));
        if !IsDefined(cmd) {
            npc.m_lfRushNext = now + 2.0;
            return false;
        }
        let limit: Float = MinF(1.5 + d / 4.0, 10.0);
        ArrayPush(sys.rushNpc, npc);
        ArrayPush(sys.rushCmd, cmd);
        ArrayPush(sys.rushUntil, now + limit);
        ArrayPush(sys.rushLeg, 0);
        ArrayPush(sys.rushLegUntil, now);
        ArrayPush(sys.rushSide, RandF() < 0.5 ? -1 : 1);
        ArrayPush(sys.rushTries, 0);
        ArrayPush(sys.rushSeenAt, now);
        sys.lfRushStarted += 1;
        if fromDuel {
            sys.lfRushFromDuel += 1;
        }
        // Animals: their own time a little faster for the rush (only when nothing else holds the one slot)
        if sys.rushJuice > 1.01 && !npc.HasIndividualTimeDilation() && !LFCe.Sandy(npc) && Equals(LFRush.Faction(npc), "Animals") {
            npc.SetIndividualTimeDilation(n"LF_Rush", sys.rushJuice, (limit + 1.0) * sys.rushJuice);
            sys.lfRushJuiced += 1;
        }
        TargetTrackingExtension.InjectThreat(npc, player);
        return true;
    }

    // ---------------------------------------------------------------- legs
    // a zig-zag leg: ~3 m toward her, 1.5-2.5 m across her aim; the other side when one has no room
    private static func Zig(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, vPos: Vector4, d: Float, now: Float) -> Bool {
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
        let fwd: Float = MinF(3.0, d - sys.rushRelease - 1.0);
        if fwd < 1.0 {
            return false;
        }
        let tries: array<Int32> = [ sys.rushSide[i], -sys.rushSide[i] ];
        for s in tries {
            let across: Float = RandRangeF(1.5, 2.5) * Cast<Float>(s);
            let want: Vector4 = new Vector4(from.X - dy * across + dx * fwd, from.Y + dx * across + dy * fwd, from.Z, 1.0);
            let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.0, npc);
            if Equals(found.status, worldNavigationRequestStatus.OK) && AbsF(found.point.Z - from.Z) <= 1.0 && Vector4.Distance(found.point, from) >= 1.0
                && !LFKillZone.Blocks(sys, found.point, vPos, now) {
                LFRush.Stop(npc, sys.rushCmd[i]);
                let cmd: ref<AIMoveToCommand> = LFRush.Leg(npc, found.point);
                if !IsDefined(cmd) {
                    return false;
                }
                sys.rushCmd[i] = cmd;
                sys.rushLeg[i] = 1;
                sys.rushLegUntil[i] = now + 0.65;
                sys.rushSide[i] = RandF() < 0.8 ? -s : s;   // mostly alternating, now and then the same side twice
                sys.lfRushZigs += 1;
                return true;
            }
        }
        return false;
    }

    private static func Straight(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, player: ref<PlayerPuppet>, now: Float) -> Bool {
        LFRush.Stop(npc, sys.rushCmd[i]);
        let cmd: ref<AIMoveToCommand> = LFRush.Follow(npc, player, MaxF(sys.rushRelease - 0.3, 1.0));
        sys.rushCmd[i] = cmd;
        sys.rushLeg[i] = 0;
        sys.rushLegUntil[i] = now + 0.25;
        return IsDefined(cmd);
    }

    // ---------------------------------------------------------------- the 0.1 s tick (the duel's)
    public static func Fast(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if ArraySize(sys.rushNpc) == 0 || !IsDefined(player) || !player.IsAttached() {
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let look: ref<NPCPuppet> = GameInstance.GetTargetingSystem(game).GetLookAtObject(player, true, false) as NPCPuppet;
        let camPos: Vector4;
        let fwd: Vector4;
        let hasCam: Bool = LFRush.Cam(game, camPos, fwd);
        let cloaked: Bool = LFPlaystyle.Cloaked(player);
        let i: Int32 = ArraySize(sys.rushNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.rushNpc[i];
            let why: Int32 = -1;   // 0 reached V, 1 out of time, 2 no way, 3 lost sight of V, 4 down, 5 drew a gun, 6 other, 7 weapon put away / changed
            if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) || LFWounded.State(sys, npc) != 0 {
                why = 4;
            } else if LFRush.HoldsGun(npc) {
                why = 5;
            } else if LFBossRule.OwnFight(npc) || ScriptedPuppet.IsBeingGrappled(npc) || LFCe.Busy(npc) {
                why = 6;
            } else if !LFRush.Brawler(npc) {
                why = 7;   // (22:20) split out of "other" (4 of 10 in the first main-profile session)
            } else if cloaked {
                why = 3;
            } else {
                if LFRush.Sees(npc, player) {
                    sys.rushSeenAt[i] = now;
                }
                let lost: Bool = now - sys.rushSeenAt[i] > 1.5;
                let pos: Vector4 = npc.GetWorldPosition();
                let d: Float = Vector4.Distance(pos, vPos);
                if d <= sys.rushRelease {
                    why = 0;
                } else if lost {
                    why = 3;
                } else if now >= sys.rushUntil[i] {
                    why = 1;
                } else {
                    let aimed: Bool = look == npc;
                    if !aimed && hasCam && LFRush.OffAngle(camPos, fwd, pos) <= 6.0 && !LFStrike.Blocked(game, pos, vPos) {
                        aimed = GameInstance.GetCameraSystem(game).IsInCameraFrustum(npc, 1.0, 0.75);
                    }
                    let zigNow: Bool = aimed && sys.rushZig && d > sys.rushRelease + 2.5;
                    let running: Bool = LFRush.Running(npc, sys.rushCmd[i]);
                    if sys.rushLeg[i] == 1 {
                        // a leg: until it is there or its time is up, then the next leg, or straight at her again
                        if !running || now >= sys.rushLegUntil[i] {
                            if !(zigNow && LFRush.Zig(sys, i, npc, vPos, d, now)) && !LFRush.Straight(sys, i, npc, player, now) {
                                why = 2;
                            }
                        }
                    } else if zigNow && now >= sys.rushLegUntil[i] {
                        LFRush.Zig(sys, i, npc, vPos, d, now);   // (no room: it stays on the straight run)
                    } else if !running {
                        sys.rushTries[i] += 1;
                        if sys.rushTries[i] > 3 || !LFRush.Straight(sys, i, npc, player, now) {
                            why = 2;
                        }
                    }
                }
            }
            if why >= 0 {
                LFRush.Drop(sys, i, why, now);
            }
            i -= 1;
        }
    }

    private static func Drop(sys: ref<LFBreach>, i: Int32, why: Int32, now: Float) -> Void {
        let npc: ref<NPCPuppet> = sys.rushNpc[i];
        if IsDefined(npc) && npc.IsAttached() {
            LFRush.Stop(npc, sys.rushCmd[i]);
            if npc.HasIndividualTimeDilation(n"LF_Rush") {
                if why == 0 && !npc.IsDead() {
                    npc.SetIndividualTimeDilation(n"LF_Rush", sys.rushJuice, sys.rushJuice);   // the juice carries into its first swing (1 s)
                } else {
                    LFStrike.GiveBack(npc);
                }
            }
            npc.m_lfRushNext = now + sys.rushRest;
        }
        if ArraySize(sys.lfRushEnded) < 8 {
            ArrayResize(sys.lfRushEnded, 8);
        }
        sys.lfRushEnded[why] += 1;
        ArrayErase(sys.rushNpc, i);
        ArrayErase(sys.rushCmd, i);
        ArrayErase(sys.rushUntil, i);
        ArrayErase(sys.rushLeg, i);
        ArrayErase(sys.rushLegUntil, i);
        ArrayErase(sys.rushSide, i);
        ArrayErase(sys.rushTries, i);
        ArrayErase(sys.rushSeenAt, i);
    }

    // ---------------------------------------------------------------- end of fight / load / switched off
    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(sys.rushNpc) {
            let npc: ref<NPCPuppet> = sys.rushNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                LFRush.Stop(npc, sys.rushCmd[i]);
                if npc.HasIndividualTimeDilation(n"LF_Rush") {
                    LFStrike.GiveBack(npc);
                }
            }
            i += 1;
        }
        ArrayClear(sys.rushNpc);
        ArrayClear(sys.rushCmd);
        ArrayClear(sys.rushUntil);
        ArrayClear(sys.rushLeg);
        ArrayClear(sys.rushLegUntil);
        ArrayClear(sys.rushSide);
        ArrayClear(sys.rushTries);
        ArrayClear(sys.rushSeenAt);
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfRushEnded) < 8 {
            ArrayResize(sys.lfRushEnded, 8);
        }
        return ", brawler rush: started " + IntToString(sys.lfRushStarted) + " (taken from a duel " + IntToString(sys.lfRushFromDuel) + "), now "
            + IntToString(ArraySize(sys.rushNpc)) + ", reached V " + IntToString(sys.lfRushEnded[0]) + ", out of time " + IntToString(sys.lfRushEnded[1])
            + ", no way " + IntToString(sys.lfRushEnded[2]) + ", lost sight of V " + IntToString(sys.lfRushEnded[3]) + ", down " + IntToString(sys.lfRushEnded[4])
            + ", drew a gun " + IntToString(sys.lfRushEnded[5]) + ", other " + IntToString(sys.lfRushEnded[6]) + ", weapon put away / changed " + IntToString(sys.lfRushEnded[7]) + ", zig-zag legs " + IntToString(sys.lfRushZigs)
            + ", Animals sped up " + IntToString(sys.lfRushJuiced) + ", held by the share " + IntToString(sys.lfRushCapped) + ", duel melee at contact (no dodge) "
            + IntToString(sys.lfDuelMeleeClose);
    }
}

@addField(NPCPuppet)
public let m_lfRushNext: Float;
