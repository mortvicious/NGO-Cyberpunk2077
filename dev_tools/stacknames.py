# Name hashes on the crashing thread's stack and one pointer hop away (function objects the VM frames point to).
import struct, sys, os, re, bisect
dmp, rsp = sys.argv[1], int(sys.argv[2], 16); roots = sys.argv[3:]
d = open(dmp, "rb").read()
sig, ver, nstreams, rva = struct.unpack_from("<IIII", d, 0)
ranges = []
for i in range(nstreams):
    st, size, srva = struct.unpack_from("<III", d, rva + i*12)
    if st == 5:
        n = struct.unpack_from("<I", d, srva)[0]
        for j in range(n):
            a, s, o = struct.unpack_from("<QII", d, srva + 4 + j*16); ranges.append((a, s, o))
    if st == 9:
        n, base = struct.unpack_from("<QQ", d, srva); off = base
        for j in range(n):
            a, s = struct.unpack_from("<QQ", d, srva + 16 + j*16); ranges.append((a, s, off)); off += s
ranges.sort(); starts = [r[0] for r in ranges]
def read(addr, n):
    i = bisect.bisect_right(starts, addr) - 1
    if i < 0: return None
    a, s, o = ranges[i]
    if addr + n > a + s: return None
    return d[o + addr - a: o + addr - a + n]
def fnv(s):
    h = 0xCBF29CE484222325
    for c in s.encode(): h = ((h ^ c) * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return h
names = {}
pat = re.compile(r"\b(?:func|class|struct|enum)\s+([A-Za-z_][A-Za-z0-9_]*)")
mod = re.compile(r"^\s*module\s+([A-Za-z0-9_.]+)", re.M)
for root in roots:
    for dp, _, fs in os.walk(root):
        for f in fs:
            if not (f.endswith(".reds") or f.endswith(".script")): continue
            t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
            m = mod.search(t); pre = (m.group(1) + ".") if m else ""
            for n in set(pat.findall(t)):
                for full in {n, pre + n}:
                    names.setdefault(fnv(full), (full, os.path.relpath(os.path.join(dp, f), root)))
i = bisect.bisect_right(starts, rsp) - 1
a, s, o = ranges[i]
print("stack range 0x%x..0x%x, rsp at +0x%x" % (a, a + s, rsp - a))
lo, hi = rsp - 0x100, min(a + s, rsp + int(__import__("os").environ.get("SPAN","0x3000"),16))
for addr in range(lo - lo % 8, hi, 8):
    blob = read(addr, 8)
    if not blob: continue
    v = struct.unpack("<Q", blob)[0]
    if v in names:
        print("rsp%+#07x  NAME  %s  (%s)" % (addr - rsp, *names[v])); continue
    obj = read(v, 0x180) if 0x10000 < v < 0x7ff000000000 else None
    if obj:
        found = []
        for k in range(0, len(obj) - 7, 8):
            w = struct.unpack_from("<Q", obj, k)[0]
            if w in names: found.append("+%#x %s" % (k, names[w][0]))
        if found: print("rsp%+#07x  -> 0x%x : %s" % (addr - rsp, v, ", ".join(found[:4])))
