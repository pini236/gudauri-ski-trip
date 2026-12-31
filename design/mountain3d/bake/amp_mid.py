import numpy as np,cv2,time,glob,amp
def load10(sig):
    lo,hi,ok=[],[],[]
    for f in sorted(glob.glob('lidar/*.npy')):
        E=np.load(f); m=np.isfinite(E).astype(np.float32); g=np.nan_to_num(E,nan=float(np.nanmean(E))); n=int(3337*.3)
        g=cv2.resize(cv2.GaussianBlur(g,(0,0),1.45),(n,n),interpolation=cv2.INTER_AREA); m=cv2.resize(m,(n,n),interpolation=cv2.INTER_AREA)
        L=cv2.GaussianBlur(g,(0,0),sig); lo.append(L); hi.append(g-L); k=((m>.999)&(L>3420)).astype(np.uint8); k[:32]=0;k[-32:]=0;k[:,:32]=0;k[:,-32:]=0; ok.append(cv2.erode(k,np.ones((41,41),np.uint8)))
    return np.stack(lo),np.stack(hi),np.stack(ok)
amp.load=load10
@staticmethod
def _(): pass
if __name__=='__main__':
    hn=np.load('out/hn_mid1.npy'); T=(hn[:-1,:-1]+hn[1:,:-1]+hn[:-1,1:]+hn[1:,1:])/4  # centres
    T=T+ .5*(T-cv2.GaussianBlur(T,(0,0),.8))*0
    D=amp.amplify(T,sig=1.7,al=.3,NC=1200000,step=16,ps=40,seed=3,kap=.45); np.save('out/mid_base.npy',T.astype(np.float32)); np.save('out/mid_det.npy',D)
    from view2 import shade; from PIL import Image
    s=(slice(200,1200),slice(1700,2700)); a=[(np.clip(shade(h[s],10,200,28)*1.1,0,1)**.8*255).astype(np.uint8) for h in (T,T+D)]; Image.fromarray(np.concatenate(a,1)).save('out/v5.jpg',quality=88)
