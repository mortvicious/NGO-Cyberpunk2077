"""Read-only: print the machine code around the crash address in Cyberpunk2077.exe (RVA -> file offset by hand)."""
import struct, sys
exe = r"C:\Program Files (x86)\Steam\steamapps\common\Cyberpunk 2077\bin\x64\Cyberpunk2077.exe"
rvas = [int(a, 16) for a in sys.argv[1:]] or [0xA640A5]
with open(exe, "rb") as f:
    head = f.read(0x1000)
    pe = struct.unpack_from("<I", head, 0x3C)[0]
    nsec = struct.unpack_from("<H", head, pe + 6)[0]
    opt = struct.unpack_from("<H", head, pe + 20)[0]
    sec = pe + 24 + opt
    secs = []
    for i in range(nsec):
        name, vsize, va, rsize, raw = struct.unpack_from("<8sIIII", head, sec + i * 40)
        secs.append((name.rstrip(b"\0").decode(), va, vsize, raw, rsize))
    def off(rva):
        for name, va, vsize, raw, rsize in secs:
            if va <= rva < va + max(vsize, rsize):
                return raw + (rva - va)
        raise SystemExit("rva not in a section")
    for rva in rvas:
        start = rva - 0x70
        f.seek(off(start))
        data = f.read(0xB0)
        print("around +0x%x (bytes from +0x%x):" % (rva, start))
        for i in range(0, len(data), 16):
            mark = "  <--" if start + i <= rva < start + i + 16 else ""
            print("  +0x%06x  %s%s" % (start + i, " ".join("%02x" % b for b in data[i:i + 16]), mark))
try:
    import capstone
    md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
    with open(exe, "rb") as f:
        for rva in rvas:
            f.seek(off(rva - 0x70))
            code = f.read(0xB0)
            # find a decode start that lands exactly on the crash address
            for skew in range(0, 16):
                ins = list(md.disasm(code[skew:], rva - 0x70 + skew))
                if any(i.address == rva for i in ins):
                    for i in ins:
                        print("  %s +0x%06x  %-8s %s" % ("=>" if i.address == rva else "  ", i.address, i.mnemonic, i.op_str))
                    break
except ImportError:
    print("(no disassembler module on this PC: bytes only)")
