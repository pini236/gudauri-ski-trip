import numpy as np
h0=np.load('out/core_h.npy',mmap_mode='r'); h1=np.load('out/mid_h.npy',mmap_mode='r')
def samp(a,x,y,x0,y1,r): u=np.clip((np.asarray(x)-x0)/r-.5,0,a.shape[1]-1.001); v=np.clip((y1-np.asarray(y))/r-.5,0,a.shape[0]-1.001); i=u.astype(int); j=v.astype(int); f=u-i; g=v-j; return (a[j,i]*(1-f)+a[j,i+1]*f)*(1-g)+(a[j+1,i]*(1-f)+a[j+1,i+1]*f)*g
def Z(x,y): x=np.asarray(x,float); y=np.asarray(y,float); c=(np.abs(x)<6050)&(np.abs(y)<6050); return np.where(c,samp(h0,np.clip(x,-6100,6100),np.clip(y,-6100,6100),-6144,6144,3.),samp(h1,x,y,-20480,24480,10.))
