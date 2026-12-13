"""One report for a play session: the "check logs" routine of AGENTS.md in a single run (reads only, writes nothing).

usage: python -I dev_tools\\tactics_summary.py [--since "YYYY-MM-DD HH:MM"] [--hours N] [--all] [--out FILE]

Window: by default everything since the last deploy (dev_tools\\last_deploy.txt, written by deploy_all.py);
without that stamp, since the newest game start.  --hours N = the last N hours; --all = whole logs.

Sections, in the order AGENTS.md reads them:
  1. game running, crash reports, REDGraph crash stacks
  2. game starts: script compile errors, TweakXL errors about this package, bridge report problems
  3. Enemy Tactics: per save load (counters reset there) and per fight - events, counters, why no breach, cost
  4. the HUD log, 5. V checks, 6. other mods (CET game log)
  7. what did not fire at all in the window (a zero means "did not fire", not "broken")
"""
import argparse
import collections
import datetime as dt
import glob
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
G = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077"
CET = os.path.join(G, r"bin\x64\plugins\cyber_engine_tweaks")
MODS = os.path.join(CET, "mods")
TACTICS = os.path.join(MODS, r"EnemyTactics\tactics_log.txt")
BRIDGE = os.path.join(MODS, r"MBAIBridge\bridge_report.txt")
VCHECK = os.path.join(MODS, r"MBAIBridge\vcheck.txt")
HUD = os.path.join(MODS, r"CombatAwareness\combat_awareness.log")
GAMELOG = os.path.join(CET, "gamelog.log")
RED4EXT_LOGS = os.path.join(G, r"red4ext\logs")
REDSCRIPT_LOGS = os.path.join(G, r"r6\logs")
TWEAKXL_LOGS = os.path.join(G, r"red4ext\plugins\TweakXL")
REPORTS = os.path.join(os.environ.get("LOCALAPPDATA", ""), r"REDEngine\ReportQueue")
STAMP = os.path.join(HERE, "last_deploy.txt")

FMT = "%Y-%m-%d %H:%M:%S"
FIGHT_GAP = 60  # seconds without a tactics line that end a fight

# the counters at the end of each event line (Breach.reds, GaitLine), label -> regex with one group per number
COUNTERS = [
    ("walk / run / sprint", r"walk (\d+) / run (\d+) / sprint (\d+)"),
    ("breaches", r"breaches (\d+)"),
    ("faction temperaments set", r"faction temperaments set: (\d+)"),
    ("moves from beyond the look", r"moves from beyond the look: (\d+)"),
    ("early reloads told / started", r"early reloads (\d+) told / (\d+) started"),
    ("grenades thrown on order in time / late", r"grenades thrown on order (\d+) in time / (\d+) late"),
    ("sent around: arrived / ran out of time", r"sent around: (\d+) arrived / (\d+) ran out of time"),
    ("melee sprints", r"melee sprints (\d+)"),
    ("sidesteps", r"sidesteps (\d+)"),
    ("standing sidesteps: moved / did not", r"standing: (\d+) moved / (\d+) did not"),
    ("Sandevistan avoids", r"Sandevistan avoids (\d+)"),
    ("Kerenzikov avoids / avoids held back", r"Kerenzikov avoids (\d+), avoids held back (\d+)"),
    ("behind V: started / arrived / cut short", r"behind V: started (\d+) .*?arrived (\d+), cut short (\d+)"),
    ("out of her line: ordered / reached / no cover near", r"out of her line: ordered (\d+), reached (\d+), no cover near (\d+)"),
    ("dash and fire: started / dashes / at shelter / in the open", r"dash and fire: started (\d+), dashes (\d+), ended at shelter (\d+), ended in the open (\d+)"),
    ("micro-strafing: started / steps", r"micro-strafing: started (\d+), steps (\d+)"),
    ("micro-strafing ended as V came into view", r"ended as V came into view (\d+)"),
    ("exposed under fire (enemy-seconds)", r"exposed under fire (\d+) enemy-seconds"),
    ("hit and run: started / out / back / cut short / no spot", r"hit and run: started (\d+) .*?out (\d+), back (\d+), cut short (\d+), no spot (\d+)"),
    ("peeks: feints / at a new spot", r"peeks: feints (\d+) \(at a new spot (\d+)\)"),
    ("peeks: crossed to another cover / none found", r"crossed to another cover (\d+) \(none found (\d+)\)"),
    ("peeks: two at once", r"pairs (\d+)"),
    ("peeks: flash first ordered / thrown / late / not thrown", r"flash first: ordered (\d+), thrown (\d+), late (\d+), not thrown (\d+)"),
    ("sprints without a line of fire (of moves)", r"sprints without a line of fire (\d+) of (\d+)"),
    ("ring moves run (of moves)", r"ring moves run (\d+) of (\d+)"),
    ("curved approaches", r"curved approaches (\d+)"),
]
# what can be "never fired": an event kind, or a counter label (its first number; reloads: the "started" one)
NEVER = ["breach", "grenade ordered", "punish", "kill zone", "fall back", "officer down", "check-in missed",
         "early reloads told / started", "grenades thrown on order in time / late",
         "sent around: arrived / ran out of time", "melee sprints", "sidesteps", "curved approaches"]
PROBLEM_WORDS = re.compile(r"NOT loaded|SKIPPED|FAILED|not wired|not found", re.I)

out_lines = []


def say(text=""):
    out_lines.append(text)


def head(title):
    say("")
    say("== " + title)


def stamp_of(line):
    """the time at the start of a log line, or None"""
    m = re.match(r"\[?(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)", line)
    if not m:
        return None
    try:
        return dt.datetime.strptime(m.group(1), FMT)
    except ValueError:
        return None


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read().splitlines()
    except OSError:
        return None


