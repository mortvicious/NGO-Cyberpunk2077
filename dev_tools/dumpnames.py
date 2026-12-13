# Find CName hashes (FNV1a-64) of script functions / classes in the crash dump's kept memory (heap + stacks, not the exe image).
import struct, sys, os, re, collections
dmp, roots = sys.argv[1], sys.argv[2:]
d = open(dmp, "rb").read()
sig, ver, nstreams, rva = struct.unpack_from("<IIII", d, 0)
ranges = []
for i in range(nstreams):
    st, size, srva = struct.unpack_from("<III", d, rva + i*12)
    if st == 5:
        n = struct.unpack_from("<I", d, srva)[0]
        for j in range(n):
            start, dsize, drva = struct.unpack_from("<QII", d, srva + 4 + j*16); ranges.append((start, dsize, drva))
    if st == 9:
        n, base = struct.unpack_from("<QQ", d, srva); off = base
        for j in range(n):
            start, dsize = struct.unpack_from("<QQ", d, srva + 16 + j*16); ranges.append((start, dsize, off)); off += dsize
def fnv(s):
    h = 0xCBF29CE484222325
    for c in s.encode():
        h = ((h ^ c) * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return h
names = {}   # hash -> (name, file)
pat = re.compile(r"\b(?:func|class|struct|enum)\s+([A-Za-z_][A-Za-z0-9_]*)")
mod = re.compile(r"^\s*module\s+([A-Za-z0-9_.]+)", re.M)
for root in roots:
    for dp, _, fs in os.walk(root):
        for f in fs:
            if not f.endswith(".reds"): continue
            path = os.path.join(dp, f)
            try: t = open(path, encoding="utf-8", errors="replace").read()
            except OSError: continue
            m = mod.search(t); pre = (m.group(1) + ".") if m else ""
            for n in set(pat.findall(t)):
                if len(n) < 6: continue
                for full in {n, pre + n}:
                    names.setdefault(fnv(full), (full, os.path.relpath(path, root)))
print("names hashed:", len(names))
hits = collections.Counter(); where = {}
for start, size, off in ranges:
    if 0x7ff600000000 <= start < 0x7fff00000000: continue    # module images
    blob = d[off:off+size]
    for k in range(0, len(blob) - 7, 8):
        v = struct.unpack_from("<Q", blob, k)[0]
        if v in names:
            hits[v] += 1; where.setdefault(v, start + k)
for h, c in hits.most_common(60):
    n, f = names[h]; print("%4d  %-50s %s  @0x%x" % (c, n, f, where[h]))
