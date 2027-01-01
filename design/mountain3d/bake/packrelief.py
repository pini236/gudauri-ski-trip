# packs the relief and the rock of the ski area and of the mountains around it
import numpy as np,cv2,os,sys
from encode import *
from concurrent.futures import ThreadPoolExecutor
def core(): relief(np.load('out/cc_h.npy'),'core',3.,9.,86,900.,.1,'webp'); gray(np.load('out/cc_rock_clean.npy')*255,'core_rock.webp',72) # rockclean.py
def mid(): relief(np.load('out/cm_h.npy'),'mid',10.,24.,86,800.,.1,'webp'); gray(np.load('out/cm_rock.npy')*255,'mid_rock.webp',76)
J={'core':core,'mid':mid}; A=sys.argv[1:] or list(J)
with ThreadPoolExecutor(2) as ex: [f.result() for f in [ex.submit(J[a]) for a in A]]
for a in A: os.system(f'./venv/bin/python packbase.py {a}')
os.system('sh manifest.sh; du -sb web/data; ls -la web/data | grep -E "core_|mid_" | awk \'{print $5,$9}\'')
