"""Freeze watcher (2026-12-07). Runs beside the game and writes memory dumps BY ITSELF when the game hangs, before the
game's own 120 s watchdog closes it - the player does not have to do anything.

usage: python -I dev_tools\\freeze_watch.py            (waits for the game, watches every run until stopped with Ctrl+C)
       python -I dev_tools\\freeze_watch.py --once     (one game run, then exits)

How a hang is told apart from a menu or a loading screen: in every freeze so far (12-04, 12-05, 12-07 x3) the game's main
thread sat in a wait for one engine job that never ended, while a worker thread spun. So: the main thread (the oldest thread
of the process) uses less than 20 ms of CPU over 12 s, and the process as a whole still burns at least half a core. In a menu,
a loading screen or with the window in the background the main thread keeps drawing frames and never goes that quiet.
(2026-12-07 17:30) The freeze of 16:45 was MISSED by that test (the main thread kept waking a little). Second trigger: Windows'
own "not responding" mark on the game's window (IsHungAppWindow - no messages handled for 5 s), held for HUNG_S. A frame that
never ends handles no window messages; a menu, a loading screen or a minimised game still does. Every SAMPLE_S a `sample:`
line shows both measures, so a missed hang can be tuned from the log.

On a hang, once per game run, into <project>\\freeze_dumps\\:
  1. freeze_<time>_a.dmp   flags 0x1065 (stacks + thread info, ~200 MB, a few seconds) - like freeze_dump.py
  2. heap_<time>.dmp       flags 0x1265 (also every private read/write page = the heap: the status effects, effectors and
                            their record ids that the small dumps never hold; several GB, 30-90 s). Only the newest heap
                            dump is kept - older heap_*.dmp files written by this watcher are deleted first (disk space).
  3. freeze_<time>_b.dmp   0x1065 again, to compare with _a (same frame = a loop; ids moving = a flood).
Log: freeze_dumps\\watch_log.txt. Read the dumps with unwind_dump.py / stacknames.py / dump_tdbids.py.
"""
import ctypes
import ctypes.wintypes as wt
import glob
import os
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "freeze_dumps")
os.makedirs(OUT, exist_ok=True)
LOG = os.path.join(OUT, "watch_log.txt")
EXE = "Cyberpunk2077.exe"
QUIET_S = 12.0          # main thread quiet this long ...
QUIET_CPU = 0.020       # ... using less than this many CPU seconds in all
BUSY_CPU = 0.5          # ... while the process still uses this many cores
STEP = 2.0
HUNG_S = 15.0           # the window marked "not responding" this long = a hang
SAMPLE_S = 60.0         # a sample line this often
MIN_FREE_GB = 25        # no heap dump below this much free disk

k32 = ctypes.WinDLL("kernel32", use_last_error=True)
dbg = ctypes.WinDLL("dbghelp", use_last_error=True)
k32.OpenProcess.restype = wt.HANDLE
k32.OpenThread.restype = wt.HANDLE
k32.CreateFileW.restype = wt.HANDLE
k32.CreateToolhelp32Snapshot.restype = wt.HANDLE
u32 = ctypes.WinDLL("user32", use_last_error=True)
WNDENUMPROC = ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)
u32.EnumWindows.argtypes = [WNDENUMPROC, wt.LPARAM]
u32.GetWindowThreadProcessId.argtypes = [wt.HWND, ctypes.POINTER(wt.DWORD)]
u32.IsHungAppWindow.argtypes = [wt.HWND]
u32.IsWindowVisible.argtypes = [wt.HWND]
dbg.MiniDumpWriteDump.argtypes = [wt.HANDLE, wt.DWORD, wt.HANDLE, wt.DWORD, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p]


class PROCESSENTRY32W(ctypes.Structure):
    _fields_ = [("dwSize", wt.DWORD), ("cntUsage", wt.DWORD), ("th32ProcessID", wt.DWORD),
                ("th32DefaultHeapID", ctypes.c_size_t), ("th32ModuleID", wt.DWORD), ("cntThreads", wt.DWORD),
                ("th32ParentProcessID", wt.DWORD), ("pcPriClassBase", ctypes.c_long), ("dwFlags", wt.DWORD),
                ("szExeFile", ctypes.c_wchar * 260)]


