"""Read-only: real call stacks of threads in a minidump, unwound with the x64 unwind data (.pdata/.xdata) of the
modules' own files on disk. No debugger needed.
usage: unwind_dump.py <dmp> [thread id ...]   (no ids: every thread that is not idle in a plain wait)
Prints module+offset per frame; frames in Cyberpunk2077.exe can then go to name_native.py / strrefs."""
import bisect
import struct
import sys

dmp = sys.argv[1]
want = set(int(t) for t in sys.argv[2:])
d = open(dmp, "rb").read()
_, _, nstreams, srva0 = struct.unpack_from("<IIII", d, 0)
streams = {}
for i in range(nstreams):
    st, size, srva = struct.unpack_from("<III", d, srva0 + i * 12)
    streams.setdefault(st, (size, srva))

# memory
ranges = []
if 5 in streams:
    c = struct.unpack_from("<I", d, streams[5][1])[0]
    for j in range(c):
        a, s, o = struct.unpack_from("<QII", d, streams[5][1] + 4 + j * 16)
        ranges.append((a, s, o))
if 9 in streams:
    c, base = struct.unpack_from("<QQ", d, streams[9][1])
    off = base
    for j in range(c):
        a, s = struct.unpack_from("<QQ", d, streams[9][1] + 16 + j * 16)
        ranges.append((a, s, off))
        off += s
ranges.sort()
rstarts = [r[0] for r in ranges]


def mem(a, n):
    i = bisect.bisect_right(rstarts, a) - 1
    if i < 0:
        return None
    s0, sz, o = ranges[i]
    if a + n > s0 + sz:
        return None
    return d[o + a - s0:o + a - s0 + n]


def q(a):
    b = mem(a, 8)
    return struct.unpack("<Q", b)[0] if b else None