def in_window(lines, since):
    """lines from the first stamped one at or after since; unstamped lines stay with the line before them"""
    keep, on = [], False
    for ln in lines:
        t = stamp_of(ln)
        if t is not None:
            on = t >= since
        if on:
            keep.append(ln)
    return keep


def file_time(path):
    return dt.datetime.fromtimestamp(os.path.getmtime(path))


def name_time(path):
    m = re.search(r"(\d{4})-?(\d\d)-?(\d\d)[-_](\d\d)-?(\d\d)-?(\d\d)", os.path.basename(path))
    if not m:
        return None
    return dt.datetime(*map(int, m.groups()))


def game_starts():
    starts = [name_time(p) for p in glob.glob(os.path.join(RED4EXT_LOGS, "red4ext-*.log"))]
    return sorted(t for t in starts if t)


def pick_window(args):
    if args.all:
        return dt.datetime(2000, 1, 1), "whole logs"
    if args.since:
        return dt.datetime.strptime(args.since, "%Y-%m-%d %H:%M"), "since " + args.since
    if args.hours:
        t = dt.datetime.now() - dt.timedelta(hours=args.hours)
        return t, "the last %g h" % args.hours
    if os.path.exists(STAMP):
        txt = (read(STAMP) or [""])[0].strip()
        try:
            return dt.datetime.strptime(txt[:19], FMT), "since the last deploy (" + txt[:19] + ")"
        except ValueError:
            pass
    starts = game_starts()
    if starts:
        return starts[-1], "since the newest game start (no deploy stamp)"
    return dt.datetime.now() - dt.timedelta(hours=6), "the last 6 h (no deploy stamp, no game start found)"


# ---------------------------------------------------------------- 1. crashes
def section_crashes(since):
    head("1. Game and crashes")
    tasks = subprocess.run(["tasklist", "/FI", "IMAGENAME eq Cyberpunk2077.exe"], capture_output=True, text=True).stdout
    say("game running: " + ("YES" if "Cyberpunk2077.exe" in tasks else "no"))
    reports = []
    for d in glob.glob(os.path.join(REPORTS, "Cyberpunk2077-*")):
        t = name_time(d) or file_time(d)
        if t >= since:
            reports.append((t, d))
    if not reports:
        say("crash reports: none in the window")
    for t, d in sorted(reports):
        say("crash report %s  (%s)" % (t.strftime(FMT), os.path.basename(d)))
        st = read(os.path.join(d, "stacktrace.txt")) or []
        for ln in [x for x in st if x.strip()][:4]:
            say("    " + ln.strip()[:160])
        say("    -> ask whether the game was closed from the tray; name the function first (name_native.py <rva>)")
    crashes = 0
    for path in sorted(glob.glob(os.path.join(RED4EXT_LOGS, "redgraph-*.log"))):
        lines = in_window(read(path) or [], since)
        stack = [ln for ln in lines if "[crash]" in ln]
        if not stack:
            continue
        heads = [ln for ln in stack if "code=" in ln]
        # one crash can log a chain of further faults while it is being handled: one line per thread, the rest counted
        first = collections.OrderedDict()
        for h in heads:
            m = re.search(r"thread (\d+)", h)
            key = m.group(1) if m else h
            first.setdefault(key, [h, 0])[1] += 1
        crashes += len(first)
        for h, n in first.values():
            say("REDGraph crash %s: %s%s" % (h[1:20], h[h.find("[crash]") + 8:][:150],
                                             ("  (+%d nested faults while it was handled)" % (n - 1)) if n > 1 else ""))
        frames = [ln[ln.find("#"):] for ln in stack if re.search(r"#\d+ ", ln)]
        for fr in frames[:6]:
            say("    " + fr.strip())
        cet = sum("cyber_engine_tweaks" in fr for fr in frames)
        if frames:
            say("    (%d frames, %d of them CET - a CET frame at the bottom means nothing by itself; many above a free = Lua's sweep)"
                % (len(frames), cet))
    if crashes == 0:
        say("REDGraph crash stacks: none in the window")


# ---------------------------------------------------------------- 2. game starts
def section_starts(since):
    head("2. Game starts and load-time problems")
    starts = [t for t in game_starts() if t >= since]
    say("game starts in the window: %d%s" % (len(starts), (" (" + ", ".join(t.strftime("%H:%M") for t in starts) + ")") if starts else ""))
    for path in sorted(glob.glob(os.path.join(REDSCRIPT_LOGS, "redscript_r*.log"))):
        t = name_time(path) or file_time(path)
        if t < since or path.endswith("rCURRENT.log"):
            continue
        lines = read(path) or []
        errs = [ln for ln in lines if ln.startswith("[ERROR")]
        ours = [ln for ln in lines if "LocalFixes" in ln and (ln.startswith("[ERROR") or ln.startswith("[WARN"))]
        say("scripts compiled %s: %d errors%s" % (t.strftime("%H:%M"), len(errs), (", %d about this package" % len(ours)) if ours else ""))
        for ln in ours[:5]:
            say("    " + ln[:200])
    for path in sorted(glob.glob(os.path.join(TWEAKXL_LOGS, "TweakXL-*.log"))):
        t = name_time(path) or file_time(path)
        if t < since:
            continue
        bad = [ln for ln in (read(path) or []) if "[error]" in ln and ("LocalFixes" in ln or "breach.yaml" in ln or "LF_" in ln)]
        say("TweakXL %s: %s" % (t.strftime("%H:%M"), ("%d errors about this package" % len(bad)) if bad else "nothing about this package"))
        for ln in bad[:5]:
            say("    " + ln[:200])
    if os.path.exists(BRIDGE):
        bt = file_time(BRIDGE)
        lines = read(BRIDGE) or []
        bad = [ln.strip() for ln in lines if PROBLEM_WORDS.search(ln)]
        when = bt.strftime(FMT) + ("" if bt >= since else " - written BEFORE the window")
        say("bridge report (%s): %s" % (when, ("%d problem lines" % len(bad)) if bad else "no problem lines"))
        for ln in bad[:10]:
            say("    " + ln[:200])


