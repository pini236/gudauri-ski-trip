import numpy as np
class M:
    # collects quads with a colour id
    def __init__(s): s.V=[];s.F=[];s.C=[];s.n=0
    def add(s,V,F,c):
        V=np.asarray(V,float).reshape(-1,3); F=np.asarray(F,int); s.V.append(V); s.F.append(F+s.n); s.C.append(np.full(len(F),c) if np.isscalar(c) else np.asarray(c)); s.n+=len(V); return s
    def out(s): return np.concatenate(s.V),np.concatenate(s.F),np.concatenate(s.C)
def tube(p,r,k=8,cap=True):
    p=np.asarray(p,float); n=len(p); r=np.broadcast_to(np.asarray(r,float),(n,)); t=np.gradient(p,axis=0); t/=np.linalg.norm(t,axis=1)[:,None]+1e-9
    u=np.cross(t[0],[0,0,1.]); u=u if np.linalg.norm(u)>.1 else np.cross(t[0],[0,1.,0]); u/=np.linalg.norm(u); V=[]
    a=np.arange(k)/k*2*np.pi
    for i in range(n):
        u=u-t[i]*(u@t[i]); u/=np.linalg.norm(u); v=np.cross(t[i],u); V.append(p[i]+r[i]*(np.cos(a)[:,None]*u+np.sin(a)[:,None]*v))
    F=[[i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j] for i in range(n-1) for j in range(k)]
    if cap:
        V+= [np.repeat(p[:1],k,0),np.repeat(p[-1:],k,0)]; e=n*k
        F+=[[(j+1)%k,j,e+j,e+(j+1)%k] for j in range(k)]+[[(n-1)*k+j,(n-1)*k+(j+1)%k,e+k+(j+1)%k,e+k+j] for j in range(k)]
    return outward(np.concatenate(V),np.array(F))
def box(c,s,R=None):
    c=np.asarray(c,float); s=np.asarray(s,float)/2; g=np.array([[x,y,z] for x in(-1,1) for y in(-1,1) for z in(-1,1)],float)*s
    if R is not None: g=g@np.asarray(R).T
    return outward(g+c,np.array([[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]]))
def sheet(P,th=0):
    P=np.asarray(P,float); n,m=P.shape[:2]; i=(np.arange(n-1)[:,None]*m+np.arange(m-1)[None]).ravel(); F=np.stack([i,i+1,i+m+1,i+m],-1); return P.reshape(-1,3),F
def outward(V,F):
    # make the faces of a closed shape point outwards
    a,b,c,d=V[F[:,0]],V[F[:,1]],V[F[:,2]],V[F[:,3]]; o=V.mean(0); vol=np.einsum('ij,ij->i',a-o,np.cross(b-o,c-o)).sum()+np.einsum('ij,ij->i',a-o,np.cross(c-o,d-o)).sum(); return V,(F if vol>0 else F[:,::-1])
def rotz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1.]])
def rot(ax,a):
    ax=np.asarray(ax,float)/np.linalg.norm(ax); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
