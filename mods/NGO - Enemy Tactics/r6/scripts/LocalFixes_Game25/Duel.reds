// Enemy techniques: duel mode (2026-12-05, Combat Evolved transition phases 2 + 3). Part of "Local Fixes - Game 2.5
// compatibility".
//
// The player: "close combat and profile-1-Oda rapid movement, crosshair avoidance as a basic enemy footwork when in duel
// mode". Agreed point by point on 2026-12-05 18:15 (Transition to Combat Evolved - plan.md, "Phase 2 + 3 together").
//
// Who: an enemy of the counted squad - gunman or melee - that V's crosshair lands on (the game's look-at target, or a
// few degrees off with nothing between), that V fires at, or that is within duelNear metres with a clear line to her.
// Not: a boss with its own fight, a drone or mech, the maimed, another mod's squad, one on another of our orders, one
// Combat Evolved has on its own order (it waits for that order to end). No cap on how many duel at once.
// What, on its own 0.1 s tick while a fight is on (Oda's fight reduced to footwork, oda_boss.tweak):
//   * crosshair avoidance - once her aim has rested on it for its reaction time (by rank: elite / officer / chrome
//     0.15 s, regular 0.25 s, rookie 0.4 s; x0.85-1.3 random), it dodges: part of the time the game's own dodge (the
//     dive; the Kerenzikov slide for Kerenzikov owners), otherwise a quick hop of ours (1.5-4 m, a sprint with no start
//     or stop animation - Oda's own dash trick) with a burst of its own time: Sandevistan running x3, Kerenzikov x1.6,
//     everyone else by rank x1.2 / x1.3 / x1.4. A game dodge that did not move it is followed at once by our hop.
//   * Oda's rhythm, longer - a short burst of fire after each dodge (it fires on its own), the next dodge when her aim
//     finds it again; up to 4 / 5 / 6 dodges in a row (rookie / regular / elite; Oda 3), then a gap of 4 / 3.5 / 3 s.
//   * where each dodge goes - across her aim (zig-zag, now and then the same side twice, the other side when one has
//     no room), plus a part toward her (bold - Combat Evolved's nerve -, melee, out of its weapon's range, V busy
//     reloading / healing / hacking) or away (hurt, shaken, too close for its weapon). Never into a kill zone.
//     Weapon range: shotgun / SMG 4-8 m, rifles / pistols 8-18 m, sniper / precision 15-40 m.
//   * melee: the dodges always gain ground (mostly forward, little across); a committed lunge (a sprint at her with a
//     burst) when she is busy, looks away or aims at it - Sandevistan owners from 15 m, others from 8 m; within 4 m no
//     dodge at all (its own attack goes). A melee breacher may duel. With the brawler rush on (Rush.reds), the rush
//     takes brawlers over from 4 m out.
//   * behind V: a share of duellists (melee 25 %, others 10 %, decided per duel) runs for her back when her camera
//     leaves it (Blindside.reds' spot and run, implants or not).
//   * helpers: a teammate within 25 m of a duellist that is not fighting her itself yet runs to a spot with a line on
//     her 50-100 deg around her from the duellist (crossfire). Helpers count toward the 40 % orders share; duellists do
//     not.
// Ends: V out of its sight 3 s, regular cover 1.5 s, behind-V took it, dead / defeated / gone.
// The duel absorbs "out of her line" (Discipline.reds), "dash and fire" (Weave.reds) and the crosshair sidestep
// (Evade.reds) for its enemies: they ask LFOrders.Busy, which counts duellists.
// Log: the gait line - "duel: ...". Switch and numbers: Settings -> Mods -> NGO - Enemy Tactics -> Duel.
//
// Second build (2026-12-05 23:00, the player: "harder to kill is not more bullets, but harder to catch ... 0 pointless /
// defenceless positions"):
//   * no idle stand - a duellist (not melee) that has stood duelIdle (0.6 s) without a move or a round at V, or 2.5x
//     that long in one spot while firing, takes a strafe leg of 1.2-2.5 m across her line, walking or running and
//     FACING her (the move order's facing target), toward its weapon's range; with a wall between, the side that
//     opens a line. Her aim on it for its reaction time ends the leg (the dodge decides). Unknown until played:
//     whether an enemy fires while on our move order - the log counts legs it fired in and its rounds during legs.
//   * the game's / Much Better AI's strafes (they move with the gun up and fire) come x duelStrafeScale (0.4) as often
//     for a duellist (MbaiBridge.reds); only Much Better AI's hop is held (duelMbaiHold).
//   * snap dodges - V's shot with her aim on it or within duelShotAngle (8 deg), or a hit taken: a dodge at once, no
//     reaction time, no wait for its own shot. Her shot: rookie 35 %, regular 65 %, elite 100 %; a hit: elite 100 %,
//     regular 50 %, rookies flinch. 0.8 s apart per enemy; not a melee enemy at contact range.
//   * the per-duel log: one "duel:" line in tactics_log.txt per duel - who (faction, rank, weapon, chrome, nerve), what
//     started it and from how far, how long, why it ended (lost V, cover, gone, sent behind V, dead, defeated, maimed,
//     its own fight, the rush took it, fight over), how long her aim was on it, how long it stood idle, its hops, game
//     dodges, lunges, strafe legs and snap dodges, its rounds at V (on target) and hits on her, her hits on it.
//
// The duel's reach (2026-12-06, the player: "widen the criteria"; before, 8-20 % of fighter time was in a duel):
//   * also starts for an enemy that fired at V in the last duelEngagedWindow (3 s) with a clear line, within
//     duelEngagedRange (35 m) - once a second with the 'near' check; 'near' itself 25 m (was 15)
//   * 'aimed at' 6 deg (was 4) and never narrower than duelAimWidth (1 m) either side of her line - at close range
//     4 deg was a third of a metre, the width of an arm
//   * it ends after duelLostTime (8 s, was 3) without a line on her - a duellist that ducks out stays one, to come back
//     (items 5, 7) - or once it is farther than duelFar (45 m) and her aim has left it for 2 s (end reason 10)
//   * (01:35, first play: 'its fire' started 0 of 37) a round at V in the last second counts as a line on her - the
//     raycast from its chest to hers is blocked by the low cover she crouches behind while it still hits her. So an
//     enemy firing at her starts a duel without the raycast, a duellist firing at her has not 'lost' her, and a
//     teammate firing at her may be sped by the two-on-one. The gait line counts, once a second, why each fighter is
//     not in a duel.
//   * (02:10, second play: commit rushes 6, none fired within 1.5 s, 'no spot' 7; two-on-one 'nobody' 32) the commit
//     rush still asked the raycast twice - to start (V reloading behind low cover = 'wall') and for its spot. Both now
//     take a round at her in the last 1.5 s as the line. After the rush it stands 1.5 s (was 1.0) to fire; the log
//     counts rounds within 3 s and rushes that ended with no line. Two-on-one says why nobody was picked.
//   * (02:22, item 10 first part - Pursuit.reds) while she relocates a duel is kept past the far limit (P1), and a
//     gun-holding duellist with a line on her keeps its gun on her: no commit rush, run behind her or strafe leg (P2).
//     The 'too far' tally is split: enemies whose fight is with someone else are counted apart.
//
// Phase 4, items 6 and 9 (2026-12-06; items 4 skipped by the player):
//   * 6 commit-rush - V reloads, heals, starts a hack (Punish.reds' stamp, 2 s) or runs her Sandevistan: a gunman duellist
//     (shotgun / SMG, rifle / pistol - not a sniper) sprints to its weapon's close range (4.5 m / 8 m), at most 10 m, with a
//     burst of its own time (Sandevistan owners x duelSandySpeed), and fires from the end of it: no aim dodge for 1 s, its
//     first round sooner (LFStrike.Snap). Bold ones (nerve's boldness >= 0.6) and elites always, others duelCommitChance;
//     not when hurt or shaken; one try per duelCommitRest per enemy. Already that close: it stays and fires.
//   * 9 two-on-one - her aim settles on a duellist (on it for the duellist's reaction time): up to duelPinCount teammates
//     with a line on her, at least duelPinAngle off her aim, not on another order of ours, get duelPinTime of their own
//     time x duelPinSpeed and V as their target: they turn and fire while she tracks the one. Squad-wide rest duelPinRest.
//     The plan said "hold fire until"; nothing lets a script hold an enemy's fire - this only makes the punish come sooner.

public class LFDuelTick extends DelayCallback {
    public let sys: wref<LFBreach>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.DuelTick(this.gen);
        }
    }
}

public abstract class LFDuel {
    public static func Hooked() -> Bool {
        return true;
    }

    public static func Index(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Int32 {
        let i: Int32 = 0;
        while i < ArraySize(sys.duelNpc) {
            if sys.duelNpc[i] == npc {
                return i;
            }
            i += 1;
        }
        return -1;
    }

    public static func In(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        return LFDuel.Index(sys, npc) >= 0;
    }

    public static func Helping(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        let i: Int32 = 0;
        while i < ArraySize(sys.helpNpc) {
            if sys.helpNpc[i] == npc {
                return true;
            }
            i += 1;
        }
        return false;
    }

    // ---------------------------------------------------------------- small readers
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

    // (12-06) 'aimed at': duelAimAngle, but never narrower than duelAimWidth metres either side of her line
    private static func AimCone(sys: ref<LFBreach>, camPos: Vector4, p: Vector4) -> Float {
        let dist: Float = MaxF(1.0, Vector4.Distance(camPos, p));
        return MaxF(sys.duelAimAngle, Rad2Deg(AtanF(sys.duelAimWidth, dist)));
    }

    // 0 rookie, 1 regular, 2 elite / officer / chrome
    public static func Tier(npc: ref<NPCPuppet>) -> Int32 {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let id: StatsObjectID = Cast<StatsObjectID>(npc.GetEntityID());
        if stats.GetStatValue(id, gamedataStatType.HasSandevistan) > 0.0 || stats.GetStatValue(id, gamedataStatType.HasKerenzikov) > 0.0 {
            return 2;
        }
        let r: gamedataNPCRarity = npc.GetNPCRarity();
        if Equals(r, gamedataNPCRarity.Trash) || Equals(r, gamedataNPCRarity.Weak) {
            return 0;
        }
        if Equals(r, gamedataNPCRarity.Normal) {
            return 1;
        }
        return 2;
    }

    // 1 Sandevistan running, 2 Kerenzikov, 0 neither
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

    // 0 melee, 1 shotgun / SMG, 2 rifles / pistols / the rest, 3 sniper / precision
    public static func Style(npc: ref<NPCPuppet>) -> Int32 {
        if LFMeleeRush.HoldsMelee(npc) {
            return 0;
        }
        let weapon: ref<WeaponObject> = ScriptedPuppet.GetWeaponRight(npc);
        if !IsDefined(weapon) {
            return 0;
        }
        let k: gamedataItemType = RPGManager.GetItemType(weapon.GetItemID());
        if Equals(k, gamedataItemType.Wea_Shotgun) || Equals(k, gamedataItemType.Wea_ShotgunDual) || Equals(k, gamedataItemType.Wea_SubmachineGun) {
            return 1;
        }
        if Equals(k, gamedataItemType.Wea_SniperRifle) || Equals(k, gamedataItemType.Wea_PrecisionRifle) {
            return 3;
        }
        return 2;
    }

    private static func BandLow(style: Int32) -> Float {
        if style == 0 { return 0.0; }
        if style == 1 { return 4.0; }
        if style == 2 { return 8.0; }
        return 15.0;
    }

    public static func BandHigh(style: Int32) -> Float {
        if style == 0 { return 2.0; }
        if style == 1 { return 8.0; }
        if style == 2 { return 18.0; }
        return 40.0;
    }

    public static func HealthShare(npc: ref<NPCPuppet>) -> Float {
        return GameInstance.GetStatPoolsSystem(npc.GetGame()).GetStatPoolValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatPoolType.Health, true) / 100.0;
    }