# ---------------------------------------------------------------- 3. Enemy Tactics
def counters_of(line):
    """the counters at the end of an event line, as {label: (numbers...)}"""
    if "| gait:" not in line:
        return None
    tail = line[line.index("| gait:"):]
    got = {}
    for label, rx in COUNTERS:
        m = re.search(rx, tail)
        if m:
            got[label] = tuple(int(x) for x in m.groups())
    m = re.search(r"not sent around because: (.*)$", tail)
    if m:
        for part in m.group(1).split(", "):
            mm = re.match(r"(.+?) (\d+)$", part.strip())
            if mm:
                got["not sent around: " + mm.group(1)] = (int(mm.group(2)),)
    return got


def why_of(status):
    got = {}
    m = re.search(r"seconds without a breach because: (.*?)(?: \| |$)", status)
    if m:
        for part in m.group(1).split(", "):
            mm = re.match(r"(.+?) (\d+)$", part.strip())
            if mm:
                got[mm.group(1)] = int(mm.group(2))
    return got


def event_kind(text):
    if text.startswith("grenade:"):
        if " ordered " in text:
            return "grenade ordered"
        if "thrown late" in text:
            return "grenade thrown late"
        if "not thrown" in text:
            return "grenade not thrown"
        if " thrown after " in text:
            return "grenade thrown"
    if text.startswith("punish:"):
        m = re.match(r"punish: V (.+?) - ", text)
        return "punish (%s)" % (m.group(1) if m else "?")
    return text.split(":")[0].strip()


def parse_tactics(lines):
    """-> list of loads; a load = {"start", "end", "events": [(t, n, text, counters)], "status": [(t, text)]}"""
    loads, cur, last_n = [], None, None
    for ln in lines:
        t = stamp_of(ln)
        if t is None:
            continue
        rest = ln[19:].strip()
        m = re.match(r"(\d+|status)\s+(.*)$", rest)
        if not m:
            continue
        if m.group(1) == "status":
            if cur is None:
                cur = {"start": t, "events": [], "status": []}
                loads.append(cur)
            cur["status"].append((t, m.group(2)))
            cur["end"] = t
            continue
        n = int(m.group(1))
        if cur is None or last_n is None or n <= last_n:
            cur = {"start": t, "events": [], "status": []}
            loads.append(cur)
        last_n = n
        body = m.group(2)
        text = body.split(" | gait:")[0]
        cur["events"].append((t, n, text, counters_of(body)))
        cur["end"] = t
    return loads


def fights_of(load):
    items = [(t, "e", x) for (t, _n, x, _c) in load["events"]] + [(t, "s", x) for (t, x) in load["status"]]
    items.sort(key=lambda i: i[0])
    fights, cur = [], None
    for t, kind, x in items:
        if cur is None or (t - cur["end"]).total_seconds() > FIGHT_GAP:
            cur = {"start": t, "end": t, "events": [], "status": []}
            fights.append(cur)
        cur["end"] = t
        cur["events" if kind == "e" else "status"].append((t, x))
    return fights


