"""Old ski tracks on the open slopes round the run: skiers let go down the real fall line, 0.4 m raster."""
from world import *
import numba as nb
st=.4;X0,X1,Y0,Y1=-900,700,-560,760
gx_=np.arange(X0,X1,8.);gy_=np.arange(Y0,Y1,8.);XX,YY=np.meshgrid(gx_,gy_);Z=gaussian_filter(NEAR(XX,YY),2);dy,dx=np.gradient(Z,8.)
@nb.njit
def run(H,S,dx,dy,st,X0,Y0):
    h,w=H.shape
    for k in range(S.shape[0]):
        x,y,ph,am,L,n,g,dp=S[k];a=ph;t=0.
        i,j=int((y-Y0)/8),int((x-X0)/8)
        if not(1<i<dx.shape[0]-2 and 1<j<dx.shape[1]-2):continue
        ang=math.atan2(-dx[i,j],-dy[i,j])
        for q in range(int(n)):
            i,j=int((y-Y0)/8),int((x-X0)/8)
            if not(1<i<dx.shape[0]-2 and 1<j<dx.shape[1]-2):break
            f=math.atan2(-dx[i,j],-dy[i,j]);d=(f-ang+math.pi)%(2*math.pi)-math.pi;ang+=d*.02
            hd=ang+am*math.sin(t/L*6.283+ph);x+=.3*math.sin(hd);y+=.3*math.cos(hd);t+=.3
            for s in(-1.,1.):
                u=(x+s*g*math.cos(hd)-X0)/st;v=(y-s*g*math.sin(hd)-Y0)/st;a0,b0=int(v),int(u)
                if 0<a0<h-1 and 0<b0<w-1:
                    fu,fv=u-b0,v-a0
                    H[a0,b0]=min(H[a0,b0],-dp*(1-fu)*(1-fv));H[a0,b0+1]=min(H[a0,b0+1],-dp*fu*(1-fv));H[a0+1,b0]=min(H[a0+1,b0],-dp*(1-fu)*fv);H[a0+1,b0+1]=min(H[a0+1,b0+1],-dp*fu*fv)
r=np.random.default_rng(8);n=1500
S=np.c_[r.uniform(X0,X1,n),r.uniform(Y0,Y1,n),r.uniform(0,6.3,n),r.uniform(.05,.85,n),r.uniform(14,34,n),r.uniform(150,1300,n),r.uniform(.12,.35,n),r.uniform(.03,.16,n)]
H=np.zeros((int((Y1-Y0)/st),int((X1-X0)/st)),np.float32);run(H,S,dx,dy,st,X0,Y0)
H=H-.45*gaussian_filter(H,1.6)*2;H=gaussian_filter(H,.5);np.save(S+'w/wild.npy',H.astype(np.float32));print(H.shape,H.min(),H.max())
