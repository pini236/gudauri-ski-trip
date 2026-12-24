"""Renders the day windows of page `days` (design/redesign/assets/dd/win-*.jpg) from our own painted mountain and the sample day.
Usage: python3 dd_windows.py <out dir>, then screenshot each div of win.html at scale 2.5. Importing md_boards writes old boards
into canvas2/project as a side effect: remove those untracked files afterwards."""
import sys,io,contextlib,os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
with contextlib.redirect_stdout(io.StringIO()):
    import md_boards as M
D,P,VH=M.D,M.P,M.VH
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets')+'/'
DAY=['#CFC2F4','#A98BEE','#7C4FE0','#B02FC4','#E0246E'];NIGHT=['#5B46A8','#8A6BE6','#B99CFF','#F3A6F0','#FFF2FA']
def faint():
    o=''
    for p in P.PISTES:
        for sg in p['segs']:
            x,y,vis,z,q=P.project(VH,sg)
            for ch in P.chunks(x,y,vis): o+='<path d="%s"/>'%P.pathd(ch)
    return o
F=faint();DS=M.DESC
SETS=dict(all=DS,a=DS[0:9],r1=DS[5:9],b=DS[0:4],c=DS[2:10],s=DS[9:12],none=[])
W=dict(all=(366,300))
out=''
for k,ds in SETS.items():
  for mode in('day','night'):
    for (w,h,t) in [(104,104,'')]+([(383,300,'L')] if k=='all' else []):
      ref=ds or DS
      pts=np.array([M.ll_of(t0) for d in ref for t0 in np.linspace(d['t0'],d['t1'],20)])
      x0,y0=pts.min(0);x1,y1=pts.max(0)
      sc=min(w/max(40,(x1-x0)*1.18),h/max(40,(y1-y0)*1.18),2.4);sc=max(sc,w/VH['W'],h/VH['H'])
      cx=min(max((x0+x1)/2,w/2/sc),VH['W']-w/2/sc);cy=min(max((y0+y1)/2,h/2/sc),VH['H']-h/2/sc)
      s='<g stroke="#fff" stroke-opacity=".38" stroke-width="%.2f">%s</g>'%(1.1/sc,F)
      lw=3.6 if t else 2.6;case='#fff' if mode=='day' else '#050A16'
      seg='';cs=''
      for d in ds:
        n=70;ts=np.linspace(d['t0'],d['t1'],n);q=[M.ll_of(z) for z in ts]
        cs+='<path stroke="%s" stroke-width="%.2f" d="M%s"/>'%(case,(lw+1.8)/sc,'L'.join('%.1f %.1f'%tuple(z) for z in q))
        a,b=D.idx(d['t0'],d['t1'])
        for i in range(n-1):
          v=float(np.mean(D.KMH[a+(b-a)*i//n:max(a+(b-a)*(i+1)//n,a+(b-a)*i//n+1)]))
          seg+='<path stroke="%s" stroke-width="%.2f" d="M%.1f %.1fL%.1f %.1f"/>'%((DAY if mode=='day' else NIGHT)[D.band(v)],lw/sc,*q[i],*q[i+1])
      img=A+'pk-hero-%s.jpg'%('noon' if mode=='day' else 'night')
      out+='<div id="%s%s-%s" style="position:relative;width:%dpx;height:%dpx;overflow:hidden;margin:4px"><svg width="%d" height="%d" viewBox="%.2f %.2f %.2f %.2f" fill="none" stroke-linecap="round"><image href="file://%s" x="0" y="0" width="%d" height="%d"/>%s</svg></div>'%(k,t,mode,w,h,w,h,cx-w/2/sc,cy-h/2/sc,w/sc,h/sc,img,VH['W'],VH['H'],s+cs+seg)
open(sys.argv[1]+'/win.html','w').write('<body style="margin:0;display:flex;flex-wrap:wrap;width:900px">'+out)