    // V reloaded, healed or started a hack in the last 2 s (Punish.reds stamps it)
    public static func VBusy(sys: ref<LFBreach>, now: Float) -> Bool {
        return sys.lfVBusyAt > 0.0 && now >= sys.lfVBusyAt && now - sys.lfVBusyAt < 2.0;
    }

    private static func React(sys: ref<LFBreach>, tier: Int32) -> Float {
        if tier == 0 { return sys.duelReact0; }
        if tier == 1 { return sys.duelReact1; }
        return sys.duelReact2;
    }

    private static func ChainMax(sys: ref<LFBreach>, tier: Int32) -> Int32 {
        if tier == 0 { return sys.duelChain0; }
        if tier == 1 { return sys.duelChain1; }
        return sys.duelChain2;
    }

    private static func Gap(sys: ref<LFBreach>, tier: Int32) -> Float {
        if tier == 0 { return sys.duelGap0; }
        if tier == 1 { return sys.duelGap1; }
        return sys.duelGap2;
    }

    private static func PlainBurst(sys: ref<LFBreach>, tier: Int32) -> Float {
        if tier == 0 { return sys.duelBurst0; }
        if tier == 1 { return sys.duelBurst1; }
        return sys.duelBurst2;
    }

    // ---------------------------------------------------------------- who may duel
    private static func Eligible(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Bool {
        if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) {
            return false;
        }
        if npc.IsMechanical() || npc.IsDrone() || LFWounded.State(sys, npc) != 0 || LFDuel.In(sys, npc) || LFDuel.Helping(sys, npc) {
            return false;
        }
        // (2026-12-05 21:30) a melee breacher may: its push is a run at her, and the duel's moves gain ground too
        if (StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush") && LFDuel.Style(npc) != 0) || AICoverHelper.IsCurrentlyInCover(npc) {
            return false;
        }
        // another of our orders, a boss's own fight, another mod's fight, Combat Evolved's own order (counted there)
        return !LFOrders.Busy(sys, npc);
    }

