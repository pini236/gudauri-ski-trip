# Fraction of bare rock/ground per 10 m pixel from brightness after removing the shading of the refined relief (sunlit) or against the local bright shade (shadow)
import numpy as np,cv2,time
from sfs import blur,sun
from concurrent.futures import ThreadPoolExecutor
hn=np.load('out/hn_mid1.npy'); hs=blur(np.load('out/hn_mid0.npy'),2.0); R=10.
def ci(h,L):
    gx=((h[:-1,1:]-h[:-1,:-1])+(h[1:,1:]-h[1:,:-1]))/(2*R); gy=((h[:-1,:-1]-h[1:,:-1])+(h[:-1,1:]-h[1:,1:]))/(2*R)
    return (L[2]-gx*L[0]-gy*L[1])/np.sqrt(1+gx*gx+gy*gy)
SC=[('S2B_38TMN_20261219_0_L2A',167.3,22.7),('S2B_38TMN_20260103_0_L2A',165.3,23.0),('S2C_38TMN_20260115_0_L2A',161.3,23.8),('S2A_38TMN_20210121_1_L2A',160.4,25.0)]
def f(a):
    n,az,el=a; L=sun(az,el); b={k:np.load(f'mid/{n}_{k}.npy').astype(np.float32) for k in ('B08','B04','B03','B02','B11')}
    b['B11']=cv2.GaussianBlur(b['B11'],(0,0),1.0)
    c=np.maximum(ci(hn,L),0); cs=np.maximum(ci(hs,L),.05); V=(b['B04']+b['B03'])/2; rat=b['B08']/np.maximum(b['B02'],1); br=b['B04']/np.maximum(b['B02'],1)
    lit=np.clip((np.maximum(rat,br*.86)-.62)/.12,0,1)*np.clip((c-.03)/.05,0,1)
    A=V*(cs+.10)/(c+.10); w=lit*np.clip((V-5000)/2000,0,1); S=blur(A*w,40)/np.maximum(blur(w,40),1e-3); S=np.where(blur(w,40)>.02,S,9500)
    al=A/S; rl=np.clip((.93-al)/.74,0,1)                     # sunlit
    # colour: brown ground raises red/blue; use as support, limits false rock from missed shading
    rl=rl*np.clip((br-.97)/.10,0.15,1)
    dk=1-lit; w2=dk*np.clip((b['B02']-1200)/1200,0,1); mx=cv2.dilate(cv2.GaussianBlur(b['B02'],(0,0),2),np.ones((61,61),np.uint8)); mx=blur(np.where(dk>.5,np.minimum(b['B02'],6000),0),12)/np.maximum(blur((dk>.5).astype(np.float32),12),.02); mx=np.maximum(mx*1.15,1800)
    rs=np.clip((.80-b['B02']/mx)/.62,0,1)*np.clip((br-.55)/.25,0.0,1)
    return n,(rl*lit+rs*dk).astype(np.float32)
if __name__=="__main__":
    t=time.time()
    with ThreadPoolExecutor(4) as ex: r=dict(ex.map(f,SC))
    np.save('out/rockfr.npy',np.stack([r[n] for n,_,_ in SC])); print(time.time()-t,[float(v.mean()) for v in r.values()])
    from view1 import rgb,win
    from PIL import Image
    s=win(-6000,6000,-6100,6100); im=np.concatenate([(np.clip(1-r[n][s],0,1)*255).astype(np.uint8) for n in (SC[0][0],SC[1][0],SC[2][0])],1); Image.fromarray(im).resize((2400,int(2400*im.shape[0]/im.shape[1])),3).save('out/rf.jpg',quality=88)
