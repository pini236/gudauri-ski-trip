import numpy as np,sys
from PIL import Image
from view2 import shade
x0,x1,y0,y1=[float(a) for a in sys.argv[1:5]]; az,el=float(sys.argv[5]),float(sys.argv[6]); out=sys.argv[7]; z=float(sys.argv[8]) if len(sys.argv)>8 else 1; r=3.
s=(slice(int((6144-y1)/r),int((6144-y0)/r)),slice(int((x0+6144)/r),int((x1+6144)/r)))
L=lambda n: np.array(np.load(f'out/core_{n}.npy',mmap_mode='r')[s])
h=L('h'); c=shade(h,r,az,el)[...,None]; rk=np.clip((L('rock')-.42)/.16,0,1)[...,None]; rd=L('road')[...,None]; fo=L('forest')[...,None]; pad=L('pad')[...,None]
alb=np.array([.90,.92,.95])*(1-rk)+np.array([.17,.15,.135])*rk; alb=alb*(1-fo*.8)+np.array([.12,.105,.09])*fo*.8; alb=alb*(1-rd)+np.array([.2,.2,.21])*rd; alb=alb*(1-pad)+np.array([.5,.3,.2])*pad
E=c*np.array([1.,.93,.82])*2.1+np.array([.20,.30,.48])*.9
im=alb*E; im=1-np.exp(-im*1.0); im=np.clip(im,0,1)**(1/2.2); im=Image.fromarray((im*255).astype(np.uint8))
if z!=1: im=im.resize((int(im.width*z),int(im.height*z)),3)
im.save(out,quality=90); print(im.size)