    // (23:20) her crosshair on an enemy that did not start a duel - why: 0 not counted as a fighter, 1 in cover, 2 another
    // of our orders / a boss / another mod's or someone else's fight / Combat Evolved's order, 3 a gunman's breach push,
    // 4 maimed / rescuing, 5 mech / drone, 6 other (switched off, a helper)
    private static func WhyNot(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Int32 {
        if npc.IsMechanical() || npc.IsDrone() {
            return 5;
        }
        if LFWounded.State(sys, npc) != 0 {
            return 4;
        }
        if AICoverHelper.IsCurrentlyInCover(npc) {
            return 1;
        }
        if StatusEffectSystem.ObjectHasStatusEffect(npc, t"BaseStatusEffect.LF_BreachPush") && LFDuel.Style(npc) != 0 {
            return 3;
        }
        if LFOrders.Busy(sys, npc) {
            return 2;
        }
        return 6;
    }

    private static func Refused(sys: ref<LFBreach>, why: Int32) -> Void {
        if ArraySize(sys.lfDuelRefused) < 7 {
            ArrayResize(sys.lfDuelRefused, 7);
        }
        sys.lfDuelRefused[why] += 1;
    }

    // ---------------------------------------------------------------- start
    public static func Start(sys: ref<LFBreach>, npc: ref<NPCPuppet>, why: Int32, now: Float) -> Bool {
        if !sys.duelOn || !LFDuel.Eligible(sys, npc) {
            return false;
        }
        if ArraySize(sys.lfDuelStarted) < 6 {
            ArrayResize(sys.lfDuelStarted, 6);
        }
        let style: Int32 = LFDuel.Style(npc);
        ArrayPush(sys.duelNpc, npc);
        ArrayPush(sys.duelCmd, null);
        ArrayPush(sys.duelStep, 0);
        ArrayPush(sys.duelStepUntil, now);
        ArrayPush(sys.duelChain, 0);
        ArrayPush(sys.duelRestUntil, now);
        ArrayPush(sys.duelSide, RandF() < 0.5 ? -1 : 1);
        ArrayPush(sys.duelAimSince, 0.0);
        ArrayPush(sys.duelAimSeen, 0.0);
        ArrayPush(sys.duelNeed, 0.0);
        ArrayPush(sys.duelSeenAt, now);
        ArrayPush(sys.duelCoverSince, 0.0);
        ArrayPush(sys.duelTier, LFDuel.Tier(npc));
        ArrayPush(sys.duelStyle, style);
        ArrayPush(sys.duelFrom, npc.GetWorldPosition());
        let shot: Float = LFCe.LastShot(npc);
        ArrayPush(sys.duelFireFrom, shot > 0.0 && shot > now - 0.8 ? shot - 0.01 : now);
        ArrayPush(sys.duelBehind, RandF() < (style == 0 ? sys.duelBehindMelee : sys.duelBehindOther));
        sys.lfDuelStarted[why] += 1;
        let player: ref<PlayerPuppet> = GetPlayer(npc.GetGame());
        ArrayPush(sys.duelStart, now);
        ArrayPush(sys.duelWhy, why);
        ArrayPush(sys.duelDist0, IsDefined(player) ? Vector4.Distance(npc.GetWorldPosition(), player.GetWorldPosition()) : 0.0);
        ArrayPush(sys.duelHopN, 0);
        ArrayPush(sys.duelGameN, 0);
        ArrayPush(sys.duelLungeN, 0);
        ArrayPush(sys.duelStrafeN, 0);
        ArrayPush(sys.duelSnapN, 0);
        ArrayPush(sys.duelRounds, 0);
        ArrayPush(sys.duelOnTarget, 0);
        ArrayPush(sys.duelHitV, 0);
        ArrayPush(sys.duelHitBy, 0);
        ArrayPush(sys.duelAimed, 0.0);
        ArrayPush(sys.duelIdleT, 0.0);
        ArrayPush(sys.duelLastPos, npc.GetWorldPosition());
        ArrayPush(sys.duelStillSince, now);
        ArrayPush(sys.duelLegAt, 0.0);
        ArrayPush(sys.duelHitSeen, npc.m_lfDuelHitAt);
        ArrayPush(sys.duelCommitN, 0);
        ArrayPush(sys.duelPinN, 0);
        if IsDefined(player) && player.IsAttached() {
            TargetTrackingExtension.InjectThreat(npc, player);
        }
        return true;
    }

    // Once a second in a fight: enemies near V with a clear line to her start a duel; helpers are sent.
    public static func Try(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if !sys.duelOn {
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc.IsAttached() && LFDuel.In(sys, npc) {
                sys.lfDuelIn += 1;
            } else if IsDefined(npc) && npc.IsAttached() && !npc.IsDead() {
                let d: Float = Vector4.Distance(npc.GetWorldPosition(), vPos);
                let shot: Float = LFCe.LastShot(npc);
                // (12-06) it fired at her lately: it has a line, whatever the raycast says (01:35: low cover blocked it)
                let firing: Bool = sys.duelEngaged && d <= sys.duelEngagedRange && shot > 0.0 && now - shot <= sys.duelEngagedWindow;
                let out: Int32 = -1;
                if firing {
                    if !LFDuel.Start(sys, npc, 3, now) {
                        out = LFDuel.WhyNot(sys, npc);
                    }
                } else if d > sys.duelNear {
                    out = LFForeign.FightsV(npc) ? 0 : 8;   // (02:22) a faction fight's enemies apart
                } else if LFStrike.Blocked(game, npc.GetWorldPosition(), vPos) {
                    out = 7;
                } else if !LFDuel.Start(sys, npc, 2, now) {
                    out = LFDuel.WhyNot(sys, npc);
                }
                if out >= 0 {
                    if ArraySize(sys.lfDuelOut) < 9 {
                        ArrayResize(sys.lfDuelOut, 9);
                    }
                    sys.lfDuelOut[out] += 1;
                } else {
                    sys.lfDuelIn += 1;
                }
            }
        }
        LFDuel.SendHelp(sys, player, now);
    }

    // ---------------------------------------------------------------- moves
    public static func Move(npc: ref<NPCPuppet>, to: Vector4, near: Float) -> ref<AIMoveToCommand> {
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
        cmd.desiredDistanceFromTarget = near;
        cmd.finishWhenDestinationReached = true;
        if !controller.SendCommand(cmd) {
            return null;
        }
        return cmd;
    }

    public static func Stop(npc: ref<NPCPuppet>, cmd: ref<AIMoveToCommand>) -> Void {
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

    public static func Running(npc: ref<NPCPuppet>, cmd: ref<AIMoveToCommand>) -> Bool {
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

    // the speed of a hop: chrome decides, everyone gets some (the player: "the baseline is the challenge")
    private static func Burst(sys: ref<LFBreach>, npc: ref<NPCPuppet>, tier: Int32, seconds: Float) -> Void {
        if LFCe.Sandy(npc) || npc.HasIndividualTimeDilation(n"LF_Strike") || npc.HasIndividualTimeDilation(n"LF_Blindside") || npc.HasIndividualTimeDilation(n"LF_Rush") {
            return;   // (Combat Evolved's Sandevistan holds the one slot and is fast already; another run of ours owns it)
        }
        let kind: Int32 = LFDuel.Kind(npc);
        let mult: Float;
        if kind == 1 {
            mult = GameInstance.GetTimeSystem(npc.GetGame()).IsTimeDilationActive() ? 2.0 : sys.duelSandySpeed;
            GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_right");
        } else if kind == 2 {
            mult = 1.6;
        } else {
            mult = LFDuel.PlainBurst(sys, tier);
        }
        if mult <= 1.01 {
            return;
        }
        npc.SetIndividualTimeDilation(n"LF_Duel", mult, seconds * mult);
    }

    public static func Unburst(npc: ref<NPCPuppet>) -> Void {
        if IsDefined(npc) && npc.IsAttached() && npc.HasIndividualTimeDilation(n"LF_Duel") {
            LFStrike.GiveBack(npc);
        }
    }

    // where a hop goes: across V's line (side), plus toward her (> 0) or away (< 0); the other side if this one has no room
    private static func HopPoint(sys: ref<LFBreach>, npc: ref<NPCPuppet>, vPos: Vector4, side: Int32, fwdPart: Float, length: Float, now: Float, out p: Vector4, out usedSide: Int32) -> Bool {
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
        let fwd: Float = MinF(fwdPart, MaxF(len - 1.5, 0.0));   // never past her
        let tries: array<Int32> = [ side, -side ];
        for s in tries {
            let across: Float = length * Cast<Float>(s);
            let want: Vector4 = new Vector4(from.X - dy * across + dx * fwd, from.Y + dx * across + dy * fwd, from.Z, 1.0);
            let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.0, npc);
            if Equals(found.status, worldNavigationRequestStatus.OK) && AbsF(found.point.Z - from.Z) <= 1.0 && Vector4.Distance(found.point, from) >= 0.8
                && !LFKillZone.Blocks(sys, found.point, vPos, now) {
                p = found.point;
                usedSide = s;
                return true;
            }
        }
        return false;
    }

    // how much of a hop goes toward V (> 0) or away (< 0): weapon range first, then nerve, health and V's moments
    private static func Forward(sys: ref<LFBreach>, npc: ref<NPCPuppet>, style: Int32, d: Float, now: Float) -> Float {
        if style == 0 {
            return RandRangeF(2.0, 3.5);   // melee: always gaining ground, mostly forward (21:30: was 1-2.5 m)
        }
        if d > LFDuel.BandHigh(style) {
            return RandRangeF(1.0, 2.0);
        }
        if d < LFDuel.BandLow(style) {
            return -RandRangeF(1.0, 2.0);
        }
        if LFDuel.HealthShare(npc) < 0.4 || LFCe.Nerve(npc) < 0.35 {
            return RandF() < 0.6 ? -RandRangeF(1.0, 1.8) : 0.0;
        }
        if style == 1 && (LFCe.Bold(npc) >= 0.6 || LFDuel.VBusy(sys, now)) && RandF() < 0.5 {
            return RandRangeF(1.0, 1.8);
        }
        if LFDuel.VBusy(sys, now) && RandF() < 0.3 {
            return RandRangeF(0.8, 1.5);
        }
        return 0.0;
    }

    // one dodge: the game's own part of the time, ours otherwise (and whenever the game's cannot be asked)
    private static func Dodge(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, vPos: Vector4, now: Float, gameFirst: Bool) -> Bool {
        LFDuel.EndLeg(sys, i, npc);
        if gameFirst && now >= npc.m_lfDuelGameNext {
            npc.m_lfDuelGameNext = now + 2.0;
            let hop: ref<StimuliEvent> = new StimuliEvent();
            hop.name = n"CarDodgeOpportunity";
            npc.QueueEvent(hop);
            sys.duelStep[i] = 2;
            sys.duelStepUntil[i] = now + 0.7;
            sys.duelFrom[i] = npc.GetWorldPosition();
            sys.lfDuelGame += 1;
            sys.duelGameN[i] += 1;
            return true;
        }
        let d: Float = Vector4.Distance(npc.GetWorldPosition(), vPos);
        let fwd: Float = LFDuel.Forward(sys, npc, sys.duelStyle[i], d, now);
        let length: Float = LFDuel.Kind(npc) == 1 ? RandRangeF(2.5, 4.0) : RandRangeF(1.5, 3.5);
        if sys.duelStyle[i] == 0 {
            length = RandRangeF(0.8, 1.6);   // (21:30) a brawler only slips the line, it does not run sideways
        }
        let p: Vector4;
        let usedSide: Int32 = sys.duelSide[i];
        if !LFDuel.HopPoint(sys, npc, vPos, sys.duelSide[i], fwd, length, now, p, usedSide) {
            sys.lfDuelNoRoom += 1;
            return false;
        }
        LFDuel.Stop(npc, sys.duelCmd[i]);
        sys.duelCmd[i] = LFDuel.Move(npc, p, 0.4);
        if !IsDefined(sys.duelCmd[i]) {
            return false;
        }
        LFDuel.Burst(sys, npc, sys.duelTier[i], 0.5);
        if LFDuel.Kind(npc) == 2 {
            GameObjectEffectHelper.StartEffectEvent(npc, n"kerenzikov_center");
        }
        sys.duelStep[i] = 1;
        sys.duelStepUntil[i] = now + 1.0;
        sys.lfDuelHops += 1;
        sys.duelHopN[i] += 1;
        if fwd > 0.5 {
            sys.lfDuelToward += 1;
        } else if fwd < -0.5 {
            sys.lfDuelBack += 1;
        }
        // mostly zig-zag, now and then the same side twice
        sys.duelSide[i] = RandF() < 0.75 ? -usedSide : usedSide;
        return true;
    }

    // melee: a committed sprint at V while she is busy or looking away
    private static func Lunge(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, vPos: Vector4, now: Float) -> Void {
        LFDuel.EndLeg(sys, i, npc);
        LFDuel.Stop(npc, sys.duelCmd[i]);
        sys.duelCmd[i] = LFDuel.Move(npc, vPos, 1.2);
        if !IsDefined(sys.duelCmd[i]) {
            return;
        }
        LFDuel.Burst(sys, npc, sys.duelTier[i], 0.8);
        npc.m_lfDuelLungeNext = now + 4.0;
        sys.duelStep[i] = 3;
        sys.duelStepUntil[i] = now + 2.5;
        sys.lfDuelLunges += 1;
        sys.duelLungeN[i] += 1;
    }

    // back to firing after a move: a short burst, now and then a longer one
    private static func Fire(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, now: Float) -> Void {
        LFDuel.Stop(npc, sys.duelCmd[i]);
        sys.duelCmd[i] = null;
        LFDuel.Unburst(npc);
        LFStrike.Snap(sys, npc);   // (snappier peeks) the first round after a move comes sooner
        sys.duelStep[i] = 0;
        sys.duelStepUntil[i] = now + (RandF() < 0.2 ? RandRangeF(0.8, 1.2) : RandRangeF(0.25, 0.7));
        sys.duelAimSince[i] = 0.0;   // her aim has to find it again
        sys.duelFireFrom[i] = now;   // (2026-12-05 19:10) and it fires before it moves again
    }

    // (2026-12-05 19:10, the player: "took way too much time to fire a bullet, I stood and looked at them") a duellist
    // may dodge again only after it has fired at V since its last move (Combat Evolved's shot stamp, 0.2 s after the
    // shot), or once the wait ran out. Before, her steady aim set off a dodge every 0.4-1.1 s, too soon to raise a gun.
    private static func Fired(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, now: Float) -> Int32 {
        if sys.duelStyle[i] == 0 {
            return 3;   // (20:50) melee has no shot to wait for: it held every melee zig-zag 1.5 s ("held for its shot" 9 of 10 vs Animals)
        }
        let shot: Float = LFCe.LastShot(npc);
        // (19:36, "tune harder") and not before it stood duelStand: Combat Evolved's aim error starts high after every
        // move and settles in ~0.5 s of steady sight, so the first shot after a hop mostly misses - the next ones hit
        if shot > sys.duelFireFrom[i] && now - shot >= 0.2 && now - sys.duelFireFrom[i] >= sys.duelStand {
            return 1;
        }
        if now - sys.duelFireFrom[i] >= sys.duelFireWait {
            return 2;
        }
        return 0;
    }

    // ---------------------------------------------------------------- (23:00) no idle stand: strafe legs
    private static func MoveFacing(npc: ref<NPCPuppet>, to: Vector4, face: ref<GameObject>, run: Bool) -> ref<AIMoveToCommand> {
        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
        if !IsDefined(controller) || !IsDefined(face) {
            return null;
        }
        let world: WorldPosition;
        WorldPosition.SetVector4(world, to);
        let cmd: ref<AIMoveToCommand> = new AIMoveToCommand();
        AIPositionSpec.SetWorldPosition(cmd.movementTarget, world);
        AIPositionSpec.SetEntity(cmd.facingTarget, face);
        cmd.rotateEntityTowardsFacingTarget = true;   // it keeps its gun on her while it moves
        cmd.ignoreNavigation = false;
        cmd.ignoreInCombat = false;
        cmd.removeAfterCombat = true;
        cmd.alwaysUseStealth = false;
        cmd.movementType = run ? moveMovementType.Run : moveMovementType.Walk;   // not a sprint: the game's shooting needs "not sprinting"
        cmd.useStart = false;
        cmd.useStop = false;
        cmd.desiredDistanceFromTarget = 0.3;
        cmd.finishWhenDestinationReached = true;
        if !controller.SendCommand(cmd) {
            return null;
        }
        return cmd;
    }

    private static func Strafe(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, player: ref<PlayerPuppet>, wall: Bool, now: Float) -> Void {
        let game: GameInstance = npc.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let style: Int32 = sys.duelStyle[i];
        let d: Float = Vector4.Distance(npc.GetWorldPosition(), vPos);
        let fwd: Float = 0.0;
        if d > LFDuel.BandHigh(style) {
            fwd = RandRangeF(0.5, 1.2);
        } else if d < LFDuel.BandLow(style) {
            fwd = -RandRangeF(0.5, 1.2);
        }
        let length: Float = RandRangeF(1.2, 2.5);
        let p: Vector4;
        let usedSide: Int32 = sys.duelSide[i];
        if !LFDuel.HopPoint(sys, npc, vPos, sys.duelSide[i], fwd, length, now, p, usedSide) {
            sys.lfDuelStrafeNoRoom += 1;
            npc.m_lfDuelLegNext = now + 1.0;
            return;
        }
        // a wall between: the side that opens a line on her, if one does
        if wall && LFStrike.Blocked(game, p, vPos) {
            let p2: Vector4;
            let s2: Int32 = -usedSide;
            if LFDuel.HopPoint(sys, npc, vPos, -usedSide, fwd, length + 1.0, now, p2, s2) && !LFStrike.Blocked(game, p2, vPos) {
                p = p2;
                usedSide = s2;
            }
        }
        let run: Bool = style != 3 && sys.duelTier[i] >= 1;
        LFDuel.Stop(npc, sys.duelCmd[i]);
        sys.duelCmd[i] = LFDuel.MoveFacing(npc, p, player, run);
        if !IsDefined(sys.duelCmd[i]) {
            npc.m_lfDuelLegNext = now + 1.0;
            return;
        }
        sys.duelStep[i] = 4;
        sys.duelStepUntil[i] = now + (run ? 1.2 : 2.0);
        sys.duelLegAt[i] = now;
        sys.duelStrafeN[i] += 1;
        sys.lfDuelStrafes += 1;
        npc.m_lfDuelLegNext = now + 0.5;
        sys.duelSide[i] = RandF() < 0.7 ? -usedSide : usedSide;
    }

    // a strafe leg ends: did it fire during it?
    public static func EndLeg(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>) -> Void {
        if sys.duelStep[i] != 4 || sys.duelLegAt[i] <= 0.0 {
            return;
        }
        if IsDefined(npc) && LFCe.LastShot(npc) > sys.duelLegAt[i] {
            sys.lfDuelStrafeFired += 1;
        }
        sys.duelLegAt[i] = 0.0;
    }

    // ---------------------------------------------------------------- (23:00) snap dodges
    // 0 nothing, 1 her shot near it, 2 a hit on it
    private static func Snap(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, near: Bool, vShot: Bool, d: Float, now: Float) -> Int32 {
        let hit: Bool = npc.m_lfDuelHitAt > sys.duelHitSeen[i];
        if hit {
            sys.duelHitSeen[i] = npc.m_lfDuelHitAt;
        }
        if !sys.duelShotReact || (!hit && !vShot) || (sys.duelStep[i] != 0 && sys.duelStep[i] != 4) || now < npc.m_lfDuelSnapNext || LFCe.Busy(npc) {
            return 0;
        }
        if sys.duelStyle[i] == 0 && d < 4.0 {
            return 0;   // a melee enemy at contact range: its own attack goes
        }
        let tier: Int32 = sys.duelTier[i];
        if hit {
            let c: Float = tier == 2 ? sys.duelHitDodge2 : (tier == 1 ? sys.duelHitDodge1 : 0.0);
            if RandF() < c {
                return 2;
            }
            sys.lfDuelHitFlinch += 1;
            return 0;
        }
        if near {
            let c2: Float = tier == 2 ? sys.duelShotChance2 : (tier == 1 ? sys.duelShotChance1 : sys.duelShotChance0);
            if RandF() < c2 {
                return 1;
            }
            sys.lfDuelShotIgnored += 1;
            npc.m_lfDuelSnapNext = now + 0.4;   // one roll per short burst of hers, not per round
        }
        return 0;
    }

    private static func Snapped(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, why: Int32, now: Float) -> Void {
        npc.m_lfDuelSnapNext = now + 0.8;
        sys.duelSnapN[i] += 1;
        sys.duelAimSince[i] = 0.0;
        if why == 2 {
            sys.lfDuelHitDodge += 1;
        } else {
            sys.lfDuelShotDodge += 1;
        }
    }

    // ---------------------------------------------------------------- (23:00) the per-duel log (Score.reds calls these)
    public static func Round(sys: ref<LFBreach>, npc: ref<NPCPuppet>, onTarget: Bool, now: Float) -> Void {
        // (12-06) item 9: a sped teammate fired in its window
        if npc.m_lfPinUntil > 0.0 && now <= npc.m_lfPinUntil {
            sys.lfDuelPinShots += 1;
            if !npc.m_lfPinCounted {
                npc.m_lfPinCounted = true;
                sys.lfDuelPinFired += 1;
            }
        }
        let i: Int32 = LFDuel.Index(sys, npc);
        if i < 0 {
            return;
        }
        // (12-06) item 6: rounds during a commit rush, and the first round after it
        if sys.duelStep[i] == 5 {
            sys.lfDuelCommitShots += 1;
        }
        if npc.m_lfCommitEnd > 0.0 && now - npc.m_lfCommitEnd <= 3.0 && !npc.m_lfCommitCounted {
            npc.m_lfCommitCounted = true;
            sys.lfDuelCommitFired += 1;
        }
        sys.duelRounds[i] += 1;
        if onTarget {
            sys.duelOnTarget[i] += 1;
        }
        if sys.duelStep[i] == 4 {
            sys.lfDuelStrafeShots += 1;
        } else if sys.duelStep[i] == 1 || sys.duelStep[i] == 2 {
            sys.lfDuelHopShots += 1;
        }
    }

    public static func HitV(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Void {
        let i: Int32 = LFDuel.Index(sys, npc);
        if i >= 0 {
            sys.duelHitV[i] += 1;
        }
    }

    public static func HitBy(sys: ref<LFBreach>, npc: ref<NPCPuppet>, now: Float) -> Void {
        npc.m_lfDuelHitAt = now;
        let i: Int32 = LFDuel.Index(sys, npc);
        if i >= 0 {
            sys.duelHitBy[i] += 1;
        }
    }

    public static func Faction(npc: ref<NPCPuppet>) -> String {
        let rec: ref<Character_Record> = TweakDBInterface.GetCharacterRecord(npc.GetRecordID());
        if IsDefined(rec) && IsDefined(rec.Affiliation()) {
            return EnumValueToString("gamedataAffiliation", Cast<Int64>(EnumInt(rec.Affiliation().Type())));
        }
        return "?";
    }

    private static func Note(sys: ref<LFBreach>, i: Int32, why: Int32, now: Float) -> Void {
        if !sys.duelLog {
            return;
        }
        let ends: array<String> = [ "lost V", "cover", "gone", "sent behind V", "dead", "defeated", "maimed", "its own fight", "the rush took it", "fight over", "too far" ];
        let starts: array<String> = [ "her aim", "her shot", "near", "its fire", "a cut-off", "a blink" ];
        let tiers: array<String> = [ "rookie", "regular", "elite" ];
        let styles: array<String> = [ "melee", "shotgun / SMG", "rifle / pistol", "sniper" ];
        let npc: ref<NPCPuppet> = sys.duelNpc[i];
        let who: String = "?";
        let extra: String = "";
        let dEnd: String = "";
        if IsDefined(npc) && npc.IsAttached() {
            who = LFDuel.Faction(npc);
            let kind: Int32 = LFDuel.Kind(npc);
            if kind == 1 {
                extra = " + Sandevistan running";
            } else if kind == 2 {
                extra = " + Kerenzikov";
            }
            extra += ", nerve " + FloatToStringPrec(LFCe.Nerve(npc), 2);
            let player: ref<PlayerPuppet> = GetPlayer(npc.GetGame());
            if IsDefined(player) {
                dEnd = " at " + IntToString(RoundF(Vector4.Distance(npc.GetWorldPosition(), player.GetWorldPosition()))) + " m";
            }
        }
        let tier: Int32 = Max(0, Min(2, sys.duelTier[i]));
        let style: Int32 = Max(0, Min(3, sys.duelStyle[i]));
        let w: Int32 = Max(0, Min(5, sys.duelWhy[i]));
        let e: Int32 = Max(0, Min(10, why));
        sys.Event("duel: " + who + " " + tiers[tier] + " " + styles[style] + extra + ", from " + starts[w] + " at "
            + IntToString(RoundF(sys.duelDist0[i])) + " m, " + FloatToStringPrec(MaxF(0.0, now - sys.duelStart[i]), 1) + " s, ended: " + ends[e] + dEnd
            + "; her aim on it " + FloatToStringPrec(sys.duelAimed[i], 1) + " s, stood idle " + FloatToStringPrec(sys.duelIdleT[i], 1) + " s"
            + "; hops " + IntToString(sys.duelHopN[i]) + ", game dodges " + IntToString(sys.duelGameN[i]) + ", lunges " + IntToString(sys.duelLungeN[i])
            + ", strafe legs " + IntToString(sys.duelStrafeN[i]) + ", snap dodges " + IntToString(sys.duelSnapN[i])
            + "; its rounds at V " + IntToString(sys.duelRounds[i]) + " (on target " + IntToString(sys.duelOnTarget[i]) + "), hits on V " + IntToString(sys.duelHitV[i])
            + "; V's hits on it " + IntToString(sys.duelHitBy[i])
            + "; commit rushes " + IntToString(sys.duelCommitN[i]) + ", teammates sped on her aim " + IntToString(sys.duelPinN[i]));
    }

    // the fight is over (or the duel switched off; or V died - Score.reds, then they are ended too): a log line for every
    // duel still on
    public static func Close(sys: ref<LFBreach>, now: Float) -> Void {
        if ArraySize(sys.lfDuelEnded) < 11 {
            ArrayResize(sys.lfDuelEnded, 11);
        }
        let i: Int32 = 0;
        while i < ArraySize(sys.duelNpc) {
            LFDuel.EndLeg(sys, i, sys.duelNpc[i]);
            LFPursuit.TailEnd(sys, sys.duelNpc[i], 4, now);
            LFDuel.Note(sys, i, 9, now);
            sys.lfDuelEnded[9] += 1;
            i += 1;
        }
    }

    // ---------------------------------------------------------------- the 0.1 s tick
    public static func Fast(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if !IsDefined(player) || !player.IsAttached() {
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let camPos: Vector4;
        let fwd: Vector4;
        let hasCam: Bool = LFDuel.Cam(game, camPos, fwd);
        let dt: Float = ClampF(now - sys.lfDuelTickAt, 0.0, 0.15);   // (23:50) 0.3 counted a duel's first tick as aimed 200 %
        sys.lfDuelTickAt = now;
        // (23:00) V fired since the last tick (her trigger, Peek.reds)
        let vShot: Bool = sys.lfVTriggerAt > sys.lfDuelShotSeen;
        if vShot {
            sys.lfDuelShotSeen = sys.lfVTriggerAt;
        }
        // the crosshair: the game's look-at target starts a duel at once (firing at it counts as "shot")
        let look: ref<NPCPuppet> = GameInstance.GetTargetingSystem(game).GetLookAtObject(player, true, false) as NPCPuppet;
        if IsDefined(look) && look.IsAttached() && !LFDuel.In(sys, look) && now >= look.m_lfDuelTryNext && !look.IsDead() && !ScriptedPuppet.IsDefeated(look) {
            let fired: Bool = sys.lfVTriggerAt > 0.0 && now >= sys.lfVTriggerAt && now - sys.lfVTriggerAt < 0.5;
            if !ArrayContains(sys.alive, look.GetEntityID()) {
                LFDuel.Refused(sys, 0);   // (23:20) not one of the squad check's fighters
                if !look.IsCrowd() && !look.IsCharacterCivilian() {
                    // (12-06) passers-by under her crosshair filled the log; a civilian she hits is still checked (Score.reds)
                    LFIgnored.Note(sys, look, "her crosshair on it in a fight", now);   // (23:50) why not (Quiet.reds, log only)
                }
                look.m_lfDuelTryNext = now + 0.5;
            } else if !LFDuel.Start(sys, look, fired ? 1 : 0, now) {
                LFDuel.Refused(sys, LFDuel.WhyNot(sys, look));
                look.m_lfDuelTryNext = now + 0.5;   // (not every 0.1 s: the orders check counts what held it)
            }
        }
        let i: Int32 = ArraySize(sys.duelNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.duelNpc[i];
            // 0 lost V, 1 cover, 2 gone, 3 behind V, 4 dead, 5 defeated, 6 maimed, 7 its own fight, (8 the rush, 9 fight over)
            let quit: Int32 = -1;
            if !IsDefined(npc) || !npc.IsAttached() {
                quit = 2;
            } else if npc.IsDead() {
                quit = 4;
            } else if ScriptedPuppet.IsDefeated(npc) {
                quit = 5;
            } else if LFWounded.State(sys, npc) != 0 {
                quit = 6;
            } else if LFBossRule.OwnFight(npc) {
                quit = 7;
            } else {
                let pos: Vector4 = npc.GetWorldPosition();
                let d: Float = Vector4.Distance(pos, vPos);
                let wall: Bool = LFStrike.Blocked(game, pos, vPos);
                if !wall || now - LFCe.LastShot(npc) < 1.0 {
                    sys.duelSeenAt[i] = now;   // (01:35) firing at her counts: low cover blocks the raycast, not its shots
                }
                if AICoverHelper.IsCurrentlyInCover(npc) {
                    if sys.duelCoverSince[i] <= 0.0 {
                        sys.duelCoverSince[i] = now;
                    }
                } else {
                    sys.duelCoverSince[i] = 0.0;
                }
                // aimed at: her look-at target, or a few degrees off with nothing between the camera and its chest
                let aimed: Bool = look == npc;
                if !aimed && hasCam && !wall && LFDuel.OffAngle(camPos, fwd, pos) <= LFDuel.AimCone(sys, camPos, pos) {
                    aimed = GameInstance.GetCameraSystem(game).IsInCameraFrustum(npc, 1.0, 0.75);
                }
                if aimed {
                    sys.duelAimSeen[i] = now;
                    if sys.duelAimSince[i] <= 0.0 {
                        sys.duelAimSince[i] = now;
                        sys.duelNeed[i] = LFDuel.React(sys, sys.duelTier[i]) * RandRangeF(0.85, 1.3);
                    }
                } else if now - sys.duelAimSeen[i] > 0.3 {
                    sys.duelAimSince[i] = 0.0;
                }
                if now - sys.duelAimSeen[i] > 2.0 {
                    sys.duelChain[i] = 0;   // a run starts afresh
                }
                // (12-06, item 9) her aim settled on this one: its teammates fire
                if sys.duelPin && aimed && sys.duelAimSince[i] > 0.0 && now - sys.duelAimSince[i] >= sys.duelNeed[i] && now >= sys.lfDuelPinNext && hasCam {
                    LFDuel.Pin(sys, i, npc, player, camPos, fwd, now);
                }
                // (23:00) the per-duel log: time under her aim, time standing without a move or a round at V
                sys.lfDuelSecs += dt;
                if aimed {
                    sys.duelAimed[i] += dt;
                }
                if dt > 0.01 && Vector4.Distance(pos, sys.duelLastPos[i]) / dt > 0.8 {
                    sys.duelStillSince[i] = now;
                }
                sys.duelLastPos[i] = pos;
                let stillFor: Float = now - MaxF(sys.duelStillSince[i], sys.duelStart[i]);
                let quiet: Float = MinF(stillFor, now - MaxF(LFCe.LastShot(npc), sys.duelStart[i]));
                if sys.duelStep[i] == 0 && quiet >= 0.5 {
                    sys.duelIdleT[i] += dt;
                    sys.lfDuelIdleT += dt;
                }
                // (12-06 02:22, item 10 P2) she is relocating and it has a line on her: the first one gets its first round sooner
                let vRun: Bool = sys.pursuitFire && LFPursuit.Running(sys);
                let line: Bool = !wall || now - LFCe.LastShot(npc) < 1.0;
                if vRun && line && sys.duelStyle[i] != 0 {
                    LFPursuit.FirstLine(sys, npc, sys.duelTier[i], now);
                }
                let far: Bool = d > sys.duelFar && now - sys.duelAimSeen[i] > 2.0;
                if !far {
                    npc.m_lfKeepSince = 0.0;
                }
                // (23:00) her shot near it or a hit on it: a dodge at once
                let snap: Int32 = LFDuel.Snap(sys, i, npc, look == npc || (hasCam && !wall && LFDuel.OffAngle(camPos, fwd, pos) <= sys.duelShotAngle), vShot, d, now);
                if now - sys.duelSeenAt[i] > sys.duelLostTime {
                    quit = 0;
                } else if far && !LFPursuit.Keeps(sys, npc, d, now, sys.duelSeenAt[i]) {
                    quit = 10;   // (12-06) too far: she is gone, or it is (02:22: not while she relocates - P1)
                } else if sys.duelCoverSince[i] > 0.0 && now - sys.duelCoverSince[i] > 1.5 && sys.duelStep[i] == 0 {
                    quit = 1;
                } else if sys.duelStep[i] == 7 {
                    // (12-06 03:10, P9) it is blinking (Pursuit.reds): hold still; the landing hands it back
                    if now >= sys.duelStepUntil[i] {
                        sys.duelStep[i] = 0;
                    }
                } else if snap > 0 && LFDuel.Dodge(sys, i, npc, vPos, now, false) {
                    LFDuel.Snapped(sys, i, npc, snap, now);
                } else if sys.duelStep[i] == 1 {
                    // our hop: until it is there (or 1 s)
                    if !LFDuel.Running(npc, sys.duelCmd[i]) || now >= sys.duelStepUntil[i] {
                        LFDuel.Fire(sys, i, npc, now);
                    }
                } else if sys.duelStep[i] == 2 {
                    // the game's dodge: did it move? if not, our hop at once
                    if now >= sys.duelStepUntil[i] {
                        if Vector4.Distance(pos, sys.duelFrom[i]) < 0.8 {
                            sys.lfDuelGameStill += 1;
                            LFDuel.Fire(sys, i, npc, now);   // (19:10) it fires instead; a hop on top cost it the shot
                        } else {
                            LFDuel.Fire(sys, i, npc, now);
                        }
                    }
                } else if sys.duelStep[i] == 3 {
                    // the lunge: until it is on her (or 2.5 s), then its own melee takes over
                    if !LFDuel.Running(npc, sys.duelCmd[i]) || now >= sys.duelStepUntil[i] || d <= 2.0 {
                        LFDuel.Fire(sys, i, npc, now);
                        sys.duelStepUntil[i] = now + 1.0;
                    }
                } else if sys.duelStep[i] == 4 {
                    // (23:00) a strafe leg facing her: until it is there or its time is up; her aim on it for its reaction
                    // time ends the leg and the dodge decides on the next tick
                    if !LFDuel.Running(npc, sys.duelCmd[i]) || now >= sys.duelStepUntil[i]
                        || (aimed && sys.duelAimSince[i] > 0.0 && now - sys.duelAimSince[i] >= sys.duelNeed[i]) {
                        LFDuel.EndLeg(sys, i, npc);
                        LFDuel.Stop(npc, sys.duelCmd[i]);
                        sys.duelCmd[i] = null;
                        sys.duelStep[i] = 0;
                        sys.duelStepUntil[i] = now;
                        // (23:50) the 23:15 session: no enemy fired while on a leg (13 legs, 0 rounds) - after one it gets
                        // a window to aim and fire before the next
                        npc.m_lfDuelLegNext = MaxF(npc.m_lfDuelLegNext, now + 2.0);
                    }
                } else if sys.duelStep[i] == 5 {
                    // (12-06, item 6) the commit rush: until it is there, the order ended or its time is up; then it fires
                    if !LFDuel.Running(npc, sys.duelCmd[i]) || now >= sys.duelStepUntil[i] || Vector4.Distance(pos, sys.duelFrom[i]) <= 1.0 {
                        LFDuel.Fire(sys, i, npc, now);
                        sys.duelStepUntil[i] = now + 0.3;
                        sys.duelRestUntil[i] = MaxF(sys.duelRestUntil[i], now + 1.5);   // it fires from the end of it (02:10: 1.0 -> 1.5, 0 of 7 fired within 1.5 s)
                        if wall && now - LFCe.LastShot(npc) >= 1.0 {
                            sys.lfDuelCommitBlind += 1;
                        }
                        npc.m_lfCommitEnd = now;
                        npc.m_lfCommitCounted = false;
                    }
                } else if sys.duelStep[i] == 6 {
                    // (12-06 02:55, 10b P8) a tail leg at her lead point (Pursuit.reds), then a window to fire
                    LFPursuit.TailStep(sys, i, npc, player, pos, vPos, d, line, aimed && sys.duelAimSince[i] > 0.0 && now - sys.duelAimSince[i] >= sys.duelNeed[i], now);
                } else if now >= sys.duelStepUntil[i] {
                    // holding / firing - the next move, if any
                    let ceHeld: Bool = LFCe.Busy(npc);
                    let lookingAway: Bool = hasCam && LFDuel.OffAngle(camPos, fwd, pos) > 60.0;
                    if npc.m_lfTailActive {
                        LFPursuit.TailCheck(sys, npc, player, sys.duelSeenAt[i], now);   // (10b) a window over: is the pursuit?
                    }
                    if ceHeld {
                        if aimed && sys.duelAimSince[i] > 0.0 && now - sys.duelAimSince[i] >= sys.duelNeed[i] {
                            sys.lfDuelHeld += 1;
                            sys.duelAimSince[i] = now;   // (counted once per reaction time, not every tick)
                        }
                    } else if sys.duelStyle[i] == 0 && sys.duelLunge && now >= npc.m_lfDuelLungeNext && d >= 2.5
                        && d <= (LFDuel.Kind(npc) == 1 ? 15.0 : 8.0) && !wall && (LFDuel.VBusy(sys, now) || lookingAway || aimed)
                        && !LFPlaystyle.Cloaked(player) {   // (21:45) a lunge is a sprint at where she is: not while she is cloaked
                        // (21:30, "aimed": a brawler rushes the gun instead of dancing in front of it)
                        LFDuel.Lunge(sys, i, npc, vPos, now);
                    } else if sys.pursuitTail && LFPursuit.Running(sys) && !aimed && LFPursuit.Tail(sys, i, npc, player, pos, vPos, d, line, now) {
                        // (12-06 02:55, 10b P8) she is getting away from it: a leg at her lead point, then a window to fire
                    } else if vRun && line && !aimed && sys.duelStyle[i] != 0 {
                        // (12-06 02:22, item 10 P2) she is running in the open: its gun stays on her (our move orders stop its fire)
                        LFPursuit.Held(sys, npc, now);
                    } else if sys.duelCommit && sys.duelStyle[i] != 0 && sys.duelStyle[i] != 3 && now >= npc.m_lfDuelCommitNext
                        && (!wall || now - LFCe.LastShot(npc) < 1.5)
                        && LFDuel.VCommitted(sys, game, now) > 0 && !LFPlaystyle.Cloaked(player) && LFDuel.Commit(sys, i, npc, vPos, d, game, now) {
                        // (12-06, item 6) V is busy: a gunman commits to its close range and fires from there
                    } else if sys.duelBehind[i] && !aimed && now - sys.duelAimSeen[i] > 1.0 && lookingAway && d >= 6.0
                        && LFBlind.FromDuel(sys, player, npc, now) {
                        quit = 3;
                    } else if sys.duelStyle[i] == 0 && d < 4.0 {
                        // (21:30) a melee duellist within 4 m does not dodge: its own attack goes (before, a hop pulled it out of reach)
                        if aimed && sys.duelAimSince[i] > 0.0 && now - sys.duelAimSince[i] >= sys.duelNeed[i] {
                            sys.lfDuelMeleeClose += 1;
                            sys.duelAimSince[i] = now;   // (counted once per reaction time)
                        }
                    } else if aimed && sys.duelAimSince[i] > 0.0 && now - sys.duelAimSince[i] >= sys.duelNeed[i] && now >= sys.duelRestUntil[i]
                        && LFDuel.Fired(sys, i, npc, now) == 0 {
                        sys.lfDuelFireHeld += 1;
                        sys.duelAimSince[i] = now;   // (counted once per reaction time, not every tick)
                    } else if aimed && sys.duelAimSince[i] > 0.0 && now - sys.duelAimSince[i] >= sys.duelNeed[i] && now >= sys.duelRestUntil[i] {
                        let fired: Int32 = LFDuel.Fired(sys, i, npc, now);
                        if LFDuel.Dodge(sys, i, npc, vPos, now, RandF() < sys.duelGameShare) {
                            if fired == 1 {
                                sys.lfDuelShotFirst += 1;
                            } else if fired == 2 {
                                sys.lfDuelWindowOut += 1;
                            }
                            sys.duelChain[i] += 1;
                            if sys.duelChain[i] >= LFDuel.ChainMax(sys, sys.duelTier[i]) {
                                sys.duelChain[i] = 0;
                                sys.duelRestUntil[i] = now + LFDuel.Gap(sys, sys.duelTier[i]) * RandRangeF(0.85, 1.15);
                                sys.lfDuelRuns += 1;
                            }
                        } else {
                            sys.duelAimSince[i] = now;   // no room this time: look again after another reaction time
                        }
                    } else if !aimed && sys.duelStrafe && sys.duelStyle[i] != 0 && now >= npc.m_lfDuelLegNext
                        && (wall ? (quiet >= sys.duelIdle || stillFor >= sys.duelIdle * 2.5) : quiet >= sys.duelIdle * 4.0) {
                        // (23:50) with a line on her a leg would take it off its shot (our move order stops its fire): only
                        // when it has not fired for 4x the idle time; behind a wall, the leg looks for a line as before
                        // (23:00) no idle stand: a strafe leg across her line, facing her
                        LFDuel.Strafe(sys, i, npc, player, wall, now);
                    }
                }
            }
            if quit >= 0 {
                LFDuel.Drop(sys, i, quit, now);
            }
            i -= 1;
        }
        LFDuel.TickHelp(sys, now);
    }

    // (Rush.reds) the rush takes a brawler over: the duel lets it go
    public static func Release(sys: ref<LFBreach>, npc: ref<NPCPuppet>) -> Void {
        let i: Int32 = LFDuel.Index(sys, npc);
        if i >= 0 {
            LFDuel.Drop(sys, i, 8, EngineTime.ToFloat(GameInstance.GetSimTime(npc.GetGame())));
        }
    }

    private static func Drop(sys: ref<LFBreach>, i: Int32, why: Int32, now: Float) -> Void {
        let npc: ref<NPCPuppet> = sys.duelNpc[i];
        LFPursuit.TailEnd(sys, npc, 4, now);   // (10b) a tail ends with its duel
        LFDuel.EndLeg(sys, i, npc);
        LFDuel.Note(sys, i, why, now);
        if why != 3 {
            // (behind V sent its own order: that one is not ours to stop)
            LFDuel.Stop(npc, sys.duelCmd[i]);
            LFDuel.Unburst(npc);
        } else if IsDefined(npc) && npc.IsAttached() && npc.HasIndividualTimeDilation(n"LF_Duel") {
            LFStrike.GiveBack(npc);
        }
        if ArraySize(sys.lfDuelEnded) < 11 {
            ArrayResize(sys.lfDuelEnded, 11);
        }
        sys.lfDuelEnded[why] += 1;
        ArrayErase(sys.duelNpc, i);
        ArrayErase(sys.duelCmd, i);
        ArrayErase(sys.duelStep, i);
        ArrayErase(sys.duelStepUntil, i);
        ArrayErase(sys.duelChain, i);
        ArrayErase(sys.duelRestUntil, i);
        ArrayErase(sys.duelSide, i);
        ArrayErase(sys.duelAimSince, i);
        ArrayErase(sys.duelAimSeen, i);
        ArrayErase(sys.duelNeed, i);
        ArrayErase(sys.duelSeenAt, i);
        ArrayErase(sys.duelCoverSince, i);
        ArrayErase(sys.duelTier, i);
        ArrayErase(sys.duelStyle, i);
        ArrayErase(sys.duelFrom, i);
        ArrayErase(sys.duelFireFrom, i);
        ArrayErase(sys.duelBehind, i);
        ArrayErase(sys.duelStart, i);
        ArrayErase(sys.duelWhy, i);
        ArrayErase(sys.duelDist0, i);
        ArrayErase(sys.duelHopN, i);
        ArrayErase(sys.duelGameN, i);
        ArrayErase(sys.duelLungeN, i);
        ArrayErase(sys.duelStrafeN, i);
        ArrayErase(sys.duelSnapN, i);
        ArrayErase(sys.duelRounds, i);
        ArrayErase(sys.duelOnTarget, i);
        ArrayErase(sys.duelHitV, i);
        ArrayErase(sys.duelHitBy, i);
        ArrayErase(sys.duelAimed, i);
        ArrayErase(sys.duelIdleT, i);
        ArrayErase(sys.duelLastPos, i);
        ArrayErase(sys.duelStillSince, i);
        ArrayErase(sys.duelLegAt, i);
        ArrayErase(sys.duelHitSeen, i);
        ArrayErase(sys.duelCommitN, i);
        ArrayErase(sys.duelPinN, i);
    }

    // (02:10) two-on-one: why a teammate was not picked
    private static func PinWhy(sys: ref<LFBreach>, why: Int32) -> Void {
        if ArraySize(sys.lfDuelPinWhy) < 6 {
            ArrayResize(sys.lfDuelPinWhy, 6);
        }
        sys.lfDuelPinWhy[why] += 1;
    }

    private static func PinWhyLine(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfDuelPinWhy) < 6 {
            ArrayResize(sys.lfDuelPinWhy, 6);
        }
        return " - teammates left out: on an order or moving " + IntToString(sys.lfDuelPinWhy[0]) + ", past 40 m " + IntToString(sys.lfDuelPinWhy[1])
            + ", melee " + IntToString(sys.lfDuelPinWhy[2]) + ", in her aim " + IntToString(sys.lfDuelPinWhy[3]) + ", no line " + IntToString(sys.lfDuelPinWhy[4])
            + ", own time running " + IntToString(sys.lfDuelPinWhy[5]);
    }

    // (01:35) fighter-seconds in a duel and why the others were not (counted once a second by Try)
    private static func OutLine(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfDuelOut) < 9 {
            ArrayResize(sys.lfDuelOut, 9);
        }
        return ", fighter-seconds in a duel " + IntToString(sys.lfDuelIn) + ", not: too far " + IntToString(sys.lfDuelOut[0])
            + ", no line " + IntToString(sys.lfDuelOut[7]) + ", cover " + IntToString(sys.lfDuelOut[1]) + ", another order " + IntToString(sys.lfDuelOut[2])
            + ", breach push " + IntToString(sys.lfDuelOut[3]) + ", maimed " + IntToString(sys.lfDuelOut[4]) + ", mech / drone " + IntToString(sys.lfDuelOut[5])
            + ", other " + IntToString(sys.lfDuelOut[6]) + ", fighting someone else " + IntToString(sys.lfDuelOut[8]);
    }

    // ---------------------------------------------------------------- (12-06) item 6: commit-rush
    // 1 V reloaded / healed / started a hack in the last 2 s, 2 her Sandevistan runs, 0 neither
    public static func VCommitted(sys: ref<LFBreach>, game: GameInstance, now: Float) -> Int32 {
        if LFDuel.VBusy(sys, now) {
            return 1;
        }
        if GameInstance.GetTimeSystem(game).IsTimeDilationActive(n"sandevistan") {
            return 2;
        }
        return 0;
    }

    // a sprint to its weapon's close range; false = no rush (the hold branch goes on to its other choices)
    private static func Commit(sys: ref<LFBreach>, i: Int32, npc: ref<NPCPuppet>, vPos: Vector4, d: Float, game: GameInstance, now: Float) -> Bool {
        npc.m_lfDuelCommitNext = now + sys.duelCommitRest;   // one try per moment of hers
        if LFDuel.HealthShare(npc) < 0.4 || LFCe.Nerve(npc) < 0.35 || LFCe.Busy(npc) {
            return false;   // hurt or shaken: no commit (the dodges step back instead)
        }
        if sys.duelTier[i] < 2 && LFCe.Bold(npc) < 0.6 && RandF() >= sys.duelCommitChance {
            sys.lfDuelCommitNo += 1;
            return false;
        }
        let close: Float = sys.duelStyle[i] == 1 ? 4.5 : 8.0;
        if d - close < 2.5 {
            // close already: it stays and fires - no dodge off its aim for a moment, the first round sooner
            sys.lfDuelCommitClose += 1;
            sys.duelRestUntil[i] = MaxF(sys.duelRestUntil[i], now + 1.0);
            LFStrike.Snap(sys, npc);
            return true;
        }
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(game);
        if !IsDefined(nav) {
            return false;
        }
        let from: Vector4 = npc.GetWorldPosition();
        let run: Float = MinF(d - close, 10.0);
        let dx: Float = (vPos.X - from.X) / d;
        let dy: Float = (vPos.Y - from.Y) / d;
        // a little across her line, so the sprint is not a straight line into her crosshair
        let across: Float = RandRangeF(0.8, 2.0) * Cast<Float>(sys.duelSide[i]);
        let want: Vector4 = new Vector4(from.X + dx * run - dy * across, from.Y + dy * run + dx * across, from.Z, 1.0);
        let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 1.5, npc);
        // (02:10) a round at her in the last 1.5 s: the spot, closer on the same bearing, has the line too (low cover
        // blocked the raycast - 'no spot' 7 of 13)
        let firing: Bool = now - LFCe.LastShot(npc) < 1.5;
        if !Equals(found.status, worldNavigationRequestStatus.OK) || AbsF(found.point.Z - from.Z) > 1.5 || (!firing && LFStrike.Blocked(game, found.point, vPos))
            || LFKillZone.Blocks(sys, found.point, vPos, now) || Vector4.Distance(found.point, from) < 2.0 {
            sys.lfDuelCommitNoSpot += 1;
            return false;
        }
        LFDuel.EndLeg(sys, i, npc);
        LFDuel.Stop(npc, sys.duelCmd[i]);
        sys.duelCmd[i] = LFDuel.Move(npc, found.point, 0.6);
        if !IsDefined(sys.duelCmd[i]) {
            sys.lfDuelCommitNoSpot += 1;
            return false;
        }
        let seconds: Float = MinF(2.0, Vector4.Distance(found.point, from) / 6.0 + 0.6);
        LFDuel.CommitBurst(sys, npc, sys.duelTier[i], seconds);
        sys.duelFrom[i] = found.point;
        sys.duelStep[i] = 5;
        sys.duelStepUntil[i] = now + seconds;
        sys.duelSide[i] = -sys.duelSide[i];
        sys.duelCommitN[i] += 1;
        sys.lfDuelCommits += 1;
        if LFDuel.VCommitted(sys, game, now) == 2 {
            sys.lfDuelCommitSandy += 1;
        } else {
            sys.lfDuelCommitBusy += 1;
        }
        return true;
    }

    // the commit's speed: a Sandevistan owner with its burst (Oda's dash), everyone else the duel's hop burst
    public static func CommitBurst(sys: ref<LFBreach>, npc: ref<NPCPuppet>, tier: Int32, seconds: Float) -> Void {
        let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(npc.GetGame());
        let owner: Bool = stats.GetStatValue(Cast<StatsObjectID>(npc.GetEntityID()), gamedataStatType.HasSandevistan) > 0.0;
        if !owner || LFStrike.SandyOn(npc) || npc.HasIndividualTimeDilation() {
            LFDuel.Burst(sys, npc, tier, seconds);   // (a running one: Burst gives it the Sandevistan speed)
            return;
        }
        let mult: Float = GameInstance.GetTimeSystem(npc.GetGame()).IsTimeDilationActive() ? 2.0 : sys.duelSandySpeed;
        GameObjectEffectHelper.StartEffectEvent(npc, n"fx_sandevistan_right");
        npc.SetIndividualTimeDilation(n"LF_Duel", mult, seconds * mult);
    }

    // ---------------------------------------------------------------- (12-06) item 9: two-on-one
    // her aim settled on duellist i: up to duelPinCount teammates with a line on her, off her aim, turn and fire sooner
    private static func Pin(sys: ref<LFBreach>, i: Int32, duelist: ref<NPCPuppet>, player: ref<PlayerPuppet>, camPos: Vector4, fwd: Vector4, now: Float) -> Void {
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let pick: array<wref<NPCPuppet>>;
        let pickD: array<Float>;
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc != duelist && npc.IsAttached() && !npc.IsDead() && !ScriptedPuppet.IsDefeated(npc) && !npc.IsMechanical() && !npc.IsDrone()
                && LFWounded.State(sys, npc) == 0 && !npc.HasIndividualTimeDilation() && !LFStrike.SandyOn(npc) {
                let p: Vector4 = npc.GetWorldPosition();
                let dv: Float = Vector4.Distance(p, vPos);
                let j: Int32 = LFDuel.Index(sys, npc);
                // a duellist only while it holds and fires (on a hop or a leg - our move orders - it cannot fire); anyone else not on another order of ours / its own fight
                let free: Bool = j >= 0 ? sys.duelStep[j] == 0 : !LFOrders.Busy(sys, npc);
                let why: Int32 = -1;   // (02:10) the first rule that kept it out
                if !free {
                    why = 0;
                } else if dv > 40.0 {
                    why = 1;
                } else if LFMeleeRush.HoldsMelee(npc) {
                    why = 2;
                } else if LFDuel.OffAngle(camPos, fwd, p) < sys.duelPinAngle {
                    why = 3;
                } else if now - LFCe.LastShot(npc) >= 1.5 && LFStrike.Blocked(game, p, vPos) {
                    why = 4;
                }
                if why >= 0 {
                    LFDuel.PinWhy(sys, why);
                } else {
                    // nearest to her first
                    let k: Int32 = 0;
                    while k < ArraySize(pickD) && pickD[k] <= dv {
                        k += 1;
                    }
                    ArrayInsert(pick, k, npc);
                    ArrayInsert(pickD, k, dv);
                }
            } else if IsDefined(npc) && npc != duelist && npc.IsAttached() && !npc.IsDead() && (npc.HasIndividualTimeDilation() || LFStrike.SandyOn(npc)) {
                LFDuel.PinWhy(sys, 5);
            }
        }
        if ArraySize(pick) == 0 {
            sys.lfDuelPinNone += 1;
            sys.lfDuelPinNext = now + 0.5;   // (not a scan every tick while she holds her aim)
            return;
        }
        let n: Int32 = 0;
        while n < ArraySize(pick) && n < sys.duelPinCount {
            let t: ref<NPCPuppet> = pick[n];
            t.SetIndividualTimeDilation(n"LF_Pin", sys.duelPinSpeed, sys.duelPinTime * sys.duelPinSpeed);
            TargetTrackingExtension.InjectThreat(t, player);
            t.m_lfPinUntil = now + sys.duelPinTime + 0.7;
            t.m_lfPinCounted = false;
            sys.lfDuelPinned += 1;
            n += 1;
        }
        sys.lfDuelPins += 1;
        sys.duelPinN[i] += 1;
        sys.lfDuelPinNext = now + sys.duelPinRest;
    }

