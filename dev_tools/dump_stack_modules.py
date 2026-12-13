"""Read-only: which modules' code addresses lie on the crashing thread's stack in a Cyberpunk 2077 crash dump, in
order from the top of the stack down. REDGraph's log keeps 20 frames; this shows what is underneath - e.g. whether a
chain of game destructors was started by CET's Lua, by a RED4ext plugin, or by the game itself.
Not a real stack walk: every 8-byte value on the stack that points into a loaded module's image is listed, so some
entries are leftovers of earlier calls. The order and the module names are what to read.
usage: dump_stack_modules.py <Cyberpunk2077.dmp> [max lines]
"""
import struct, sys

path = sys.argv[1]
limit = int(sys.argv[2]) if len(sys.argv) > 2 else 120
data = open(path, "rb").read()
sig, ver, nstreams, rva = struct.unpack_from("<IIII", data, 0)
if sig != 0x504D444D:
    sys.exit("not a minidump")
streams = {}
for i in range(nstreams):
    t, size, off = struct.unpack_from("<III", data, rva + i * 12)
    streams[t] = (off, size)

def ustr(off):
    n = struct.unpack_from("<I", data, off)[0]
    return data[off + 4:off + 4 + n].decode("utf-16-le", "replace")

# modules (stream 4)
mods = []
off, _ = streams[4]
n = struct.unpack_from("<I", data, off)[0]
for i in range(n):
    base, size, _chk, _ts, name_rva = struct.unpack_from("<QIIII", data, off + 4 + i * 108)
    mods.append((base, size, ustr(name_rva).split("\\")[-1]))
def where(addr):
    for base, size, name in mods:
        if base <= addr < base + size:
            return name, addr - base
    return None

# the crashing thread (stream 6 = exception) and its stack (stream 3 = threads)
eoff, _ = streams[6]
tid = struct.unpack_from("<I", data, eoff)[0]
code, flags, _rec, addr = struct.unpack_from("<IIQQ", data, eoff + 8)
ctx_size, ctx_rva = struct.unpack_from("<II", data, eoff + 8 + 152)
rsp = struct.unpack_from("<Q", data, ctx_rva + 0x98)[0]
rip = struct.unpack_from("<Q", data, ctx_rva + 0xF8)[0]
print("crashing thread %d, exception 0x%08x at %s, rsp 0x%x" % (tid, code, "%s+0x%x" % where(addr) if where(addr) else hex(addr), rsp))

toff, _ = streams[3]
nt = struct.unpack_from("<I", data, toff)[0]
stack = None
for i in range(nt):
    t = struct.unpack_from("<IIIIQQIIII", data, toff + 4 + i * 48)
    if t[0] == tid:
        start, size, srva = t[5], t[6], t[7]
        stack = (start, data[srva:srva + size])
if stack is None:
    sys.exit("the crashing thread's stack is not in the dump")
start, mem = stack
print("stack memory kept: 0x%x .. 0x%x (%d KB)" % (start, start + len(mem), len(mem) // 1024))

shown, last = 0, None
runs = []
first = max(0, rsp - start) & ~7
for o in range(first, len(mem) - 7, 8):
    v = struct.unpack_from("<Q", mem, o)[0]
    w = where(v)
    if not w:
        continue
    name, rel = w
    depth = start + o - rsp
    if runs and runs[-1][0] == name:
        runs[-1][1].append((depth, rel))
    else:
        runs.append([name, [(depth, rel)]])
# print as runs of the same module, so a long game chain does not hide who is underneath
for name, items in runs:
    if shown >= limit:
        break
    lo, hi = items[0][0], items[-1][0]
    sample = ", ".join("+0x%x" % r for _, r in items[:6]) + (" ..." if len(items) > 6 else "")
    print("  rsp+0x%05x..0x%05x  %-28s %3d addr(s): %s" % (lo, hi, name, len(items), sample))
    shown += 1
