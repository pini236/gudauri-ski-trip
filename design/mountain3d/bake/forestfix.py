# small lonely patches of forest leave the map: seen from afar one bush on a white ridge looks like a mistake
import numpy as np, cv2
from PIL import Image
from encode_all import half, ao, OUT
import sys
for n, r, q in (('core', 3., 88), ('mid', 10., 86)):
    f = np.load(f'out/{n}_forest.npy'); b = cv2.GaussianBlur(f, (0, 0), 30. / r); k, lab, st, ce = cv2.connectedComponentsWithStats((b > .10).astype(np.uint8), connectivity=8)
    mass = np.bincount(lab.ravel(), f.ravel().astype(np.float64), k) * r * r / 1e4  # hectares of trees in every patch
    keep = mass >= 6.; keep[0] = False; g = f * keep[lab]; print(n, 'patches', k - 1, 'kept', int(keep.sum()), 'ha before', round(float(f.sum()) * r * r / 1e4), 'after', round(float(g.sum()) * r * r / 1e4))
    if 'dry' in sys.argv: continue
    a = ao(n, 4); im = np.stack([a * 255, half(g, 4) * 255, half(np.load(f'out/{n}_ever.npy'), 4) * 255], -1); Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save(OUT + f'{n}_m.jpg', quality=q, subsampling=0, optimize=True)
