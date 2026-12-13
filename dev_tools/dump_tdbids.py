"""Read-only: TweakDBIDs (record names) on a thread stack of a dump and one pointer hop out (2026-12-05).
usage: python -I dev_tools\dump_tdbids.py <dmp> <rsp hex> <folders with .tweak/.yaml/.reds/.lua...>
Dictionary = every dotted token in those folders, keyed (len<<32)|crc32 like a TweakDBID."""
import sys, struct, bisect, os, re, zlib
dmp=sys.argv[1]; rsp=int(sys.argv[2],16); roots=sys.argv[3:]
d=open(dmp,"rb").read()
sig,ver,ns,rva=struct.unpack_from("<IIII",d,0); ranges=[]
for i in range(ns):
    st,size,srva=struct.unpack_from("<III",d,rva+i*12)
    if st==5:
        n=struct.unpack_from("<I",d,srva)[0]
        for j in range(n):
            a,s,o=struct.unpack_from("<QII",d,srva+4+j*16); ranges.append((a,s,o))
    if st==9:
        n,base=struct.unpack_from("<QQ",d,srva); off=base
        for j in range(n):
            a,s=struct.unpack_from("<QQ",d,srva+16+j*16); ranges.append((a,s,off)); off+=s
ranges.sort(); starts=[r[0] for r in ranges]
def read(a,n):
    i=bisect.bisect_right(starts,a)-1
    if i<0: return None
    s0,s,o=ranges[i]
    if a+n>s0+s: return None
    return d[o+a-s0:o+a-s0+n]
tok=re.compile(rb"[A-Za-z0-9_][A-Za-z0-9_.\-/]{3,90}")
dic={}
for root in roots:
    for dp,_,fs in os.walk(root):
        for f in fs:
            if not f.endswith((".tweak",".yaml",".yml",".reds",".script",".lua",".json")): continue
            t=open(os.path.join(dp,f),"rb").read()
            for m in set(tok.findall(t)):
                if b"." in m:
                    dic[(len(m)<<32)|zlib.crc32(m)]=m.decode()
print("dictionary", len(dic))
i=bisect.bisect_right(starts,rsp)-1; s0,s,o=ranges[i]; hi=s0+s
hits={}
def scan(base,n,where):
    b=read(base,n)
    if not b: return
    for k in range(0,len(b)-7,8):
        v=struct.unpack_from("<Q",b,k)[0]
        if v in dic: hits.setdefault(dic[v],[]).append(where+"+%#x"%k)
for a in range(rsp,hi,8):
    v=struct.unpack("<Q",read(a,8))[0]
    if v in dic: hits.setdefault(dic[v],[]).append("stack+%#x"%(a-rsp))
    elif 0x10000<v<0x7ff000000000: scan(v,0x200,"*(stack+%#x)"%(a-rsp))
for k,v in sorted(hits.items(), key=lambda kv:kv[1][0]):
    print(k, v[:4])
