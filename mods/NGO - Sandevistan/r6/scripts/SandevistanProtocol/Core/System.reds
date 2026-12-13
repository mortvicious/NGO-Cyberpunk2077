// Sandevistan Protocol - core state (2026-12-09). Phase 1 (2026-12-09 late): Overdrive drives V's Sandevistan - the
// game's own state machine still runs it (Core\Overdrive.reds wraps it), this system holds the numbers: Overdrive
// climbs while it runs and falls after, world slow and V's speed follow it, no charge and no cooldown, the come-down,
// the health floor and the Fluctuation Point cut-off (Let Go for Point I, Distortion for deeper). Design: the Claude Doc "Sandevistan Protocol - abilities and perks"; plan and
// progress: "Progress - Sandevistan Protocol.html" in the project root.
//
//  * Overdrive  (seconds) - how deep V is now. 1 = the lightest use, 80 = where she should let go, Fluctuation Points
//                           past it (SPDepth). Not saved: it is gone within seconds anyway.
//  * Phase      (hours)   - how worn she is: tremor, coughs, Sandevistan glitches, nosebleed, hearing loss, blackouts.
//  * Distortion (days)    - what the deep dives left in her. Only 10 in-game days without the Sandevistan cure it.
//
// Rule: the Sandevistan never kills V by itself (a health floor; past it only the next come-down grows).
module SandevistanProtocol

public class SPSystem extends ScriptableSystem {
    private let m_overdrive: Float;
    private persistent let m_phase: Float;
    private persistent let m_distortion: Float;
    // deepest Fluctuation Point V has ever passed (0 = none) - gates the tree's tiers together with Reflexes
    private persistent let m_deepestPoint: Int32;
    // Insight points not spent yet
    private persistent let m_insight: Int32;
    // in-game seconds since the Sandevistan was last installed (the Distortion cure counts them; 10 days = 864000)
    private persistent let m_cleanSeconds: Float;
    // phase 2: the deepest Overdrive ever reached (Insight at 40 / 60 / 80) and seconds past points not yet paid in Insight
    private persistent let m_bestOd: Float;
    private persistent let m_pastInsight: Float;

    // ---- phase 1 runtime (not saved)
    private let m_running: Bool;
    private let m_lastReal: Float;
    private let m_peak: Float;
    private let m_world: Float = 1.0;
    private let m_v: Float = 1.0;
    private let m_sentWorld: Float = 5.0;
    private let m_sentV: Float = 5.0;
    private let m_comedownUntil: Float;
    private let m_endedAt: Float;
    private let m_thrownAt: Float;
    private let m_removed: Bool;
    private let m_lastRefill: Float;
    private let m_warned: Bool;
    private let m_thrown: Bool;
    private let m_tickGen: Int32;
    private let m_durationMod: ref<gameStatModifierData>;
    private let m_decayMod: ref<gameStatModifierData>;
    private let m_dashFreeMod: ref<gameStatModifierData>;

    // ---- phase 2 runtime (not saved)
    private let m_lastGame: Float;
    private let m_pointNow: Int32;
    private let m_body: ref<SPBody>;
    private let m_p1: ref<SPPointOne>;
    private let m_ctl: ref<SPControl>;
    private let m_feel: ref<SPFeel>;
    private let m_overCapSaid: Float;
    private let m_slip: ref<SPSlipstream>;
    private let m_hud: ref<SPHud>;
    private let m_tech: ref<SPTechnique>;
    // when System Reaper (Combat Awareness, CET) last read the meters - our own bars step aside while it draws them
    private let m_reaperAt: Float;
    private let m_itemWorld: Float;
    // stutters (2026-12-10): real time a drop-out to normal time ends; a steady window (Flow State, Slide Burst)
    private let m_stutterUntil: Float;
    private let m_steadyUntil: Float;
    private let m_stutters: Int32;
    private let m_stutterLog: Float;
    // V's own time before Point I's sprint factor (eased; m_v = this times that factor)
    private let m_vEase: Float = 1.0;
    private let m_slowedAt: Float;
    private let m_slowedLog: Float;

