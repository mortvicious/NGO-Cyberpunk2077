# Read-only: stream every file of the given archives, keep CR2W worldEffects whose strings match a regex; save + print.
# usage: python -I rdar_scan.py <oodle dll> <out> <regex> <archive>...
import ctypes, os, re, struct, sys

dll, out, rx = sys.argv[1], sys.argv[2], re.compile(sys.argv[3].encode())
os.makedirs(out, exist_ok=True)
oo = ctypes.WinDLL(dll)
dec = oo.OodleLZ_Decompress
dec.restype = ctypes.c_int64
dec.argtypes = [ctypes.c_void_p, ctypes.c_int64, ctypes.c_void_p, ctypes.c_int64, ctypes.c_int, ctypes.c_int, ctypes.c_int,
                ctypes.c_void_p, ctypes.c_int64, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int64, ctypes.c_int]
hits = 0
for arc in sys.argv[4:]:
    with open(arc, "rb") as f:
        hd = f.read(40)
        ver, ipos, isize = struct.unpack_from("<IQI", hd, 4)
        f.seek(ipos); idx = f.read(isize)
        _, _, _, nfiles, nsegs, _ = struct.unpack_from("<IIQIII", idx, 0)
        segbase = 28 + 56 * nfiles
        for i in range(nfiles):
            h, ts, ninl, s0, s1, d0, d1 = struct.unpack_from("<QqIIIII", idx, 28 + 56 * i)
            off, zs, sz = struct.unpack_from("<QII", idx, segbase + 16 * s0)
            if sz > 400000:
                continue
            f.seek(off); raw = f.read(zs)
            if zs != sz:
                if raw[:4] == b"KARK":
                    size = struct.unpack_from("<I", raw, 4)[0]; src = raw[8:]
                else:
                    size, src = sz, raw
                if size > 400000:
                    continue
                buf = ctypes.create_string_buffer(size)
                if dec(src, len(src), buf, size, 1, 0, 0, None, 0, None, None, None, 0, 3) != size:
                    continue
                raw = buf.raw
            if raw[:4] != b"CR2W" or b"worldEffect" not in raw[:4000]:
                continue
            m = rx.search(raw)
            if not m:
                continue
            hits += 1
            open(os.path.join(out, "%016x.effect" % h), "wb").write(raw)
            strs = [x.group().decode() for x in re.finditer(rb"[\x20-\x7e]{4,}", raw)]
            keep = []
            for s in strs:
                if (s.startswith(("effectTrackItem", "base\\", "ep1\\")) or rx.search(s.encode()) or s[:1].isupper() and len(s) < 40 and s.isalpha()) and s not in keep:
                    keep.append(s)
            print("== %016x %s %d B: %s" % (h, os.path.basename(arc), len(raw), " | ".join(keep)[:900]))
print("hits", hits)
