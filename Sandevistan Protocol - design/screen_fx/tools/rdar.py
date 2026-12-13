# Read-only RDAR (.archive) reader: list files, decompress with the game's own Oodle DLL, dump CR2W name strings.
# usage: python -I rdar.py <archive> <oodle dll> <outdir> [filter-substring-in-names]
import ctypes, os, re, struct, sys

arc, dll, out = sys.argv[1], sys.argv[2], sys.argv[3]
flt = sys.argv[4].lower() if len(sys.argv) > 4 else ""
os.makedirs(out, exist_ok=True)
oo = ctypes.WinDLL(dll)
dec = oo.OodleLZ_Decompress
dec.restype = ctypes.c_int64
dec.argtypes = [ctypes.c_void_p, ctypes.c_int64, ctypes.c_void_p, ctypes.c_int64, ctypes.c_int, ctypes.c_int, ctypes.c_int,
                ctypes.c_void_p, ctypes.c_int64, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int64, ctypes.c_int]

data = open(arc, "rb").read()
assert data[:4] == b"RDAR", "not RDAR"
ver, ipos, isize = struct.unpack_from("<IQI", data, 4)
p = ipos
ftoff, ftsize, crc, nfiles, nsegs, ndeps = struct.unpack_from("<IIQIII", data, p)
p += 28
files = []
for i in range(nfiles):
    h, ts, ninl, s0, s1, d0, d1 = struct.unpack_from("<QqIIIII", data, p)
    files.append((h, s0, s1)); p += 56
segs = []
for i in range(nsegs):
    off, zs, sz = struct.unpack_from("<QII", data, p); segs.append((off, zs, sz)); p += 16

def seg(off, zs, sz):
    raw = data[off:off + zs]
    if zs == sz:
        return raw
    if raw[:4] == b"KARK":
        size = struct.unpack_from("<I", raw, 4)[0]
        src = raw[8:]
    else:
        size, src = sz, raw
    buf = ctypes.create_string_buffer(size)
    n = dec(src, len(src), buf, size, 1, 0, 0, None, 0, None, None, None, 0, 3)
    if n != size:
        raise RuntimeError("oodle %d != %d" % (n, size))
    return buf.raw

pat = re.compile(rb"[\x20-\x7e]{3,}")
count = 0
for h, s0, s1 in files:
    try:
        body = seg(*segs[s0])
    except Exception as e:
        print("%016x FAIL %s" % (h, e)); continue
    if body[:4] != b"CR2W":
        continue
    strs = [m.group().decode() for m in pat.finditer(body)]
    blob = " ".join(strs)
    if "worldEffect" not in blob:
        continue
    if flt and flt not in blob.lower():
        continue
    count += 1
    with open(os.path.join(out, "%016x.bin" % h), "wb") as f:
        f.write(body)
        for a, b2, c in segs[s0 + 1:s1]:
            pass
    names = sorted(set(s for s in strs if re.match(r"^(effect|world|C[A-Z]|Curve|Material|base\\|ep1\\|build|[a-z_]+\\)", s) or s.endswith((".mt", ".mi", ".mesh", ".particle", ".effect", ".xbm", ".remt"))))
    print("== %016x  %d bytes" % (h, len(body)))
    print("   " + " | ".join(names)[:3000])
print("effects:", count, "of", len(files))
