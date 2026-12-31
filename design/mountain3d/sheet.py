import sys
from PIL import Image
o=sys.argv[1]; W=int(sys.argv[2]); f=sys.argv[3:]; I=[Image.open(x).convert('RGB') for x in f]; w,h=I[0].size; s=W/(w*len(I)); I=[i.resize((int(w*s),int(h*s)),3) for i in I]; S=Image.new('RGB',(sum(i.width for i in I)+4*(len(I)-1),I[0].height)); x=0
for i in I: S.paste(i,(x,0)); x+=i.width+4
S.save(o,quality=92)
