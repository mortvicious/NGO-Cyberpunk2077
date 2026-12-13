// Sandevistan Protocol - the Technique key (2026-12-09; decided with the player: ONE key that follows the weapon in hand).
// Most perks need no key: they ride moves V already makes (dodge = Afterstep, slide = Slide Burst, quick melee = Closing
// Distance, the Sandevistan start = Pre-aim) or fire by themselves. The Technique key, only inside the Sandevistan:
//   tap,  blade / fists / any melee weapon - tag the enemy under the crosshair for Shadow Step (2-3 taps, then it runs)
//   tap,  gun                              - Angle Lock on the enemy under the crosshair
//   hold 0.5 s, only past a Fluctuation Point - the branch's edge: melee = Hundred Steps, gun = Thousand Angles
//   Zero (Descent's edge)                  - hold the Sandevistan key itself past a point (if the game lets us read it
//                                            while it runs - the log below finds out), else Technique hold while crouched
// The key: r6\input\SandevistanProtocol.xml (Input Loader; default T, the phone key - kept from the phone while the Sandevistan runs, CorePhoneBlock.reds), rebound in Settings -> Mods -> NGO - Sandevistan
// Protocol -> Controls. The perks themselves come in phases 6-8; until then each press says on screen and in the log
// what it WOULD do, so the key and the reading of the weapon / target / depth are proven first.
module SandevistanProtocol

public class SPKeyListener {
    public let sys: wref<SPSystem>;

    protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
        if !IsDefined(this.sys) {
            return false;
        }
        let t = ListenerAction.GetType(action);
        let down = Equals(t, gameinputActionType.BUTTON_PRESSED);
        let up = Equals(t, gameinputActionType.BUTTON_RELEASED);
        if !down && !up {
            return false;
        }
        let name = ListenerAction.GetName(action);
        if Equals(name, n"SandevistanProtocol_Technique") {
            this.sys.Technique().Key(this.sys, down);
        } else if Equals(name, n"IconicCyberware") {
            this.sys.Technique().SandyKey(this.sys, down);
        }
        // never consumed: the game and other mods still see every press
        return false;
    }
}

public class SPTechnique {
    private let m_listener: ref<SPKeyListener>;
    private let m_listenOn: wref<PlayerPuppet>;
    private let m_down: Bool;
    private let m_downAt: Float;
    private let m_held: Bool;
    private let m_sandyDown: Bool;
    private let m_sandyAt: Float;
    private let m_sandyHeld: Bool;

    // a new player object (a load): listen again on it
    public final func Reset() -> Void {
        this.m_listenOn = null;
    }

    // 10 times a second: listen on the current player object (a load brings a new one); a hold fires at 0.5 s
    public final func Tick(sys: ref<SPSystem>, player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(this.m_listenOn) {
            this.m_listener = new SPKeyListener();
            this.m_listener.sys = sys;
            player.RegisterInputListener(this.m_listener, n"SandevistanProtocol_Technique");
            player.RegisterInputListener(this.m_listener, n"IconicCyberware");
            this.m_listenOn = player;
            this.m_down = false;
            this.m_sandyDown = false;
            SPLog.Line("technique: listening for the Technique key and the Sandevistan key");
        }
        let now = sys.RealNow();
        if this.m_down && !this.m_held && now - this.m_downAt >= 0.5 {
            this.m_held = true;
            this.Hold(sys, player);
        }
        if this.m_sandyDown && !this.m_sandyHeld && now - this.m_sandyAt >= 0.5 {
            this.m_sandyHeld = true;
            this.SandyHold(sys, player);
        }
    }

    public final func Key(sys: ref<SPSystem>, down: Bool) -> Void {
        let now = sys.RealNow();
        if down {
            if !this.m_down {
                this.m_down = true;
                this.m_downAt = now;
                this.m_held = false;
            }
            return;
        }
        if !this.m_down {
            return;
        }
        this.m_down = false;
        if !this.m_held {
            this.Tap(sys, sys.Player());
        }
    }

    // the Sandevistan's own key: only read, to learn whether a hold can be seen while it runs (for Zero)
    public final func SandyKey(sys: ref<SPSystem>, down: Bool) -> Void {
        let now = sys.RealNow();
        if down {
            this.m_sandyDown = true;
            this.m_sandyAt = now;
            this.m_sandyHeld = false;
            return;
        }
        if this.m_sandyDown && SPSettings.Now().techTest {
            SPLog.Line("technique: Sandevistan key held " + FloatToStringPrec(now - this.m_sandyAt, 2) + " s ("
                + (sys.Running() ? "while it ran" : "while it was off") + ")");
        }
        this.m_sandyDown = false;
    }

