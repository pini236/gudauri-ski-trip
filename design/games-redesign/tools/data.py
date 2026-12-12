#!/usr/bin/env python3
"""Data for the descent redesign boards, from the repo only (nothing invented):

  * the five run profiles the game already ships (site/games/descent/game.js, PROFILES; trimmed the
    same way the game trims them: from the highest sample to the lowest one after it);
  * for every run, the real skyline seen from the middle of the run, looking across it, to both
    sides (the world scrolls in reading direction, so Hebrew looks to one side and the other
    languages to the other): the highest elevation angle of the model along each ray, in three
    distance bands. Model: site/data/terrain.json (about 40 m cells; nothing beyond its edge);
  * the six lights of the painted mountain (design/redesign/tools/peak.py, LIGHTS) with the sun's
    altitude at that hour over Gudauri on 12.1.2027.

Writes tools/render/data.js (window.GD). Run: python3 design/games-redesign/tools/data.py"""
import json,math,os,re,base64,struct
import numpy as np
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..','..','..'))
T=json.load(open(os.path.join(ROOT,'site/data/terrain.json')))
D=json.load(open(os.path.join(ROOT,'site/data/runs-and-lifts.json')))
lat0,lon0=T['proj']['lat0'],T['proj']['lon0'];kx=111320*math.cos(math.radians(lat0));ky=111320
dm=T['dem'];raw=base64.b64decode(dm['b64'])
Z=np.array(struct.unpack('<%dh'%(len(raw)//2),raw),dtype=np.float32).reshape(dm['ny'],dm['nx'])
sx=(dm['x1']-dm['x0'])/(dm['nx']-1);sy=(dm['y1']-dm['y0'])/(dm['ny']-1)
def elev(e,n):
    c=(np.asarray(e,float)-dm['x0'])/sx;r=(-np.asarray(n,float)-dm['y0'])/sy
    ok=(c>=0)&(c<=dm['nx']-1.001)&(r>=0)&(r<=dm['ny']-1.001)
    c=np.clip(c,0,dm['nx']-1.001);r=np.clip(r,0,dm['ny']-1.001);c0=c.astype(int);r0=r.astype(int);fc=c-c0;fr=r-r0
    z=(Z[r0,c0]*(1-fc)+Z[r0,c0+1]*fc)*(1-fr)+(Z[r0+1,c0]*(1-fc)+Z[r0+1,c0+1]*fc)*fr
    return z,ok
def profiles():
    for line in open(os.path.join(ROOT,'site/games/descent/game.js'),encoding='utf-8'):
        if line.startswith('const PROFILES = '):
            P=json.loads(line[len('const PROFILES = '):].strip().rstrip(';'))
            for r in P:
                h=r['h'];i0=max(range(len(h)),key=lambda i:h[i]);i1=min(range(i0,len(h)),key=lambda i:h[i])
                r['h']=h[i0:i1+1];r['len']=(len(r['h'])-1)*5;r['top']=round(r['h'][0]);r['bot']=round(r['h'][-1])
            return P
    raise SystemExit('no PROFILES')
BANDS=((150,2200),(2200,5200),(5200,16000));FOV=110;N=220
def skyline(key):
    p=next(q for q in D['pistes'] if q['key']==key)
    pts=[((g[1]-lon0)*kx,(g[0]-lat0)*ky) for s in p['segs'] for g in s['g']]
    e=np.array([q[0] for q in pts]);n=np.array([q[1] for q in pts]);z,_=elev(e,n)
    top=int(np.argmax(z));bot=int(np.argmin(z));h=np.array([e[bot]-e[top],n[bot]-n[top]]);h/=np.hypot(*h)
    mid=int(np.argmin(np.abs(z-(z[top]+z[bot])/2)));eye=(e[mid],n[mid],float(z[mid])+25)
    out={}
    for side,v in (('ltr',(-h[1],h[0])),('rtl',(h[1],-h[0]))):
        base=math.atan2(v[0],v[1]);layers=[]
        d=np.arange(150,16000,45.0)
        ang=np.full((len(BANDS),N),-90.0)
        for i in range(N):
            a=base+math.radians((i/(N-1)-.5)*FOV)          # left to right on screen
            zz,ok=elev(eye[0]+d*math.sin(a),eye[1]+d*math.cos(a))
            el=np.degrees(np.arctan2(zz-eye[2],d));el[~ok]=-90
            for b,(d0,d1) in enumerate(BANDS):
                m=(d>=d0)&(d<d1)
                if m.any(): ang[b,i]=el[m].max()
        out[side]=[[round(float(x),1) for x in ang[b]] for b in range(len(BANDS))]
    return out,dict(heading=round(math.degrees(math.atan2(h[0],h[1]))%360),lit=p.get('lit'),refs=p.get('refs'))
def lights():
    import importlib.util,sys
    src=open(os.path.join(ROOT,'design/redesign/tools/peak.py'),encoding='utf-8').read()
    lat,lon,tz=42.51,44.495,4.0;import datetime;day=datetime.date(2027,1,12)
    def sun(h):
        n=day.timetuple().tm_yday;dec=math.radians(-23.44*math.cos(math.radians(360/365*(n+10))))
        b=math.radians(360/364*(n-81));eot=9.87*math.sin(2*b)-7.53*math.cos(b)-1.5*math.sin(b)
        ha=math.radians(15*(h+(lon-tz*15)/15+eot/60-12));phi=math.radians(lat)
        alt=math.asin(math.sin(phi)*math.sin(dec)+math.cos(phi)*math.cos(dec)*math.cos(ha))
        az=math.atan2(math.sin(ha),math.cos(ha)*math.sin(phi)-math.tan(dec)*math.cos(phi))
        return math.degrees(alt),(math.degrees(az)+180)%360
    out={}
    for m in re.finditer(r"'(\w+)':\s*L_\(([\d.]+),\s*\(([^)]*)\),\(([^)]*)\),\(([^)]*)\),\(([^)]*)\),\(([^)]*)\),\(([^)]*)\)(.*)\),\n",src):
        name,h=m.group(1),float(m.group(2));c=lambda s:[round(float(x)*255) for x in s.split(',')]
        band=re.search(r'band=\(([^)]*)\)',m.group(9));alt,az=sun(h)
        if name=='night': alt,az=34,138
        out[name]=dict(h=h,alt=round(alt,1),az=round(az),lit=c(m.group(3)),shade=c(m.group(4)),zen=c(m.group(7)),hor=c(m.group(8)),band=c(band.group(1)) if band else None)
    return out
if __name__=='__main__':
    runs=[]
    for r in profiles():
        sky,meta=skyline(r['key']);runs.append(dict(key=r['key'],color=r['color'],len=r['len'],top=r['top'],bot=r['bot'],lift=r['lift'],h=[round(v,1) for v in r['h']],sky=sky,**meta))
        print(r['key'],r['color'],r['len'],'m',r['top'],'->',r['bot'],'heading',meta['heading'],'lit',meta['lit'],'refs',meta['refs'],'skyline max',max(sky['ltr'][2]),max(sky['rtl'][2]))
    L=lights();print({k:(v['h'],v['alt'],v['az']) for k,v in L.items()})
    open(os.path.join(os.path.dirname(__file__),'render','data.js'),'w').write('window.GD='+json.dumps(dict(runs=runs,lights=L),separators=(',',':'))+';\n')