    // ---------------------------------------------------------------- helpers
    private static func HelpSpot(sys: ref<LFBreach>, npc: ref<NPCPuppet>, duelist: ref<NPCPuppet>, vPos: Vector4, now: Float, out spot: Vector4, out route: Float) -> Bool {
        let nav: ref<AINavigationSystem> = GameInstance.GetAINavigationSystem(npc.GetGame());
        if !IsDefined(nav) {
            return false;
        }
        let game: GameInstance = npc.GetGame();
        let dp: Vector4 = duelist.GetWorldPosition();
        let bx: Float = dp.X - vPos.X;
        let by: Float = dp.Y - vPos.Y;
        let bl: Float = SqrtF(bx * bx + by * by);
        if bl < 0.5 {
            return false;
        }
        bx = bx / bl;
        by = by / bl;
        let style: Int32 = LFDuel.Style(npc);
        let r: Float = style == 0 ? 5.0 : (LFDuel.BandLow(style) + LFDuel.BandHigh(style)) * 0.5;
        let from: Vector4 = npc.GetWorldPosition();
        let sides: array<Float> = [ 1.0, -1.0 ];
        if RandF() < 0.5 {
            sides = [ -1.0, 1.0 ];
        }
        for s in sides {
            let a: Float = Deg2Rad(RandRangeF(50.0, 100.0) * s);
            let want: Vector4 = new Vector4(vPos.X + (bx * CosF(a) - by * SinF(a)) * r, vPos.Y + (bx * SinF(a) + by * CosF(a)) * r, vPos.Z, 1.0);
            let found: NavigationFindPointResult = nav.FindPointInSphereForCharacter(want, 2.5, npc);
            if Equals(found.status, worldNavigationRequestStatus.OK) && AbsF(found.point.Z - vPos.Z) <= 1.5 && !LFStrike.Blocked(game, found.point, vPos)
                && !LFKillZone.Blocks(sys, found.point, vPos, now) {
                let p: Vector4 = found.point;
                let path: ref<NavigationPath> = nav.CalculatePathForCharacter(from, p, 1.5, npc);
                // (a straight route is one point: the far end)
                if IsDefined(path) && ArraySize(path.path) >= 1 && Vector4.Distance(path.path[ArraySize(path.path) - 1], p) <= 2.5 {
                    let walk: Float = path.CalculateLength() + Vector4.Distance(from, path.path[0]);
                    if walk <= 35.0 && walk <= Vector4.Distance(from, p) * 2.0 + 5.0 {
                        spot = p;
                        route = walk;
                        return true;
                    }
                }
            }
        }
        return false;
    }

