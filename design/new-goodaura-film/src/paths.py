# Where things live. Set GOODAURA_WORK to a folder with about 5 GB free; nothing large belongs in the repo.
import os
REPO=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..'))
WORK=os.environ.get('GOODAURA_WORK',os.path.expanduser('~/goodaura-film'))
G=os.path.join(WORK,'geo','')
B=os.path.join(WORK,'build','')
for d in (G,B): os.makedirs(d,exist_ok=True)