def section_tactics(since, never):
    head("3. Enemy Tactics (tactics_log.txt)")
    lines = read(TACTICS)
    if lines is None:
        say("no tactics log")
        return
    window = in_window(lines, since)
    # (2026-12-02) settings the mod applied itself, e.g. "memory: V counts as lost after 5 s in fights"
    for ln in window:
        if "  setting  " in ln:
            say("setting at %s: %s" % (ln[11:19], ln.split("  setting  ", 1)[1].strip()))
    loads = parse_tactics(window)
    if not loads:
        say("no lines in the window - no fight (or the log is switched off)")
        return
    for li, load in enumerate(loads, 1):
        say("")
        say("-- load %d: %s - %s, %d events, %d status lines" % (li, load["start"].strftime(FMT), load["end"].strftime("%H:%M:%S"),
                                                               len(load["events"]), len(load["status"])))
        kinds = collections.Counter(event_kind(x) for (_t, _n, x, _c) in load["events"])
        for k in kinds:
            never[k] = never.get(k, 0) + kinds[k]
            base = k.split(" (")[0]
            if base != k:
                never[base] = never.get(base, 0) + kinds[k]
        say("events: " + (", ".join("%s %d" % (k, v) for k, v in kinds.most_common()) if kinds else "none"))
        nothrow = collections.Counter(re.search(r"\((.*?)\)", x).group(1) for (_t, _n, x, _c) in load["events"]
                                      if event_kind(x) == "grenade not thrown" and re.search(r"\((.*?)\)", x))
        if nothrow:
            say("grenades not thrown because: " + ", ".join("%s %d" % kv for kv in nothrow.most_common()))
        last = None
        for (_t, _n, _x, c) in load["events"]:
            if c:
                last = c
        if last:
            parts = []
            for label, _rx in COUNTERS:
                if label in last:
                    parts.append("%s %s" % (label, " / ".join(map(str, last[label]))))
                    v = last[label][1] if label == "early reloads told / started" else last[label][0]
                    never[label] = max(never.get(label, 0), v)
            say("counters at the end: " + "; ".join(parts))
            refused = ["%s %d" % (k[len("not sent around: "):], v[0]) for k, v in last.items() if k.startswith("not sent around: ") and v[0]]
            if refused:
                say("not sent around because: " + ", ".join(refused))
        before = None   # the previous fight's last status line (the counters run from the load)
        for fi, f in enumerate(fights_of(load), 1):
            base, before = before, (f["status"][-1][1] if f["status"] else before)
            dur = int((f["end"] - f["start"]).total_seconds())
            peak, factions, doctrines, zero = 0, collections.Counter(), collections.Counter(), 0
            for (_t, s) in f["status"]:
                m = re.match(r"(\d+) fighting", s)
                if m:
                    peak = max(peak, int(m.group(1)))
                    zero += int(m.group(1)) == 0
                m = re.search(r"could be sent, (.*?); types:", s)
                if m:
                    for fm in re.finditer(r"(\w[\w ]*?) x(\d+)", m.group(1)):
                        factions[fm.group(1).strip()] += 1
                m = re.search(r"-> (\w[\w -]*?), posture", s)
                if m:
                    doctrines[m.group(1)] += 1
            ev = collections.Counter(event_kind(x) for (_t, x) in f["events"] if not x.startswith("posture"))
            say("  fight %d: %s - %s (%d s), up to %d fighting%s%s" % (
                fi, f["start"].strftime("%H:%M:%S"), f["end"].strftime("%H:%M:%S"), dur, peak,
                (", " + "/".join(factions)) if factions else "", (", doctrine " + "/".join(doctrines)) if doctrines else ""))
            if ev:
                say("    events: " + ", ".join("%s %d" % kv for kv in ev.most_common()))
            if zero:
                say("    V in a fight but nobody counted: %d of %d status lines" % (zero, len(f["status"])))
            if f["status"]:
                a = why_of(base) if base else {}
                b = why_of(f["status"][-1][1])
                d = {k: b.get(k, 0) - a.get(k, 0) for k in b}
                busy = [(k, v) for k, v in sorted(d.items(), key=lambda kv: -kv[1]) if v > 0]
                if busy:
                    say("    seconds without a breach: " + ", ".join("%s %d" % kv for kv in busy[:6]))
                # share of fighter-seconds in cover in this fight (Breach.reds, 2026-12-02: counted since the load)
                covers = [re.search(r"in cover (\d+) of (\d+) fighter-seconds", s) for (_t, s) in f["status"]]
                covers = [(int(m.group(1)), int(m.group(2))) for m in covers if m]
                if covers:
                    m0 = re.search(r"in cover (\d+) of (\d+) fighter-seconds", base or "")
                    c0 = (int(m0.group(1)), int(m0.group(2))) if m0 else (0, 0)
                    dc, dfs = covers[-1][0] - c0[0], covers[-1][1] - c0[1]
                    if dfs > 0:
                        say("    in cover: %d of %d fighter-seconds (%.0f %%)" % (dc, dfs, 100.0 * dc / dfs))
                # (2026-12-02) the rest of them: at a shooting spot, heading to a cover, in the open
                parts = [re.search(r"at a shooting spot (\d+), heading to a cover (\d+), in the open (\d+)", s) for (_t, s) in f["status"]]
                parts = [tuple(int(x) for x in m.groups()) for m in parts if m]
                if parts:
                    m0 = re.search(r"at a shooting spot (\d+), heading to a cover (\d+), in the open (\d+)", base or "")
                    p0 = tuple(int(x) for x in m0.groups()) if m0 else (0, 0, 0)
                    say("    shooting spot %d, heading to a cover %d, in the open %d fighter-seconds" % tuple(parts[-1][k] - p0[k] for k in range(3)))
                # (the shot check, 2026-12-02) V's shots as the open-ground rule saw them - counted since the load
                shots = [re.search(r"V's shots: last (?:\d+ s ago|never), by the trigger (\d+), by the magazine (\d+), counted as shooting (\d+) s", s) for (_t, s) in f["status"]]
                shots = [tuple(int(x) for x in m.groups()) for m in shots if m]
                if shots:
                    m0 = re.search(r"V's shots: last (?:\d+ s ago|never), by the trigger (\d+), by the magazine (\d+), counted as shooting (\d+) s", base or "")
                    s0 = tuple(int(x) for x in m0.groups()) if m0 else (0, 0, 0)
                    say("    V's shots: by the trigger %d, by the magazine %d; counted as shooting %d s" % tuple(shots[-1][k] - s0[k] for k in range(3)))
                # where the characters came from (Squad.reds): the most found at once, and the extra sources summed
                looks = [re.search(r"looked at (\d+): search (\d+), (?:hostile search \+\d+, )?V's threat list \+(\d+), kept \+(\d+)", s) for (_t, s) in f["status"]]
                looks = [tuple(int(x) for x in m.groups()) for m in looks if m]
                if looks:
                    say("    looked at up to %d (search up to %d); added by V's threat list in %d of %d status lines, kept by id in %d"
                        % (max(l[0] for l in looks), max(l[1] for l in looks), sum(l[2] > 0 for l in looks), len(looks),
                           sum(l[3] > 0 for l in looks)))
        # sight log (Sight.reds, 2026-12-02): time from first notice to fighting, by time of day; live shapes vs records
        spots = []
        for (_t, _n, x, _c) in load["events"]:
            m = re.search(r"sight: spotted after ([\d.]+) s from first notice, at (\d+) m .*?, (\d\d):(\d\d), ([^,]+), rain ([\d.]+), (indoors|outdoors)", x)
            if m:
                spots.append((float(m.group(1)), int(m.group(2)), int(m.group(3)), m.group(5), float(m.group(6)), m.group(7)))
        if spots:
            def avg(rows):
                return ("%.1f s over %d" % (sum(r[0] for r in rows) / len(rows), len(rows))) if rows else "none"
            day = [r for r in spots if 7 <= r[2] < 19]
            night = [r for r in spots if r[2] >= 22 or r[2] < 5]
            say("spotted (first notice -> fighting): day %s; night %s; all %s" % (avg(day), avg(night), avg(spots)))
            for r in spots[:8]:
                say("    %.1f s at %d m, %02d:xx, %s, rain %.2f, %s" % (r[0], r[1], r[2], r[3], r[4], r[5]))
        stale = sum("- STALE" in s for (_t, s) in load["status"])
        fresh = sum("- matches the records" in s for (_t, s) in load["status"])
        if stale or fresh:
            say("sight samples: %d match the records, %d STALE (an enemy keeps the shapes of when its preset was applied)" % (fresh, stale))
        conds = [re.search(r"conditions: ([^|]*?)(?: \| |$)", s) for (_t, s) in load["status"]]
        conds = [m.group(1) for m in conds if m]
        if conds:
            say("conditions: first %s; last %s" % (conds[0], conds[-1]))
        costs = [s for (_t, s) in load["status"] if "| cost" in s]
        if costs:
            say("cost (last status of this load):" + costs[-1][costs[-1].index("| cost") + 1:])


