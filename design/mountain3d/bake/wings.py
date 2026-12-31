# Footprints -> rectangular wings, so that every house can carry a real pitched roof
import json,numpy as np,cv2,math
from encode import OUT
from scene_util import Z
B=json.load(open('out/buildings.json')); rs=np.random.default_rng(11)
def area(p): x,y=p[:,0],p[:,1]; return .5*abs(np.dot(x,np.roll(y,-1))-np.dot(y,np.roll(x,-1)))
def biggest(m): # largest rectangle of ones
    H,W=m.shape; h=np.zeros(W,int); best=(0,0,0,0,0)
    for i in range(H):
        h=np.where(m[i]>0,h+1,0); st=[]
        for j in range(W+1):
            c=h[j] if j<W else 0
            while st and h[st[-1]]>=c:
                t=st.pop(); l=st[-1]+1 if st else 0; a=h[t]*(j-l)
                if a>best[0]: best=(a,i-h[t]+1,l,h[t],j-l)
            st.append(j)
    return best
ST=['','chalet-a','chalet-b','chalet-c','twins','alpic','neo','atrium','four-seasons','kiosk','station']; out=[]
for n,b in enumerate(B):
    p=np.array(b['p'],float); A=area(p); (c,(w,d),ang)=cv2.minAreaRect(p.astype(np.float32)); 
    # direction of the longest wall is steadier than the smallest rectangle
    e=np.roll(p,-1,0)-p; L=np.hypot(*e.T); acc={}; 
    for (ex,ey),l in zip(e,L): a=math.degrees(math.atan2(ey,ex))%90; k=round(a/3); acc[k]=acc.get(k,0)+l
    k=max(acc,key=acc.get); aa=[math.degrees(math.atan2(ey,ex))%90 for (ex,ey) in e]; near=[(a,l) for a,l in zip(aa,L) if min(abs(a-3*k),90-abs(a-3*k))<4]; a0=np.average([a if abs(a-3*k)<45 else a+(90 if a<45 else -90) for a,_ in near],weights=[l for _,l in near]); t=math.radians(a0)
    R=np.array([[math.cos(t),math.sin(t)],[-math.sin(t),math.cos(t)]]); q=p@R.T; lo=q.min(0); hi=q.max(0); W,Dp=hi-lo; r=.5 if A<400 else 1.; nx,ny=int(math.ceil(W/r))+2,int(math.ceil(Dp/r))+2
    m=np.zeros((ny,nx),np.uint8); cv2.fillPoly(m,[np.round(((q-lo)/r+1)*16).astype(np.int32)],1,cv2.LINE_8,4); tot=m.sum(); W_=[]; left=m.copy()
    if A/(W*Dp)>.84: W_=[(lo[0],lo[1],W,Dp)]
    else:
        for i in range(6):
            a,y,x,hh,ww=biggest(left); 
            if a*r*r<max(26.,.05*A) or min(hh,ww)*r<4: break
            W_.append((lo[0]+(x-1)*r,lo[1]+(y-1)*r,ww*r,hh*r)); left[y:y+hh,x:x+ww]=0
            if left.sum()<.10*tot: break
        if not W_: W_=[(lo[0],lo[1],W,Dp)]
    big=max(w*d for _,_,w,d in W_)
    for i,(x,y,w,d) in enumerate(W_):
        # very deep blocks become two parallel houses
        parts=[(x,y,w,d)]
        if min(w,d)>24:
            parts=[(x,y,w,d/2),(x,y+d/2,w,d/2)] if w>=d else [(x,y,w/2,d),(x+w/2,y,w/2,d)]
        for (x,y,w,d) in parts:
            c=np.array([x+w/2,y+d/2])@R; an=a0; Ln,De=w,d
            if d>w: an=a0+90; Ln,De=d,w
            h=b['h']; 
            if len(W_)+len(parts)>2 and w*d<.8*big and h>8: h=max(6.5,h-3.05*rs.integers(0,3))
            u=np.array([math.cos(math.radians(an)),math.sin(math.radians(an))]); v=np.array([-u[1],u[0]]); cs=np.array([c+u*sx*Ln/2+v*sy*De/2 for sx in(-1,0,1) for sy in(-1,1)]); z=Z(cs[:,0],cs[:,1]); rh=min(De/2*(.84 if A<350 else .72),8.) if b['s'] not in('station',) else 2.
            out.append([round(float(c[0]),1),round(float(c[1]),1),round(an%180,1),round(float(Ln),1),round(float(De),1),round(float(z.min()),1),round(float(z.mean()),1),round(float(h),1),round(float(rh),1),ST.index(b['s']) if b['s'] in ST else 0,int(rs.integers(1,999))])
print(len(B),'buildings',len(out),'wings'); L=np.array(out); print('L',np.percentile(L[:,3],[5,50,95,100]),'D',np.percentile(L[:,4],[5,50,95,100]))
s=json.load(open(OUT+'scene.json')); s.pop('b',None); s['w']=out; s['sn']=ST; json.dump(s,open(OUT+'scene.json','w'),separators=(',',':')); import os; print(os.path.getsize(OUT+'scene.json')/1e6)