# modules, with their unwind tables read from the files on disk
class Mod:
    def __init__(self, base, size, path):
        self.base, self.size, self.path = base, size, path
        self.name = path.split("\\")[-1]
        self.rf = None

    def load(self):
        if self.rf is not None:
            return
        self.rf = []
        try:
            f = open(self.path, "rb").read()
        except OSError:
            return
        pe = struct.unpack_from("<I", f, 0x3C)[0]
        nsec = struct.unpack_from("<H", f, pe + 6)[0]
        opt = struct.unpack_from("<H", f, pe + 20)[0]
        self.secs = []
        for i in range(nsec):
            name, vs, va, rs, raw = struct.unpack_from("<8sIIII", f, pe + 24 + opt + i * 40)
            self.secs.append((va, max(vs, rs), raw))
        self.f = f
        exc_rva, exc_size = struct.unpack_from("<II", f, pe + 24 + 112 + 3 * 8)
        o = self.off(exc_rva)
        if o is None:
            return
        for k in range(exc_size // 12):
            b, e, u = struct.unpack_from("<III", f, o + k * 12)
            self.rf.append((b, e, u))
        self.rf.sort()
        self.rfs = [r[0] for r in self.rf]

    def off(self, rva):
        for va, sz, raw in self.secs:
            if va <= rva < va + sz:
                return raw + rva - va
        return None

    def lookup(self, rva):
        self.load()
        if not self.rf:
            return None
        i = bisect.bisect_right(self.rfs, rva) - 1
        if i >= 0 and self.rf[i][0] <= rva < self.rf[i][1]:
            return self.rf[i]
        return None


mods = []
c = struct.unpack_from("<I", d, streams[4][1])[0]
for i in range(c):
    o = streams[4][1] + 4 + i * 108
    base, size = struct.unpack_from("<QI", d, o)
    nrva = struct.unpack_from("<I", d, o + 20)[0]
    ln = struct.unpack_from("<I", d, nrva)[0]
    path = d[nrva + 4:nrva + 4 + ln].decode("utf-16le")
    mods.append(Mod(base, size, path))
mods.sort(key=lambda m: m.base)
mstarts = [m.base for m in mods]


def modof(a):
    i = bisect.bisect_right(mstarts, a) - 1
    if i >= 0 and a < mods[i].base + mods[i].size:
        return mods[i]
    return None


def where(a):
    m = modof(a)
    return "%s+0x%x" % (m.name, a - m.base) if m else "0x%x" % a


def unwind_once(regs, rip):
    """Undo one frame. regs: dict of 16 GPR values (index = x64 register number). Returns the caller's rip or None."""
    m = modof(rip)
    rf = m.lookup(rip - m.base) if m else None
    if rf is None:                                  # leaf function: return address on top of the stack
        ret = q(regs[4])
        regs[4] += 8
        return ret
    begin, _, uinfo = rf
    while True:
        o = m.off(uinfo)
        vf, prolog, ncodes, frame = struct.unpack_from("<BBBB", m.f, o)
        flags = vf >> 3
        freg, foff = frame & 0xF, frame >> 4
        codes = [struct.unpack_from("<BB", m.f, o + 4 + k * 2) + (struct.unpack_from("<H", m.f, o + 4 + k * 2)[0],)
                 for k in range(ncodes)]
        in_prolog_off = rip - m.base - begin
        if freg and (in_prolog_off >= prolog or True):
            # the frame register holds rsp + foff*16 once the prolog has set it
            set_done = any((op & 0xF) == 3 and co <= in_prolog_off for co, op, _ in codes)
            if set_done:
                regs[4] = regs[freg] - foff * 16
        base = regs[4]
        k = 0
        while k < len(codes):
            co, opinfo, _ = codes[k]
            op, info = opinfo & 0xF, opinfo >> 4
            applies = co <= in_prolog_off
            if op == 0:                              # PUSH_NONVOL
                if applies:
                    regs[info] = q(regs[4]) or 0
                    regs[4] += 8
                k += 1
            elif op == 1:                            # ALLOC_LARGE
                if info == 0:
                    size = codes[k + 1][2] * 8
                    k += 2
                else:
                    size = codes[k + 1][2] | (codes[k + 2][2] << 16)
                    k += 3
                if applies:
                    regs[4] += size
            elif op == 2:                            # ALLOC_SMALL
                if applies:
                    regs[4] += info * 8 + 8
                k += 1
            elif op == 3:                            # SET_FPREG
                k += 1
            elif op == 4:                            # SAVE_NONVOL
                if applies:
                    regs[info] = q(base + codes[k + 1][2] * 8) or 0
                k += 2
            elif op == 5:                            # SAVE_NONVOL_FAR
                if applies:
                    regs[info] = q(base + (codes[k + 1][2] | (codes[k + 2][2] << 16))) or 0
                k += 3
            elif op == 8:                            # SAVE_XMM128
                k += 2
            elif op == 9:                            # SAVE_XMM128_FAR
                k += 3
            elif op == 10:                           # PUSH_MACHFRAME
                if applies:
                    sp = regs[4] + (8 if info else 0)
                    regs[4] = q(sp + 24) or 0
                    return q(sp)
                k += 1
            else:
                k += 1
        if flags & 4:                                # chained: continue with the parent's codes
            co = o + 4 + ((ncodes + 1) & ~1) * 2
            begin, _, uinfo = struct.unpack_from("<III", m.f, co)
            in_prolog_off = 1 << 30                  # the parent's prolog has fully run
            continue
        break
    ret = q(regs[4])
    regs[4] += 8
    return ret


tc = struct.unpack_from("<I", d, streams[3][1])[0]
for i in range(tc):
    o = streams[3][1] + 4 + i * 48
    tid, _, _, _, _, sstart, ssize, _, csize, crva = struct.unpack_from("<IIIIQQIIII", d, o)
    if want and tid not in want:
        continue
    # CONTEXT: Rax at 0x78 .. R15 at 0xF0 in x64 register order, Rip at 0xF8
    names = ["rax", "rcx", "rdx", "rbx", "rsp", "rbp", "rsi", "rdi", "r8", "r9", "r10", "r11", "r12", "r13", "r14", "r15"]
    regs = {k: struct.unpack_from("<Q", d, crva + 0x78 + k * 8)[0] for k in range(16)}
    rip = struct.unpack_from("<Q", d, crva + 0xF8)[0]
    frames = [where(rip)]
    for _ in range(60):
        try:
            rip = unwind_once(regs, rip)
        except Exception as e:                       # noqa: BLE001 - a bad frame ends the walk, nothing else
            frames.append("(unwind stopped: %s)" % e)
            break
        if not rip or not (sstart <= regs[4] <= sstart + ssize + 0x100000):
            break
        frames.append(where(rip))
    if not want and len(frames) <= 4 and all(f.startswith(("ntdll", "KERNELBASE", "kernel32", "win32u")) for f in frames):
        continue
    print("thread %d" % tid)
    for f in frames:
        print("   " + f)
