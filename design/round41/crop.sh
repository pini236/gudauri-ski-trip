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

# Round 2 (Pini: keep the mountain, drop the old signs, new design language):
# the painted mountain of the picture stage, clean (no pill, no buttons): iOS QA shots of ios.yml run 46879840659 (artifact ios-screenshots, 1206x2622)
#   sh design/round41/crop.sh <ios-store-shots dir> <ios-screenshots dir>
if [ -n "$2" ]; then
  Q="$2"
  q() { convert "$Q/$1" -crop "$2" +repage -resize "$3" -quality 92 "$O/$4"; }
  q stage-night.png  1206x1000+0+300 760x st-night.jpg   # the painted mountain at night
  q stage-after.png  1206x1000+0+300 760x st-day.jpg     # the painted mountain, bright afternoon
  q stage-sunset.png 1206x1000+0+300 760x st-gold.jpg    # the painted mountain at sunset (the app's own light)
  # real app fragments, full resolution
  c 09-night-he.png  1250x192+35+2556 1250x fr-dock.png # the dock: record dot, the runs button (28 runs), the menu pill
  c 06-meet-he.png   1290x400+18+1548 1290x fr-meet.png # the meetup card: place and time
  c 01-run3d-he.png  700x372+15+2072 700x fr-run.png  # the Tatra 2 card: length, drop, steepest part
fi

# Round 3 (Pini: no white paper card, no name sign): fragments only from the NEW shell, ios.yml run 46879840659
#   sh design/round41/crop.sh <ios-store-shots dir> <ios-screenshots dir> new
if [ "$3" = new ]; then
  convert "$Q/runs-card-he-day.png"   -crop 1110x520+50+1460 +repage "$O/n-run.png"        # the run card body: profile, steepest part, drop, length
  convert "$Q/people-meetups-he.png"  -crop 1100x262+62+1403 +repage "$O/n-meet.png"       # the group sheet: the next meetup row
  convert "$Q/shell-he-night.png"     -crop 1140x156+33+2324 +repage "$O/n-dock-night.png" # the dock at night
  convert "$Q/shell-he-day.png"       -crop 1140x156+33+2324 +repage "$O/n-dock-day.png"   # the dock by day
fi
# Round 3 hero: the live (3D) mountain in the wide 1200x630 frame (DEBUG route live:<light>+wide=1, branch claude/share-preview-wide,
# ios.yml shots=share run 46933295768): the band y 995..1628 of share-live-night.png and share-live-after.png -> src/w-night.jpg, w-after.jpg
