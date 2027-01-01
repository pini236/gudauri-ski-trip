#!/bin/sh
# the pictures the critic sees: sh set.sh out/critN
D=$1; O="--dpr=2"; mkdir -p $D
node shot.js "$D/01.png|intro=4.6" "$D/02.png|intro=8.5" "$D/03.png|t=545&head=20" "$D/04.png|t=536&head=183" "$D/05.png|t=640&head=7&zoom=5&lookX=.6&lookY=-4.3" $O 2>&1 | grep -v Driver | grep -v '"err":0' &
node shot.js "$D/06.png|t=780&head=312" "$D/07.png|t=840&head=262" "$D/08.png|t=800&head=7&zoom=2.6&lookX=1.4&lookY=-1.2" "$D/09.png|t=1022&head=7" "$D/10.png|t=1015&head=7&map=1&sel=23" $O 2>&1 | grep -v Driver | grep -v '"err":0' &
node shot.js "$D/11.png|t=1053&head=232" "$D/12.png|t=1062&head=7" "$D/13.png|t=1092&head=7" "$D/14.png|t=1190&head=7&zoom=4.4&lookY=-3.9&lookX=-.3" "$D/15.png|t=1215&head=9" $O 2>&1 | grep -v Driver | grep -v '"err":0' &
wait
node shot.js "$D/16.png|t=740&head=7&zoom=10.5&lookX=-2.1&lookY=-4.1" "$D/17.png|t=1183&head=8.3&zoom=10.8&lookX=.34&lookY=-4.38" "$D/18.png|t=1130&head=226" $O 2>&1 | grep -v Driver | grep -v '"err":0'
exit 0