# ---------------------------------------------------------------- 4-6. HUD, V checks, other mods
SCORE_RE = {
    "profile": r"scorecard: (.+?) profile",
    "died": r"(V DIED)",
    "secs": r"after (\d+) s",
    "peak": r"most at once (\d+)",
    "down": r"put down by V (\d+)",
    "first": r"first enemy round ([\d.]+) s in",
    "rounds": r"rounds at V (\d+)",
    "ontarget": r"on target (\d+)",
    "perminute": r"per minute (\d+)",
    "hits": r"V hit (\d+) times",
    "damage": r"damage (\d+) % of her health",
    "lowest": r"lowest (\d+) %",
    "vhits": r"V's hits (\d+)",
    "orders": r"our rush / duel orders (\d+)",
}


def score_of(text):
    row = {}
    for k, rx in SCORE_RE.items():
        m = re.search(rx, text)
        row[k] = (m.group(1) if k in ("profile", "died") else float(m.group(1))) if m else None
    m = re.search(r"enemies: (.+?), most at once", text)
    row["enemies"] = m.group(1) if m else "?"
    return row


def section_scores(since):
    """(2026-12-05 22:00) the fight scorecards (Score.reds), one row per fight, then the two profiles side by side"""
    head("3b. Fight scorecards (Score.reds) - main profile vs Combat Evolved")
    rows = []
    for ln in in_window(read(TACTICS) or [], since):
        i = ln.find("scorecard: ")
        if i >= 0:
            r = score_of(ln[i:].split(" | gait:")[0])
            r["t"] = ln[11:19]
            rows.append(r)
    if not rows:
        say("no scorecard in this window (a fight is scored 3 s after it ends; V's death ends it at once)")
        return
    fmt = lambda v, d=0: "-" if v is None else ("%.*f" % (d, v))
    say("time      profile          end    secs  most  down  1st rnd  rnds/min  on tgt  hits on V  dmg %  lowest  V hits/down  ours  enemies")
    for r in rows:
        per_down = (r["vhits"] / r["down"]) if r["vhits"] is not None and r["down"] else None
        tgt = (100.0 * r["ontarget"] / r["rounds"]) if r["rounds"] else None
        say("%-9s %-16s %-6s %4s  %4s  %4s  %7s  %8s  %5s%%  %9s  %5s  %5s%%  %11s  %4s  %s" % (
            r["t"], (r["profile"] or "?")[:16], "DIED" if r["died"] else "over", fmt(r["secs"]), fmt(r["peak"]), fmt(r["down"]),
            fmt(r["first"], 1), fmt(r["perminute"]), fmt(tgt), fmt(r["hits"]), fmt(r["damage"]), fmt(r["lowest"]),
            fmt(per_down, 1), fmt(r["orders"]), r["enemies"]))
    for prof in sorted({r["profile"] for r in rows}):
        rs = [r for r in rows if r["profile"] == prof]
        def avg(k):
            v = [r[k] for r in rs if r[k] is not None]
            return sum(v) / len(v) if v else None
        secs = sum(r["secs"] or 0 for r in rs)
        rounds = sum(r["rounds"] or 0 for r in rs)
        tgt = sum(r["ontarget"] or 0 for r in rs)
        dmg = sum(r["damage"] or 0 for r in rs)
        downs = sum(r["down"] or 0 for r in rs)
        say("%s: %d fight(s), V died %d; per fight: %s s, most at once %s, first round %s s in; rounds at V %s per minute, on target %s %%; "
            "damage to V %s %% of her health per minute; V's hits per enemy down %s; lowest health (mean) %s %%" % (
                prof, len(rs), sum(1 for r in rs if r["died"]), fmt(avg("secs")), fmt(avg("peak"), 1), fmt(avg("first"), 1),
                fmt(60.0 * rounds / secs if secs >= 5 else None), fmt(100.0 * tgt / rounds if rounds else None),
                fmt(60.0 * dmg / secs if secs >= 5 else None), fmt(sum(r["vhits"] or 0 for r in rs) / downs if downs else None, 1),
                fmt(avg("lowest"))))