    // what V holds: 1 melee (blades, blunt, fists, arm cyberware), 2 gun, 0 nothing drawn
    public static func Kind(player: ref<PlayerPuppet>) -> Int32 {
        let w = ScriptedPuppet.GetActiveWeapon(player);
        if !IsDefined(w) {
            return 0;
        }
        if w.IsMelee() {
            return 1;
        }
        return w.IsRanged() ? 2 : 0;
    }

    public static func KindName(kind: Int32) -> String {
        switch kind {
            case 1: return "melee";
            case 2: return "gun";
        }
        return "nothing drawn";
    }

    // the living NPC under or nearest the crosshair within 40 m
    public static func Target(player: ref<PlayerPuppet>) -> ref<NPCPuppet> {
        let ts = GameInstance.GetTargetingSystem(player.GetGame());
        let t = ts.GetLookAtObject(player, true, false) as NPCPuppet;
        if !IsDefined(t) || t.IsDead() {
            let ang: EulerAngles;
            t = ts.GetObjectClosestToCrosshair(player, ang, TSQ_EnemyNPC()) as NPCPuppet;
        }
        if IsDefined(t) && !t.IsDead() && Vector4.Distance(t.GetWorldPosition(), player.GetWorldPosition()) <= 40.0 {
            return t;
        }
        return null;
    }

    private final func Tap(sys: ref<SPSystem>, player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) {
            return;
        }
        let kind = SPTechnique.Kind(player);
        let target = SPTechnique.Target(player);
        let what: String;
        if !sys.Running() {
            what = "nothing - only inside the Sandevistan";
        } else if kind == 1 {
            what = (sys.Level(4) > 0 ? "Shadow Step: tag " : "Shadow Step (not learnt): would tag ") + SPTechnique.Who(target);
        } else if kind == 2 {
            what = (sys.Level(14) > 0 ? "Angle Lock on " : "Angle Lock (not learnt): would lock ") + SPTechnique.Who(target);
        } else {
            what = "nothing - no weapon drawn";
        }
        this.Report(player, "TAP", kind, what);
    }

    private final func Hold(sys: ref<SPSystem>, player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) {
            return;
        }
        let kind = SPTechnique.Kind(player);
        let what: String;
        if !sys.Running() {
            what = "nothing - only inside the Sandevistan";
        } else if sys.PointNow() <= 0 {
            what = "nothing - edges only past a Fluctuation Point (Overdrive " + FloatToStringPrec(sys.Overdrive(), 0) + ")";
        } else if kind == 1 {
            what = sys.Level(5) > 0 ? "Hundred Steps" : "Hundred Steps (not learnt)";
        } else if kind == 2 {
            what = sys.Level(17) > 0 ? "Thousand Angles" : "Thousand Angles (not learnt)";
        } else {
            what = "nothing - no weapon drawn";
        }
        this.Report(player, "HOLD", kind, what);
    }

    private final func SandyHold(sys: ref<SPSystem>, player: ref<PlayerPuppet>) -> Void {
        if !IsDefined(player) || !sys.Running() {
            return;
        }
        let what = sys.PointNow() > 0 ? (sys.Level(12) > 0 ? "Zero" : "Zero (not learnt)") : "nothing - Zero only past a point";
        this.Report(player, "SANDEVISTAN KEY HOLD", SPTechnique.Kind(player), what);
    }

    private static func Who(t: ref<NPCPuppet>) -> String {
        if !IsDefined(t) {
            return "no one (no NPC within 40 m of the crosshair)";
        }
        return TDBID.ToStringDEBUG(t.GetRecordID()) + " at " + FloatToStringPrec(Vector4.Distance(t.GetWorldPosition(), GetPlayer(t.GetGame()).GetWorldPosition()), 1) + " m";
    }

    private final func Report(player: ref<PlayerPuppet>, how: String, kind: Int32, what: String) -> Void {
        SPLog.Line("technique: " + how + " with " + SPTechnique.KindName(kind) + " -> " + what);
        if SPSettings.Now().techTest {
            SPLog.Say(player, "TECHNIQUE " + how + " (" + StrUpper(SPTechnique.KindName(kind)) + "): " + StrUpper(what), 2.5);
        }
    }
}
