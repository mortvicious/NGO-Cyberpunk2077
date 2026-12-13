"""Read-only: find which registered native function the crash site belongs to.
1. walk back from the crash address to the start of the function that is the script-callable native;
2. find every 'lea reg,[rip+x]' in the code that points at that start (the registration);
3. print the 64-bit constants near each (the function-name hash) and test them against candidate names (FNV1a-64)."""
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
def rva_of(o):
    for name, va, vsize, raw, rsize in secs:
        if raw <= o < raw + rsize:
            return va + (o - raw)
    return None
text = [s for s in secs if s[0] == ".text"][0]
t0, t1 = text[3], text[3] + text[4]

def fnv(s):
    h = 0xCBF29CE484222325
    for c in s.encode():
        h = ((h ^ c) * 0x100000001B3) & 0xFFFFFFFFFFFFFFFF
    return h

crash = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0xA640A5
# the native wrapper is the function BEFORE the one that crashed (it calls it): walk back over the int3 padding twice
o = off(crash)
starts = []
p = o
while len(starts) < 2 and p > o - 0x400:
    p -= 1
    if data[p] == 0xCC and data[p + 1] != 0xCC:
        starts.append(rva_of(p + 1))
        while data[p] == 0xCC:
            p -= 1
print("function starts before the crash address:", ", ".join("+0x%x" % s for s in starts))
for s in starts:
    so = off(s)
    print("  +0x%x: %s" % (s, " ".join("%02x" % b for b in data[so:so + 24])))

cands = sys.argv[2:]
hashes = {fnv(c): c for c in cands}
for target in starts:
    found = 0
    i = t0
    while True:
        i = data.find(b"\x8d", i + 1, t1)
        if i < 0:
            break
        # 48/4c 8d modrm(rip-relative: mod=00 rm=101) disp32
        if data[i - 1] in (0x48, 0x4C) and (data[i + 1] & 0xC7) == 0x05:
            disp = struct.unpack_from("<i", data, i + 2)[0]
            here = rva_of(i - 1)
            if here is not None and here + 7 + disp == target:
                found += 1
                lo, hi = i - 0x60, i + 0x60
                consts = []
                j = lo
                while j < hi:
                    if data[j] in (0x48, 0x49) and 0xB8 <= data[j + 1] <= 0xBF:
                        consts.append(struct.unpack_from("<Q", data, j + 2)[0])
                        j += 10
                    else:
                        j += 1
                # also names passed as string pointers: lea to .rdata near by
                strs = []
                j = lo
                while j < hi:
                    if data[j] in (0x48, 0x4C) and data[j + 1] == 0x8D and (data[j + 2] & 0xC7) == 0x05:
                        d2 = struct.unpack_from("<i", data, j + 3)[0]
                        tr = rva_of(j) + 7 + d2
                        to = off(tr)
                        if to is not None and not (t0 <= to < t1):
                            raw = data[to:to + 48]
                            s = raw.split(b"\0")[0]
                            if 3 <= len(s) <= 40 and all(32 <= c < 127 for c in s):
                                strs.append(s.decode())
                        j += 7
                    else:
                        j += 1
                print("registration of +0x%x at +0x%x: constants %s%s" % (target, here,
                      ", ".join("0x%016x%s" % (c, (" = " + hashes[c]) if c in hashes else "") for c in consts) or "none",
                      ("; strings near: " + ", ".join(strs)) if strs else ""))
    if not found:
        print("no direct reference to +0x%x found" % target)
