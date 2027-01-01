# small lone spots of bare rock on smooth snow look like holes in the picture, above all beside the houses: they go
import numpy as np,cv2
from PIL import Image
R=3.; r=np.load('out/cc_rock.npy').copy(); pad=np.load('out/core_pad.npy'); print('rock',r.mean(),(r>.35).mean())
m=(cv2.GaussianBlur(r,(0,0),1.2)>.22).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(m,connectivity=8); area=st[:,4]*R*R; print('pieces',n,'small',int((area[1:]<2500).sum()),'under 900',int((area[1:]<900).sum()))
d=cv2.distanceTransform((pad<=.5).astype(np.uint8),cv2.DIST_L2,5)*R; dm=np.full(n,1e9,np.float32); np.minimum.at(dm,lab.ravel(),d.ravel())
big=cv2.dilate((np.isin(lab,np.where(area>9000)[0][1:] if area[0]>9000 else np.where(area>9000)[0])).astype(np.uint8),np.ones((3,3),np.uint8)); db=cv2.distanceTransform((big==0).astype(np.uint8),cv2.DIST_L2,5)*R; near=np.full(n,1e9,np.float32); np.minimum.at(near,lab.ravel(),db.ravel())
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
k=np.ones(n,np.float32); lone=near>45; k=np.where(lone,sm(1600.,5200.,area),1.); k=np.where(dm<320.,k*sm(140.,330.,dm),k); k[0]=1.; K=cv2.GaussianBlur(k[lab].astype(np.float32),(0,0),1.); K=np.minimum(K,cv2.erode(k[lab].astype(np.float32),np.ones((5,5),np.uint8))+(lab==0)*0+0); 
near_low=np.where(lab==0,1.,k[lab]); K=cv2.GaussianBlur(cv2.erode(near_low.astype(np.float32),np.ones((7,7),np.uint8)),(0,0),1.3); o=r*K; print('after',o.mean(),(o>.35).mean(),'removed pieces',int((k<.5).sum()))
np.save('out/cc_rock_clean.npy',o.astype(np.float32)); a=np.clip(r[1800:3000,1200:2700],0,1); b=np.clip(o[1800:3000,1200:2700],0,1); cv2.imwrite('out/rockclean.png',(np.hstack([a,b])*255).astype(np.uint8)[::2,::2])
