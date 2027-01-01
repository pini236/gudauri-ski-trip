import sys
from PIL import Image
out=sys.argv[1]; im=[Image.open(f).convert('RGB') for f in sys.argv[2:]]
h=max(a.height for a in im); s=Image.new('RGB',(sum(a.width+4 for a in im)-4,h)); x=0
for a in im: s.paste(a,(x,0)); x+=a.width+4
s.save(out,quality=90); print(s.size)