    private func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
        this.m_running = false;
        this.m_durationMod = null;
        this.m_decayMod = null;
        this.m_lastGame = 0.0;
        if !IsDefined(this.m_body) {
            this.m_body = new SPBody();
            this.m_p1 = new SPPointOne();
            this.m_hud = new SPHud();
        }
        if !IsDefined(this.m_tech) {
            this.m_tech = new SPTechnique();
        }
        this.m_tech.Reset();
        if !IsDefined(this.m_ctl) {
            this.m_ctl = new SPControl();
        }
        this.m_ctl.Reset();
        if !IsDefined(this.m_feel) {
            this.m_feel = new SPFeel();
        }
        this.m_feel.Reset();
        if !IsDefined(this.m_slip) {
            this.m_slip = new SPSlipstream();
        }
        this.m_slip.Reset();
        this.m_body.Reset();
        this.m_p1.Reset();
        // a new loop; one left from before (a second attach) sees an old number and stops
        this.m_tickGen += 1;
        this.ArmTick(1.0);
    }

    private final func ArmTick(seconds: Float) -> Void {
        let cb = new SPTick();
        cb.sys = this;
        cb.gen = this.m_tickGen;
        GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(cb, seconds, false);
    }

    public final func Player() -> ref<PlayerPuppet> {
        return GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject() as PlayerPuppet;
    }

    public final func RealNow() -> Float {
        return EngineTime.ToFloat(GameInstance.GetEngineTime(this.GetGameInstance()));
    }

    public final func Drives() -> Bool {
        return SPSettings.Now().odOn;
    }

    public final func Running() -> Bool {
        return this.m_running;
    }

    public final func Feel() -> ref<SPFeel> {
        if !IsDefined(this.m_feel) {
            this.m_feel = new SPFeel();
            this.m_feel.Reset();
        }
        return this.m_feel;
    }

    // asked by the Sandevistan's start condition (Core\Overdrive.reds): Overdrive at the cap already - a start would be
    // thrown out the same frame and still cost a come-down (seen 12-13 02:25: started at 117 with the cap at 100)
    public final func RefusesOverCap() -> Bool {
        if !SPSettings.Now().odOn || this.m_running || this.m_overdrive < this.Cap() - 1.0 {
            return false;
        }
        let now = this.RealNow();
        if now - this.m_overCapSaid > 1.5 {
            this.m_overCapSaid = now;
            let player = this.Player();
            if IsDefined(player) {
                SPLog.Say(player, "OVERDRIVE " + FloatToStringPrec(this.m_overdrive, 0) + " - AT THE LIMIT, LET IT FALL FIRST", 1.5);
            }
            SPLog.Line("start refused: Overdrive " + FloatToStringPrec(this.m_overdrive, 1) + " at the cap " + FloatToStringPrec(this.Cap(), 0));
        }
        this.Refused("start refused at the cap");
        return true;
    }

    // the Sandevistan would not start or let go by itself: the short circuit (Core\Feel.reds)
    public final func Refused(why: String) -> Void {
        let player = this.Player();
        if IsDefined(player) {
            this.Feel().ShortCircuit(this, player, why);
        }
    }

    public final func JustEnded() -> Bool {
        let now = this.RealNow();
        return this.m_endedAt > 0.0 && now >= this.m_endedAt && now < this.m_endedAt + 1.1;
    }

    public final func Resend() -> Void {
        this.m_sentWorld = 5.0;
        this.m_sentV = 5.0;
    }

    // the cap: ask the state machine to end (the game's own queued request), and if it is still running 0.3 s later,
    // take the Sandevistan's buff away (its exit check then ends it)
    public final func ThrowOut(player: ref<PlayerPuppet>) -> Void {
        let now = this.RealNow();
        if this.m_thrownAt <= 0.0 {
            this.m_thrownAt = now;
            this.m_removed = false;
            let evt = new PSMPostponedParameterBool();
            evt.id = n"requestSandevistanDeactivation";
            evt.value = true;
            player.QueueEvent(evt);
        } else if !this.m_removed && now - this.m_thrownAt > 0.3 {
            this.m_removed = true;
            StatusEffectHelper.RemoveAllStatusEffectsByType(player, gamedataStatusEffectType.Sandevistan);
            SPLog.Line("cap: the request did not end it in 0.3 s, buff removed");
        }
    }

    public final func InComedown() -> Bool {
        return this.RealNow() < this.m_comedownUntil;
    }

    public final func World() -> Float {
        return this.m_world;
    }

    public final func VSpeed() -> Float {
        return this.m_v;
    }

    public final func AddOverdrive(n: Float) -> Void {
        this.m_overdrive = MaxF(0.0, this.m_overdrive + n);
    }

    // 10 times a second, real time: Overdrive falls while the Sandevistan is off; our two stat modifiers on V
    public final func Tick(gen: Int32) -> Void {
        if gen != this.m_tickGen {
            return;
        }
        let player = this.Player();
        if !IsDefined(player) || !player.IsAttached() {
            this.ArmTick(1.0);
            return;
        }
        let set = SPSettings.Now();
        this.Modifiers(player, set.odOn);
        this.DashFree(player, set.odOn && set.dashEndless && GameInstance.GetStatsSystem(this.GetGameInstance()).GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.HasSandevistan) > 0.0);
        let now = this.RealNow();
        this.Wear(player, set);
        this.m_body.Tick(this, player, set);
        this.m_tech.Tick(this, player);
        this.Slowed(player, set, now);
        if !this.m_running {
            this.m_p1.Off(player);
            this.m_ctl.Off(player);
            this.m_slip.Off(player);
            let dt = ClampF(now - this.m_lastReal, 0.0, 0.5);
            if this.m_overdrive > 0.0 {
                this.m_overdrive = MaxF(0.0, this.m_overdrive - dt * MaxF(set.odFallMin, this.m_overdrive * set.odFallShare) / this.Feed());
            }
            if set.odOn && now - this.m_lastRefill > 0.5 {
                this.Refill(player);
                this.m_lastRefill = now;
            }
            this.m_lastReal = now;
        }
        // the sway of depth: the camera swims more the deeper V runs (0 below the control range)
        this.Feel().Hold(SPFeel.SwayDepth(), this.m_running ? MaxF(set.csCam, 0.0) * SPControl.Depth(this, set) : 0.0, 1.0, 1.5);
        this.Feel().Update(this, player);
        this.m_hud.Update(this, set);
        this.ArmTick(0.1);
    }

    // while Overdrive drives: the Sandevistan's buff lasts as long as Overdrive allows, its charge never drains
    private final func Modifiers(player: ref<PlayerPuppet>, on: Bool) -> Void {
        let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
        let id = Cast<StatsObjectID>(player.GetEntityID());
        if on && !IsDefined(this.m_durationMod) {
            this.m_durationMod = RPGManager.CreateStatModifier(gamedataStatType.TimeDilationSandevistanDuration, gameStatModifierType.Additive, 3600.0);
            stats.AddModifier(id, this.m_durationMod);
            this.m_decayMod = RPGManager.CreateStatModifier(gamedataStatType.PlayerSandevistanChargesDecayEnabled, gameStatModifierType.Additive, -1.0);
            stats.AddModifier(id, this.m_decayMod);
        } else if !on && IsDefined(this.m_durationMod) {
            stats.RemoveModifier(id, this.m_durationMod);
            stats.RemoveModifier(id, this.m_decayMod);
            this.m_durationMod = null;
            this.m_decayMod = null;
        }
    }

    // endless dashes cost no stamina (the game gates air dashes on stamina > 0)
    private final func DashFree(player: ref<PlayerPuppet>, on: Bool) -> Void {
        let stats = GameInstance.GetStatsSystem(this.GetGameInstance());
        let id = Cast<StatsObjectID>(player.GetEntityID());
        if on && !IsDefined(this.m_dashFreeMod) {
            this.m_dashFreeMod = RPGManager.CreateStatModifier(gamedataStatType.IsDodgeStaminaFree, gameStatModifierType.Additive, 1.0);
            stats.AddModifier(id, this.m_dashFreeMod);
        } else if !on && IsDefined(this.m_dashFreeMod) {
            stats.RemoveModifier(id, this.m_dashFreeMod);
            this.m_dashFreeMod = null;
        }
    }

    private final func Refill(player: ref<PlayerPuppet>) -> Void {
        GameInstance.GetStatPoolsSystem(this.GetGameInstance())
            .RequestSettingStatPoolMaxValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatPoolType.SandevistanCharge, player);
    }

    // world time and V's own time for an Overdrive
    // The implant sets the speed (2026-12-10, the player: "each Sandevistan has a fixed speed"): the world's slow is
    // the item's own TimeDilationSandevistanTimeScale, V's own time a fixed setting. Only past a Fluctuation Point
    // the implant overclocks: one step deeper per point. Changes ease in over spdEase.
    public final func Rated(player: ref<PlayerPuppet>, dt: Float) -> Void {
        let set = SPSettings.Now();
        if !set.spdFixed {
            this.Curve(this.m_overdrive);
            return;
        }
        let item = GameInstance.GetStatsSystem(this.GetGameInstance()).GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.TimeDilationSandevistanTimeScale);
        if item <= 0.0 || item >= 1.0 {
            item = 0.3;
        }
        this.m_itemWorld = item;
        let n = Cast<Float>(this.m_pointNow);
        let world = ClampF(item * PowF(ClampF(set.ocWorld, 0.1, 1.0), n), 0.005, 1.0);
        let v = MaxF(set.vBase, 0.1) * PowF(MaxF(set.ocV, 1.0), n);
        if dt < 0.0 || set.spdEase <= 0.01 {
            this.m_world = world;
            this.m_vEase = v;
            this.m_v = v;
            return;
        }
        let k = ClampF(dt / set.spdEase, 0.0, 1.0);
        this.m_world += (world - this.m_world) * k;
        this.m_vEase += (v - this.m_vEase) * k;
        this.m_v = this.m_vEase;
    }

    // Stability: under strain the implant drops out to normal time for a moment (0.1-0.3 s), then catches again.
    // Rate grows in a straight line above stAbove (stRate a second at 80 above it); Phase II and worse adds stray
    // ones at any depth; Grit (tree index 9) makes them 30 % rarer; a steady window (Steady) holds them off.
    private final func Stutter(player: ref<PlayerPuppet>, set: ref<SPSettings>, dt: Float) -> Void {
        let now = this.RealNow();
        if this.m_stutterUntil > 0.0 {
            if now < this.m_stutterUntil {
                this.m_world = 1.0;
                this.m_v = 1.0;
                return;
            }
            this.StutterOff(player);
            this.Rated(player, -1.0);
            return;
        }
        if !set.stOn || now < this.m_steadyUntil || dt <= 0.0 {
            return;
        }
        let rate: Float = 0.0;
        if this.m_overdrive > set.stAbove {
            rate += MaxF(set.stRate, 0.0) * (this.m_overdrive - set.stAbove) / 80.0;
        }
        let deg = this.FeltDegree();
        if deg >= 2 {
            rate += MaxF(set.stPhase, 0.0) * Cast<Float>(deg - 1);
        }
        if this.Level(9) > 0 {
            rate *= 0.7;
        }
        if rate <= 0.0 || RandF() >= rate * dt {
            return;
        }
        let depth = ClampF((this.m_overdrive - set.stAbove) / 120.0, 0.0, 1.0);
        let secs = set.stMin + MaxF(set.stMax - set.stMin, 0.0) * ClampF(depth * (0.5 + 0.5 * RandF()) + 0.2 * RandF(), 0.0, 1.0);
        this.m_stutterUntil = now + secs;
        this.m_stutters += 1;
        this.m_world = 1.0;
        this.m_v = 1.0;
        if set.stFx {
            // 2026-12-13: the netrunner-hack glitch (seen on screen in the game's own hacks) and a hard jolt, held at
            // least 0.4 s so the eye catches it; the old scene-skip glitch for 0.1 s never showed
            this.Feel().Look(this, player, n"hacking_glitch_low", MaxF(secs, 0.4));
            this.Feel().Pulse(this, SPFeel.ShakeHard(), 0.9, MaxF(secs, 0.3), 0.05, 0.25);
            this.Feel().Bump(0.1);
            SPFeel.Kick(player, 0.8);
        }
        if now - this.m_stutterLog > 2.0 {
            this.m_stutterLog = now;
            SPLog.Line("stutter " + FloatToStringPrec(secs, 2) + " s at Overdrive " + FloatToStringPrec(this.m_overdrive, 0)
                + ", Phase " + FloatToStringPrec(this.m_phase, 2) + " (" + IntToString(this.m_stutters) + " this run)");
        }
    }

    private final func StutterOff(player: ref<PlayerPuppet>) -> Void {
        if this.m_stutterUntil <= 0.0 {
            return;
        }
        this.m_stutterUntil = 0.0;
    }

    // a window with no stutters (Flow State links, Slide Burst - phase 6+)
    public final func IsSteady() -> Bool {
        return this.RealNow() < this.m_steadyUntil;
    }

    public final func Steady(secs: Float) -> Void {
        this.m_steadyUntil = MaxF(this.m_steadyUntil, this.RealNow() + secs);
    }

    public final func ItemWorld() -> Float {
        return this.m_itemWorld;
    }

    public final func Curve(od: Float) -> Void {
        let set = SPSettings.Now();
        let k = MaxF(set.depthScale, 1.0);
        let fall = PowF(2.718282, -od / k);
        this.m_world = ClampF(set.worldDeep + (set.worldStart - set.worldDeep) * fall, 0.005, 1.0);
        this.m_v = 1.0 + MaxF(set.vExtra, 0.0) * (1.0 - fall);
    }

    // the deepest Overdrive V may reach now: Point I needs Let Go (tree index 8), each deeper point that Distortion degree
    public final func Cap() -> Float {
        let passable = 0;
        if this.Level(8) > 0 {
            passable = 1;
            let degree = FloorF(this.m_distortion);
            while passable < 50 && degree >= passable + 1 {
                passable += 1;
            }
        }
        return SPDepth.Point(passable + 1);
    }

    // the Sandevistan came on (Core\Overdrive.reds)
    public final func Begin(player: ref<PlayerPuppet>) -> Void {
        this.m_running = true;
        this.m_lastReal = this.RealNow();
        this.m_overdrive = MaxF(this.m_overdrive, 1.0);
        this.m_peak = this.m_overdrive;
        this.m_warned = this.m_overdrive >= SPSettings.Now().cdAbove;
        this.m_thrown = false;
        this.m_pointNow = SPDepth.PointAt(this.m_overdrive);
        this.m_thrownAt = 0.0;
        this.m_removed = false;
        this.m_sentWorld = 5.0;
        this.m_sentV = 5.0;
        this.m_stutters = 0;
        this.Rated(player, -1.0);
        this.Refill(player);
        SPPreAim.Snap(this, player, SPSettings.Now().paAngle, "start");
        SPCompat.OnStart(player);
        SPLog.Line("start at Overdrive " + FloatToStringPrec(this.m_overdrive, 1) + ", world " + FloatToStringPrec(this.m_world, 2)
            + " (implant " + FloatToStringPrec(this.m_itemWorld, 2) + (SPSettings.Now().spdFixed ? ", fixed" : ", old curve") + ")"
            + ", V x" + FloatToStringPrec(this.m_v, 2) + ", cap " + FloatToStringPrec(this.Cap(), 0));
    }

    // every frame while it runs. Returns true when V must be thrown out (the cap reached).
    public final func Run(player: ref<PlayerPuppet>) -> Bool {
        let set = SPSettings.Now();
        let now = this.RealNow();
        let dt = ClampF(now - this.m_lastReal, 0.0, 0.1);
        this.m_lastReal = now;
        // Breath Control (tree index 6): 10 % slower a level; high Phase pulls faster
        let breath = MaxF(0.1, 1.0 - 0.1 * Cast<Float>(this.Level(6)));
        this.m_overdrive += dt * set.odRise * (1.0 + this.m_overdrive / MaxF(set.odRiseGrowth, 1.0)) * this.Feed() * breath;
        let cap = this.Cap();
        let point = SPDepth.PointAt(MinF(this.m_overdrive, cap));
        if point > this.m_deepestPoint {
            this.m_deepestPoint = point;
            SPLog.Line("deepest point now " + SPDepth.Roman(point));
            if set.inOn && set.inPoint > 0 {
                this.Earn(player, set.inPoint * point, "first touch of Point " + SPDepth.Roman(point));
            }
            if this.m_overdrive < cap {
                SPLog.Say(player, "FLUCTUATION POINT " + SPDepth.Roman(point), 3.0);
            }
        }
        // passing a point (below the cap = V goes through it): its sound, every time
        let through = this.m_overdrive < cap ? point : 0;
        if through > this.m_pointNow {
            GameObject.PlaySoundEvent(player, through == 1 ? n"global_cyberspace_blackwall_impact_1" : n"global_cyberspace_blackwall_impact_2");
            SPLog.Line("through Point " + SPDepth.Roman(through) + " at Overdrive " + FloatToStringPrec(this.m_overdrive, 1)
                + (set.spdFixed ? " - overclock " + SPDepth.Roman(through) + ": world x" + FloatToStringPrec(this.m_itemWorld * PowF(ClampF(set.ocWorld, 0.1, 1.0), Cast<Float>(through)), 3)
                + ", V x" + FloatToStringPrec(MaxF(set.vBase, 0.1) * PowF(MaxF(set.ocV, 1.0), Cast<Float>(through)), 2) : ""));
        }
        this.m_pointNow = through;
        this.Gains(player, set, dt, through);
        if !this.m_warned && this.m_overdrive >= set.cdAbove {
            this.m_warned = true;
            SPLog.Say(player, "OVERDRIVE " + FloatToStringPrec(set.cdAbove, 0) + " - LET GO NOW", 2.5);
        }
        if this.m_overdrive >= cap {
            this.m_overdrive = cap;
            if !this.m_thrown {
                this.m_thrown = true;
                SPLog.Say(player, "FLUCTUATION POINT " + SPDepth.Roman(SPDepth.PointAt(cap)) + " - THE SANDEVISTAN LETS GO OF YOU", 3.0);
                this.Feel().ShortCircuit(this, player, "thrown out at the cap");
                SPLog.Line("thrown out at the cap " + FloatToStringPrec(cap, 0));
            }
            return true;
        }
        this.m_peak = MaxF(this.m_peak, this.m_overdrive);
        this.Rated(player, dt);
        this.m_v *= this.m_p1.Run(this, player, set, through >= 1);
        this.Stutter(player, set, dt);
        this.m_ctl.Run(this, player, set);
        this.m_slip.Run(this, player);
        if now - this.m_lastRefill > 0.25 {
            this.Refill(player);
            this.m_lastRefill = now;
        }
        SPCompat.OnTick(player);
        return false;
    }

    // true once when the world or V's time moved far enough to be sent to the time system again
    public final func TakeChange() -> Bool {
        if AbsF(this.m_world - this.m_sentWorld) > 0.008 || AbsF(this.m_v - this.m_sentV) > 0.01 {
            this.m_sentWorld = this.m_world;
            this.m_sentV = this.m_v;
            return true;
        }
        return false;
    }

    // the Sandevistan ended (by V, the cap, or the game)
    public final func End(player: ref<PlayerPuppet>) -> Void {
        if IsDefined(player) {
            this.StutterOff(player);
        }
        if this.m_running && this.m_stutters > 0 {
            SPLog.Line("stutters this run: " + IntToString(this.m_stutters));
        }
        if !this.m_running {
            return;
        }
        this.m_running = false;
        this.m_pointNow = 0;
        this.m_p1.Off(player);
        if IsDefined(this.m_slip) {
            this.m_slip.Off(player);
        }
        if IsDefined(this.m_ctl) {
            this.m_ctl.Off(player);
            let smears = this.m_ctl.Smears();
            if smears > 0 {
                SPLog.Line("control: " + IntToString(smears) + " smears this run");
            }
        }
        this.m_endedAt = this.RealNow();
        this.m_lastReal = this.m_endedAt;
        let set = SPSettings.Now();
        let od = this.m_overdrive;
        SPLog.Line("end at Overdrive " + FloatToStringPrec(od, 1) + ", peak " + FloatToStringPrec(this.m_peak, 1));
        if od > set.cdAbove && IsDefined(player) {
            let over = od - set.cdAbove;
            let secs = MinF(set.cdBase + over / 10.0 * set.cdPer10, set.cdMax);
            // Grit (tree index 9): come-downs 30 % shorter
            if this.Level(9) > 0 {
                secs *= 0.7;
            }
            let hard = FloorF(this.m_phase) >= set.inComedownDegree;
            if set.phOn {
                this.m_phase += MaxF(set.phComedown, 0.0);
            }
            if hard && set.inOn && set.inComedown > 0 {
                this.Earn(player, set.inComedown, "a come-down at Phase " + FloatToStringPrec(this.m_phase, 1));
            }
            if secs > 0.05 {
                this.m_comedownUntil = this.RealNow() + secs;
                GameInstance.GetTimeSystem(this.GetGameInstance()).SetTimeDilationOnLocalPlayerZero(n"sp_comedown", set.cdSpeed, secs);
                // the game's clean-up 1 s after a Sandevistan resets V's own time: put the rest of the come-down back after it
                if secs > 1.1 {
                    let again = new SPComedownAgain();
                    again.sys = this;
                    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(again, 1.15, false);
                }
            }
            // the crash after the high: V turns sick (the unwell level rises - slow sway, drunk screen) and a jolt
            this.Feel().Bump(MaxF(set.cdFeel, 0.0) * (1.0 + 0.1 * secs));
            SPFeel.Kick(player, 1.2);
            let pools = GameInstance.GetStatPoolsSystem(this.GetGameInstance());
            let id = Cast<StatsObjectID>(player.GetEntityID());
            let health = pools.GetStatPoolValue(id, gamedataStatPoolType.Health, true);
            let cost = over / 10.0 * set.cdHealth;
            if cost > 0.0 && health > set.healthFloor {
                pools.RequestSettingStatPoolValue(id, gamedataStatPoolType.Health, MaxF(set.healthFloor, health - cost), player, true);
            }
            SPLog.Say(player, "COME-DOWN", MaxF(secs, 1.0));
            SPLog.Line("come-down " + FloatToStringPrec(secs, 1) + " s, health " + FloatToStringPrec(health, 0) + " % - "
                + FloatToStringPrec(cost, 1) + " (floor " + FloatToStringPrec(set.healthFloor, 0) + ")");
        }
        SPCompat.OnEnd(player);
    }

    public final func ComedownAgain() -> Void {
        let left = this.m_comedownUntil - this.RealNow();
        if left > 0.05 {
            GameInstance.GetTimeSystem(this.GetGameInstance()).SetTimeDilationOnLocalPlayerZero(n"sp_comedown", SPSettings.Now().cdSpeed, left);
        }
    }

    // ---- phase 2: Phase, Distortion, Insight

    // high Phase pulls deeper: Overdrive rises x Feed and falls / Feed
    public final func Feed() -> Float {
        let set = SPSettings.Now();
        return set.phOn ? 1.0 + MaxF(set.phFeed, 0.0) * this.m_phase : 1.0;
    }

    // the Phase degree the body feels: Grit (tree index 9) makes it one milder
    public final func FeltDegree() -> Int32 {
        let d = FloorF(this.m_phase);
        if this.Level(9) > 0 {
            d -= 1;
        }
        return Max(0, d);
    }

    // every frame while the Sandevistan runs: what this second deep costs and teaches
    private final func Gains(player: ref<PlayerPuppet>, set: ref<SPSettings>, dt: Float, through: Int32) -> Void {
        let before = FloorF(this.m_phase);
        let beforeD = FloorF(this.m_distortion);
        if set.phOn {
            if this.m_overdrive > set.cdAbove {
                this.m_phase += dt * MaxF(set.phAbove, 0.0);
            }
            if through > 0 {
                this.m_phase += dt * MaxF(set.phPast, 0.0) * Cast<Float>(through);
                this.m_distortion += dt * MaxF(set.dsPast, 0.0) * Cast<Float>(through);
                this.m_cleanSeconds = 0.0;
            }
        }
        if FloorF(this.m_phase) > before {
            SPLog.Line("Phase now " + SPDepth.Roman(FloorF(this.m_phase)));
            SPLog.Say(player, "PHASE " + SPDepth.Roman(FloorF(this.m_phase)), 2.5);
        }
        if FloorF(this.m_distortion) > beforeD {
            SPLog.Line("Distortion now " + SPDepth.Roman(FloorF(this.m_distortion)));
            SPLog.Say(player, "DISTORTION " + SPDepth.Roman(FloorF(this.m_distortion)), 3.0);
        }
        if !set.inOn {
            this.m_bestOd = MaxF(this.m_bestOd, this.m_overdrive);
            return;
        }
        let marks: array<Float> = [40.0, 60.0, 80.0];
        for m in marks {
            if this.m_overdrive >= m && this.m_bestOd < m && set.inDepth > 0 {
                this.Earn(player, set.inDepth, "Overdrive " + FloatToStringPrec(m, 0) + " for the first time");
            }
        }
        this.m_bestOd = MaxF(this.m_bestOd, this.m_overdrive);
        if through > 0 {
            this.m_pastInsight += dt;
            let need = MaxF(set.inPastSecs, 1.0);
            if this.m_pastInsight >= need {
                this.m_pastInsight -= need;
                this.Earn(player, 1, FloatToStringPrec(need, 0) + " s past a point");
            }
        }
    }

    private final func Earn(player: ref<PlayerPuppet>, n: Int32, why: String) -> Void {
        if n <= 0 {
            return;
        }
        this.AddInsight(n);
        SPLog.Line("insight +" + IntToString(n) + " (" + why + "), now " + IntToString(this.m_insight));
        SPLog.Say(player, "+" + IntToString(n) + " INSIGHT", 2.0);
    }

    // 10 times a second, by game time: Phase heals (slower with Distortion), Distortion is cured by days without any
    // Sandevistan installed
    private final func Wear(player: ref<PlayerPuppet>, set: ref<SPSettings>) -> Void {
        let now = GameInstance.GetTimeSystem(this.GetGameInstance()).GetGameTimeStamp();
        if this.m_lastGame <= 0.0 || now < this.m_lastGame {
            this.m_lastGame = now;
            return;
        }
        let secs = MinF(now - this.m_lastGame, 172800.0);
        this.m_lastGame = now;
        if secs <= 0.0 {
            return;
        }
        if this.m_phase > 0.0 && !this.m_running {
            let rate = player.IsInCombat() ? set.phHealIn : set.phHealOut;
            let before = FloorF(this.m_phase);
            this.m_phase = MaxF(0.0, this.m_phase - MaxF(rate, 0.0) * secs / 3600.0 / (1.0 + MaxF(set.dsSlow, 0.0) * this.m_distortion));
            if FloorF(this.m_phase) < before {
                SPLog.Line("Phase healed to " + FloatToStringPrec(this.m_phase, 2));
            }
        }
        if this.m_distortion > 0.0 {
            let has = GameInstance.GetStatsSystem(this.GetGameInstance()).GetStatBoolValue(Cast<StatsObjectID>(player.GetEntityID()), gamedataStatType.HasSandevistan);
            if has {
                this.m_cleanSeconds = 0.0;
            } else {
                this.m_cleanSeconds += secs;
                if this.m_cleanSeconds >= MaxF(set.dsCureDays, 1.0) * 86400.0 {
                    SPLog.Line("Distortion cured after " + FloatToStringPrec(this.m_cleanSeconds / 86400.0, 1) + " days without a Sandevistan");
                    SPLog.Say(player, "THE DISTORTION IS GONE", 3.0);
                    this.m_distortion = 0.0;
                    this.m_cleanSeconds = 0.0;
                }
            }
        }
    }

    // the Sandevistan's start condition asks (Core\Overdrive.reds): Phase II can make a start fail
    public final func FailsStart() -> Bool {
        return IsDefined(this.m_body) && this.m_body.FailsStart(this);
    }

    // Every slowing of time on V is a small Sandevistan (the player's rule): Distortion grows by its strength.
    // Menus, the weapon wheel, photo mode, breach and time skips do not count; the scanner only by choice.
    private final func Slowed(player: ref<PlayerPuppet>, set: ref<SPSettings>, now: Float) -> Void {
        let dt = ClampF(now - this.m_slowedAt, 0.0, 0.5);
        this.m_slowedAt = now;
        if set.krOn && set.krNoCooldown {
            StatusEffectHelper.RemoveStatusEffect(player, t"BaseStatusEffect.KerenzikovCooldown");
        }
        if dt <= 0.0 || set.dsDilation <= 0.0 {
            return;
        }
        let ts = GameInstance.GetTimeSystem(this.GetGameInstance());
        if !ts.IsTimeDilationActive() || ts.IsPausedState() {
            return;
        }
        let ui: array<CName> = [n"radialMenu", n"photomode", n"WorldMap", n"UI_TutorialPopup", n"minigame", n"TimeSkip"];
        for r in ui {
            if ts.IsTimeDilationActive(r) {
                return;
            }
        }
        if !set.dsScanner && ts.IsTimeDilationActive(n"focusMode") {
            return;
        }
        let world = ts.GetActiveTimeDilation();
        if world < 0.02 || world >= 0.99 {
            return;
        }
        this.AddDistortion(player, dt * set.dsDilation * (1.0 - world));
        if now - this.m_slowedLog > 5.0 {
            this.m_slowedLog = now;
            SPLog.Line("slowed time x" + FloatToStringPrec(world, 2) + ": Distortion now " + FloatToStringPrec(this.m_distortion, 3));
        }
    }

    // Distortion added by anything; says so when it reaches the next degree
    public final func AddDistortion(player: ref<PlayerPuppet>, n: Float) -> Void {
        if n <= 0.0 {
            return;
        }
        let before = FloorF(this.m_distortion);
        this.m_distortion += n;
        if FloorF(this.m_distortion) > before {
            SPLog.Line("Distortion now " + SPDepth.Roman(FloorF(this.m_distortion)));
            SPLog.Say(player, "DISTORTION " + SPDepth.Roman(FloorF(this.m_distortion)), 3.0);
        }
    }

    // System Reaper's reading (CET Lua, 5 times a second): numbers only, never a game object.
    // "overdrive|next point|safe limit|cap|point now|phase|distortion|flags|insight|world now"; flags 1 running, 2 come-down
    public final func Meters() -> String {
        this.m_reaperAt = this.RealNow();
        let od = this.m_overdrive;
        let flags: Int32 = 0;
        if this.m_running {
            flags += 1;
        }
        if this.InComedown() {
            flags += 2;
        }
        return FloatToStringPrec(od, 2) + "|" + FloatToStringPrec(SPDepth.Point(SPDepth.PointAt(od) + 1), 1) + "|"
            + FloatToStringPrec(SPDepth.SafeLimit(), 1) + "|" + FloatToStringPrec(this.Cap(), 1) + "|"
            + IntToString(this.m_pointNow) + "|" + FloatToStringPrec(this.m_phase, 3) + "|"
            + FloatToStringPrec(this.m_distortion, 3) + "|" + IntToString(flags) + "|" + IntToString(this.m_insight) + "|"
            + FloatToStringPrec(this.m_running ? this.m_world : 1.0, 3);
    }

    // System Reaper read the meters within the last second
    public final func ReaperDraws() -> Bool {
        let now = this.RealNow();
        return this.m_reaperAt > 0.0 && now - this.m_reaperAt < 1.0 && now >= this.m_reaperAt;
    }

    public final func Technique() -> ref<SPTechnique> {
        return this.m_tech;
    }

    public final func Speed() -> Float {
        return IsDefined(this.m_p1) ? this.m_p1.Speed() : 0.0;
    }

    public static func Get(game: GameInstance) -> ref<SPSystem> {
        return GameInstance.GetScriptableSystemsContainer(game).Get(n"SandevistanProtocol.SPSystem") as SPSystem;
    }

    public final func Overdrive() -> Float {
        return this.m_overdrive;
    }

    public final func Phase() -> Float {
        return this.m_phase;
    }

    public final func Distortion() -> Float {
        return this.m_distortion;
    }

    public final func DeepestPoint() -> Int32 {
        return this.m_deepestPoint;
    }

    public final func Insight() -> Int32 {
        return this.m_insight;
    }

    // the Fluctuation Point V is past right now (0 = none)
    public final func PointNow() -> Int32 {
        return SPDepth.PointAt(this.m_overdrive);
    }

    // ---- the tree (UI\Tree*.reds). Levels are saved by the perk's index in SPTree.Defs(): never reorder that list,
    // only append to it.
    private persistent let m_levels: array<Int32>;

    public final func Level(index: Int32) -> Int32 {
        if index < 0 || index >= ArraySize(this.m_levels) {
            return 0;
        }
        return this.m_levels[index];
    }

    public final func SetLevel(index: Int32, level: Int32) -> Void {
        if index < 0 {
            return;
        }
        while ArraySize(this.m_levels) <= index {
            ArrayPush(this.m_levels, 0);
        }
        this.m_levels[index] = Max(0, level);
    }

    public final func AddInsight(n: Int32) -> Void {
        this.m_insight = Max(0, this.m_insight + n);
    }

    // ---- debug only (the tree's debug strip): set the meters to see how the screen answers them
    public final func DebugSetMeters(overdrive: Float, phase: Float, distortion: Float, deepest: Int32) -> Void {
        this.m_overdrive = MaxF(0.0, overdrive);
        this.m_phase = MaxF(0.0, phase);
        this.m_distortion = MaxF(0.0, distortion);
        this.m_deepestPoint = Max(0, deepest);
    }
}

