# The real stars: Yale Bright Star Catalogue (public domain data; the JSON edition by Bretton Wade is MIT), moved from the year 2000 to January 2027
# and packed in six bytes each: right ascension, declination (16 bits), brightness, warmth
import json,re,sys,zlib,numpy as np
D=json.load(open(sys.argv[1],encoding='utf-8')); R=[]
num=lambda s:[float(x) for x in re.findall(r'[\d.]+',s)]
for s in D:
    if 'RA' not in s or 'V' not in s: continue
    h,m,c=num(s['RA']); d,q,w=num(s['Dec']); ra=(h+m/60+c/3600)*15; de=(d+q/60+w/3600)*(-1 if s['Dec'].startswith('-') else 1)
    a=np.radians(ra); ra+=27.03*(3.07496+1.33621*np.sin(a)*np.tan(np.radians(de)))/240; de+=27.03*20.0431*np.cos(a)/3600
    v=float(s['V']); k=float(s.get('K') or 6500); 
    if de>-52 and v<6.9: R.append((ra%360,de,v,k))
R.sort(key=lambda r:r[2]); A=np.array(R); print(len(A),'stars, brightest',A[0],'faintest',A[-1])
o=np.zeros((6,len(A)),np.uint8); ra=np.round(A[:,0]/360*65536).astype(int)%65536; de=np.round((A[:,1]+90)/180*65535).astype(int)
o[0]=ra>>8; o[1]=ra&255; o[2]=de>>8; o[3]=de&255; o[4]=np.clip(np.round((A[:,2]+2)*28),0,255); o[5]=np.clip(np.round((np.log2(A[:,3]/2000))*64),0,255)
open('out/bin/stars.bin','wb').write(zlib.compress(o.tobytes(),9)); print(len(zlib.compress(o.tobytes(),9)),'bytes')
