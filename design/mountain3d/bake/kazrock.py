# Kazbek as it is seen from twenty kilometres: the bare rock as ribs and walls that follow the steep ground, with snow in the couloirs between them.
# Works on the finished heights and writes only the rock map (a first version broke the rock into single specks).
import numpy as np,cv2,sys
from kazbek import up,streak,J0,I0,W,Hh,R,S,D,X,Y
from PIL import Image
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); blur=lambda a,s:cv2.GaussianBlur(np.asarray(a,np.float32),(0,0),s)
mh=np.load('out/mid_h.npy'); H=up(mh[I0:I0+Hh,J0:J0+W].astype(np.float64),S).astype(np.float32); near=(1-sm(6200.,8200.,D)).astype(np.float32); rng=np.random.default_rng(9)
def noise(s): a=blur(rng.normal(size=(Hh,W)),s); return (a/a.std()).astype(np.float32)
def slope(s): gy,gx=np.gradient(blur(H,s),R); return np.hypot(gx,gy),np.arctan2(gx,-gy)
s40,asp=slope(3.2); s18,_=slope(1.6); cv3=H-blur(H,7.); cv8=H-blur(H,18.)
r1=streak(noise(2.2),blur(H,2.5),16); r1/=r1.std(); r2=streak(noise(5.),blur(H,5.),26); r2/=r2.std()
band=np.sin((H+46*noise(30.)+16*noise(9.))/34.)
ice=sm(4150.,5000.,H)*(1-sm(3200.,5200.,D)) # the upper cone is a glacier: white, with a few bare ribs
q=3.6*(s40-1.0)+1.5*(s18-1.02)+.030*np.clip(cv3,-40,50)+.011*np.clip(cv8,-90,110)+.72*r2+.52*r1+.14*band-.34*np.sin(asp-.6)-1.15*ice
q=q+.30*noise(1.2)+.22*noise(2.4); rock=sm(-.30,.42,q)*(1-.55*sm(.9,2.2,r1)*sm(.2,1.2,-cv3/12.)) # the couloirs keep their snow
rock=blur(rock,.55); s2=streak(noise(1.5),blur(H,1.6),24); s2/=s2.std(); s3=streak(noise(3.2),blur(H,3.),34); s3/=s3.std() # inside a wall: ribs and runnels down the fall line
rock=np.clip(rock*(.84+.16*s2+.11*s3)+.05*rock*noise(1.1),0.,1.); old=np.load('out/mid_rock.npy'); new=old.copy(); new[I0:I0+Hh,J0:J0+W]=old[I0:I0+Hh,J0:J0+W]*(1-near)+rock*near; np.save('out/mid_rock2.npy',new.astype(np.float32)); print('rock inside 5 km',rock[D<5000].mean(),'old',old[I0:I0+Hh,J0:J0+W][D<5000].mean())
gy,gx=np.gradient(H,R); gy=-gy; az,el=np.radians(232),np.radians(14); L=(np.cos(el)*np.sin(az),np.cos(el)*np.cos(az),np.sin(el)); hs=np.clip((L[2]-gx*L[0]-gy*L[1])/np.sqrt(1+gx*gx+gy*gy),0,1)
b=(slice(150,950),slice(450,1250)); f=lambda r:((hs[b]**.6)*(1-.72*r[b])*255).astype(np.uint8); cv2.imwrite('out/kr.jpg',np.hstack([f(old[I0:I0+Hh,J0:J0+W]),f(rock)]))
Image.fromarray(np.clip(new*255,0,255).astype(np.uint8),'L').save('web/data/mid_rock.webp',quality=82,method=6); import os; print(os.path.getsize('web/data/mid_rock.webp')/1e6)
