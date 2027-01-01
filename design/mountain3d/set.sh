#!/bin/sh
# the pictures the critic sees: sh set.sh out/critN
D=$1; O="--dpr=2"
node shot.js "$D/01.png|t=501&intro=.5" "$D/02.png|t=512&intro=.85" "$D/03.png|t=530&head=122" "$D/04.png|t=545&head=20" "$D/05.png|t=600&head=70" $O 2>&1 | grep -v Driver &
node shot.js "$D/06.png|t=780&head=7" "$D/07.png|t=840&head=310" "$D/08.png|t=1010&head=7&zoom=9&lookY=-3.55&lookX=0" "$D/09.png|t=1028&head=7" "$D/10.png|t=1015&head=7&map=1&sel=23" $O 2>&1 | grep -v Driver &
node shot.js "$D/11.png|t=1056&head=240" "$D/12.png|t=1077&head=7" "$D/13.png|t=1092&head=7" "$D/14.png|t=1102&head=7&zoom=6&lookY=-3.4&lookX=-.2" "$D/15.png|t=1210&head=12" $O 2>&1 | grep -v Driver &
wait
