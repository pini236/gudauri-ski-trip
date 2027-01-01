# The coarse heights of a relief level as a deflated 16 bit stream (two byte planes, zig-zag, 2D prediction): python packbase.py mid core far
import numpy as np,zlib,os,sys
from PIL import Image
OUT='web/data/'
for n in sys.argv[1:]:
    im=np.asarray(Image.open(OUT+n+'_b.png')).astype(np.int64); v=im[...,0]*256+im[...,1]; p=v.copy(); p[:,1:]-=v[:,:-1]; p[1:]-=v[:-1]; p[1:,1:]+=v[:-1,:-1]; z=(((p<<1)^(p>>63))&65535).astype(np.uint16)
    c=zlib.compress((z>>8).astype(np.uint8).tobytes()+(z&255).astype(np.uint8).tobytes(),9); open(OUT+n+'_b.bin','wb').write(c); os.remove(OUT+n+'_b.png'); print(n,v.shape,'MB',len(c)/1e6)