class THREADENTRY32(ctypes.Structure):
    _fields_ = [("dwSize", wt.DWORD), ("cntUsage", wt.DWORD), ("th32ThreadID", wt.DWORD),
                ("th32OwnerProcessID", wt.DWORD), ("tpBasePri", ctypes.c_long), ("tpDeltaPri", ctypes.c_long),
                ("dwFlags", wt.DWORD)]


def log(msg):
    line = time.strftime("%Y-%m-%d %H:%M:%S  ") + msg
    print(line, flush=True)
    with open(LOG, "a", encoding="utf-8") as fh:
        fh.write(line + "\n")


def find_pid():
    snap = k32.CreateToolhelp32Snapshot(0x2, 0)
    e = PROCESSENTRY32W()
    e.dwSize = ctypes.sizeof(e)
    pid = None
    ok = k32.Process32FirstW(snap, ctypes.byref(e))
    while ok:
        if e.szExeFile.lower() == EXE.lower():
            pid = e.th32ProcessID
        ok = k32.Process32NextW(snap, ctypes.byref(e))
    k32.CloseHandle(snap)
    return pid


def ft(f):
    return (f.dwHighDateTime << 32 | f.dwLowDateTime) / 1e7


def thread_times(tid):
    """(creation, cpu seconds) of a thread, or None."""
    h = k32.OpenThread(0x0800, False, tid)      # THREAD_QUERY_LIMITED_INFORMATION
    if not h:
        return None
    c, e, kt, ut = wt.FILETIME(), wt.FILETIME(), wt.FILETIME(), wt.FILETIME()
    ok = k32.GetThreadTimes(h, ctypes.byref(c), ctypes.byref(e), ctypes.byref(kt), ctypes.byref(ut))
    k32.CloseHandle(h)
    return (ft(c), ft(kt) + ft(ut)) if ok else None


def main_thread(pid):
    snap = k32.CreateToolhelp32Snapshot(0x4, 0)
    t = THREADENTRY32()
    t.dwSize = ctypes.sizeof(t)
    best = None
    ok = k32.Thread32First(snap, ctypes.byref(t))
    while ok:
        if t.th32OwnerProcessID == pid:
            tt = thread_times(t.th32ThreadID)
            if tt and (best is None or tt[0] < best[1]):
                best = (t.th32ThreadID, tt[0])
        ok = k32.Thread32Next(snap, ctypes.byref(t))
    k32.CloseHandle(snap)
    return best[0] if best else None


def windows_of(pid):
    found = []

    def cb(hwnd, _):
        p = wt.DWORD()
        u32.GetWindowThreadProcessId(hwnd, ctypes.byref(p))
        if p.value == pid and u32.IsWindowVisible(hwnd):
            found.append(hwnd)
        return True

    u32.EnumWindows(WNDENUMPROC(cb), 0)
    return found


def hung(pid):
    """True when a visible window of the game is marked "not responding"; None when it has no visible window."""
    w = windows_of(pid)
    if not w:
        return None
    return any(u32.IsHungAppWindow(h) for h in w)


def process_cpu(hp):
    c, e, kt, ut = wt.FILETIME(), wt.FILETIME(), wt.FILETIME(), wt.FILETIME()
    if not k32.GetProcessTimes(hp, ctypes.byref(c), ctypes.byref(e), ctypes.byref(kt), ctypes.byref(ut)):
        return None
    return ft(kt) + ft(ut)


def alive(hp):
    code = wt.DWORD()
    return k32.GetExitCodeProcess(hp, ctypes.byref(code)) and code.value == 259     # STILL_ACTIVE


