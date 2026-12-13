"""Read-only: decompress a Cyberpunk 2077 save (sav.dat, also the copy a crash report attaches) into raw bytes.
usage: save_decompress.py <sav.dat> <out.bin>. Chunks are XLZ4 (LZ4 block) behind the FZLC table; the node table
after EDON gives node offsets = file position - first chunk offset (0x1821 on 2.x saves). Item / record ids inside
are hash(crc32 LE) + length byte (search struct.pack("<IB", crc32(name), len(name))). Found the Titan rifle in
V weapon slots (ScriptableSystemsContainer) on 2026-12-09."""
import struct, sys
def lz4(src, n):
    out = bytearray(); i = 0; L = len(src)
    while i < L:
        t = src[i]; i += 1
        ll = t >> 4
        if ll == 15:
            while True:
                b = src[i]; i += 1; ll += b
                if b != 255: break
        out += src[i:i + ll]; i += ll
        if i >= L: break
        off = src[i] | (src[i + 1] << 8); i += 2
        ml = t & 15
        if ml == 15:
            while True:
                b = src[i]; i += 1; ml += b
                if b != 255: break
        ml += 4
        st = len(out) - off
        for k in range(ml): out.append(out[st + k])
    return bytes(out)
d = open(sys.argv[1], "rb").read()
i = d.find(b"FZLC"); n = struct.unpack_from("<I", d, i + 4)[0]
out = bytearray()
for k in range(n):
    off, cs, ds = struct.unpack_from("<III", d, i + 8 + k * 12)
    out += lz4(d[off + 8: off + cs], ds)
open(sys.argv[2], "wb").write(out); print("decompressed", len(out))
