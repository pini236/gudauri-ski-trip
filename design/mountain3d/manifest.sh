cd /tmp/claude-0/s/628324009227/scratchpad/web && python3 -c "
import os,json
print('const FILES = '+json.dumps([[f,os.path.getsize('data/'+f)] for f in sorted(os.listdir('data'))])+';')" > js/files.js
