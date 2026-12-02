#!/bin/sh
# Round 41: cut the real app renders used by the share image candidates.
# Source: the iOS store screenshots of run 46914284980 (artifact ios-store-shots, 1320x2868, Hebrew).
#   sh design/round41/crop.sh <dir with 1320x2868/>
# Crops only, no retouching; geometry is the app's own render.
set -e
S="$1/1320x2868"; O="$(dirname "$0")/src"
c() { convert "$S/$1" -crop "$2" +repage -resize "$3" -quality 92 "$O/$4"; }
c 09-night-he.png 1320x1000+0+430 1320x  night.jpg     # the night mountain: Bidara, Sadzele, Kudebi and the runs
c 03-sunset-he.png 1320x704+0+1640 800x    rec.jpg       # runs and the record bar with the red button
c 06-meet-he.png  1260x672+30+1540 800x    meet.jpg      # a meetup card: place, time, days to go
c 01-run3d-he.png 1320x704+0+1810 800x    run.jpg       # Tatra 2: the end of its line and the card with length, drop, steepest part