// Fluctuation Points: thresholds on Overdrive past 80, ever wider apart, with no last one.
// Points I, II, III at 100, 140, 200; after that each gap is 1.5 times the one before (290, 425, 627.5 ...).
public abstract class SPDepth {
    public static func SafeLimit() -> Float {
        return 80.0;
    }

    // the Overdrive value of point n (n >= 1)
    public static func Point(n: Int32) -> Float {
        if n <= 0 {
            return 0.0;
        }
        let at: Float = 100.0;
        let gap: Float = 40.0;
        let i: Int32 = 1;
        while i < n {
            at += gap;
            gap *= 1.5;
            i += 1;
        }
        return at;
    }

    // how many points the given Overdrive has passed (0 = none); capped at 50 only to keep the loop finite
    public static func PointAt(overdrive: Float) -> Int32 {
        let n: Int32 = 0;
        while n < 50 && overdrive >= SPDepth.Point(n + 1) {
            n += 1;
        }
        return n;
    }

    // name of a point for logs and the HUD: I, II, III, IV ...
    public static func Roman(n: Int32) -> String {
        switch n {
            case 1: return "I";
            case 2: return "II";
            case 3: return "III";
            case 4: return "IV";
            case 5: return "V";
            case 6: return "VI";
            case 7: return "VII";
            case 8: return "VIII";
            case 9: return "IX";
            case 10: return "X";
        }
        return IntToString(n);
    }
}

public class SPTick extends DelayCallback {
    public let sys: wref<SPSystem>;
    public let gen: Int32;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.Tick(this.gen);
        }
    }
}

// the mod's log lines (CET's gamelog.log here) and short yellow lines on screen
public abstract class SPLog {
    public static func Line(text: String) -> Void {
        ModLog(n"SandevistanProtocol", text);
    }

    public static func Say(player: wref<PlayerPuppet>, text: String, seconds: Float) -> Void {
        if !IsDefined(player) {
            return;
        }
        let msg: SimpleScreenMessage;
        msg.isShown = true;
        msg.duration = seconds;
        msg.message = text;
        let bb = GameInstance.GetBlackboardSystem(player.GetGame()).Get(GetAllBlackboardDefs().UI_Notifications);
        bb.SetVariant(GetAllBlackboardDefs().UI_Notifications.WarningMessage, ToVariant(msg), true);
    }
}

public class SPComedownAgain extends DelayCallback {
    public let sys: wref<SPSystem>;

    public func Call() -> Void {
        if IsDefined(this.sys) {
            this.sys.ComedownAgain();
        }
    }
}
