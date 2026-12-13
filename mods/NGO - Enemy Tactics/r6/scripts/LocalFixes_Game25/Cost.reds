// Enemy tactics: what the tactics cost (2026-12-01). Part of "Local Fixes - Game 2.5 compatibility".
//
// Why: more modules are coming (a run to V's back with its own frequent look among them). Before adding work to
// the once-a-second squad check we want to know what it costs today, at the biggest squad of a fight.
// What: the squad check (Breach.reds, Evaluate) and the sidestep look (Evade.reds, three times a second) are timed
// with a real clock and the figures are added to the status line the EnemyTactics log writes every 20 s:
// average and worst per check since the save was loaded, and the average at the biggest squad met.
// Only checks during a fight are counted. Nothing here changes what enemies do.
//
// The clock is RedFunctions' (a RED4ext plugin installed for other mods). Without it the line says "not measured".
// Its unit is not documented, so it is found in play: two squad checks are one second of game time apart, never
// less than about one real second - the smallest gap read tells seconds from milliseconds.

@if(ModuleExists("RedFunctions"))
import RedFunctions.*

public class LFCost {
    private let m_last: Double;      // clock reading at the start of the previous squad check
    private let m_haveLast: Bool;
    private let m_minGap: Float;     // smallest gap between two squad checks, in clock units (< 0 = none yet)
    private let m_step: Float;       // smallest non-zero time read, in clock units (the clock's resolution)
    private let m_n: Int32;          // squad checks timed (in a fight)
    private let m_sum: Float;
    private let m_max: Float;
    private let m_maxSquad: Int32;   // fighters at the worst check ...
    private let m_maxLooked: Int32;  // ... and characters the look went through
    private let m_big: Int32;        // the biggest squad met
    private let m_bigN: Int32;
    private let m_bigSum: Float;
    private let m_lookN: Int32;      // sidestep looks timed
    private let m_lookSum: Float;
    private let m_lookMax: Float;

    public static func Make() -> ref<LFCost> {
        let c: ref<LFCost> = new LFCost();
        c.m_minGap = -1.0;
        c.m_step = -1.0;
        return c;
    }

    public static func Now() -> Double {
        return LFClockNow();
    }

    private func Step(d: Float) -> Void {
        if d > 0.0 && (this.m_step < 0.0 || d < this.m_step) {
            this.m_step = d;
        }
    }

    // after a squad check that started at t0
    public func Squad(t0: Double, inFight: Bool, squad: Int32, looked: Int32) -> Void {
        if !LFClockOn() {
            return;
        }
        let d: Float = LFClockDiff(LFClockNow(), t0);
        if this.m_haveLast {
            let gap: Float = LFClockDiff(t0, this.m_last);
            if gap > 0.0 && (this.m_minGap < 0.0 || gap < this.m_minGap) {
                this.m_minGap = gap;
            }
        }
        this.m_last = t0;
        this.m_haveLast = true;
        if !inFight || d < 0.0 {
            return;
        }
        this.Step(d);
        this.m_n += 1;
        this.m_sum += d;
        if d > this.m_max {
            this.m_max = d;
            this.m_maxSquad = squad;
            this.m_maxLooked = looked;
        }
        if squad > this.m_big {
            this.m_big = squad;
            this.m_bigN = 0;
            this.m_bigSum = 0.0;
        }
        if squad == this.m_big {
            this.m_bigN += 1;
            this.m_bigSum += d;
        }
    }

    // after a sidestep look that started at t0
    public func Look(t0: Double) -> Void {
        if !LFClockOn() {
            return;
        }
        let d: Float = LFClockDiff(LFClockNow(), t0);
        if d < 0.0 {
            return;
        }
        this.Step(d);
        this.m_lookN += 1;
        this.m_lookSum += d;
        if d > this.m_lookMax {
            this.m_lookMax = d;
        }
    }

    // milliseconds per clock unit, or 0 while it is not known
    private func Unit() -> Float {
        if this.m_minGap <= 0.0 {
            return 0.0;
        }
        if this.m_minGap < 30.0 {
            return 1000.0;   // seconds
        }
        if this.m_minGap < 30000.0 {
            return 1.0;      // milliseconds
        }
        return 0.001;        // microseconds
    }

    private static func Ms(v: Float) -> String {
        return FloatToStringPrec(v, 3) + " ms";
    }

    // the text added to the status line
    public func Line() -> String {
        if !LFClockOn() {
            return " | cost: not measured (RedFunctions not installed)";
        }
        let u: Float = this.Unit();
        if u <= 0.0 || this.m_n == 0 {
            return " | cost: not measured yet";
        }
        let s: String = " | cost per squad check: " + LFCost.Ms(u * this.m_sum / Cast<Float>(this.m_n)) + " on average over " + IntToString(this.m_n)
            + ", " + LFCost.Ms(u * this.m_max) + " at most (" + IntToString(this.m_maxSquad) + " fighting, " + IntToString(this.m_maxLooked) + " looked at)";
        if this.m_bigN > 0 {
            s += ", " + LFCost.Ms(u * this.m_bigSum / Cast<Float>(this.m_bigN)) + " on average at the biggest squad (" + IntToString(this.m_big) + ", "
                + IntToString(this.m_bigN) + " checks)";
        }
        if this.m_lookN > 0 {
            s += "; sidestep look " + LFCost.Ms(u * this.m_lookSum / Cast<Float>(this.m_lookN)) + " on average, " + LFCost.Ms(u * this.m_lookMax) + " at most";
        }
        return s + "; clock step " + LFCost.Ms(u * this.m_step);
    }
}

// ---------------------------------------------------------------- RedFunctions installed: a real clock
@if(ModuleExists("RedFunctions"))
public static func LFClockOn() -> Bool {
    return true;
}

@if(ModuleExists("RedFunctions"))
public static func LFClockNow() -> Double {
    return RedFunc.RealTimestamp();
}

@if(ModuleExists("RedFunctions"))
public static func LFClockDiff(later: Double, earlier: Double) -> Float {
    return Cast<Float>(later - earlier);
}

// ---------------------------------------------------------------- not installed
@if(!ModuleExists("RedFunctions"))
public static func LFClockOn() -> Bool {
    return false;
}

@if(!ModuleExists("RedFunctions"))
public static func LFClockNow() -> Double {
    let none: Double;
    return none;
}

@if(!ModuleExists("RedFunctions"))
public static func LFClockDiff(later: Double, earlier: Double) -> Float {
    return -1.0;
}
