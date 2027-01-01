import numpy as np,cv2
blur=lambda a,s:cv2.GaussianBlur(np.asarray(a,np.float32),(0,0),s); sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def grad(H,R): gy,gx=np.gradient(H,R); return gx,-gy # x east, y north (row 0 = north)
def front(H,R,cols,vres,tilt=4.,z0=None,z1=None):
    """as seen from the south, from far away, tilt degrees from above: cols = list of (h,w,3) pictures or (h,w) laid on the ground"""
    t=np.radians(tilt); h,w=H.shape; y=-np.arange(h)*R; v=H*np.cos(t)+(y[:,None]-y[-1])*np.sin(t); v=v[::-1]; c=np.maximum.accumulate(v,0) # from the near side
    lo=v.min() if z0 is None else z0; hi=v.max() if z1 is None else z1; n=int((hi-lo)/vres); q=hi-np.arange(n)*vres; idx=np.empty((n,w),np.int32)
    for x in range(w): idx[:,x]=np.searchsorted(c[:,x],q)
    miss=idx>=h; idx=np.minimum(idx,h-1); r=h-1-idx; xx=np.broadcast_to(np.arange(w),idx.shape); out=[]
    for a in cols: b=a[r,xx].copy(); b[miss]=.62 if a.ndim==2 else (.62,.72,.86); out.append(b)
    return out
def shade(H,R,az,el,amb=.35):
    gx,gy=grad(H,R); a,e=np.radians(az),np.radians(el); L=(np.cos(e)*np.sin(a),np.cos(e)*np.cos(a),np.sin(e)); return np.clip((L[2]-gx*L[0]-gy*L[1])/np.sqrt(1+gx*gx+gy*gy),0,1)