DUEL_RE = re.compile(
    r"duel: (?P<who>\S+) (?P<tier>rookie|regular|elite) (?P<style>melee|shotgun / SMG|rifle / pistol|sniper)(?P<extra>[^,]*)(?:, nerve (?P<nerve>[\d.]+))?, "
    r"from (?P<start>her aim|her shot|near|its fire) at (?P<d0>\d+) m, (?P<secs>[\d.]+) s, ended: (?P<end>[^;]+?)(?: at (?P<d1>\d+) m)?; "
    r"her aim on it (?P<aimed>[\d.]+) s, stood idle (?P<idle>[\d.]+) s; hops (?P<hops>\d+), game dodges (?P<game>\d+), lunges (?P<lunges>\d+), "
    r"strafe legs (?P<legs>\d+), snap dodges (?P<snaps>\d+); its rounds at V (?P<rounds>\d+) \(on target (?P<ontarget>\d+)\), hits on V (?P<hitv>\d+); "
    r"V's hits on it (?P<hitby>\d+)"
    r"(?:; commit rushes (?P<commits>\d+), teammates sped on her aim (?P<pins>\d+))?")


def section_duels(since):
    """(2026-12-05 23:00) one line per duel (Duel.reds): how they end, how long they stand idle, who hurts whom"""
    head("3c. Duels (Duel.reds) - one line per duel")
    rows = []
    for ln in in_window(read(TACTICS) or [], since):
        m = DUEL_RE.search(ln)
        if m:
            rows.append(m.groupdict())
    if not rows:
        say("no duel line in this window (they are written when a duel ends; switch: Duel -> Log every duel)")
        return
    num = lambda r, k: float(r[k]) if r.get(k) not in (None, "") else 0.0
    secs = sum(num(r, "secs") for r in rows)
    say("%d duels, %.0f duel-seconds, %.1f s each on average" % (len(rows), secs, secs / len(rows)))
    ends = {}
    for r in rows:
        ends[r["end"]] = ends.get(r["end"], 0) + 1
    say("ended: " + ", ".join("%s %d" % (k, v) for k, v in sorted(ends.items(), key=lambda kv: -kv[1])))
    starts = {}
    for r in rows:
        starts[r["start"]] = starts.get(r["start"], 0) + 1
    say("started by: " + ", ".join("%s %d" % (k, v) for k, v in sorted(starts.items(), key=lambda kv: -kv[1])))

    def block(label, rs):
        if not rs:
            return
        t = sum(num(r, "secs") for r in rs) or 1.0
        say("  %-26s %3d duels, %5.1f s each; aimed at %3.0f %%, idle %3.0f %% of the time; per duel: hops %.1f, game dodges %.1f, "
            "legs %.1f, snaps %.1f, lunges %.1f; its rounds %.1f (on target %.0f %%), its hits on V %.2f, V's hits on it %.2f" % (
                label, len(rs), t / len(rs), 100.0 * sum(num(r, "aimed") for r in rs) / t, 100.0 * sum(num(r, "idle") for r in rs) / t,
                sum(num(r, "hops") for r in rs) / len(rs), sum(num(r, "game") for r in rs) / len(rs), sum(num(r, "legs") for r in rs) / len(rs),
                sum(num(r, "snaps") for r in rs) / len(rs), sum(num(r, "lunges") for r in rs) / len(rs), sum(num(r, "rounds") for r in rs) / len(rs),
                100.0 * sum(num(r, "ontarget") for r in rs) / max(1.0, sum(num(r, "rounds") for r in rs)),
                sum(num(r, "hitv") for r in rs) / len(rs), sum(num(r, "hitby") for r in rs) / len(rs)))
        if any(r.get("commits") is not None for r in rs):
            say("  %-26s     (12-06) commit rushes %.2f, teammates sped on her aim %.2f per duel" % (
                "", sum(num(r, "commits") for r in rs) / len(rs), sum(num(r, "pins") for r in rs) / len(rs)))

    block("all", rows)
    for tier in ("rookie", "regular", "elite"):
        block("rank " + tier, [r for r in rows if r["tier"] == tier])
    for style in ("melee", "shotgun / SMG", "rifle / pistol", "sniper"):
        block("weapon " + style, [r for r in rows if r["style"] == style])
    factions = {}
    for r in rows:
        factions.setdefault(r["who"], []).append(r)
    for who, rs in sorted(factions.items(), key=lambda kv: -len(kv[1]))[:6]:
        block("faction " + who, rs)
    short = [r for r in rows if num(r, "secs") < 1.0]
    if short:
        say("duels under 1 s: %d (%s)" % (len(short), ", ".join(sorted({r["end"] for r in short}))))
    # (2026-12-06 01:35) fighter-seconds in a duel and why the others were not - the last such count of each load
    tally = {}
    last = None
    for ln in in_window(read(TACTICS) or [], since):
        m = re.search(r"fighter-seconds in a duel (\d+), not: too far (\d+), no line (\d+), cover (\d+), another order (\d+), "
                      r"breach push (\d+), maimed (\d+), mech / drone (\d+), other (\d+)(?:, fighting someone else (\d+))?", ln)
        if m:
            v = [int(x or 0) for x in m.groups()]
            if last is not None and v[0] < last[0]:
                for k, x in enumerate(last):
                    tally[k] = tally.get(k, 0) + x
            last = v
    if last is not None:
        for k, x in enumerate(last):
            tally[k] = tally.get(k, 0) + x
        names = ["in a duel", "too far", "no line", "cover", "another order", "breach push", "maimed", "mech / drone", "other", "fighting someone else"]
        total = sum(tally.values()) or 1
        say("fighter-seconds (counted once a second): " + ", ".join("%s %d (%.0f %%)" % (names[k], tally.get(k, 0), 100.0 * tally.get(k, 0) / total) for k in range(len(names))))
    # (2026-12-06 02:22) item 10: V's relocations (Pursuit.reds) and the height probe
    rel = []
    high = []
    for ln in in_window(read(TACTICS) or [], since):
        m = re.search(r"relocation: ([\d.]+) m in ([\d.]+) s \(path ([\d.]+) m, up / down (-?[\d.]+) m\), peak ([\d.]+) m/s, mean ([\d.]+) m/s(.*?); "
                      r"enemy rounds at her on the way (\d+) \(on target (\d+)\), hits (\d+)(.*)", ln)
        if m:
            tail = m.group(11)
            g = re.search(r"landing guess [\d.]+ s before she stopped: off by ([\d.]+) m", tail)
            f = re.search(r"first round at her ([\d.]+) s after she stopped", tail)
            rel.append({"dist": float(m.group(1)), "secs": float(m.group(2)), "peak": float(m.group(5)), "mean": float(m.group(6)),
                        "flags": m.group(7), "rounds": int(m.group(8)), "on": int(m.group(9)), "hits": int(m.group(10)),
                        "guess": float(g.group(1)) if g else None, "reacq": float(f.group(1)) if f else None,
                        "none": "no round at her within 6 s" in tail, "again": "moved again before any round" in tail})
        h = re.search(r"height: V (-?[\d.]+) m above .*navmesh under her (yes|no); a path to her from it (yes|no)", ln)
        if h and float(h.group(1)) > 2.0:   # (02:45) the first build also logged V level or below
            high.append((float(h.group(1)), h.group(2), h.group(3)))
    if rel:
        n = len(rel)
        say("")
        say("== 3d. V's relocations (Pursuit.reds, 12-06) - one line per move between covers")
        say("%d moves: %.1f m in %.1f s on average, peak %.1f m/s (max %.1f), mean %.1f m/s; sprint %d, burst %d, her Sandevistan %d, cloaked %d"
            % (n, sum(r["dist"] for r in rel) / n, sum(r["secs"] for r in rel) / n, sum(r["peak"] for r in rel) / n, max(r["peak"] for r in rel),
               sum(r["mean"] for r in rel) / n, sum("sprint" in r["flags"] for r in rel), sum("burst" in r["flags"] for r in rel),
               sum("Sandevistan" in r["flags"] for r in rel), sum("cloaked" in r["flags"] for r in rel)))
        rounds = sum(r["rounds"] for r in rel)
        say("enemy rounds at her on the way: %d (%.1f per move, on target %d), hits %d" % (rounds, rounds / n, sum(r["on"] for r in rel), sum(r["hits"] for r in rel)))
        rq = [r["reacq"] for r in rel if r["reacq"] is not None]
        say("first round after she stopped: %s; none within 6 s %d; moved again first %d"
            % (("%.1f s on average over %d" % (sum(rq) / len(rq), len(rq))) if rq else "never", sum(r["none"] for r in rel), sum(r["again"] for r in rel)))
        gs = [r["guess"] for r in rel if r["guess"] is not None]
        if gs:
            say("landing guess (1 s before she stopped): off by %.1f m on average, within 3 m in %d of %d" % (sum(gs) / len(gs), sum(x <= 3.0 for x in gs), len(gs)))
    if high:
        say("V high above the nearest fighter: %d times (%.1f m on average); navmesh under her %d, a path to her %d"
            % (len(high), sum(x[0] for x in high) / len(high), sum(x[1] == "yes" for x in high), sum(x[2] == "yes" for x in high)))
    # (2026-12-06 02:55) 10b: the tail and the cut-off
    tails = []
    cuts = []
    for ln in in_window(read(TACTICS) or [], since):
        m = re.search(r"tail: .*?, legs (\d+) in ([\d.]+) s; from (\d+) m to (\d+) m of her \(she moved (\d+) m, it (\d+) m\); its rounds at her (\d+) \(on target (\d+)\), hits (\d+); ended: (.*)$", ln)
        if m:
            tails.append([int(m.group(k)) if k not in (2, 10) else m.group(k) for k in range(1, 11)])
        c = re.search(r"cut-off: .*?, ran ([\d.]+) of ([\d.]+) m in ([\d.]+) s, ended: (.*?); a line on her (yes|no)( \(a duel\))?, her distance (\d+) m", ln)
        if c:
            cuts.append((float(c.group(1)), float(c.group(2)), c.group(4), c.group(5) == "yes", bool(c.group(6)), int(c.group(7))))
    if tails:
        n = len(tails)
        ends = {}
        for t in tails:
            ends[t[9].strip()] = ends.get(t[9].strip(), 0) + 1
        say("tails (10b): %d - legs %.1f each, from %.0f m to %.0f m of her on average (she moved %.0f m, it %.0f m); rounds %d (on target %d), hits %d; ended: %s"
            % (n, sum(t[0] for t in tails) / n, sum(t[2] for t in tails) / n, sum(t[3] for t in tails) / n, sum(t[4] for t in tails) / n,
               sum(t[5] for t in tails) / n, sum(t[6] for t in tails), sum(t[7] for t in tails), sum(t[8] for t in tails),
               ", ".join("%s %d" % kv for kv in sorted(ends.items()))))
    blinks = [ln for ln in in_window(read(TACTICS) or [], since) if "blink: " in ln]
    gave = [ln for ln in in_window(read(TACTICS) or [], since) if "they give up the chase" in ln]
    chases = []
    for ln in in_window(read(TACTICS) or [], since):
        m = re.search(r"chase: .*\((short|middle|long) chain\), blinks (\d+) of (\d+) drawn, ([\d.]+) s(?:, fired after (\d+) of them, hits (\d+))?; ended: (.*?)(, at (\d+) m of her)?(?: \| gait:.*)?$", ln)
        if m:
            chases.append((m.group(1), int(m.group(2)), int(m.group(3)), float(m.group(4)), m.group(7), int(m.group(5) or 0), int(m.group(6) or 0),
                           int(m.group(9)) if m.group(9) else -1))
    if chases:
        ends = {}
        for c in chases:
            ends[c[4]] = ends.get(c[4], 0) + 1
        for kind in ("short", "middle", "long"):
            cs = [c for c in chases if c[0] == kind]
            if cs:
                far = [c[7] for c in cs if c[7] >= 0]
                say("blink chains (%s): %d - %.1f blinks of %.1f drawn, %.1f s each; blinks followed by a round %d of %d, hits %d; ended %.0f m from her on average"
                    % (kind, len(cs), sum(c[1] for c in cs) / len(cs), sum(c[2] for c in cs) / len(cs), sum(c[3] for c in cs) / len(cs),
                       sum(c[5] for c in cs), sum(c[1] for c in cs), sum(c[6] for c in cs), sum(far) / max(1, len(far))))
        say("blink chains ended: " + ", ".join("%s %d" % kv for kv in sorted(ends.items())))
    if blinks or gave:
        why = {}
        for ln in blinks:
            m = re.search(r"she fled: (.*)$", ln)
            if m:
                why[m.group(1).strip()] = why.get(m.group(1).strip(), 0) + 1
        say("blinks (P9): %d (beside her %d, beside her aim point %d); she fled: %s; chases given up %d"
            % (len(blinks), sum(" of her;" in ln for ln in blinks), sum("aim point" in ln for ln in blinks),
               ", ".join("%s %d" % kv for kv in sorted(why.items())) or "-", len(gave)))
    if cuts:
        n = len(cuts)
        ends = {}
        for c in cuts:
            ends[c[2]] = ends.get(c[2], 0) + 1
        say("cut-offs (10b): %d - ran %.1f of %.1f m on average; a line on her at the end %d, into a duel %d, her distance %.0f m; ended: %s"
            % (n, sum(c[0] for c in cuts) / n, sum(c[1] for c in cuts) / n, sum(c[3] for c in cuts), sum(c[4] for c in cuts),
               sum(c[5] for c in cuts) / n, ", ".join("%s %d" % kv for kv in sorted(ends.items()))))


