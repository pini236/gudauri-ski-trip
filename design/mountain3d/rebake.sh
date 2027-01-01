set -e
cd /tmp/claude-0/s/628324009227/scratchpad
P="nice -n 5 ./venv/bin/python"
s(){ echo "== $(date +%T) $*"; }
s kzhero; $P kzhero.py; cp out/mid_h.npy out/mid_h_kz.npy
s kzpack; $P kzpack.py
s midpack; $P midpack.py
s cragcore; $P cragcore.py
s cragmid; $P cragmid.py
s packrelief; $P packrelief.py core mid
cp out/cc_h.npy out/core_h.npy; cp out/cm_h.npy out/mid_h.npy; cp out/cc_rock.npy out/core_rock.npy
s sunmap; $P sunmap.py
s aobake; $P aobake.py
s packlight; $P packlight.py
s penumbra; $P penumbra.py core mid far
sh manifest.sh
s done