    private static func SendHelp(sys: ref<LFBreach>, player: ref<PlayerPuppet>, now: Float) -> Void {
        if !sys.duelHelp || now < sys.lfDuelHelpNext || ArraySize(sys.duelNpc) == 0 || LFOrders.Full(sys) {
            return;
        }
        let game: GameInstance = player.GetGame();
        let vPos: Vector4 = player.GetWorldPosition();
        let duelist: ref<NPCPuppet> = sys.duelNpc[ArraySize(sys.duelNpc) - 1];
        if !IsDefined(duelist) || !duelist.IsAttached() {
            return;
        }
        let dp: Vector4 = duelist.GetWorldPosition();
        for id in sys.alive {
            let npc: ref<NPCPuppet> = GameInstance.FindEntityByID(game, id) as NPCPuppet;
            if IsDefined(npc) && npc != duelist && LFDuel.Eligible(sys, npc) && now >= npc.m_lfDuelHelpNext && Vector4.Distance(npc.GetWorldPosition(), dp) <= 25.0 {
                let p: Vector4 = npc.GetWorldPosition();
                // not fighting her itself yet: farther than the duel range, or a wall between
                if Vector4.Distance(p, vPos) > sys.duelNear || LFStrike.Blocked(game, p, vPos) {
                    npc.m_lfDuelHelpNext = now + 6.0;
                    let spot: Vector4;
                    let route: Float;
                    if LFDuel.HelpSpot(sys, npc, duelist, vPos, now, spot, route) {
                        let controller: ref<AIHumanComponent> = npc.GetAIControllerComponent();
                        if IsDefined(controller) {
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
                            if controller.SendCommand(cmd) {
                                ArrayPush(sys.helpNpc, npc);
                                ArrayPush(sys.helpCmd, cmd);
                                ArrayPush(sys.helpSpot, spot);
                                ArrayPush(sys.helpUntil, now + MinF(route / 5.0 + 1.5, 8.0));
                                sys.lfDuelHelpSent += 1;
                                sys.lfDuelHelpNext = now + 2.0;
                                return;
                            }
                        }
                    }
                }
            }
        }
    }

