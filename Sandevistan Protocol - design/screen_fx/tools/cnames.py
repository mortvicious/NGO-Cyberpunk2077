import sys,struct
for fn in sys.argv[1:]:
    b=open(fn,'rb').read()
    tabs=[struct.unpack_from('<III',b,0x28+i*12) for i in range(10)]
    soff=tabs[0][0]; noff,ncnt=tabs[1][0],tabs[1][1]
    names=[]
    for i in range(ncnt):
        o,h=struct.unpack_from('<II',b,noff+i*8); e=b.index(b'\0',soff+o); names.append(b[soff+o:e].decode())
    print("==",fn.split('/')[-1]); print("  "+" | ".join(names))