def section_hud(since):
    head("4. HUD (combat_awareness.log)")
    lines = in_window(read(HUD) or [], since)
    say("%d lines in the window" % len(lines))
    bad = [ln for ln in lines if re.search(r"error|fail|exception|crash", ln, re.I)]
    for ln in bad[:8]:
        say("    problem: " + ln[:200])
    if len(bad) > 8:
        say("    ... %d more problem lines" % (len(bad) - 8))
    for key in ("whole HUD", "lua sweep", "HUD window: not found"):
        hits = [ln for ln in lines if key in ln]
        if hits:
            say("%s: %d lines, last: %s" % (key, len(hits), hits[-1][:180]))
    cones = [ln for ln in lines if "cones: scale" in ln]
    if cones:
        say("cones: %d scale readings, last: %s" % (len(cones), cones[-1][20:110]))


def section_vcheck(since):
    head("5. V checks (vcheck.txt)")
    lines = read(VCHECK) or []
    hits = []
    for ln in lines:
        m = re.match(r"(===|-->) (\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)\s*(.*)", ln)
        if m and dt.datetime.strptime(m.group(2), FMT) >= since:
            hits.append(m.group(2)[11:] + "  " + m.group(3)[:150])
    say(("%d entries" % len(hits)) if hits else "no entries in the window")
    for h in hits[-10:]:
        say("    " + h)


