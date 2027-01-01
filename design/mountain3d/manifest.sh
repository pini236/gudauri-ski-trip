cd "$(dirname "$0")" && python3 pack64.py web/data && cd web && python3 -c "
import os,json
print('const FILES = '+json.dumps([[f,os.path.getsize('data/'+f)] for f in sorted(os.listdir('data'))])+';')" > js/files.js
