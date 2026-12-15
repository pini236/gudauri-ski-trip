import sys, subprocess, numpy as np
f=sys.argv[1]; y0=int(sys.argv[2]); h=int(sys.argv[3])
W=1080
raw=subprocess.run(["ffmpeg","-v","error","-i",f,"-vf",f"crop={W}:{h}:0:{y0},format=gray","-f","rawvideo","-"],capture_output=True).stdout
a=np.frombuffer(raw,np.uint8).reshape(-1,h,W)
prev=None
for i,fr in enumerate(a):
    m=fr>238
    n=int(m.sum())
    if n<150:
        prev=None; continue
    xs=np.where(m.any(axis=0))[0]
    cx=float(np.where(m)[1].mean())
    x0,x1=int(xs.min()),int(xs.max())
    t=i/30
    d="" if prev is None else f" d_centroid={cx-prev[0]:+.1f} d_left={x0-prev[1]:+d} d_right={x1-prev[2]:+d}"
    prev=(cx,x0,x1)
    print(f"t={t:5.2f} n={n:5d} x0={x0:4d} x1={x1:4d} cx={cx:6.1f}{d}")
