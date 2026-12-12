#!/usr/bin/env python3
"""The canvas pictures: renders every scene (tools/shots.js) and writes assets/<name>.jpg.
   python3 design/games-yaniv/tools/assets.py [scene ...]      (all scenes when none is named)
   A re-rendered picture is a new upload on the canvas: upload it and repoint assets.json and the boards."""
import os,subprocess,sys,tempfile
from PIL import Image
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');A=os.path.join(R,'assets');os.makedirs(A,exist_ok=True)
tmp=tempfile.mkdtemp();names=sys.argv[1:]
subprocess.run(['node',os.path.join(R,'tools','shots.js'),tmp]+names,check=True)
if not names: subprocess.run(['node',os.path.join(R,'tools','shots.js'),tmp,'specimen'],check=True)
for f in sorted(os.listdir(tmp)):
    Image.open(os.path.join(tmp,f)).convert('RGB').save(os.path.join(A,f[:-4]+'.jpg'),quality=84,optimize=True)
print(len(os.listdir(tmp)),'pictures in',A)