def dump(pid, hp, path, flags):
    f = k32.CreateFileW(path, 0x40000000, 0, None, 2, 0x80, None)
    if f in (None, wt.HANDLE(-1).value):
        log("could not create %s (%d)" % (path, ctypes.get_last_error()))
        return
    t0 = time.time()
    ok = dbg.MiniDumpWriteDump(hp, pid, f, flags, None, None, None)
    err = ctypes.get_last_error()
    k32.CloseHandle(f)
    if ok:
        log("wrote %s (%d MB, %.1f s)" % (os.path.basename(path), os.path.getsize(path) // 1048576, time.time() - t0))
    else:
        log("MiniDumpWriteDump 0x%x failed: %d (%s)" % (flags, err, os.path.basename(path)))


def free_gb():
    free = ctypes.c_ulonglong()
    k32.GetDiskFreeSpaceExW(OUT, ctypes.byref(free), None, None)
    return free.value / 1e9


def on_hang(pid, hp, main_tid, quiet_cpu, proc_rate, why="main thread quiet"):
    stamp = time.strftime("%Y%m%d_%H%M%S")
    log("HANG (%s): main thread %d used %.3f s CPU in %.0f s while the game used %.1f cores - dumping" %
        (why, main_tid or 0, quiet_cpu, QUIET_S, proc_rate))
    dump(pid, hp, os.path.join(OUT, "freeze_%s_a.dmp" % stamp), 0x1065)
    if not alive(hp):
        return
    for old in glob.glob(os.path.join(OUT, "heap_*.dmp")):
        try:
            os.remove(old)
            log("removed the older heap dump %s" % os.path.basename(old))
        except OSError as ex:
            log("could not remove %s: %s" % (os.path.basename(old), ex))
    if free_gb() < MIN_FREE_GB:
        log("heap dump skipped: only %.0f GB free" % free_gb())
    else:
        dump(pid, hp, os.path.join(OUT, "heap_%s.dmp" % stamp), 0x1265)
    if alive(hp):
        dump(pid, hp, os.path.join(OUT, "freeze_%s_b.dmp" % time.strftime("%Y%m%d_%H%M%S")), 0x1065)


def watch_run(pid):
    hp = k32.OpenProcess(0x0400 | 0x0010 | 0x0040, False, pid)    # QUERY_INFORMATION | VM_READ | DUP_HANDLE
    if not hp:
        log("cannot open the game (%d)" % ctypes.get_last_error())
        time.sleep(10)
        return
    main_tid = None
    hist = []           # (time, main cpu, process cpu)
    done = False
    hung_since = None
    sample_at = time.time() + SAMPLE_S
    quiet, rate = -1.0, -1.0
    log("watching the game, pid %d" % pid)
    while alive(hp):
        if main_tid is None:
            main_tid = main_thread(pid)
            if main_tid:
                log("main thread %d" % main_tid)
        tt = thread_times(main_tid) if main_tid else None
        pc = process_cpu(hp)
        now = time.time()
        if tt and pc is not None:
            hist.append((now, tt[1], pc))
            while hist and now - hist[0][0] > QUIET_S + 0.5:
                hist.pop(0)
            span = now - hist[0][0]
            if not done and span >= QUIET_S - 0.5:
                quiet = tt[1] - hist[0][1]
                rate = (pc - hist[0][2]) / span
                if quiet < QUIET_CPU and rate >= BUSY_CPU:
                    on_hang(pid, hp, main_tid, quiet, rate)
                    done = True
        h = hung(pid)
        if h:
            if hung_since is None:
                hung_since = now
                log("window marked not responding")
            if not done and now - hung_since >= HUNG_S:
                on_hang(pid, hp, main_tid, quiet, rate, "window not responding %.0f s" % (now - hung_since))
                done = True
        elif hung_since is not None:
            log("window responding again after %.0f s" % (now - hung_since))
            hung_since = None
        if now >= sample_at:
            sample_at = now + SAMPLE_S
            log("sample: main thread %.3f s CPU in the last %.0f s, game %.1f cores, window %s" %
                (quiet, QUIET_S, rate, {None: "none visible", True: "NOT RESPONDING", False: "responding"}[h]))
        time.sleep(STEP)
    k32.CloseHandle(hp)
    log("game run %d ended%s" % (pid, " (after a hang)" if done else ""))


def run():
    once = "--once" in sys.argv
    log("freeze watcher started")
    while True:
        pid = find_pid()
        if pid:
            watch_run(pid)
            if once:
                return
        time.sleep(3)


if __name__ == "__main__":
    try:
        run()
    except KeyboardInterrupt:
        log("freeze watcher stopped")
