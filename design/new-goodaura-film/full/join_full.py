"""graded pieces -> one row of frames (dissolving over the shared ones) -> mp4. join_full.py [first last]"""
import sys,os,glob,subprocess,cv2,numpy as np
from collections import defaultdict
D=defaultdict(list)
for f in sorted(glob.glob('fin/png/p*.png')):p,n=os.path.basename(f)[1:-4].split('_');D[int(n)].append(f)
a,b=(int(sys.argv[1]),int(sys.argv[2])) if len(sys.argv)>2 else (0,max(D)+1);miss=[i for i in range(a,b) if i not in D];assert not miss,('missing',len(miss),miss[:5])
run=[];C='-colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv'.split();out='part.mp4' if a or b<max(D)+1 or len(sys.argv)>3 else 'new-goodaura-full.mp4'
au=['-ss',str(a/25),'-t',str((b-a)/25),'-i','film.wav'] if os.path.exists('film.wav') else []
P=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s','1280x720','-r','25','-i','-',*au,'-vf','scale=in_range=pc:out_range=tv:out_color_matrix=bt709,format=yuv420p','-c:v','libx264','-profile:v','high','-preset','medium','-crf','17',*C,'-c:a','aac','-b:a','192k','-shortest','-movflags','+faststart',out],stdin=subprocess.PIPE)
for i in range(a,b):
    F=D[i];im=cv2.imread(F[-1])
    if len(F)==2:
        k=0
        while len(D.get(i-k-1,[]))==2:k+=1
        n=k+1
        while len(D.get(i+n-k,[]))==2:n+=1
        w=(k+1)/(n+1);im=np.clip(im*w+cv2.imread(F[0])*(1-w)+.5,0,255).astype(np.uint8)
    P.stdin.write(im.tobytes())
P.stdin.close();P.wait();print(out,b-a,'frames',sum(len(v)==2 for v in D.values()),'dissolved',os.path.getsize(out)//2**20,'MB')
