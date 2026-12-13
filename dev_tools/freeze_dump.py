"""Write a memory dump of a hanging Cyberpunk 2077 before the game's 120 s watchdog ends it (2026-12-05).
usage: python -I dev_tools\\freeze_dump.py   -> freeze_dumps\\freeze_<time>.dmp (flags 0x1065, ~200 MB)
Then: dev_tools\\unwind_dump.py <dmp> (real call stacks of every busy thread)."""
import ctypes
import ctypes.wintypes as wt
import os
import subprocess
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out_dir = os.path.join(ROOT, "freeze_dumps")
os.makedirs(out_dir, exist_ok=True)
pid = None
for line in subprocess.run(["tasklist", "/FI", "IMAGENAME eq Cyberpunk2077.exe", "/FO", "CSV", "/NH"],
                           capture_output=True, text=True).stdout.splitlines():
    if "Cyberpunk2077.exe" in line:
        pid = int(line.split('","')[1])
assert pid, "Cyberpunk2077.exe is not running"
k32 = ctypes.WinDLL("kernel32", use_last_error=True)
dbg = ctypes.WinDLL("dbghelp", use_last_error=True)
k32.OpenProcess.restype = wt.HANDLE
k32.CreateFileW.restype = wt.HANDLE
h = k32.OpenProcess(0x0400 | 0x0010 | 0x0040, False, pid)   # QUERY_INFORMATION | VM_READ | DUP_HANDLE
assert h, "OpenProcess failed: %d" % ctypes.get_last_error()
path = os.path.join(out_dir, time.strftime("freeze_%Y%m%d_%H%M%S.dmp"))
f = k32.CreateFileW(path, 0x40000000, 0, None, 2, 0x80, None)
dbg.MiniDumpWriteDump.argtypes = [wt.HANDLE, wt.DWORD, wt.HANDLE, wt.DWORD, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p]
t0 = time.time()
ok = dbg.MiniDumpWriteDump(h, pid, f, 0x1065, None, None, None)
err = ctypes.get_last_error()
k32.CloseHandle(f)
k32.CloseHandle(h)
print(("wrote %s (%d MB, %.1f s)" % (path, os.path.getsize(path) // 1048576, time.time() - t0)) if ok else "MiniDumpWriteDump failed: %d" % err)
