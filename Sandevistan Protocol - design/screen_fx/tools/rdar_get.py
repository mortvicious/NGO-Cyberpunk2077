# Read-only: find given paths in game archives (seek, index only), decompress them with the game's Oodle DLL,
# write each to <out>/<basename> and print its strings. usage: python -I rdar_get.py <oodle dll> <out> <pathlist.txt> <archive>...
import ctypes, os, re, struct, sys

dll, out, plist = sys.argv[1], sys.argv[2], sys.argv[3]
archives = sys.argv[4:]
os.makedirs(out, exist_ok=True)
oo = ctypes.WinDLL(dll)
dec = oo.OodleLZ_Decompress
dec.restype = ctypes.c_int64
dec.argtypes = [ctypes.c_void_p, ctypes.c_int64, ctypes.c_void_p, ctypes.c_int64, ctypes.c_int, ctypes.c_int, ctypes.c_int,
                ctypes.c_void_p, ctypes.c_int64, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int64, ctypes.c_int]

def fnv(s):
    h = 0xcbf29ce484222325
    for c in s.lower().replace("/", "\\").encode():
        h ^= c; h = (h * 0x100000001b3) & 0xffffffffffffffff
    return h

want = {}
for line in open(plist, encoding="utf-8"):
    line = line.strip()
    if line:
        want[fnv(line)] = line

found = {}
for arc in archives:
    with open(arc, "rb") as f:
        hd = f.read(40)
        if hd[:4] != b"RDAR":
            continue
        ver, ipos, isize = struct.unpack_from("<IQI", hd, 4)
        f.seek(ipos); idx = f.read(isize)
        ftoff, ftsize, crc, nfiles, nsegs, ndeps = struct.unpack_from("<IIQIII", idx, 0)
        p = 28; files = []
        for i in range(nfiles):
            h, ts, ninl, s0, s1, d0, d1 = struct.unpack_from("<QqIIIII", idx, p); p += 56
            if h in want and h not in found:
                files.append((h, s0))
        segbase = p
        for h, s0 in files:
            off, zs, sz = struct.unpack_from("<QII", idx, segbase + 16 * s0)
            f.seek(off); raw = f.read(zs)
            if zs != sz:
                if raw[:4] == b"KARK":
                    size = struct.unpack_from("<I", raw, 4)[0]; src = raw[8:]
                else:
                    size, src = sz, raw
                buf = ctypes.create_string_buffer(size)
                n = dec(src, len(src), buf, size, 1, 0, 0, None, 0, None, None, None, 0, 3)
                raw = buf.raw if n == size else b""
            found[h] = (arc, raw)

for h, path in want.items():
    if h not in found:
        print("-- NOT FOUND", path); continue
    arc, body = found[h]
    name = os.path.basename(path)
    open(os.path.join(out, name), "wb").write(body)
    strs = [m.group().decode() for m in re.finditer(rb"[\x20-\x7e]{3,}", body)]
    keep = [s for s in strs if re.match(r"^(effectTrackItem|CParticleDrawer|base\\|ep1\\|engine\\)", s)
            or re.match(r"^[A-Z][A-Za-z]+(Amount|Strength|Multiplier|Mulitiplier|Scale|Tint|Power|Intensity|Offset|Speed)$", s)
            or s in ("inputParameterIsPostMultiplier",)]
    seen = []
    for s in keep:
        if s not in seen:
            seen.append(s)
    print("== %s  [%s, %d bytes]" % (path, os.path.basename(arc), len(body)))
    print("   " + " | ".join(seen)[:1800])
