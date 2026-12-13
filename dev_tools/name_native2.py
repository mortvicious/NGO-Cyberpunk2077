"""Read-only: list the name strings and function pointers the registration code refers to, in order, around one spot."""
import struct, sys
exe = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077\bin\x64\Cyberpunk2077.exe"
data = open(exe, "rb").read()
pe = struct.unpack_from("<I", data, 0x3C)[0]
nsec = struct.unpack_from("<H", data, pe + 6)[0]
opt = struct.unpack_from("<H", data, pe + 20)[0]
secs = []
for i in range(nsec):
    name, vsize, va, rsize, raw = struct.unpack_from("<8sIIII", data, pe + 24 + opt + i * 40)
    secs.append((name.rstrip(b"\0").decode(), va, vsize, raw, rsize))
def off(rva):
    for name, va, vsize, raw, rsize in secs:
        if va <= rva < va + max(vsize, rsize):
            return raw + (rva - va)
    return None
text = [s for s in secs if s[0] == ".text"][0]
t0, t1 = text[3], text[3] + text[4]
def rva_of(o):
    for name, va, vsize, raw, rsize in secs:
        if raw <= o < raw + rsize:
            return va + (o - raw)
    return None
centre = int(sys.argv[1], 16)
span = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x300
mark = int(sys.argv[3], 16) if len(sys.argv) > 3 else None
o = off(centre)
j = o - span
while j < o + span:
    if data[j] in (0x48, 0x4C) and data[j + 1] == 0x8D and (data[j + 2] & 0xC7) == 0x05:
        d2 = struct.unpack_from("<i", data, j + 3)[0]
        here = rva_of(j)
        tr = here + 7 + d2
        to = off(tr)
        if to is not None:
            if t0 <= to < t1:
                print("  +0x%x  code  +0x%x%s" % (here, tr, "   <== the crashing native" if tr == mark else ""))
            else:
                s = data[to:to + 64].split(b"\0")[0]
                if 3 <= len(s) <= 60 and all(32 <= c < 127 for c in s):
                    print("  +0x%x  name  %s" % (here, s.decode()))
        j += 7
    else:
        j += 1