def section_gamelog(since):
    head("6. Other mods (CET gamelog.log)")
    lines = in_window(read(GAMELOG) or [], since)
    say("%d lines in the window" % len(lines))
    errs = collections.Counter()
    sample = {}
    squads = {}
    for ln in lines:
        tags = re.findall(r"\] \[([^\]]+)\]", ln)
        tag = tags[1] if len(tags) > 1 else (tags[0] if tags else "?")
        if re.search(r"\berror\b|exception|failed|stack traceback", ln, re.I):
            errs[tag] += 1
            sample.setdefault(tag, ln[ln.find(tag) + len(tag) + 1:].strip()[:150])
        m = re.search(r"\[Crosstalk\] squad (\d+): (\d+) down, (\d+) left of (\d+)", ln)
        if m:
            squads[m.group(1)] = (ln[12:20], int(m.group(4)), int(m.group(2)), int(m.group(3)))
    if errs:
        say("error-like lines by mod:")
        for tag, n in errs.most_common(8):
            say("    %-28s %4d   e.g. %s" % (tag[:28], n, sample[tag]))
    else:
        say("no error-like lines")
    if squads:
        say("squads Crosstalk named (last word on each): %d" % len(squads))
        for sid, (t, size, down, left) in list(squads.items())[-8:]:
            say("    squad %s at %s: %d strong, %d down, %d left" % (sid, t, size, down, left))


def section_never(never, had_fights):
    head("7. Did not fire in the window")
    if not had_fights:
        say("no fight in the window - nothing to say")
        return
    zero = [name for name in NEVER if never.get(name, 0) == 0]
    say(", ".join(zero) if zero else "everything fired at least once")
    say("(a zero means it did not happen, not that it is broken - see the counters above for why)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--since")
    ap.add_argument("--hours", type=float)
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--out")
    args = ap.parse_args()
    since, label = pick_window(args)
    say("Play session summary - window: %s; written %s" % (label, dt.datetime.now().strftime(FMT)))
    section_crashes(since)
    section_starts(since)
    never = {}
    section_tactics(since, never)
    section_scores(since)
    section_duels(since)
    section_hud(since)
    section_vcheck(since)
    section_gamelog(since)
    had = bool(in_window(read(TACTICS) or [], since))
    section_never(never, had)
    text = "\n".join(out_lines) + "\n"
    if args.out:
        with open(args.out, "w", encoding="utf-8") as f:
            f.write(text)
    sys.stdout.write(text)


if __name__ == "__main__":
    main()
