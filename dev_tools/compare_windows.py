"""Compare play windows side by side from tactics_log.txt (2026-12-04, Combat Evolved test vs the main profile).

Every number here is logged in both profiles (Enemy Tactics' modules off still logs: status lines every 20 s in a
fight, "sight: spotted after" events). Counters in status lines run "since the load", so each load's last values
are taken and summed. A load starts where the fighter-seconds counter drops.
usage: compare_windows.py "LABEL=YYYY-MM-DD HH:MM..YYYY-MM-DD HH:MM" [more windows]   (end may be "now")
"""
import datetime as dt
import re
import sys

LOG = (r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077\bin\x64\plugins\cyber_engine_tweaks\mods"
       r"\EnemyTactics\tactics_log.txt")
FMT = "%Y-%m-%d %H:%M"
RE_COVER = re.compile(r"in cover (\d+) of (\d+) fighter-seconds since the load; at a shooting spot (\d+), heading to a cover (-?\d+), in the open (-?\d+)")
RE_SHOTS = re.compile(r"by the trigger (-?\d+), by the magazine (-?\d+), counted as shooting (-?\d+) s")
RE_FIGHT = re.compile(r"^(\d+) fighting \((\d+) see V\)")
RE_LOOK = re.compile(r"looked at (\d+)")
RE_COST = re.compile(r"cost per squad check: ([\d.]+) ms on average over (\d+), ([\d.]+) ms at most")
RE_SPOT = re.compile(r"sight: spotted after ([\d.]+) s from first notice, at (\d+) m.*?, (\d\d):\d\d, (\S+), rain ([\d.]+), (indoors|outdoors), V visibility ([\d.]+)")
RE_COND = re.compile(r"conditions: (\d\d):\d\d, (\S+), rain")


def parse_window(arg):
    label, span = arg.split("=", 1)
    a, b = span.split("..")
    start = dt.datetime.strptime(a.strip(), FMT)
    end = dt.datetime.now() if b.strip() == "now" else dt.datetime.strptime(b.strip(), FMT)
    return label, start, end


def read(start, end):
    status, spots = [], []
    with open(LOG, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            try:
                t = dt.datetime.strptime(line[:19], "%Y-%m-%d %H:%M:%S")
            except ValueError:
                continue
            if not (start <= t < end):
                continue
            if "  status  " in line:
                status.append((t, line.split("  status  ", 1)[1]))
            m = RE_SPOT.search(line)
            if m:
                spots.append((float(m.group(1)), int(m.group(2)), int(m.group(3)), m.group(4), float(m.group(5)), m.group(6), float(m.group(7))))
    return status, spots


def summarise(label, start, end):
    status, spots = read(start, end)
    loads, cur, prev_fs = [], None, -1
    fights_peak, seeing, looked, costs, weather = [], [], [], [], set()
    for t, s in status:
        c = RE_COVER.search(s)
        if not c:
            continue
        fs = int(c.group(2))
        if cur is None or fs < prev_fs:
            cur = {}
            loads.append(cur)
        prev_fs = fs
        cur["cover"] = int(c.group(1)); cur["fs"] = fs; cur["spot"] = int(c.group(3))
        cur["head"] = int(c.group(4)); cur["open"] = int(c.group(5))
        sh = RE_SHOTS.search(s)
        if sh:
            cur["trig"], cur["mag"], cur["hot"] = int(sh.group(1)), int(sh.group(2)), int(sh.group(3))
        f = RE_FIGHT.search(s)
        if f:
            fights_peak.append(int(f.group(1))); seeing.append(int(f.group(2)))
        lk = RE_LOOK.search(s)
        if lk:
            looked.append(int(lk.group(1)))
        co = RE_COST.search(s)
        if co:
            costs.append((float(co.group(1)), float(co.group(3))))
        cd = RE_COND.search(s)
        if cd:
            weather.add(cd.group(2).replace("24h_weather_", ""))
    tot = lambda k: sum(max(0, l.get(k, 0)) for l in loads)
    fs = tot("fs")
    pct = lambda n: ("%d %%" % round(100.0 * n / fs)) if fs else "-"
    out = ["== %s  (%s .. %s)" % (label, start.strftime(FMT), end.strftime(FMT))]
    out.append("status lines in fights: %d over %d loads; weather: %s" % (len(status), len(loads), ", ".join(sorted(weather)) or "-"))
    out.append("fighter-seconds %d: in cover %s, at a shooting spot %s, heading to a cover %s, in the open %s"
               % (fs, pct(tot("cover")), pct(tot("spot")), pct(tot("head")), pct(tot("open"))))
    out.append("V's shots: by the trigger %d, by the magazine %d; V counted as shooting %d s"
               % (tot("trig"), tot("mag"), tot("hot")))
    if fights_peak:
        out.append("squad in a status line: average %.1f fighting (%.1f see V), most %d"
                   % (sum(fights_peak) / len(fights_peak), sum(seeing) / len(seeing), max(fights_peak)))
    else:
        out.append("squad in a status line: not logged (the breach module is off - its line carries the squad)")
    if looked:
        out.append("characters looked at: average %d, most %d" % (sum(looked) / len(looked), max(looked)))
    if costs:
        out.append("our squad check: %.2f ms on average, %.2f ms at most (last of each load)" % (sum(c[0] for c in costs) / len(costs), max(c[1] for c in costs)))
    if spots:
        secs = sorted(s[0] for s in spots)
        med = secs[len(secs) // 2]
        day = [s[0] for s in spots if 6 <= s[2] < 20]
        night = [s[0] for s in spots if not (6 <= s[2] < 20)]
        avg = lambda xs: ("%.1f s over %d" % (sum(xs) / len(xs), len(xs))) if xs else "none"
        out.append("spotted (first notice -> fighting): median %.1f s, average %s; day %s; night %s; distance average %d m, farthest %d m"
                   % (med, avg(secs), avg(day), avg(night), sum(s[1] for s in spots) / len(spots), max(s[1] for s in spots)))
        out.append("  slowest: " + ", ".join("%.1f s at %d m" % (s[0], s[1]) for s in sorted(spots, reverse=True)[:3]))
    else:
        out.append("spotted: no 'spotted after' events")
    return "\n".join(out)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    for a in sys.argv[1:]:
        print(summarise(*parse_window(a)))
        print()
