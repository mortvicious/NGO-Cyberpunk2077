"""Read-only: the script VM's own call chain on one thread of a dump (2026-12-05).
usage: python -I dev_tools\\script_frames.py <dmp> <rsp hex> <script folder> [more folders]
The VM keeps a CStackFrame per running script function on the native stack: +0x00 code pointer, +0x08 the
function object (CBaseFunction: +0x08 full name, +0x10 short name, both CName = FNV-1a 64), +0x40 the parent frame.
Prints every frame found (innermost first) and the parent chain from the innermost one; unlike stacknames.py this
does not report stale pointers - a frame needs a known function at +0x08 and a parent that is 0 or a frame too."""
import bisect
import os
import re
import struct
import sys

dmp, rsp = sys.argv[1], int(sys.argv[2], 16)
roots = sys.argv[3:]
d = open(dmp, "rb").read()
sig, ver, nstreams, rva = struct.unpack_from("<IIII", d, 0)
ranges = []
for i in range(nstreams):
    st, size, srva = struct.unpack_from("<III", d, rva + i * 12)
    if st == 5:
        n = struct.unpack_from("<I", d, srva)[0]
        for j in range(n):
            a, s, o = struct.unpack_from("<QII", d, srva + 4 + j * 16)
            ranges.append((a, s, o))
    if st == 9:
        n, base = struct.unpack_from("<QQ", d, srva)
        off = base
        for j in range(n):
            a, s = struct.unpack_from("<QQ", d, srva + 16 + j * 16)
            ranges.append((a, s, off))
            off += s
ranges.sort()
starts = [r[0] for r in ranges]


def read(addr, n):
    i = bisect.bisect_right(starts, addr) - 1
    if i < 0:
        return None
    a, s, o = ranges[i]
    if addr + n > a + s:
        return None
    return d[o + addr - a: o + addr - a + n]


def q(addr):
    b = read(addr, 8)
    return struct.unpack("<Q", b)[0] if b else None


def fnv(s):
    h = 0xCBF29CE484222325
    for c in s.encode():
        h = ((h ^ c) * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return h


names = {}
pat = re.compile(r"\b(?:func|class|struct|enum)\s+([A-Za-z_][A-Za-z0-9_]*)")
mod = re.compile(r"^\s*module\s+([A-Za-z0-9_.]+)", re.M)
for root in roots:
    for dp, _, fs in os.walk(root):
        for f in fs:
            if not (f.endswith(".reds") or f.endswith(".script")):
                continue
            t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
            m = mod.search(t)
            pre = (m.group(1) + ".") if m else ""
            for n in set(pat.findall(t)):
                for full in {n, pre + n}:
                    names.setdefault(fnv(full), set()).add(os.path.relpath(os.path.join(dp, f), root))

i = bisect.bisect_right(starts, rsp) - 1
a, s, o = ranges[i]
lo, hi = rsp, a + s
print("stack 0x%x..0x%x (%d bytes kept)" % (lo, hi, hi - lo))


def fname(fn):
    if not fn or not (0x10000 < fn < 0x7ff000000000):
        return None
    short = q(fn + 0x10)
    if short in names:
        return short
    return None


def shown(fn):
    h = q(fn + 0x10)
    return "%s  [%s]" % (next(k for k in [h]), ", ".join(sorted(names[h])[:3]))


label = {}
for root in roots:
    pass
frames = {}
for addr in range(lo - lo % 8, hi - 0x48, 8):
    fn = q(addr + 8)
    h = fname(fn)
    if h is None:
        continue
    parent = q(addr + 0x40)
    code = q(addr)
    frames[addr] = (fn, h, parent, code)
good = {k: v for k, v in frames.items() if v[2] == 0 or v[2] in frames}
rev = {}
for n in good:
    pass
print("%d candidate frames, %d with a sane parent" % (len(frames), len(good)))


def nm(h):
    return "%s" % ", ".join(sorted(names[h])[:2])


inv = {}
for root in roots:
    for dp, _, fs in os.walk(root):
        for f in fs:
            if f.endswith((".reds", ".script")):
                t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
                for n in set(pat.findall(t)):
                    inv.setdefault(fnv(n), n)
for addr in sorted(good):
    fn, h, parent, code = good[addr]
    print("rsp+0x%05x  %-40s parent %s  code 0x%x  fn 0x%x  (%s)" % (
        addr - rsp, inv.get(h, "?"), ("rsp+0x%x" % (parent - rsp)) if parent else "-", code or 0, fn, nm(h)))
if good:
    print("\nchain from the innermost frame:")
    cur = min(good)
    seen = set()
    while cur and cur in frames and cur not in seen:
        seen.add(cur)
        fn, h, parent, code = frames[cur]
        print("   %s   (%s)" % (inv.get(h, "?"), nm(h)))
        cur = parent