    private static func TickHelp(sys: ref<LFBreach>, now: Float) -> Void {
        let i: Int32 = ArraySize(sys.helpNpc) - 1;
        while i >= 0 {
            let npc: ref<NPCPuppet> = sys.helpNpc[i];
            let done: Bool = false;
            if !IsDefined(npc) || !npc.IsAttached() || npc.IsDead() || ScriptedPuppet.IsDefeated(npc) {
                done = true;
            } else if Vector4.Distance(npc.GetWorldPosition(), sys.helpSpot[i]) <= 2.0 {
                sys.lfDuelHelpArrived += 1;
                done = true;
            } else if !LFDuel.Running(npc, sys.helpCmd[i]) || now >= sys.helpUntil[i] {
                done = true;
            }
            if done {
                LFDuel.Stop(npc, sys.helpCmd[i]);
                ArrayErase(sys.helpNpc, i);
                ArrayErase(sys.helpCmd, i);
                ArrayErase(sys.helpSpot, i);
                ArrayErase(sys.helpUntil, i);
            }
            i -= 1;
        }
    }

    // ---------------------------------------------------------------- end of fight / load
    public static func Recall(sys: ref<LFBreach>) -> Void {
        let i: Int32 = 0;
        while i < ArraySize(sys.duelNpc) {
            let npc: ref<NPCPuppet> = sys.duelNpc[i];
            if IsDefined(npc) && npc.IsAttached() {
                LFDuel.Stop(npc, sys.duelCmd[i]);
                LFDuel.Unburst(npc);
                npc.m_lfTailActive = false;
            }
            i += 1;
        }
        i = 0;
        while i < ArraySize(sys.helpNpc) {
            let h: ref<NPCPuppet> = sys.helpNpc[i];
            if IsDefined(h) && h.IsAttached() {
                LFDuel.Stop(h, sys.helpCmd[i]);
            }
            i += 1;
        }
        ArrayClear(sys.duelNpc);
        ArrayClear(sys.duelCmd);
        ArrayClear(sys.duelStep);
        ArrayClear(sys.duelStepUntil);
        ArrayClear(sys.duelChain);
        ArrayClear(sys.duelRestUntil);
        ArrayClear(sys.duelSide);
        ArrayClear(sys.duelAimSince);
        ArrayClear(sys.duelAimSeen);
        ArrayClear(sys.duelNeed);
        ArrayClear(sys.duelSeenAt);
        ArrayClear(sys.duelCoverSince);
        ArrayClear(sys.duelTier);
        ArrayClear(sys.duelStyle);
        ArrayClear(sys.duelFrom);
        ArrayClear(sys.duelFireFrom);
        ArrayClear(sys.duelBehind);
        ArrayClear(sys.duelStart);
        ArrayClear(sys.duelWhy);
        ArrayClear(sys.duelDist0);
        ArrayClear(sys.duelHopN);
        ArrayClear(sys.duelGameN);
        ArrayClear(sys.duelLungeN);
        ArrayClear(sys.duelStrafeN);
        ArrayClear(sys.duelSnapN);
        ArrayClear(sys.duelRounds);
        ArrayClear(sys.duelOnTarget);
        ArrayClear(sys.duelHitV);
        ArrayClear(sys.duelHitBy);
        ArrayClear(sys.duelAimed);
        ArrayClear(sys.duelIdleT);
        ArrayClear(sys.duelLastPos);
        ArrayClear(sys.duelStillSince);
        ArrayClear(sys.duelLegAt);
        ArrayClear(sys.duelHitSeen);
        ArrayClear(sys.duelCommitN);
        ArrayClear(sys.duelPinN);
        ArrayClear(sys.helpNpc);
        ArrayClear(sys.helpCmd);
        ArrayClear(sys.helpSpot);
        ArrayClear(sys.helpUntil);
    }

