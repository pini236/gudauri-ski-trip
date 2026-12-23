"""Where the film reads the project data and keeps its working files (never in the repo)."""
import os
R=os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../site/data'))+'/'
S=os.path.join(os.environ.get('FILM_WORK',os.path.expanduser('~/new-goodaura-work')),'')
os.makedirs(S+'w',exist_ok=True)
