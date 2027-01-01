# binary files are served as downloads (and not at all to visitors of a public link), so they travel as base64 text inside JSON
import os,base64,json,sys
d=sys.argv[1]
for f in sorted(os.listdir(d)):
    if f.endswith('.bin'):
        b=open(d+'/'+f,'rb').read(); json.dump(base64.b64encode(b).decode(),open(d+'/'+f[:-4]+'.b64.json','w')); os.remove(d+'/'+f); print(f,len(b))