    public static func Line(sys: ref<LFBreach>) -> String {
        if ArraySize(sys.lfDuelStarted) < 6 {
            ArrayResize(sys.lfDuelStarted, 6);
        }
        if ArraySize(sys.lfDuelEnded) < 11 {
            ArrayResize(sys.lfDuelEnded, 11);
        }
        if ArraySize(sys.lfDuelRefused) < 7 {
            ArrayResize(sys.lfDuelRefused, 7);
        }
        return ", duel: started " + IntToString(sys.lfDuelStarted[0] + sys.lfDuelStarted[1] + sys.lfDuelStarted[2] + sys.lfDuelStarted[3] + sys.lfDuelStarted[4] + sys.lfDuelStarted[5]) + " (aimed at " + IntToString(sys.lfDuelStarted[0])
            + ", shot at " + IntToString(sys.lfDuelStarted[1]) + ", near " + IntToString(sys.lfDuelStarted[2]) + ", it fired at her " + IntToString(sys.lfDuelStarted[3]) + ", a cut-off " + IntToString(sys.lfDuelStarted[4]) + ", a blink " + IntToString(sys.lfDuelStarted[5])
            + "), now " + IntToString(ArraySize(sys.duelNpc))
            + ", hops " + IntToString(sys.lfDuelHops) + " (toward V " + IntToString(sys.lfDuelToward) + ", back " + IntToString(sys.lfDuelBack)
            + "), game dodges " + IntToString(sys.lfDuelGame) + " (did not move " + IntToString(sys.lfDuelGameStill) + "), no room " + IntToString(sys.lfDuelNoRoom)
            + ", full runs " + IntToString(sys.lfDuelRuns) + ", lunges " + IntToString(sys.lfDuelLunges) + ", sent behind V " + IntToString(sys.lfDuelEnded[3])
            + ", helpers " + IntToString(sys.lfDuelHelpSent) + " sent / " + IntToString(sys.lfDuelHelpArrived) + " arrived, held by Combat Evolved's order "
            + IntToString(sys.lfDuelHeld) + ", dodged after its shot " + IntToString(sys.lfDuelShotFirst) + " / after the wait "
            + IntToString(sys.lfDuelWindowOut) + ", dodges held for its shot " + IntToString(sys.lfDuelFireHeld)
            + ", strafe legs " + IntToString(sys.lfDuelStrafes) + " (fired in " + IntToString(sys.lfDuelStrafeFired) + ", rounds during " + IntToString(sys.lfDuelStrafeShots)
            + ", no room " + IntToString(sys.lfDuelStrafeNoRoom) + "), rounds during hops " + IntToString(sys.lfDuelHopShots)
            + ", snap dodges: her shot " + IntToString(sys.lfDuelShotDodge) + " (rank said no " + IntToString(sys.lfDuelShotIgnored) + "), a hit " + IntToString(sys.lfDuelHitDodge)
            + " (flinched " + IntToString(sys.lfDuelHitFlinch) + "), idle " + (sys.lfDuelSecs > 0.5 ? IntToString(RoundF(100.0 * sys.lfDuelIdleT / sys.lfDuelSecs)) : "0")
            + " % of " + IntToString(RoundF(sys.lfDuelSecs)) + " duel-seconds"
            + ", ended: lost V " + IntToString(sys.lfDuelEnded[0]) + ", cover " + IntToString(sys.lfDuelEnded[1]) + ", gone " + IntToString(sys.lfDuelEnded[2])
            + ", dead " + IntToString(sys.lfDuelEnded[4]) + ", defeated " + IntToString(sys.lfDuelEnded[5]) + ", maimed " + IntToString(sys.lfDuelEnded[6])
            + ", own fight " + IntToString(sys.lfDuelEnded[7]) + ", rush took it " + IntToString(sys.lfDuelEnded[8]) + ", fight over " + IntToString(sys.lfDuelEnded[9]) + ", too far " + IntToString(sys.lfDuelEnded[10])
            + ", Much Better AI's hops held " + IntToString(sys.lfDuelMbaiHeld) + ", strafe timers shortened " + IntToString(sys.lfDuelStrafeSped)
            + ", crosshair on one, no duel: not counted " + IntToString(sys.lfDuelRefused[0]) + ", in cover " + IntToString(sys.lfDuelRefused[1])
            + ", another order " + IntToString(sys.lfDuelRefused[2]) + ", breach push " + IntToString(sys.lfDuelRefused[3]) + ", maimed " + IntToString(sys.lfDuelRefused[4])
            + ", mech / drone " + IntToString(sys.lfDuelRefused[5]) + ", other " + IntToString(sys.lfDuelRefused[6])
            + ", commit rushes " + IntToString(sys.lfDuelCommits) + " (her reload / heal / hack " + IntToString(sys.lfDuelCommitBusy)
            + ", her Sandevistan " + IntToString(sys.lfDuelCommitSandy) + ", chance said no " + IntToString(sys.lfDuelCommitNo)
            + ", no spot " + IntToString(sys.lfDuelCommitNoSpot) + ", close already " + IntToString(sys.lfDuelCommitClose)
            + ", fired within 3 s " + IntToString(sys.lfDuelCommitFired) + ", ended with no line " + IntToString(sys.lfDuelCommitBlind) + ", rounds during " + IntToString(sys.lfDuelCommitShots)
            + "), two-on-one: her aim settled " + IntToString(sys.lfDuelPins) + " (teammates sped " + IntToString(sys.lfDuelPinned)
            + ", fired in their window " + IntToString(sys.lfDuelPinFired) + ", their rounds " + IntToString(sys.lfDuelPinShots)
            + ", nobody with a line " + IntToString(sys.lfDuelPinNone) + LFDuel.PinWhyLine(sys) + ")" + LFDuel.OutLine(sys);
    }
}

@addField(NPCPuppet)
public let m_lfDuelGameNext: Float;

@addField(NPCPuppet)
public let m_lfDuelLungeNext: Float;

@addField(NPCPuppet)
public let m_lfDuelHelpNext: Float;

@addField(NPCPuppet)
public let m_lfDuelTryNext: Float;

@addField(NPCPuppet)
public let m_lfDuelLegNext: Float;

@addField(NPCPuppet)
public let m_lfDuelSnapNext: Float;

@addField(NPCPuppet)
public let m_lfDuelHitAt: Float;   // (23:00) V's last hit on it (Score.reds)

@addField(NPCPuppet)
public let m_lfDuelCommitNext: Float;   // (12-06, item 6) its next commit try

@addField(NPCPuppet)
public let m_lfCommitEnd: Float;        // ... when its last commit rush ended

@addField(NPCPuppet)
public let m_lfCommitCounted: Bool;     // ... its first round after it counted

@addField(NPCPuppet)
public let m_lfPinUntil: Float;         // (12-06, item 9) its window to fire after her aim settled on a teammate

@addField(NPCPuppet)
public let m_lfPinCounted: Bool;
